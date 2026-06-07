from __future__ import annotations

import logging
from typing import Optional

from sqlalchemy import select, or_
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.notification import Notification
from app.models.user import User
from app.services import telegram_bot as tg

log = logging.getLogger(__name__)


async def _find_user(
    db: AsyncSession,
    *,
    user_id: Optional[int],
    phone: Optional[str],
) -> Optional[User]:
    if user_id is None and not phone:
        return None
    stmt = select(User)
    if user_id is not None and phone:
        stmt = stmt.where(or_(User.id == user_id, User.phone == phone))
    elif user_id is not None:
        stmt = stmt.where(User.id == user_id)
    else:
        stmt = stmt.where(User.phone == phone)
    return (await db.execute(stmt)).scalars().first()


async def notify_parcel_accepted(
    db: AsyncSession,
    *,
    tracking_code: str,
    user_id: Optional[int],
    phone: Optional[str],
    parcel_id: Optional[int] = None,
) -> bool:
    title = "Посылка принята"
    body = (
        f"Мы приняли вашу посылку по трек-номеру: {tracking_code}.\n"
        "Вы получите ещё одно уведомление, когда статус изменится."
    )

    user = await _find_user(db, user_id=user_id, phone=phone)
    persisted = False
    if user is not None:
        try:
            db.add(Notification(
                user_id=user.id,
                title=title,
                body=body,
                kind="parcel_accepted",
                parcel_id=parcel_id,
            ))
            await db.commit()
            persisted = True
        except Exception as exc:
            print(f"[notify] persist failed: {exc!r}")
            await db.rollback()

    tg_sent = False
    if tg.is_configured():
        try:
            chat_id = (user and user.telegram_chat_id) or (
                tg._chat_id_map.get(phone) if phone else None  # noqa: SLF001
            )
            if chat_id:
                await tg._send_message(  # noqa: SLF001
                    int(chat_id),
                    "📦 *Partner Cargo*\n\n"
                    f"Мы приняли вашу посылку по трек-номеру:\n\n"
                    f"`{tracking_code}`\n\n"
                    "Вы получите ещё одно уведомление, когда статус изменится.",
                )
                tg_sent = True
        except Exception as exc:
            print(f"[notify] telegram failed: {exc!r}")

    print(
        f"[notify] parcel_accepted code={tracking_code} user={user.id if user else None} "
        f"persisted={persisted} tg_sent={tg_sent}"
    )
    return persisted or tg_sent
