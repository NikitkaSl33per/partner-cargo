"""init postgres

Revision ID: 0001
Revises:
Create Date: 2026-05-13

"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = '0001'
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'pickup_points',
        sa.Column('id', sa.Integer(), primary_key=True),
        sa.Column('name', sa.String(), nullable=False),
        sa.Column('address', sa.String(), nullable=True),
        sa.Column('city', sa.String(), nullable=True),
        sa.Column('phone', sa.String(), nullable=True),
    )

    op.create_table(
        'users',
        sa.Column('id', sa.Integer(), primary_key=True),
        sa.Column('username', sa.String(), unique=True, nullable=False),
        sa.Column('email', sa.String(), unique=True, nullable=False),
        sa.Column('hashed_password', sa.String(), nullable=False),
        sa.Column('phone', sa.String(), unique=True, nullable=False),
        sa.Column('is_verified', sa.Boolean(), server_default=sa.text('false'), nullable=False),
        sa.Column('role', sa.Enum('user', 'worker', 'admin', name='userrole'), server_default='user', nullable=False),
        sa.Column('pickup_point_id', sa.Integer(), sa.ForeignKey('pickup_points.id', ondelete='SET NULL'), nullable=True),
    )
    op.create_index('ix_users_username', 'users', ['username'])
    op.create_index('ix_users_email', 'users', ['email'])
    op.create_index('ix_users_phone', 'users', ['phone'])

    op.create_table(
        'parcels',
        sa.Column('id', sa.Integer(), primary_key=True),
        sa.Column('tracking_code', sa.String(), unique=True, nullable=False),
        sa.Column('user_id', sa.Integer(), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=True),
        sa.Column('phone', sa.String(), nullable=True),
        sa.Column('warehouse', sa.String(), nullable=True),
        sa.Column('note', sa.Text(), nullable=True),
        sa.Column('weight', sa.Float(), nullable=True),
        sa.Column('shelf_code', sa.String(), nullable=True),
        sa.Column('pickup_point_id', sa.Integer(), sa.ForeignKey('pickup_points.id', ondelete='SET NULL'), nullable=True),
        sa.Column('status', sa.Enum('created', 'in_transit', 'in_customs', 'arrived_warehouse',
                                    'arrived_at_pickup', 'ready_for_pickup', 'out_for_delivery',
                                    'delivered', 'canceled', name='parcelstatus'),
                  server_default='created', nullable=False),
        sa.Column('issued_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('issued_by_id', sa.Integer(), sa.ForeignKey('users.id', ondelete='SET NULL'), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index('ix_parcels_tracking_code', 'parcels', ['tracking_code'])
    op.create_index('ix_parcels_phone', 'parcels', ['phone'])

    op.create_table(
        'tracking_events',
        sa.Column('id', sa.Integer(), primary_key=True),
        sa.Column('parcel_id', sa.Integer(), sa.ForeignKey('parcels.id', ondelete='CASCADE'), nullable=False),
        sa.Column('status', sa.String(255), nullable=False),
        sa.Column('timestamp', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    )
    op.create_index('ix_tracking_events_id', 'tracking_events', ['id'])

    op.create_table(
        'verification_codes',
        sa.Column('id', sa.Integer(), primary_key=True),
        sa.Column('phone', sa.String(), nullable=False),
        sa.Column('code', sa.String(), nullable=False),
        sa.Column('expires_at', sa.DateTime(), nullable=False),
    )
    op.create_index('ix_verification_codes_phone', 'verification_codes', ['phone'])

    op.create_table(
        'reset_codes',
        sa.Column('id', sa.Integer(), primary_key=True),
        sa.Column('user_id', sa.Integer(), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('code', sa.String(), nullable=False),
        sa.Column('expires_at', sa.DateTime(), nullable=False),
    )


def downgrade() -> None:
    op.drop_table('reset_codes')
    op.drop_table('verification_codes')
    op.drop_table('tracking_events')
    op.drop_table('parcels')
    op.drop_table('users')
    op.drop_table('pickup_points')
    op.execute('DROP TYPE IF EXISTS parcelstatus')
    op.execute('DROP TYPE IF EXISTS userrole')
