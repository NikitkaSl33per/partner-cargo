from pydantic import AliasChoices, BaseModel, ConfigDict, Field
from typing import Optional
from datetime import datetime
from enum import Enum


class ParcelStatus(str, Enum):
    created = "created"
    in_transit = "in_transit"
    in_customs = "in_customs"
    arrived_warehouse = "arrived_warehouse"
    arrived_at_pickup = "arrived_at_pickup"
    ready_for_pickup = "ready_for_pickup"
    out_for_delivery = "out_for_delivery"
    delivered = "delivered"
    canceled = "canceled"


class ParcelCreate(BaseModel):
    tracking_code: str
    phone: Optional[str] = None
    user_id: Optional[int] = None
    warehouse: Optional[str] = None
    note: Optional[str] = None
    weight: Optional[float] = None
    pickup_point_id: Optional[int] = None


class ParcelUpdate(BaseModel):
    tracking_code: Optional[str] = None
    phone: Optional[str] = None
    warehouse: Optional[str] = None
    note: Optional[str] = None
    status: Optional[str] = Field(
        default=None,
        validation_alias=AliasChoices("status", "current_status"),
    )
    weight: Optional[float] = None
    pickup_point_id: Optional[int] = None

    model_config = ConfigDict(populate_by_name=True)


class ParcelOut(BaseModel):
    id: int
    tracking_code: str
    phone: Optional[str]
    user_id: Optional[int]
    warehouse: Optional[str]
    note: Optional[str]
    weight: Optional[float]
    shelf_code: Optional[str]
    pickup_point_id: Optional[int]
    shipment_id: Optional[int] = None
    issued_at: Optional[datetime]
    issued_by_id: Optional[int]
    created_at: Optional[datetime]
    updated_at: Optional[datetime]
    current_status: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)
