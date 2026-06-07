import random
from datetime import datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.auth.security import hash_password
from app.models.reset_code import ResetCode
from app.models.user import User
from app.services.phone import normalize_phone


async def generate_reset_code(
    phone: str, db: AsyncSession, validity_minutes: int = 10
) -> str | None:
    phone = normalize_phone(phone)

    result = await db.execute(select(User).where(User.phone == phone))
    user = result.scalars().first()
    if not user:
        return None

    code = str(random.randint(100000, 999999))
    expires_at = datetime.utcnow() + timedelta(minutes=validity_minutes)

    reset_code = ResetCode(user_id=user.id, code=code, expires_at=expires_at)
    db.add(reset_code)
    await db.commit()

    return code


async def check_and_consume_reset_code(db: AsyncSession, phone: str, code: str) -> bool:
    phone = normalize_phone(phone)

    result = await db.execute(select(User).where(User.phone == phone))
    user = result.scalars().first()
    if not user:
        return False

    result = await db.execute(
        select(ResetCode)
        .where(ResetCode.user_id == user.id)
        .order_by(ResetCode.expires_at.desc())
    )
    reset_code = result.scalars().first()
    if not reset_code:
        return False

    if reset_code.code != code.strip() or reset_code.expires_at < datetime.utcnow():
        return False

    await db.delete(reset_code)
    await db.commit()

    return True


async def reset_password(
    db: AsyncSession, phone: str, code: str, new_password: str
) -> bool:
    phone = normalize_phone(phone)

    valid = await check_and_consume_reset_code(db, phone, code)
    if not valid:
        return False

    result = await db.execute(select(User).where(User.phone == phone))
    user = result.scalars().first()
    if not user:
        return False

    user.hashed_password = hash_password(new_password)
    user.is_verified = True
    await db.commit()

    return True
