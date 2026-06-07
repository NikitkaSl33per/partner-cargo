from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from app.models.tracking_event import TrackingEvent
from app.schemas.tracking_event import TrackingEventCreate


async def create_tracking_event(
    session: AsyncSession, parcel_id: int, tracking_data: TrackingEventCreate
) -> TrackingEvent:
    new_event = TrackingEvent(parcel_id=parcel_id, **tracking_data.dict())
    session.add(new_event)
    await session.commit()
    await session.refresh(new_event)
    return new_event


async def get_tracking_by_parcel(
    session: AsyncSession, parcel_id: int
) -> list[TrackingEvent]:
    result = await session.execute(
        select(TrackingEvent)
        .where(TrackingEvent.parcel_id == parcel_id)
        .order_by(TrackingEvent.timestamp.desc())
    )
    return result.scalars().all()
