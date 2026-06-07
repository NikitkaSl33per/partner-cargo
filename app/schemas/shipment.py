from pydantic import BaseModel, ConfigDict
from typing import Optional
from datetime import datetime


SHIPMENT_TO_PARCEL_STATUS: dict[str, str] = {
    "in_transit":        "in_transit",
    "in_customs":        "in_customs",
    "arrived_warehouse": "arrived_warehouse",
    "distributed":       "arrived_at_pickup",
}


class ShipmentCreate(BaseModel):
    name: str
    origin: Optional[str] = None
    note: Optional[str] = None


class ShipmentStatusUpdate(BaseModel):
    status: str


class ShipmentUpdate(BaseModel):
    name: Optional[str] = None
    origin: Optional[str] = None
    note: Optional[str] = None
    status: Optional[str] = None


class ShipmentAddParcels(BaseModel):
    tracking_codes: list[str]


class ShipmentOut(BaseModel):
    id: int
    name: str
    origin: Optional[str]
    status: str
    note: Optional[str]
    created_at: Optional[datetime]
    updated_at: Optional[datetime]
    parcel_count: int = 0

    model_config = ConfigDict(from_attributes=True)
