import random
from datetime import datetime, timedelta
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from app.models.verification_code import VerificationCode
from app.services.phone import normalize_phone


async def generate_and_save_code(
    phone: str, db: AsyncSession, validity_minutes: int = 5
):
    phone = normalize_phone(phone)
    code = str(random.randint(100000, 999999))
    expires_at = datetime.utcnow() + timedelta(minutes=validity_minutes)

    result = await db.execute(
        select(VerificationCode).where(VerificationCode.phone == phone)
    )
    existing = result.scalar_one_or_none()

    if existing:
        existing.code = code
        existing.expires_at = expires_at
    else:
        new_code = VerificationCode(phone=phone, code=code, expires_at=expires_at)
        db.add(new_code)

    await db.commit()

    return {"code": code, "expires_at": expires_at}
