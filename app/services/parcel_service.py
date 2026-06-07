from sqlalchemy import desc, select, func, tuple_
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.parcel import Parcel
from app.models.tracking_event import TrackingEvent
from app.schemas.parcel import ParcelOut


async def enrich_parcel_with_status(db: AsyncSession, parcel: Parcel) -> ParcelOut:
    result = await db.execute(
        select(TrackingEvent.status)
        .where(TrackingEvent.parcel_id == parcel.id)
        .order_by(desc(TrackingEvent.timestamp), desc(TrackingEvent.id))
        .limit(1)
    )
    status = result.scalar_one_or_none()

    parcel_out = ParcelOut.model_validate(parcel)
    parcel_out.current_status = status or "created"
    return parcel_out


async def enrich_parcels_with_statuses(
    db: AsyncSession,
    parcels: list[Parcel],
) -> list[ParcelOut]:
    if not parcels:
        return []

    parcel_ids = [p.id for p in parcels]

    latest_ts_subq = (
        select(
            TrackingEvent.parcel_id.label("parcel_id"),
            func.max(TrackingEvent.timestamp).label("max_ts"),
        )
        .where(TrackingEvent.parcel_id.in_(parcel_ids))
        .group_by(TrackingEvent.parcel_id)
        .subquery()
    )

    result = await db.execute(
        select(TrackingEvent.parcel_id, TrackingEvent.status)
        .join(
            latest_ts_subq,
            (TrackingEvent.parcel_id == latest_ts_subq.c.parcel_id)
            & (TrackingEvent.timestamp == latest_ts_subq.c.max_ts),
        )
    )

    latest_statuses: dict[int, str] = {}
    for parcel_id, status in result.all():
        latest_statuses.setdefault(parcel_id, status)

    enriched: list[ParcelOut] = []
    for parcel in parcels:
        out = ParcelOut.model_validate(parcel)
        out.current_status = latest_statuses.get(parcel.id, "created")
        enriched.append(out)

    return enriched
