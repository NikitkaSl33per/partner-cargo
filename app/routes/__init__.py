from fastapi import APIRouter

from app.routes.auth import router as auth_router
from app.routes.parcels import router as parcels_router
from app.routes.tracking_event import router as tracking_event_router
from app.routes.news_router import router as news_router
from app.routes.worker import router as worker_router
from app.routes.admin_management import router as admin_management_router
from app.routes.shipments import router as shipments_router
from app.routes.notifications import router as notifications_router

router = APIRouter()

router.include_router(auth_router)
router.include_router(parcels_router)
router.include_router(tracking_event_router)
router.include_router(news_router)
router.include_router(worker_router)
router.include_router(admin_management_router)
router.include_router(shipments_router)
router.include_router(notifications_router)
