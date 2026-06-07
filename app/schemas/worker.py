from pydantic import BaseModel
from typing import Optional
from datetime import datetime


class PlaceParcelRequest(BaseModel):
    tracking_code: str
    shelf_code: str


class IssueParcelRequest(BaseModel):
    tracking_code: str


class WorkerStatsOut(BaseModel):
    placed_today: int
    issued_today: int


class CreateWorkerRequest(BaseModel):
    username: str
    email: str
    phone: str
    password: str
    pickup_point_id: int
