from datetime import datetime
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from app.models.verification_code import VerificationCode
from app.services.phone import normalize_phone


async def check_and_consume_code(db: AsyncSession, phone: str, code: str) -> bool:
    phone = normalize_phone(phone)
    result = await db.execute(
        select(VerificationCode).where(VerificationCode.phone == phone)
    )
    verification = result.scalar_one_or_none()

    if not verification:
        return False

    if verification.code != code:
        return False

    if verification.expires_at < datetime.utcnow():
        await db.delete(verification)
        await db.commit()
        return False

    await db.delete(verification)
    await db.commit()
    return True
