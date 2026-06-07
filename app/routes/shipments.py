from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func

from app.db.session import get_async_session
from app.models.shipment import Shipment
from app.models.parcel import Parcel
from app.models.tracking_event import TrackingEvent
from app.models.user import User
from app.schemas.shipment import (
    ShipmentCreate,
    ShipmentOut,
    ShipmentStatusUpdate,
    ShipmentUpdate,
    ShipmentAddParcels,
    SHIPMENT_TO_PARCEL_STATUS,
)
from app.auth.jwt_handler import get_current_user

router = APIRouter(prefix="/shipments", tags=["shipments"])

VALID_STATUSES = {"pending", "in_transit", "in_customs", "arrived_warehouse", "distributed", "completed"}


def _require_admin(user: User):
    if getattr(user, "role", None) != "admin":
        raise HTTPException(status_code=403, detail="Доступ только для администратора")


def _shipment_to_out(s: Shipment, parcel_count: int) -> ShipmentOut:
    return ShipmentOut(
        id=s.id,
        name=s.name,
        origin=s.origin,
        status=s.status,
        note=s.note,
        created_at=s.created_at,
        updated_at=s.updated_at,
        parcel_count=parcel_count,
    )


async def _shipment_out(db: AsyncSession, s: Shipment) -> ShipmentOut:
    count = (await db.execute(
        select(func.count(Parcel.id)).where(Parcel.shipment_id == s.id)
    )).scalar() or 0
    return _shipment_to_out(s, count)


@router.get("", response_model=List[ShipmentOut])
async def list_shipments(
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    rows = (await db.execute(
        select(Shipment).order_by(Shipment.id.desc())
    )).scalars().all()
    if not rows:
        return []
    ids = [s.id for s in rows]
    counts_res = await db.execute(
        select(Parcel.shipment_id, func.count(Parcel.id))
        .where(Parcel.shipment_id.in_(ids))
        .group_by(Parcel.shipment_id)
    )
    counts = {sid: c for sid, c in counts_res.all()}
    return [_shipment_to_out(s, counts.get(s.id, 0)) for s in rows]


@router.post("", response_model=ShipmentOut, status_code=status.HTTP_201_CREATED)
async def create_shipment(
    data: ShipmentCreate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    s = Shipment(name=data.name, origin=data.origin, note=data.note)
    db.add(s)
    await db.commit()
    await db.refresh(s)
    return await _shipment_out(db, s)


@router.get("/{shipment_id}", response_model=ShipmentOut)
async def get_shipment(
    shipment_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    s = (await db.execute(select(Shipment).where(Shipment.id == shipment_id))).scalar_one_or_none()
    if not s:
        raise HTTPException(status_code=404, detail="Рейс не найден")
    return await _shipment_out(db, s)


@router.patch("/{shipment_id}/status", response_model=ShipmentOut)
async def update_shipment_status(
    shipment_id: int,
    data: ShipmentStatusUpdate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    if data.status not in VALID_STATUSES:
        raise HTTPException(status_code=400, detail=f"Неверный статус. Допустимые: {VALID_STATUSES}")

    s = (await db.execute(select(Shipment).where(Shipment.id == shipment_id))).scalar_one_or_none()
    if not s:
        raise HTTPException(status_code=404, detail="Рейс не найден")

    s.status = data.status
    db.add(s)

    parcel_status = SHIPMENT_TO_PARCEL_STATUS.get(data.status)
    if parcel_status:
        parcels = (await db.execute(
            select(Parcel).where(Parcel.shipment_id == shipment_id)
        )).scalars().all()
        for parcel in parcels:
            db.add(TrackingEvent(parcel_id=parcel.id, status=parcel_status))

    await db.commit()
    await db.refresh(s)
    return await _shipment_out(db, s)


@router.post("/{shipment_id}/parcels", status_code=status.HTTP_200_OK)
async def add_parcels_to_shipment(
    shipment_id: int,
    data: ShipmentAddParcels,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    s = (await db.execute(select(Shipment).where(Shipment.id == shipment_id))).scalar_one_or_none()
    if not s:
        raise HTTPException(status_code=404, detail="Рейс не найден")

    added, not_found, already_assigned = [], [], []
    codes = list({c for c in data.tracking_codes if c})
    parcels_res = await db.execute(
        select(Parcel).where(Parcel.tracking_code.in_(codes))
    )
    parcels_by_code = {p.tracking_code: p for p in parcels_res.scalars().all()}
    for code in data.tracking_codes:
        parcel = parcels_by_code.get(code)
        if not parcel:
            not_found.append(code)
            continue
        if parcel.shipment_id is not None and parcel.shipment_id != shipment_id:
            already_assigned.append(code)
            continue
        parcel.shipment_id = shipment_id
        added.append(code)

    await db.commit()
    return {
        "added": added,
        "not_found": not_found,
        "already_assigned": already_assigned,
    }


@router.delete("/{shipment_id}/parcels/{parcel_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_parcel_from_shipment(
    shipment_id: int,
    parcel_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    parcel = (await db.execute(
        select(Parcel).where(Parcel.id == parcel_id, Parcel.shipment_id == shipment_id)
    )).scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="Посылка не найдена в этом рейсе")
    parcel.shipment_id = None
    db.add(parcel)
    await db.commit()


@router.put("/{shipment_id}", response_model=ShipmentOut)
async def update_shipment(
    shipment_id: int,
    data: ShipmentUpdate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    s = (await db.execute(select(Shipment).where(Shipment.id == shipment_id))).scalar_one_or_none()
    if not s:
        raise HTTPException(status_code=404, detail="Рейс не найден")

    payload = data.model_dump(exclude_unset=True)
    if "status" in payload and payload["status"] is not None:
        if payload["status"] not in VALID_STATUSES:
            raise HTTPException(status_code=400, detail=f"Неверный статус. Допустимые: {VALID_STATUSES}")
    for key, value in payload.items():
        setattr(s, key, value)

    await db.commit()
    await db.refresh(s)
    return await _shipment_out(db, s)


@router.delete("/{shipment_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_shipment(
    shipment_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    _require_admin(current_user)
    s = (await db.execute(select(Shipment).where(Shipment.id == shipment_id))).scalar_one_or_none()
    if not s:
        raise HTTPException(status_code=404, detail="Рейс не найден")
    await db.delete(s)
    await db.commit()
