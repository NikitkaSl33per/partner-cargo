"""
Creates an admin user in test.db (or DATABASE_URL database).
Run: python create_admin.py
"""
import asyncio
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from dotenv import load_dotenv
load_dotenv(override=True)

from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from sqlalchemy import select
from app.db.base import Base
from app.models.user import User, UserRole
from app.models import parcel, tracking_event, pickup_point, shipment, notification, news_model
try:
    from app.models.reset_code import ResetCode
    from app.models.verification_code import VerificationCode
except ImportError:
    pass
from app.auth.security import hash_password

DATABASE_URL = os.environ["DATABASE_URL"]

ADMIN_USERNAME = "admin"
ADMIN_EMAIL = "admin@admin.com"
ADMIN_PHONE = "+70000000000"
ADMIN_PASSWORD = "admin123"


async def create_admin():
    engine = create_async_engine(DATABASE_URL, echo=False)
    async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

    async with async_session() as session:
        result = await session.execute(select(User).where(User.email == ADMIN_EMAIL))
        existing = result.scalar_one_or_none()
        if existing:
            print(f"Admin already exists (id={existing.id}, role={existing.role})")
            await engine.dispose()
            return

        admin = User(
            username=ADMIN_USERNAME,
            email=ADMIN_EMAIL,
            phone=ADMIN_PHONE,
            hashed_password=hash_password(ADMIN_PASSWORD),
            is_verified=True,
            role=UserRole.admin,
        )
        session.add(admin)
        await session.commit()
        await session.refresh(admin)
        print(f"Admin created: id={admin.id}, email={admin.email}, role={admin.role}")

    await engine.dispose()


if __name__ == "__main__":
    asyncio.run(create_admin())
