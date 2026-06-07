from sqlalchemy import BigInteger, Column, Integer, String, Boolean, Enum as SqlEnum, ForeignKey
from app.db.base import Base
from sqlalchemy.orm import relationship
from enum import Enum


class UserRole(str, Enum):
    user = "user"
    worker = "worker"
    admin = "admin"


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    username = Column(String, unique=True, index=True, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    hashed_password = Column(String, nullable=False)
    phone = Column(String, unique=True, index=True, nullable=False)
    is_verified = Column(Boolean, default=False)
    role = Column(SqlEnum(UserRole, name="userrole"), default=UserRole.user, nullable=False)
    pickup_point_id = Column(Integer, ForeignKey("pickup_points.id", ondelete="SET NULL"), nullable=True)
    telegram_chat_id = Column(BigInteger, nullable=True)

    reset_codes = relationship(
        "ResetCode", back_populates="user", cascade="all, delete-orphan"
    )
    parcels = relationship(
        "Parcel", back_populates="user", cascade="all, delete-orphan",
        foreign_keys="Parcel.user_id"
    )
    issued_parcels = relationship(
        "Parcel", back_populates="issued_by",
        foreign_keys="Parcel.issued_by_id"
    )
    pickup_point = relationship(
        "PickupPoint", back_populates="workers", foreign_keys=[pickup_point_id]
    )
