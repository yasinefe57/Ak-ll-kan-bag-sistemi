"""faz9_composite_indexes

Revision ID: 9a1b2c3d4e5f
Revises: 3122ab57a92b
Create Date: 2026-12-19 02:50:00.000000

"""
from typing import Sequence, Union

from alembic import op

# revision identifiers, used by Alembic.
revision: str = "9a1b2c3d4e5f"
down_revision: Union[str, None] = "3122ab57a92b"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_index(
        "ix_donor_profiles_match_lookup",
        "donor_profiles",
        ["blood_group", "is_eligible", "latitude", "longitude"],
        unique=False,
    )
    op.create_index(
        "ix_blood_requests_active_lookup",
        "blood_requests",
        ["status", "blood_group", "latitude", "longitude"],
        unique=False,
    )


def downgrade() -> None:
    op.drop_index("ix_blood_requests_active_lookup", table_name="blood_requests")
    op.drop_index("ix_donor_profiles_match_lookup", table_name="donor_profiles")
