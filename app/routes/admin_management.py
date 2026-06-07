from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import desc, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.jwt_handler import get_current_user
from app.auth.security import hash_password
from app.db.session import get_async_session
from app.models.parcel import Parcel
from app.models.pickup_point import PickupPoint
from app.models.tracking_event import TrackingEvent
from app.models.user import User, UserRole
from app.schemas.admin import (
    AdminActivityItemOut,
    AdminDashboardSummaryOut,
    UserAdminUpdate,
    WorkerOut,
    WorkerUpdate,
)
from app.schemas.pickup_point import PickupPointCreate, PickupPointOut
from app.schemas.worker import CreateWorkerRequest
from app.services.parcel_service import enrich_parcels_with_statuses
from app.services.phone import normalize_optional_phone, normalize_phone

router = APIRouter(prefix="/admin", tags=["admin"])


def _require_admin(user: User) -> None:
    if user.role != UserRole.admin:
        raise HTTPException(status_code=403, detail="РўРѕР»СЊРєРѕ РґР»СЏ Р°РґРјРёРЅРёСЃС‚СЂР°С‚РѕСЂРѕРІ")


def _serialize_worker(worker: User, pickup_point_name: str | None = None) -> WorkerOut:
    return WorkerOut(
        id=worker.id,
        username=worker.username,
        email=worker.email,
        phone=worker.phone,
        pickup_point_id=worker.pickup_point_id,
        pickup_point_name=pickup_point_name,
        is_verified=worker.is_verified,
    )


async def _pickup_point_map(db: AsyncSession) -> dict[int, str]:
    points = (await db.execute(select(PickupPoint))).scalars().all()
    return {point.id: point.name for point in points}


async def _get_worker_or_404(db: AsyncSession, worker_id: int) -> User:
    worker = (
        await db.execute(
            select(User).where(User.id == worker_id, User.role == UserRole.worker)
        )
    ).scalar_one_or_none()
    if not worker:
        raise HTTPException(status_code=404, detail="Р Р°Р±РѕС‚РЅРёРє РЅРµ РЅР°Р№РґРµРЅ")
    return worker


@router.get("/users")
async def list_users(
    role: str | None = Query(None, description="Фильтр по роли: user/worker/admin"),
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    stmt = select(User)
    if role:
        try:
            stmt = stmt.where(User.role == UserRole(role))
        except ValueError:
            raise HTTPException(status_code=400, detail="Неверная роль")
    users = (await db.execute(stmt.order_by(desc(User.id)))).scalars().all()
    return [
        {
            "id": u.id,
            "username": u.username,
            "email": u.email,
            "phone": u.phone,
            "role": u.role.value if hasattr(u.role, "value") else str(u.role),
            "is_verified": u.is_verified,
        }
        for u in users
    ]


@router.get("/dashboard/summary", response_model=AdminDashboardSummaryOut)
async def dashboard_summary(
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)

    latest_event = (
        select(
            TrackingEvent.parcel_id.label("parcel_id"),
            TrackingEvent.status.label("status"),
            func.row_number().over(
                partition_by=TrackingEvent.parcel_id,
                order_by=(desc(TrackingEvent.timestamp), desc(TrackingEvent.id)),
            ).label("rn"),
        )
        .subquery()
    )
    latest = (
        select(latest_event.c.parcel_id, latest_event.c.status)
        .where(latest_event.c.rn == 1)
        .subquery()
    )

    summary_stmt = select(
        func.count(Parcel.id),
        func.count().filter(latest.c.status == "ready_for_pickup"),
        func.count().filter(latest.c.status == "delivered"),
        func.count().filter(
            (Parcel.pickup_point_id.is_not(None))
            & (Parcel.shelf_code.is_(None))
            & (func.coalesce(latest.c.status, "created") != "delivered")
        ),
    ).select_from(Parcel.__table__.outerjoin(latest, latest.c.parcel_id == Parcel.id))

    total_parcels, ready_for_pickup, delivered, awaiting_placement = (
        await db.execute(summary_stmt)
    ).one()

    total_workers = (
        await db.execute(select(func.count(User.id)).where(User.role == UserRole.worker))
    ).scalar() or 0
    total_pickup_points = (
        await db.execute(select(func.count(PickupPoint.id)))
    ).scalar() or 0

    return AdminDashboardSummaryOut(
        total_parcels=total_parcels or 0,
        awaiting_placement=awaiting_placement or 0,
        ready_for_pickup=ready_for_pickup or 0,
        delivered=delivered or 0,
        total_workers=total_workers,
        total_pickup_points=total_pickup_points,
    )


@router.get("/dashboard/activity", response_model=list[AdminActivityItemOut])
async def dashboard_activity(
    limit: int = Query(20, ge=1, le=100),
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    rows = (
        await db.execute(
            select(TrackingEvent, Parcel)
            .join(Parcel, Parcel.id == TrackingEvent.parcel_id)
            .order_by(desc(TrackingEvent.timestamp))
            .limit(limit)
        )
    ).all()

    point_ids = {parcel.pickup_point_id for _, parcel in rows if parcel.pickup_point_id}
    point_map: dict[int, str] = {}
    if point_ids:
        points = (
            await db.execute(select(PickupPoint).where(PickupPoint.id.in_(point_ids)))
        ).scalars().all()
        point_map = {p.id: p.name for p in points}

    return [
        AdminActivityItemOut(
            id=event.id,
            parcel_id=event.parcel_id,
            tracking_code=parcel.tracking_code,
            status=event.status,
            timestamp=event.timestamp,
            phone=parcel.phone,
            pickup_point_id=parcel.pickup_point_id,
            pickup_point=point_map.get(parcel.pickup_point_id) if parcel.pickup_point_id else None,
        )
        for event, parcel in rows
    ]


@router.post("/pickup-points", response_model=PickupPointOut, status_code=status.HTTP_201_CREATED)
async def create_pickup_point(
    data: PickupPointCreate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    values = data.model_dump()
    values["phone"] = normalize_optional_phone(values.get("phone"))
    point = PickupPoint(**values)
    db.add(point)
    await db.commit()
    await db.refresh(point)
    return point


@router.get("/pickup-points", response_model=list[PickupPointOut])
async def list_pickup_points(
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    return (await db.execute(select(PickupPoint))).scalars().all()


@router.put("/pickup-points/{point_id}", response_model=PickupPointOut)
async def update_pickup_point(
    point_id: int,
    data: PickupPointCreate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    point = (
        await db.execute(select(PickupPoint).where(PickupPoint.id == point_id))
    ).scalar_one_or_none()
    if not point:
        raise HTTPException(status_code=404, detail="РџСѓРЅРєС‚ РІС‹РґР°С‡Рё РЅРµ РЅР°Р№РґРµРЅ")

    for key, value in data.model_dump(exclude_unset=True).items():
        if key == "phone":
            value = normalize_optional_phone(value)
        setattr(point, key, value)

    await db.commit()
    await db.refresh(point)
    return point


@router.delete("/pickup-points/{point_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_pickup_point(
    point_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    point = (
        await db.execute(select(PickupPoint).where(PickupPoint.id == point_id))
    ).scalar_one_or_none()
    if not point:
        raise HTTPException(status_code=404, detail="РџСѓРЅРєС‚ РІС‹РґР°С‡Рё РЅРµ РЅР°Р№РґРµРЅ")

    worker_count = (
        await db.execute(
            select(func.count(User.id)).where(User.pickup_point_id == point_id)
        )
    ).scalar() or 0
    parcel_count = (
        await db.execute(
            select(func.count(Parcel.id)).where(Parcel.pickup_point_id == point_id)
        )
    ).scalar() or 0

    if worker_count or parcel_count:
        raise HTTPException(
            status_code=409,
            detail="РќРµР»СЊР·СЏ СѓРґР°Р»РёС‚СЊ РїСѓРЅРєС‚: Рє РЅРµРјСѓ РїСЂРёРІСЏР·Р°РЅС‹ СЂР°Р±РѕС‚РЅРёРєРё РёР»Рё РїРѕСЃС‹Р»РєРё",
        )

    await db.delete(point)
    await db.commit()
    return None


@router.post("/workers", response_model=WorkerOut, status_code=status.HTTP_201_CREATED)
async def create_worker(
    data: CreateWorkerRequest,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    phone = normalize_phone(data.phone)

    pickup_point = (
        await db.execute(select(PickupPoint).where(PickupPoint.id == data.pickup_point_id))
    ).scalar_one_or_none()
    if not pickup_point:
        raise HTTPException(status_code=404, detail="РџСѓРЅРєС‚ РІС‹РґР°С‡Рё РЅРµ РЅР°Р№РґРµРЅ")

    existing = (
        await db.execute(
            select(User).where((User.email == data.email) | (User.phone == phone))
        )
    ).scalar_one_or_none()
    if existing:
        raise HTTPException(status_code=409, detail="Email РёР»Рё С‚РµР»РµС„РѕРЅ СѓР¶Рµ РёСЃРїРѕР»СЊР·СѓРµС‚СЃСЏ")

    worker = User(
        username=data.username,
        email=data.email,
        phone=phone,
        hashed_password=hash_password(data.password),
        is_verified=True,
        role=UserRole.worker,
        pickup_point_id=data.pickup_point_id,
    )
    db.add(worker)
    await db.commit()
    await db.refresh(worker)
    return _serialize_worker(worker, pickup_point_name=pickup_point.name)


@router.get("/workers", response_model=list[WorkerOut])
async def list_workers(
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    workers = (
        await db.execute(select(User).where(User.role == UserRole.worker))
    ).scalars().all()
    pickup_points = await _pickup_point_map(db)
    return [_serialize_worker(worker, pickup_points.get(worker.pickup_point_id)) for worker in workers]


@router.put("/workers/{worker_id}", response_model=WorkerOut)
async def update_worker(
    worker_id: int,
    data: WorkerUpdate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    worker = await _get_worker_or_404(db, worker_id)
    payload = data.model_dump(exclude_unset=True)

    if "pickup_point_id" in payload:
        point_id = payload["pickup_point_id"]
        if point_id is not None:
            pickup_point = (
                await db.execute(select(PickupPoint).where(PickupPoint.id == point_id))
            ).scalar_one_or_none()
            if not pickup_point:
                raise HTTPException(status_code=404, detail="РџСѓРЅРєС‚ РІС‹РґР°С‡Рё РЅРµ РЅР°Р№РґРµРЅ")
        worker.pickup_point_id = point_id

    if "email" in payload:
        exists = (
            await db.execute(
                select(User).where(User.email == payload["email"], User.id != worker.id)
            )
        ).scalar_one_or_none()
        if exists:
            raise HTTPException(status_code=409, detail="Email СѓР¶Рµ РёСЃРїРѕР»СЊР·СѓРµС‚СЃСЏ")
        worker.email = payload["email"]

    if "phone" in payload:
        normalized_phone = normalize_phone(payload["phone"])
        exists = (
            await db.execute(
                select(User).where(User.phone == normalized_phone, User.id != worker.id)
            )
        ).scalar_one_or_none()
        if exists:
            raise HTTPException(status_code=409, detail="РўРµР»РµС„РѕРЅ СѓР¶Рµ РёСЃРїРѕР»СЊР·СѓРµС‚СЃСЏ")
        worker.phone = normalized_phone

    if "username" in payload:
        worker.username = payload["username"]

    if payload.get("password"):
        worker.hashed_password = hash_password(payload["password"])

    await db.commit()
    await db.refresh(worker)
    pickup_points = await _pickup_point_map(db)
    return _serialize_worker(worker, pickup_points.get(worker.pickup_point_id))


@router.delete("/workers/{worker_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_worker(
    worker_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    worker = await _get_worker_or_404(db, worker_id)

    issued_parcels = (
        await db.execute(select(Parcel).where(Parcel.issued_by_id == worker.id))
    ).scalars().all()
    for parcel in issued_parcels:
        parcel.issued_by_id = None

    await db.delete(worker)
    await db.commit()
    return None


@router.put("/users/{user_id}")
async def update_user(
    user_id: int,
    data: UserAdminUpdate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    user = (
        await db.execute(select(User).where(User.id == user_id))
    ).scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")

    payload = data.model_dump(exclude_unset=True)

    if "role" in payload and payload["role"] is not None:
        try:
            new_role = UserRole(payload["role"])
        except ValueError:
            raise HTTPException(status_code=400, detail="Неверная роль")
        if user.id == current_user.id and new_role != UserRole.admin:
            raise HTTPException(status_code=400, detail="Нельзя изменить роль самому себе")
        user.role = new_role

    if "email" in payload and payload["email"] is not None:
        exists = (
            await db.execute(
                select(User).where(User.email == payload["email"], User.id != user.id)
            )
        ).scalar_one_or_none()
        if exists:
            raise HTTPException(status_code=409, detail="Email уже используется")
        user.email = payload["email"]

    if "phone" in payload and payload["phone"] is not None:
        normalized = normalize_phone(payload["phone"])
        exists = (
            await db.execute(
                select(User).where(User.phone == normalized, User.id != user.id)
            )
        ).scalar_one_or_none()
        if exists:
            raise HTTPException(status_code=409, detail="Телефон уже используется")
        user.phone = normalized

    if "username" in payload and payload["username"] is not None:
        user.username = payload["username"]

    if "is_verified" in payload and payload["is_verified"] is not None:
        user.is_verified = bool(payload["is_verified"])

    if "pickup_point_id" in payload:
        point_id = payload["pickup_point_id"]
        if point_id is not None:
            point = (
                await db.execute(select(PickupPoint).where(PickupPoint.id == point_id))
            ).scalar_one_or_none()
            if not point:
                raise HTTPException(status_code=404, detail="Пункт выдачи не найден")
        user.pickup_point_id = point_id

    if payload.get("password"):
        user.hashed_password = hash_password(payload["password"])

    await db.commit()
    await db.refresh(user)
    return {
        "id": user.id,
        "username": user.username,
        "email": user.email,
        "phone": user.phone,
        "role": user.role.value if hasattr(user.role, "value") else str(user.role),
        "is_verified": user.is_verified,
        "pickup_point_id": user.pickup_point_id,
    }


@router.delete("/users/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_user(
    user_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    if user_id == current_user.id:
        raise HTTPException(status_code=400, detail="Нельзя удалить самого себя")
    user = (
        await db.execute(select(User).where(User.id == user_id))
    ).scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    if user.role == UserRole.admin:
        raise HTTPException(status_code=403, detail="Нельзя удалить другого администратора")
    await db.delete(user)
    await db.commit()
    return None
