from sqlalchemy import Column, Integer, String, Text, Date
from sqlalchemy.sql import func
from app.db.base import Base


class NewsItem(Base):
    __tablename__ = "news"

    id         = Column(Integer, primary_key=True, index=True)
    title      = Column(String, nullable=False)
    title_kk   = Column(String, nullable=True)
    title_en   = Column(String, nullable=True)
    content    = Column(Text, nullable=False)
    content_kk = Column(Text, nullable=True)
    content_en = Column(Text, nullable=True)
    date       = Column(Date, server_default=func.current_date(), nullable=False)
    image      = Column(String, nullable=True)
