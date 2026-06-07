from sqlalchemy import Column, Integer, String, ForeignKey, DateTime, Enum, Text, Float
from sqlalchemy.sql import func
from sqlalchemy.orm import relationship
from app.db.base import Base
import enum



class ParcelStatus(str, enum.Enum):
    created = "created"
    in_transit = "in_transit"
    in_customs = "in_customs"
    arrived_warehouse = "arrived_warehouse"
    arrived_at_pickup = "arrived_at_pickup"
    ready_for_pickup = "ready_for_pickup"
    out_for_delivery = "out_for_delivery"
    delivered = "delivered"
    canceled = "canceled"


class Parcel(Base):
    __tablename__ = "parcels"

    id = Column(Integer, primary_key=True, index=True)
    tracking_code = Column(String, unique=True, index=True, nullable=False)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=True, index=True)
    phone = Column(String, index=True, nullable=True)
    warehouse = Column(String, nullable=True)
    note = Column(Text, nullable=True)
    weight = Column(Float, nullable=True)
    shelf_code = Column(String, nullable=True)
    pickup_point_id = Column(Integer, ForeignKey("pickup_points.id", ondelete="SET NULL"), nullable=True, index=True)
    issued_at = Column(DateTime(timezone=True), nullable=True, index=True)
    issued_by_id = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"), nullable=True, index=True)
    shipment_id = Column(Integer, ForeignKey("shipments.id", ondelete="SET NULL"), nullable=True, index=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())

    user = relationship("User", back_populates="parcels", foreign_keys=[user_id])
    issued_by = relationship("User", back_populates="issued_parcels", foreign_keys=[issued_by_id])
    tracking_events = relationship("TrackingEvent", back_populates="parcel", cascade="all, delete-orphan")
    pickup_point = relationship("PickupPoint", back_populates="parcels", foreign_keys=[pickup_point_id])
    shipment = relationship("Shipment", back_populates="parcels")
