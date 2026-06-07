from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, and_, func

from app.db.session import get_async_session
from app.models.parcel import Parcel
from app.models.tracking_event import TrackingEvent
from app.models.user import User, UserRole
from app.schemas.parcel import ParcelOut
from app.schemas.worker import PlaceParcelRequest, IssueParcelRequest, WorkerStatsOut
from app.auth.jwt_handler import get_current_user
from app.services.parcel_service import enrich_parcel_with_status, enrich_parcels_with_statuses

router = APIRouter(prefix="/worker", tags=["worker"])


def _require_worker(user: User) -> User:
    if user.role not in (UserRole.worker, UserRole.admin):
        raise HTTPException(status_code=403, detail="Доступ только для работников")
    return user


@router.get("/parcels", response_model=list[ParcelOut])
async def worker_list_parcels(
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_worker(current_user)
    if current_user.pickup_point_id is None:
        raise HTTPException(status_code=400, detail="Работник не привязан к пункту выдачи")

    stmt = select(Parcel).where(Parcel.pickup_point_id == current_user.pickup_point_id)
    rows = (await db.execute(stmt)).scalars().all()
    return await enrich_parcels_with_statuses(db, rows)


@router.get("/arrivals", response_model=list[ParcelOut])
async def worker_arrivals(
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_worker(current_user)
    if current_user.pickup_point_id is None:
        raise HTTPException(status_code=400, detail="Работник не привязан к пункту выдачи")

    stmt = select(Parcel).where(
        and_(
            Parcel.pickup_point_id == current_user.pickup_point_id,
            Parcel.shelf_code == None,  # noqa: E711
        )
    )
    rows = (await db.execute(stmt)).scalars().all()
    return await enrich_parcels_with_statuses(db, rows)


@router.post("/place-parcel", response_model=ParcelOut)
async def place_parcel(
    data: PlaceParcelRequest,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_worker(current_user)
    if current_user.pickup_point_id is None:
        raise HTTPException(status_code=400, detail="Работник не привязан к пункту выдачи")

    res = await db.execute(select(Parcel).where(Parcel.tracking_code == data.tracking_code))
    parcel = res.scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="Посылка не найдена")

    if parcel.pickup_point_id != current_user.pickup_point_id:
        raise HTTPException(status_code=403, detail="Посылка принадлежит другому пункту выдачи")

    shelf_check = await db.execute(
        select(Parcel).where(
            and_(
                Parcel.shelf_code == data.shelf_code,
                Parcel.pickup_point_id == current_user.pickup_point_id,
                Parcel.id != parcel.id,
            )
        )
    )
    if shelf_check.scalar_one_or_none():
        raise HTTPException(status_code=409, detail=f"Полка {data.shelf_code} уже занята другой посылкой")

    parcel.shelf_code = data.shelf_code
    event = TrackingEvent(parcel_id=parcel.id, status="ready_for_pickup")
    db.add(event)
    await db.commit()
    await db.refresh(parcel)
    return await enrich_parcel_with_status(db, parcel)


@router.post("/issue-parcel", response_model=ParcelOut)
async def issue_parcel(
    data: IssueParcelRequest,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_worker(current_user)

    res = await db.execute(select(Parcel).where(Parcel.tracking_code == data.tracking_code))
    parcel = res.scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="Посылка не найдена")

    parcel.shelf_code = None
    parcel.issued_at = datetime.now(timezone.utc)
    parcel.issued_by_id = current_user.id
    event = TrackingEvent(parcel_id=parcel.id, status="delivered")
    db.add(event)
    await db.commit()
    await db.refresh(parcel)
    return await enrich_parcel_with_status(db, parcel)


@router.get("/stats", response_model=WorkerStatsOut)
async def worker_stats(
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_worker(current_user)
    today_start = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)

    placed_stmt = (
        select(func.count(TrackingEvent.id))
        .join(Parcel, Parcel.id == TrackingEvent.parcel_id)
        .where(
            and_(
                TrackingEvent.status == "ready_for_pickup",
                TrackingEvent.timestamp >= today_start,
                Parcel.pickup_point_id == current_user.pickup_point_id,
            )
        )
    )
    placed_count = (await db.execute(placed_stmt)).scalar() or 0

    issued_stmt = select(func.count(Parcel.id)).where(
        and_(
            Parcel.issued_by_id == current_user.id,
            Parcel.issued_at >= today_start,
        )
    )
    issued_count = (await db.execute(issued_stmt)).scalar() or 0

    return WorkerStatsOut(placed_today=placed_count, issued_today=issued_count)
