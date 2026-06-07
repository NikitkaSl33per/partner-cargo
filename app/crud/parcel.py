from sqlalchemy.orm import Session
from app.models.tracking_event import TrackingEvent
from app.schemas.tracking_event import TrackingEventCreate


def create_tracking_event(db: Session, parcel_id: int, event_in: TrackingEventCreate):
    tracking_event = TrackingEvent(
        parcel_id=parcel_id,
        status=event_in.status,
    )
    db.add(tracking_event)
    db.commit()
    db.refresh(tracking_event)
    return tracking_event


def get_tracking_events(db: Session, parcel_id: int):
    return db.query(TrackingEvent).filter(TrackingEvent.parcel_id == parcel_id).all()
