import asyncio
import os
from datetime import datetime, timezone

import aiohttp

BOT_TOKEN    = os.getenv("TELEGRAM_BOT_TOKEN", "")
BOT_USERNAME = os.getenv("TELEGRAM_BOT_USERNAME", "")
API_BASE     = f"https://api.telegram.org/bot{BOT_TOKEN}"

_chat_id_map: dict[str, int] = {}
_pending_codes: dict[str, tuple[str, datetime]] = {}


async def _persist_chat_id(phone: str, chat_id: int) -> None:
    try:
        from sqlalchemy import select
        from app.db.session import async_session_maker
        from app.models.user import User

        async with async_session_maker() as session:
            user = (
                await session.execute(select(User).where(User.phone == phone))
            ).scalars().first()
            if user and user.telegram_chat_id != chat_id:
                user.telegram_chat_id = chat_id
                await session.commit()
    except Exception as exc:
        print(f"[TG] persist chat_id failed: {exc}")


def store_pending_code(phone: str, code: str, expires_at: datetime) -> None:
    _pending_codes[phone] = (code, expires_at)


async def send_verification_code(phone: str, code: str, expires_at: datetime | None = None) -> bool:
    if expires_at:
        store_pending_code(phone, code, expires_at)

    chat_id = _chat_id_map.get(phone)
    if not chat_id:
        return False

    await _send_message(
        chat_id,
        f"🔐 *Ваш код подтверждения Partner Cargo:*\n\n"
        f"`{code}`\n\n"
        f"Действителен 10 минут.",
    )
    _pending_codes.pop(phone, None)
    return True


def is_configured() -> bool:
    return bool(BOT_TOKEN and BOT_USERNAME)


async def _send_message(chat_id: int, text: str) -> None:
    if not BOT_TOKEN:
        return
    connector = aiohttp.TCPConnector(ssl=False)
    async with aiohttp.ClientSession(connector=connector) as session:
        async with session.post(
            f"{API_BASE}/sendMessage",
            json={"chat_id": chat_id, "text": text, "parse_mode": "Markdown"},
        ) as resp:
            if resp.status != 200:
                body = await resp.text()
                print(f"[TG] sendMessage {resp.status}: {body}")


async def _get_updates(session: aiohttp.ClientSession, offset: int) -> list[dict]:
    try:
        async with session.get(
            f"{API_BASE}/getUpdates",
            params={"offset": offset, "timeout": 25, "allowed_updates": ["message"]},
            timeout=aiohttp.ClientTimeout(total=30),
        ) as resp:
            data = await resp.json()
            return data.get("result", [])
    except Exception as exc:
        print(f"[TG] getUpdates error: {exc}")
        return []


async def _handle_update(update: dict) -> None:
    msg = update.get("message", {})
    text = (msg.get("text") or "").strip()
    chat_id: int | None = msg.get("chat", {}).get("id")
    if not chat_id:
        return

    if text.startswith("/start"):
        parts = text.split(None, 1)
        phone_raw = parts[1].strip() if len(parts) > 1 else ""

        if not phone_raw:
            await _send_message(
                chat_id,
                "👋 Привет! Это бот Partner Cargo.\n\n"
                "Используй кнопку *«Получить код»* в приложении — "
                "ссылка откроет этот чат автоматически.",
            )
            return

        from app.services.phone import normalize_phone
        try:
            phone = normalize_phone(phone_raw)
        except Exception:
            await _send_message(chat_id, "❌ Неверный формат номера. Попробуйте снова через приложение.")
            return

        _chat_id_map[phone] = chat_id
        await _persist_chat_id(phone, chat_id)

        pending = _pending_codes.get(phone)
        if pending:
            code, expires_at = pending
            now = datetime.now(timezone.utc)
            exp_aware = expires_at.replace(tzinfo=timezone.utc) if expires_at.tzinfo is None else expires_at
            if now < exp_aware:
                await _send_message(
                    chat_id,
                    f"✅ Телефон привязан!\n\n"
                    f"🔐 *Ваш код подтверждения:*\n\n"
                    f"`{code}`\n\n"
                    f"Действителен до {exp_aware.strftime('%H:%M')} UTC.",
                )
                _pending_codes.pop(phone, None)
                return

        await _send_message(
            chat_id,
            "✅ Телефон привязан!\n\n"
            "Нажми *«Отправить повторно»* в приложении, чтобы получить свежий код.",
        )
    else:
        await _send_message(
            chat_id,
            "Используй кнопку в приложении Partner Cargo для получения кода подтверждения.",
        )


async def start_polling() -> None:
    if not BOT_TOKEN:
        print("[TG] TELEGRAM_BOT_TOKEN не задан — бот отключён.")
        return

    print(f"[TG] Бот @{BOT_USERNAME} запущен (long-polling).")
    offset = 0

    connector = aiohttp.TCPConnector(ssl=False)
    async with aiohttp.ClientSession(connector=connector) as session:
        while True:
            updates = await _get_updates(session, offset)
            for update in updates:
                offset = update["update_id"] + 1
                asyncio.create_task(_handle_update(update))

            if not updates:
                await asyncio.sleep(1)
