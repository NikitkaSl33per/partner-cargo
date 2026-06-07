import asyncio
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import uvicorn
from app.routes import router as main_router
from fastapi.staticfiles import StaticFiles
from contextlib import asynccontextmanager
import os
from fastapi.staticfiles import StaticFiles


def _validation_message(field: str, error_type: str) -> str:
    messages = {
        "username": "Имя должно быть от 3 до 50 символов.",
        "email": "Введите корректный email.",
        "phone": "Введите телефон в формате +77001234567, 77001234567 или 87001234567.",
        "password": "Пароль должен быть не короче 6 символов.",
        "new_password": "Новый пароль должен быть не короче 6 символов.",
        "code": "Введите код из SMS.",
    }
    return messages.get(field, "Проверьте значение этого поля.")


def _validation_field_name(error: dict) -> str:
    loc = error.get("loc", [])
    if isinstance(loc, (list, tuple)) and loc:
        return str(loc[-1])
    return "form"


@asynccontextmanager
async def lifespan(app: FastAPI):
    from app.services.telegram_bot import start_polling
    bot_task = asyncio.create_task(start_polling())
    yield
    bot_task.cancel()
    try:
        await bot_task
    except asyncio.CancelledError:
        pass


app = FastAPI(title="Partner Cargo", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(main_router)


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(
    request: Request,
    exc: RequestValidationError,
):
    field_errors = {}
    for error in exc.errors():
        field = _validation_field_name(error)
        field_errors[field] = _validation_message(field, error.get("type", ""))

    return JSONResponse(
        status_code=422,
        content={
            "detail": "Проверьте выделенные поля.",
            "field_errors": field_errors,
        },
    )


@app.exception_handler(Exception)
async def unhandled_exception_handler(request: Request, exc: Exception):
    return JSONResponse(
        status_code=500,
        content={"detail": "Сервер временно недоступен. Попробуйте позже."},
    )

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
STATIC_DIR = os.path.join(BASE_DIR, "static")

if not os.path.exists(STATIC_DIR):
    os.makedirs(STATIC_DIR)

app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")


@app.get("/")
async def root():
    return {"message": "Добро пожаловать в Partner Cargo"}


if __name__ == "__main__":
    uvicorn.run("app.main:app", host="0.0.0.0", port=8000, reload=True)
