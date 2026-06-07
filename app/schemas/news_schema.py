from pydantic import BaseModel
from datetime import date


class News(BaseModel):
    id: int
    title: str
    title_kk: str | None = None
    title_en: str | None = None
    content: str
    content_kk: str | None = None
    content_en: str | None = None
    date: date
    image: str | None = None

    model_config = {"from_attributes": True}


class NewsCreate(BaseModel):
    title: str
    title_kk: str | None = None
    title_en: str | None = None
    content: str
    content_kk: str | None = None
    content_en: str | None = None
    image: str | None = None
