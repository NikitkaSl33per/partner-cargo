from pydantic import BaseModel, ConfigDict
from datetime import datetime


class TrackingEventCreate(BaseModel):
    status: str


class TrackingEventRead(BaseModel):
    id: int
    status: str
    timestamp: datetime

    model_config = ConfigDict(from_attributes=True)
