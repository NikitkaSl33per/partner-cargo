from pydantic import BaseModel, ConfigDict
from typing import Optional


class PickupPointCreate(BaseModel):
    name: str
    address: Optional[str] = None
    city: Optional[str] = None
    phone: Optional[str] = None


class PickupPointOut(BaseModel):
    id: int
    name: str
    address: Optional[str]
    city: Optional[str]
    phone: Optional[str]

    model_config = ConfigDict(from_attributes=True)
