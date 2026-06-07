import io
import csv
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, UploadFile, File, status
from fastapi.responses import StreamingResponse
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, or_
from sqlalchemy import desc
import qrcode
from pydantic import BaseModel

from app.db.session import get_async_session
from app.models.parcel import Parcel
from app.models.user import User
from app.models.tracking_event import TrackingEvent
from app.schemas.parcel import ParcelCreate, ParcelUpdate, ParcelOut
from app.auth.jwt_handler import get_current_user
from app.services.notifications import notify_parcel_accepted
from app.services.parcel_service import (
    enrich_parcel_with_status,
    enrich_parcels_with_statuses,
)
from app.services.phone import normalize_optional_phone

router = APIRouter(prefix="/parcels", tags=["parcels"])


def _is_admin(u: User) -> bool:
    role = getattr(u, "role", None)
    return (role == "admin") or bool(getattr(u, "is_admin", False))


@router.post("", response_model=ParcelOut, status_code=status.HTTP_201_CREATED)
async def create_parcel(
    data: ParcelCreate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    if not _is_admin(current_user):
        raise HTTPException(status_code=403, detail="Это действие доступно только администратору")

    exists = await db.execute(
        select(Parcel).where(Parcel.tracking_code == data.tracking_code)
    )
    if exists.scalar_one_or_none():
        raise HTTPException(status_code=409, detail="Посылка с таким трек-номером уже есть")

    phone = normalize_optional_phone(data.phone)

    user_id: Optional[int] = data.user_id
    if user_id is None and phone:
        res_user = await db.execute(select(User).where(User.phone == phone))
        u = res_user.scalar_one_or_none()
        if u:
            user_id = u.id

    parcel = Parcel(
        tracking_code=data.tracking_code,
        user_id=user_id,
        phone=phone,
        warehouse=data.warehouse,
        note=data.note,
        weight=data.weight,
        pickup_point_id=data.pickup_point_id,
    )

    db.add(parcel)
    await db.flush()
    db.add(TrackingEvent(parcel_id=parcel.id, status="created"))
    await db.commit()
    await db.refresh(parcel)

    await notify_parcel_accepted(
        db,
        tracking_code=parcel.tracking_code,
        user_id=parcel.user_id,
        phone=parcel.phone,
        parcel_id=parcel.id,
    )

    return await enrich_parcel_with_status(db, parcel)


@router.put("/{parcel_id}", response_model=ParcelOut)
async def update_parcel_admin(
    parcel_id: int,
    parcel_update: ParcelUpdate,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    if not _is_admin(current_user):
        raise HTTPException(status_code=403, detail="У вас нет доступа к этому действию")

    query = select(Parcel).where(Parcel.id == parcel_id)
    result = await db.execute(query)
    parcel = result.scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="Посылка не найдена")

    for key, value in parcel_update.model_dump(exclude_unset=True).items():
        if key == "phone":
            value = normalize_optional_phone(value)
        setattr(parcel, key, value)

    if parcel_update.status is not None:
        new_event = TrackingEvent(parcel_id=parcel.id, status=parcel_update.status)
        db.add(new_event)

    await db.commit()
    await db.refresh(parcel)
    return await enrich_parcel_with_status(db, parcel)


@router.get("", response_model=List[ParcelOut])
async def list_parcels(
    q: Optional[str] = Query(None, description="Поиск по трек-номеру или телефону"),
    unassigned: bool = Query(False, description="Только посылки без рейса"),
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    if not _is_admin(current_user):
        raise HTTPException(status_code=403, detail="Это действие доступно только администратору")

    stmt = select(Parcel)
    if q:
        normalized_q = normalize_optional_phone(q)
        stmt = stmt.where(
            or_(
                Parcel.tracking_code.ilike(f"%{q}%"),
                Parcel.phone.ilike(f"%{q}%"),
                Parcel.phone == normalized_q,
            )
        )
    if unassigned:
        stmt = stmt.where(Parcel.shipment_id.is_(None))

    stmt = stmt.order_by(desc(Parcel.id)).limit(limit).offset(offset)
    rows = (await db.execute(stmt)).scalars().all()
    return await enrich_parcels_with_statuses(db, rows)


@router.get("/my", response_model=List[ParcelOut])
async def my_parcels(
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    stmt = (
        select(Parcel)
        .where(
            or_(
                Parcel.user_id == current_user.id,
                Parcel.phone == current_user.phone,
            )
        )
        .order_by(desc(Parcel.id))
        .limit(limit)
        .offset(offset)
    )
    rows = (await db.execute(stmt)).scalars().all()
    return await enrich_parcels_with_statuses(db, rows)


@router.get("/track/{code}", response_model=ParcelOut)
async def track_by_code(
    code: str,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    res = await db.execute(select(Parcel).where(Parcel.tracking_code == code))
    parcel = res.scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="Посылка не найдена")

    if not _is_admin(current_user):
        if not (
            (parcel.user_id and parcel.user_id == current_user.id)
            or (parcel.phone and parcel.phone == current_user.phone)
        ):
            raise HTTPException(status_code=403, detail="У вас нет доступа к этой посылке")

    return await enrich_parcel_with_status(db, parcel)


@router.delete("/{parcel_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_parcel(
    parcel_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    if not _is_admin(current_user):
        raise HTTPException(status_code=403, detail="Это действие доступно только администратору")

    res = await db.execute(select(Parcel).where(Parcel.id == parcel_id))
    parcel = res.scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="Посылка не найдена")

    await db.delete(parcel)
    await db.commit()
    return None


@router.get("/{parcel_id}/qr")
async def get_parcel_qr(
    parcel_id: int,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    if not _is_admin(current_user) and getattr(current_user, "role", None) != "worker":
        raise HTTPException(status_code=403, detail="Доступ запрещён")

    res = await db.execute(select(Parcel).where(Parcel.id == parcel_id))
    parcel = res.scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="Посылка не найдена")

    img = qrcode.make(parcel.tracking_code)
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    buf.seek(0)
    return StreamingResponse(buf, media_type="image/png")


class ClaimRequest(BaseModel):
    tracking_code: str


@router.post("/claim", response_model=ParcelOut)
async def claim_parcel(
    data: ClaimRequest,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    res = await db.execute(select(Parcel).where(Parcel.tracking_code == data.tracking_code))
    parcel = res.scalar_one_or_none()
    if not parcel:
        raise HTTPException(status_code=404, detail="Посылка с таким трек-номером не найдена")

    if parcel.user_id == current_user.id:
        return await enrich_parcel_with_status(db, parcel)

    if parcel.user_id is not None:
        raise HTTPException(status_code=409, detail="Эта посылка уже привязана к другому аккаунту")

    parcel.user_id = current_user.id
    if not parcel.phone and current_user.phone:
        parcel.phone = current_user.phone
    db.add(parcel)
    await db.commit()
    await db.refresh(parcel)

    await notify_parcel_accepted(
        db,
        tracking_code=parcel.tracking_code,
        user_id=parcel.user_id,
        phone=parcel.phone,
        parcel_id=parcel.id,
    )

    return await enrich_parcel_with_status(db, parcel)


@router.post("/import", status_code=status.HTTP_200_OK)
async def import_parcels_csv(
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    if not _is_admin(current_user):
        raise HTTPException(status_code=403, detail="Доступ только для администратора")

    content = await file.read()
    try:
        text = content.decode("utf-8-sig")
    except UnicodeDecodeError:
        text = content.decode("cp1251", errors="replace")

    reader = csv.DictReader(io.StringIO(text))
    rows = list(reader)

    all_codes = [(r.get("tracking_code") or "").strip() for r in rows]
    all_codes = [c for c in all_codes if c]

    existing_res = await db.execute(
        select(Parcel.tracking_code).where(Parcel.tracking_code.in_(all_codes))
    )
    existing_codes = {c for (c,) in existing_res.all()}

    phones_to_lookup: set[str] = set()
    parsed_rows = []
    for row in rows:
        code = (row.get("tracking_code") or "").strip()
        if not code:
            continue
        phone = normalize_optional_phone((row.get("phone") or "").strip() or None)
        if phone:
            phones_to_lookup.add(phone)
        parsed_rows.append((code, phone, row))

    user_by_phone: dict[str, int] = {}
    if phones_to_lookup:
        users_res = await db.execute(
            select(User.id, User.phone).where(User.phone.in_(phones_to_lookup))
        )
        user_by_phone = {p: uid for uid, p in users_res.all()}

    created_count = 0
    skipped = []
    created_codes: list[str] = []

    for code, phone, row in parsed_rows:
        if code in existing_codes:
            skipped.append(code)
            continue

        raw_weight = (row.get("weight") or "").strip()
        weight = None
        try:
            if raw_weight:
                weight = float(raw_weight.replace(",", "."))
        except ValueError:
            pass

        raw_pp = (row.get("pickup_point_id") or "").strip()
        pickup_point_id = None
        try:
            if raw_pp:
                pickup_point_id = int(raw_pp)
        except ValueError:
            pass

        user_id = user_by_phone.get(phone) if phone else None

        parcel = Parcel(
            tracking_code=code,
            phone=phone,
            weight=weight,
            pickup_point_id=pickup_point_id,
            user_id=user_id,
        )
        db.add(parcel)
        await db.flush()
        db.add(TrackingEvent(parcel_id=parcel.id, status="created"))
        existing_codes.add(code)
        created_count += 1
        created_codes.append(code)

    await db.commit()

    if created_codes:
        fresh = (await db.execute(
            select(Parcel).where(Parcel.tracking_code.in_(created_codes))
        )).scalars().all()
        for parcel in fresh:
            await notify_parcel_accepted(
                db,
                tracking_code=parcel.tracking_code,
                user_id=parcel.user_id,
                phone=parcel.phone,
                parcel_id=parcel.id,
            )

    return {"created": created_count, "skipped": skipped}
