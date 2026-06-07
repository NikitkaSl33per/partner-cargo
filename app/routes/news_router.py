from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select, desc
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.jwt_handler import get_current_user
from app.db.session import get_async_session
from app.models.news_model import NewsItem
from app.models.user import User, UserRole
from app.schemas.news_schema import News, NewsCreate

router = APIRouter(prefix="/news", tags=["Новости"])


@router.get("/", response_model=list[News])
async def get_news(session: AsyncSession = Depends(get_async_session)):
    result = await session.execute(select(NewsItem).order_by(desc(NewsItem.date)))
    return result.scalars().all()


@router.post("/", response_model=News, status_code=status.HTTP_201_CREATED)
async def create_news(
    body: NewsCreate,
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    if current_user.role != UserRole.admin:
        raise HTTPException(status_code=403, detail="Только для администраторов")
    item = NewsItem(**body.model_dump())
    session.add(item)
    await session.commit()
    await session.refresh(item)
    return item


@router.put("/{news_id}", response_model=News)
async def update_news(
    news_id: int,
    body: NewsCreate,
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    if current_user.role != UserRole.admin:
        raise HTTPException(status_code=403, detail="Только для администраторов")
    result = await session.execute(select(NewsItem).where(NewsItem.id == news_id))
    item = result.scalar_one_or_none()
    if not item:
        raise HTTPException(status_code=404, detail="Новость не найдена")
    for key, value in body.model_dump(exclude_unset=True).items():
        setattr(item, key, value)
    await session.commit()
    await session.refresh(item)
    return item


@router.delete("/{news_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_news(
    news_id: int,
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    if current_user.role != UserRole.admin:
        raise HTTPException(status_code=403, detail="Только для администраторов")
    result = await session.execute(select(NewsItem).where(NewsItem.id == news_id))
    item = result.scalar_one_or_none()
    if not item:
        raise HTTPException(status_code=404, detail="Новость не найдена")
    await session.delete(item)
    await session.commit()
