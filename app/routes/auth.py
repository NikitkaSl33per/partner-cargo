import os
from datetime import datetime, timedelta

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import JSONResponse
from jose import jwt
from passlib.context import CryptContext
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.jwt_handler import create_access_token, get_current_user
from app.db.session import get_async_session
from app.models.parcel import Parcel
from app.models.user import User
from app.models.verification_code import VerificationCode  # noqa: F401
from app.schemas.auth import ForgotPasswordRequest, ResetPasswordRequest, TokenResponse
from app.schemas.change_password import ChangePasswordRequest
from app.services.phone import normalize_phone
from app.services.reset_password import check_and_consume_reset_code, generate_reset_code
from app.services.sms import send_verification_code
from app.services.verification import generate_and_save_code
from app.services.verification_auth import check_and_consume_code

router = APIRouter(prefix="/auth", tags=["auth"])

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
SECRET_KEY = "supersecret"
ALGORITHM = "HS256"


class RegisterUser(BaseModel):
    username: str = Field(..., min_length=3, max_length=50)
    phone: str = Field(..., pattern=r"^(?:\+7|7|8)\d{10}$")
    password: str = Field(..., min_length=6)


class LoginUser(BaseModel):
    phone: str
    password: str


class ResendCodeRequest(BaseModel):
    phone: str


def get_password_hash(password: str) -> str:
    return pwd_context.hash(password)


def verify_password(plain_password: str, hashed_password: str) -> bool:
    return pwd_context.verify(plain_password, hashed_password)


@router.post("/register", response_model=TokenResponse)
async def register_user(
    data: RegisterUser, db: AsyncSession = Depends(get_async_session)
):
    phone = normalize_phone(data.phone)

    existing = (await db.execute(select(User).where(User.phone == phone))).scalars().first()
    if existing:
        return JSONResponse(
            status_code=400,
            content={
                "detail": "Исправьте выделенные поля.",
                "field_errors": {"phone": "Этот телефон уже используется."},
            },
        )

    digits = "".join(c for c in phone if c.isdigit())
    new_user = User(
        username=data.username,
        email=f"{digits}@partnercargo.local",
        phone=phone,
        hashed_password=get_password_hash(data.password),
        is_verified=False,
    )
    db.add(new_user)
    await db.commit()
    await db.refresh(new_user)

    code_data = await generate_and_save_code(new_user.phone, db)
    code = code_data["code"] if isinstance(code_data, dict) else code_data

    sms_required = os.getenv("SMS_REQUIRED", "false").lower() in {"1", "true", "yes"}
    try:
        send_verification_code(new_user.phone, code)
    except Exception as exc:
        print(f"[auth] Отправка кода не удалась: {exc}. Code: {code}")
        if sms_required:
            raise HTTPException(status_code=500, detail="Не удалось отправить код. Попробуйте позже.")
        new_user.is_verified = True
        await db.commit()

    access_token = create_access_token({"sub": str(new_user.id)})
    return TokenResponse(access_token=access_token, token_type="bearer")


@router.post("/resend_code")
async def resend_code(
    data: ResendCodeRequest, db: AsyncSession = Depends(get_async_session)
):
    phone = normalize_phone(data.phone)
    result = await db.execute(select(User).where(User.phone == phone))
    user = result.scalars().first()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    if user.is_verified:
        return {"message": "Телефон уже подтверждён"}

    code_data = await generate_and_save_code(phone, db)
    code = code_data["code"] if isinstance(code_data, dict) else code_data

    sms_required = os.getenv("SMS_REQUIRED", "false").lower() in {"1", "true", "yes"}
    try:
        send_verification_code(phone, code)
    except Exception as exc:
        print(f"[auth] Повторная отправка не удалась: {exc}. Code: {code}")
        if sms_required:
            raise HTTPException(status_code=500, detail="Не удалось отправить код.")

    return {"message": "Код отправлен повторно"}


@router.post("/verify_code")
async def verify_code(
    phone: str, code: str, db: AsyncSession = Depends(get_async_session)
):
    phone = normalize_phone(phone)
    if not await check_and_consume_code(db, phone, code):
        raise HTTPException(status_code=400, detail="Неверный или просроченный код")

    result = await db.execute(select(User).where(User.phone == phone))
    user = result.scalars().first()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")

    user.is_verified = True
    await db.commit()
    await _auto_link_parcels(db, user)

    return {"message": "Телефон успешно подтверждён"}


async def _auto_link_parcels(db: AsyncSession, user: User) -> int:
    if not user.phone:
        return 0
    result = await db.execute(
        select(Parcel).where(Parcel.phone == user.phone, Parcel.user_id == None)  # noqa: E711
    )
    parcels = result.scalars().all()
    for parcel in parcels:
        parcel.user_id = user.id
        db.add(parcel)
    if parcels:
        await db.commit()
    return len(parcels)


@router.post("/login")
async def login(
    user_data: LoginUser, session: AsyncSession = Depends(get_async_session)
):
    phone = normalize_phone(user_data.phone)
    user = (await session.execute(select(User).where(User.phone == phone))).scalar_one_or_none()

    if not user or not verify_password(user_data.password, user.hashed_password):
        raise HTTPException(status_code=401, detail="Неверный номер телефона или пароль")
    if not user.is_verified:
        raise HTTPException(status_code=403, detail="Телефон не подтверждён")

    return {"access_token": create_access_token({"sub": str(user.id)}), "token_type": "bearer"}


@router.post("/forgot-password")
async def forgot_password(
    request: ForgotPasswordRequest, db: AsyncSession = Depends(get_async_session)
):
    phone = normalize_phone(request.phone)
    code = await generate_reset_code(phone, db)
    if not code:
        raise HTTPException(status_code=404, detail="Пользователь с таким телефоном не найден")

    sms_required = os.getenv("SMS_REQUIRED", "false").lower() in {"1", "true", "yes"}
    show_code = os.getenv("SHOW_RESET_CODE", "true").lower() in {"1", "true", "yes"}
    sms_sent = False

    try:
        send_verification_code(phone, code)
        sms_sent = True
    except Exception as exc:
        print(f"[auth] forgot-password: отправка не удалась: {exc}")
        if sms_required:
            raise HTTPException(status_code=500, detail="Не удалось отправить код. Попробуйте позже.")

    response: dict = {
        "message": "Код отправлен." if sms_sent else "Отправка не удалась. Используйте код ниже.",
        "phone": phone,
        "sms_sent": sms_sent,
    }
    if show_code or not sms_sent:
        response["dev_code"] = code
    return response


@router.post("/reset-password")
async def reset_password(
    request: ResetPasswordRequest, db: AsyncSession = Depends(get_async_session)
):
    phone = normalize_phone(request.phone)
    if not await check_and_consume_reset_code(db, phone, request.code):
        raise HTTPException(status_code=400, detail="Неверный или просроченный код")

    user = (await db.execute(select(User).where(User.phone == phone))).scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")

    user.hashed_password = get_password_hash(request.new_password)
    user.is_verified = True
    await db.commit()

    return {"message": "Пароль успешно обновлён. Теперь можно войти."}


@router.get("/bot_info")
async def bot_info():
    from app.services.telegram_bot import BOT_USERNAME, is_configured
    return {
        "telegram_enabled": is_configured(),
        "bot_username": BOT_USERNAME if is_configured() else None,
    }


@router.get("/me")
async def get_me(current_user: User = Depends(get_current_user)):
    return {
        "id": current_user.id,
        "username": current_user.username,
        "phone": current_user.phone,
        "is_verified": current_user.is_verified,
        "role": current_user.role,
        "pickup_point_id": current_user.pickup_point_id,
    }


@router.post("/change-password")
async def change_password(
    data: ChangePasswordRequest,
    db: AsyncSession = Depends(get_async_session),
    current_user: User = Depends(get_current_user),
):
    user = (await db.execute(select(User).where(User.id == current_user.id))).scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    if not verify_password(data.old_password, user.hashed_password):
        raise HTTPException(status_code=400, detail="Старый пароль неверен")
    if len(data.new_password) < 8:
        raise HTTPException(status_code=400, detail="Новый пароль слишком короткий")

    user.hashed_password = get_password_hash(data.new_password)
    await db.commit()
    await db.refresh(user)

    return {"message": "Пароль успешно изменён"}
