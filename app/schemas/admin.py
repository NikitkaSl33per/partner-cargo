from datetime import datetime
from typing import Optional

from pydantic import BaseModel


class WorkerOut(BaseModel):
    id: int
    username: str
    email: str
    phone: str
    pickup_point_id: Optional[int] = None
    pickup_point_name: Optional[str] = None
    is_verified: bool


class WorkerUpdate(BaseModel):
    username: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    password: Optional[str] = None
    pickup_point_id: Optional[int] = None


class UserAdminUpdate(BaseModel):
    username: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    password: Optional[str] = None
    role: Optional[str] = None
    is_verified: Optional[bool] = None
    pickup_point_id: Optional[int] = None


class AdminDashboardSummaryOut(BaseModel):
    total_parcels: int
    awaiting_placement: int
    ready_for_pickup: int
    delivered: int
    total_workers: int
    total_pickup_points: int


class AdminActivityItemOut(BaseModel):
    id: int
    parcel_id: int
    tracking_code: str
    status: str
    timestamp: datetime
    phone: Optional[str] = None
    pickup_point_id: Optional[int] = None
    pickup_point: Optional[str] = None
