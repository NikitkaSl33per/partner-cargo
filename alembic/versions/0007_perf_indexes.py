"""add performance indexes

Revision ID: 0007
Revises: 0006
Create Date: 2026-05-26
"""
from alembic import op


revision = "0007"
down_revision = "0006"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_index(
        "ix_tracking_events_parcel_id_timestamp",
        "tracking_events",
        ["parcel_id", "timestamp"],
    )
    op.create_index(
        "ix_tracking_events_timestamp",
        "tracking_events",
        ["timestamp"],
    )
    op.create_index("ix_parcels_user_id", "parcels", ["user_id"])
    op.create_index("ix_parcels_pickup_point_id", "parcels", ["pickup_point_id"])
    op.create_index("ix_parcels_issued_by_id", "parcels", ["issued_by_id"])
    op.create_index("ix_parcels_issued_at", "parcels", ["issued_at"])
    op.create_index("ix_news_date", "news", ["date"])
    op.create_index("ix_notifications_user_created", "notifications", ["user_id", "created_at"])


def downgrade() -> None:
    op.drop_index("ix_notifications_user_created", table_name="notifications")
    op.drop_index("ix_news_date", table_name="news")
    op.drop_index("ix_parcels_issued_at", table_name="parcels")
    op.drop_index("ix_parcels_issued_by_id", table_name="parcels")
    op.drop_index("ix_parcels_pickup_point_id", table_name="parcels")
    op.drop_index("ix_parcels_user_id", table_name="parcels")
    op.drop_index("ix_tracking_events_timestamp", table_name="tracking_events")
    op.drop_index("ix_tracking_events_parcel_id_timestamp", table_name="tracking_events")
