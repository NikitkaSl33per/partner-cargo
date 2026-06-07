from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.jwt_handler import get_current_user
from app.crud.tracking_event import create_tracking_event, get_tracking_by_parcel
from app.db.session import get_async_session
from app.models.parcel import Parcel
from app.models.tracking_event import TrackingEvent
from app.models.user import User
from app.schemas.tracking_event import TrackingEventCreate, TrackingEventRead

router = APIRouter(prefix="/tracking", tags=["Tracking"])


def _is_admin_or_worker(user: User) -> bool:
    return getattr(user, "role", None) in ("admin", "worker")


async def _get_accessible_parcel(
    db: AsyncSession,
    parcel_id: int,
    current_user: User,
) -> Parcel:
    parcel = (await db.execute(select(Parcel).where(Parcel.id == parcel_id))).scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="РџРѕСЃС‹Р»РєР° РЅРµ РЅР°Р№РґРµРЅР°")

    if _is_admin_or_worker(current_user):
        return parcel

    if (parcel.user_id and parcel.user_id == current_user.id) or (
        parcel.phone and parcel.phone == current_user.phone
    ):
        return parcel

    raise HTTPException(status_code=403, detail="РЈ РІР°СЃ РЅРµС‚ РґРѕСЃС‚СѓРїР° Рє СЌС‚РѕР№ РїРѕСЃС‹Р»РєРµ")


@router.post("/{parcel_id}", response_model=TrackingEventRead)
async def add_tracking(
    parcel_id: int,
    tracking: TrackingEventCreate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    await _get_accessible_parcel(db, parcel_id, current_user)
    return await create_tracking_event(db, parcel_id, tracking)


@router.get("/{parcel_id}", response_model=list[TrackingEventRead])
async def list_tracking(
    parcel_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    await _get_accessible_parcel(db, parcel_id, current_user)
    return await get_tracking_by_parcel(db, parcel_id)


@router.put("/event/{event_id}", response_model=TrackingEventRead)
async def update_tracking_event(
    event_id: int,
    data: TrackingEventCreate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    if not _is_admin_or_worker(current_user):
        raise HTTPException(status_code=403, detail="Доступ запрещён")
    event = (await db.execute(select(TrackingEvent).where(TrackingEvent.id == event_id))).scalar_one_or_none()
    if not event:
        raise HTTPException(status_code=404, detail="Событие не найдено")
    event.status = data.status
    await db.commit()
    await db.refresh(event)
    return event


@router.delete("/event/{event_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_tracking_event(
    event_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    if not _is_admin_or_worker(current_user):
        raise HTTPException(status_code=403, detail="Доступ запрещён")
    event = (await db.execute(select(TrackingEvent).where(TrackingEvent.id == event_id))).scalar_one_or_none()
    if not event:
        raise HTTPException(status_code=404, detail="Событие не найдено")
    await db.delete(event)
    await db.commit()
