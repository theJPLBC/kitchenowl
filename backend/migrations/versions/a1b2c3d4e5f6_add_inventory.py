"""Add inventory feature: storage locations and inventory items

Revision ID: a1b2c3d4e5f6
Revises: ('22dbfbf4cc33', 'bd383e73ef4d')
Create Date: 2026-03-22 20:00:00.000000

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'a1b2c3d4e5f6'
down_revision = ('22dbfbf4cc33', 'bd383e73ef4d')
branch_labels = None
depends_on = None


def upgrade():
    # Add inventory feature flags to household
    op.add_column('household', sa.Column('inventory_feature', sa.Boolean(), nullable=False, server_default='1'))
    op.add_column('household', sa.Column('inventory_detailed_quantities', sa.Boolean(), nullable=False, server_default='0'))
    op.add_column('household', sa.Column('inventory_auto_add', sa.Boolean(), nullable=False, server_default='0'))

    # Create inventory_storage table
    op.create_table(
        'inventory_storage',
        sa.Column('id', sa.Integer(), primary_key=True),
        sa.Column('name', sa.String(length=128), nullable=False),
        sa.Column('icon', sa.String(length=128), nullable=True),
        sa.Column('ordering', sa.Integer(), server_default='0'),
        sa.Column('household_id', sa.Integer(), sa.ForeignKey('household.id'), nullable=False, index=True),
        sa.Column('default', sa.Boolean(), default=False),
        sa.Column('created_at', sa.DateTime(), nullable=False),
        sa.Column('updated_at', sa.DateTime(), nullable=False),
    )

    # Create inventory_item table
    op.create_table(
        'inventory_item',
        sa.Column('id', sa.Integer(), primary_key=True),
        sa.Column('item_id', sa.Integer(), sa.ForeignKey('item.id'), nullable=False, index=True),
        sa.Column('storage_id', sa.Integer(), sa.ForeignKey('inventory_storage.id'), nullable=False, index=True),
        sa.Column('household_id', sa.Integer(), sa.ForeignKey('household.id'), nullable=False, index=True),
        sa.Column('description', sa.String(), server_default=''),
        sa.Column('quantity', sa.Float(), nullable=True),
        sa.Column('unit', sa.String(length=32), nullable=True),
        sa.Column('low_stock_threshold', sa.Float(), nullable=True),
        sa.Column('low_stock_unit', sa.String(length=32), nullable=True),
        sa.Column('expires_at', sa.DateTime(), nullable=True),
        sa.Column('added_by', sa.Integer(), sa.ForeignKey('user.id'), nullable=True),
        sa.Column('created_at', sa.DateTime(), nullable=False),
        sa.Column('updated_at', sa.DateTime(), nullable=False),
    )


def downgrade():
    op.drop_table('inventory_item')
    op.drop_table('inventory_storage')
    op.drop_column('household', 'inventory_auto_add')
    op.drop_column('household', 'inventory_detailed_quantities')
    op.drop_column('household', 'inventory_feature')
