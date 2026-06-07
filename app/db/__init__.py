from .base import Base
from app.db.base import Base
from app.models import user  # noqa: F401
from app.db.database import engine


async def init_models():
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
