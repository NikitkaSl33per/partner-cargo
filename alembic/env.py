import asyncio
import os
import sys
from logging.config import fileConfig
from pathlib import Path

from alembic import context
from dotenv import load_dotenv
from sqlalchemy import pool
from sqlalchemy.ext.asyncio import create_async_engine

# Сбрасываем возможно унаследованную DATABASE_URL и принудительно загружаем
# .env из корня проекта (alembic/.. == project root), а не любой подвернувшийся.
os.environ.pop("DATABASE_URL", None)
load_dotenv(Path(__file__).resolve().parent.parent / ".env", override=True)

sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from app.db.base import Base  # noqa: E402
from app.models import (  # noqa: E402,F401
    parcel,
    pickup_point,
    reset_code,
    tracking_event,
    user,
    verification_code,
)
from app.models import news_model  # noqa: E402,F401
from app.models import shipment  # noqa: E402,F401
from app.models import notification  # noqa: E402,F401

config = context.config

if config.config_file_name is not None:
    fileConfig(config.config_file_name)

DATABASE_URL = os.getenv("DATABASE_URL")
if not DATABASE_URL:
    raise RuntimeError(
        "DATABASE_URL is not set. Запусти локальный Postgres (например, "
        "`docker compose up -d db`) и пропиши asyncpg-строку в .env. См. README.md."
    )
config.set_main_option("sqlalchemy.url", DATABASE_URL.replace("%", "%%"))

target_metadata = Base.metadata


def run_migrations_offline():
    context.configure(
        url=DATABASE_URL,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
        compare_type=True,
    )

    with context.begin_transaction():
        context.run_migrations()


def do_run_migrations(connection):
    context.configure(
        connection=connection,
        target_metadata=target_metadata,
        compare_type=True,
    )

    with context.begin_transaction():
        context.run_migrations()


async def run_migrations_online():
    connectable = create_async_engine(DATABASE_URL, poolclass=pool.NullPool)

    async with connectable.begin() as connection:
        await connection.run_sync(do_run_migrations)

    await connectable.dispose()


if context.is_offline_mode():
    run_migrations_offline()
else:
    asyncio.run(run_migrations_online())
