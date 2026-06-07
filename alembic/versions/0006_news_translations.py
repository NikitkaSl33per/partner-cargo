"""add per-language fields to news

Revision ID: 0006
Revises: 0005
Create Date: 2026-05-15
"""
from alembic import op
import sqlalchemy as sa

revision = "0006"
down_revision = "0005"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("news", sa.Column("title_kk", sa.String(), nullable=True))
    op.add_column("news", sa.Column("title_en", sa.String(), nullable=True))
    op.add_column("news", sa.Column("content_kk", sa.Text(), nullable=True))
    op.add_column("news", sa.Column("content_en", sa.Text(), nullable=True))


def downgrade() -> None:
    op.drop_column("news", "content_en")
    op.drop_column("news", "content_kk")
    op.drop_column("news", "title_en")
    op.drop_column("news", "title_kk")
