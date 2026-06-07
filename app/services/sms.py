import asyncio
import os
from datetime import datetime, timedelta, timezone
from pathlib import Path

from dotenv import load_dotenv

load_dotenv(Path(__file__).resolve().parents[1] / ".env", override=False)
load_dotenv(override=False)


def send_verification_code(phone: str, code: str) -> str:
    from app.services import telegram_bot as tg

    if tg.is_configured():
        expires_at = datetime.now(timezone.utc) + timedelta(minutes=10)
        tg.store_pending_code(phone, code, expires_at)

        try:
            loop = asyncio.get_event_loop()
            if loop.is_running():
                asyncio.ensure_future(
                    tg.send_verification_code(phone, code, expires_at)
                )
            else:
                loop.run_until_complete(
                    tg.send_verification_code(phone, code, expires_at)
                )
        except Exception as exc:
            print(f"[TG] Немедленная отправка не удалась: {exc}")

        return "telegram:pending"

    TWILIO_ACCOUNT_SID  = os.getenv("TWILIO_ACCOUNT_SID")
    TWILIO_AUTH_TOKEN   = os.getenv("TWILIO_AUTH_TOKEN")
    TWILIO_PHONE_NUMBER = os.getenv("TWILIO_PHONE_NUMBER")

    if all([TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_PHONE_NUMBER]):
        from twilio.rest import Client
        client = Client(TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN)
        message = client.messages.create(
            body=f"Ваш код подтверждения Partner Cargo: {code}",
            from_=TWILIO_PHONE_NUMBER,
            to=phone,
        )
        return f"twilio:{message.sid}"

    raise RuntimeError(
        "Ни Telegram Bot, ни Twilio не настроены. "
        "Задайте TELEGRAM_BOT_TOKEN или TWILIO_* в .env"
    )
