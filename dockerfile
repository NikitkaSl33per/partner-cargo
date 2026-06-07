# Базовый образ
FROM python:3.12-slim

# Устанавливаем системные зависимости
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Устанавливаем рабочую директорию
WORKDIR /app

# Копируем файлы зависимостей (pyproject.toml и poetry.lock)
COPY pyproject.toml poetry.lock* ./

RUN touch README.md

# Устанавливаем Poetry
RUN pip install --no-cache-dir poetry

# Устанавливаем зависимости (без dev, без создания нового venv)
RUN poetry config virtualenvs.create false \
    && poetry install --no-root --no-interaction --no-ansi

# Копируем остальной код приложения
COPY . .

# Открываем порт
EXPOSE 8000

# Команда при старте контейнера: накатываем миграции и запускаем uvicorn
CMD alembic upgrade head && uvicorn app.main:app --host 0.0.0.0 --port 8000
