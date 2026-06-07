# Partner Cargo

Сервис доставки Китай → Казахстан. Полный стек:

- **Backend** — FastAPI + SQLAlchemy 2 (async) + Alembic + локальный PostgreSQL.
- **Mobile** — Flutter (`app/frontend/`), Neo-minimal дизайн, light/dark тема.
- **Admin Web** — React + Vite + TypeScript + Tailwind + shadcn/ui (`admin-react/`, билд в `app/static/admin-web/`).

---

## 1. База данных — локальный PostgreSQL

Самый простой способ — поднять Postgres из docker-compose:

```bash
docker compose up -d db
```

База будет доступна на `localhost:5433` (внутри сети compose — `db:5432`).
Параметры по умолчанию (см. `docker-compose.yml`):

- user: `postgres`
- password: `085432190`
- database: `abdula_db`

Альтернатива — установить Postgres локально и создать БД вручную. После этого
скопируй `.env.example` в `.env` и при необходимости поправь `DATABASE_URL`.

## 2. Локальная настройка backend

```bash
cp .env.example .env        # на Windows: copy .env.example .env
# DATABASE_URL уже указывает на localhost:5433/abdula_db
python -m venv .venv
.\.venv\Scripts\activate    # macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
alembic upgrade head        # накатит миграции в локальный Postgres
python create_admin.py      # создаст администратора
uvicorn app.main:app --reload
```

Backend поднимется на http://localhost:8000.

## 3. Mobile

```bash
cd app/frontend
flutter pub get
flutter run
```

Тёмная тема включается из системных настроек.

## 4. Web Admin

```bash
cd admin-react
npm install
npm run dev         # dev-сервер на http://localhost:5173
npm run build       # билд складывается в app/static/admin-web/
```

После сборки админка доступна через FastAPI:
http://localhost:8000/static/admin-web/index.html

---

## Стек

| Слой         | Технологии                                            |
| ------------ | ----------------------------------------------------- |
| API          | FastAPI 0.116, SQLAlchemy 2 (async), Alembic, asyncpg |
| БД           | PostgreSQL 15 (локально / docker-compose)             |
| Auth         | JWT (PyJWT) + bcrypt                                  |
| Mobile       | Flutter 3.8, Material 3, Google Fonts (Inter)         |
| Admin Web    | Vite + React 18 + TypeScript + Tailwind + shadcn/ui   |
| Деплой       | Docker (см. `docker-compose.yml`)                     |
