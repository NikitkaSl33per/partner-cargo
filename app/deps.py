from fastapi import Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.db.session import get_async_session
from app.models.user import User, UserRole
from app.auth.jwt_handler import get_current_user


async def admin_required(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_async_session),
):
    if current_user.role != UserRole.admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Доступ запрещён. Только админ.",
        )
    return current_user
