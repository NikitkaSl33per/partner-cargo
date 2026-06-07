from sqlalchemy import Column, Integer, String
from sqlalchemy.orm import relationship
from app.db.base import Base


class PickupPoint(Base):
    __tablename__ = "pickup_points"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    address = Column(String, nullable=True)
    city = Column(String, nullable=True)
    phone = Column(String, nullable=True)

    workers = relationship("User", back_populates="pickup_point", foreign_keys="User.pickup_point_id")
    parcels = relationship("Parcel", back_populates="pickup_point", foreign_keys="Parcel.pickup_point_id")
