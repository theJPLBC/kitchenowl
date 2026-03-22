from __future__ import annotations
from typing import Any, Optional, Self, List, TYPE_CHECKING, cast

from sqlalchemy import func
from app import db
from app.helpers import DbModelAuthorizeMixin
from sqlalchemy.orm import Mapped

Model = db.Model
if TYPE_CHECKING:
    from app.models import Household, Item, User
    from app.helpers.db_model_base import DbModelBase

    Model = DbModelBase


class InventoryStorage(Model, DbModelAuthorizeMixin):
    __tablename__ = "inventory_storage"

    id: Mapped[int] = db.Column(db.Integer, primary_key=True)
    name: Mapped[str] = db.Column(db.String(128), nullable=False)
    icon: Mapped[str | None] = db.Column(db.String(128), nullable=True)
    ordering: Mapped[int] = db.Column(db.Integer, server_default="0")
    household_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("household.id"), nullable=False, index=True
    )
    default: Mapped[bool] = db.Column(db.Boolean, default=False)

    household: Mapped["Household"] = cast(
        Mapped["Household"],
        db.relationship(
            "Household",
            uselist=False,
        ),
    )

    items: Mapped[List["InventoryItem"]] = cast(
        Mapped[List["InventoryItem"]],
        db.relationship(
            "InventoryItem",
            back_populates="storage",
            cascade="all, delete-orphan",
        ),
    )

    def obj_to_dict(
        self,
        skip_columns: list[str] | None = None,
        include_columns: list[str] | None = None,
    ) -> dict[str, Any]:
        return super().obj_to_dict(skip_columns, include_columns)

    @classmethod
    def all_from_household(cls, household_id: int) -> list[Self]:
        return (
            cls.query.filter(cls.household_id == household_id)
            .order_by(cls.ordering, cls.name)
            .all()
        )

    @classmethod
    def find_by_name(cls, household_id: int, name: str) -> Self | None:
        name = name.strip()
        return cls.query.filter(
            cls.household_id == household_id, func.lower(cls.name) == func.lower(name)
        ).first()

    @classmethod
    def create_defaults(cls, household_id: int) -> list[Self]:
        defaults = [
            ("Fridge", "refrigerator", 0),
            ("Freezer", "ac_unit", 1),
            ("Pantry", "kitchen", 2),
        ]
        storages = []
        for name, icon, ordering in defaults:
            storage = cls(
                name=name,
                icon=icon,
                ordering=ordering,
                household_id=household_id,
                default=True,
            ).save()
            storages.append(storage)
        return storages


class InventoryItem(Model, DbModelAuthorizeMixin):
    __tablename__ = "inventory_item"

    id: Mapped[int] = db.Column(db.Integer, primary_key=True)
    item_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("item.id"), nullable=False, index=True
    )
    storage_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("inventory_storage.id"), nullable=False, index=True
    )
    household_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("household.id"), nullable=False, index=True
    )
    description: Mapped[str] = db.Column(db.String(), server_default="")
    quantity: Mapped[float | None] = db.Column(db.Float, nullable=True)
    unit: Mapped[str | None] = db.Column(db.String(32), nullable=True)
    low_stock_threshold: Mapped[float | None] = db.Column(db.Float, nullable=True)
    low_stock_unit: Mapped[str | None] = db.Column(db.String(32), nullable=True)
    expires_at: Mapped[int | None] = db.Column(db.DateTime, nullable=True)
    added_by: Mapped[int | None] = db.Column(
        db.Integer, db.ForeignKey("user.id"), nullable=True
    )

    item: Mapped["Item"] = cast(
        Mapped["Item"],
        db.relationship(
            "Item",
            uselist=False,
        ),
    )
    storage: Mapped["InventoryStorage"] = cast(
        Mapped["InventoryStorage"],
        db.relationship(
            "InventoryStorage",
            uselist=False,
            back_populates="items",
        ),
    )
    household: Mapped["Household"] = cast(
        Mapped["Household"],
        db.relationship(
            "Household",
            uselist=False,
        ),
    )
    user: Mapped[Optional["User"]] = cast(
        Mapped["User"],
        db.relationship(
            "User",
            uselist=False,
        ),
    )

    def obj_to_dict(
        self,
        skip_columns: list[str] | None = None,
        include_columns: list[str] | None = None,
    ) -> dict[str, Any]:
        res = super().obj_to_dict(skip_columns, include_columns)
        res["item"] = self.item.obj_to_dict()
        res["storage"] = self.storage.obj_to_dict()
        return res

    def is_low_stock(self) -> bool:
        if (
            self.quantity is not None
            and self.low_stock_threshold is not None
            and self.quantity <= self.low_stock_threshold
        ):
            return True
        return False

    @classmethod
    def all_from_household(cls, household_id: int) -> list[Self]:
        from app.models.item import Item

        return (
            cls.query.filter(cls.household_id == household_id)
            .join(cls.item)
            .order_by(Item.name)
            .all()
        )

    @classmethod
    def find_by_storage(cls, storage_id: int) -> list[Self]:
        from app.models.item import Item

        return (
            cls.query.filter(cls.storage_id == storage_id)
            .join(cls.item)
            .order_by(Item.name)
            .all()
        )

    @classmethod
    def find_by_item_and_storage(
        cls, item_id: int, storage_id: int
    ) -> Self | None:
        return cls.query.filter(
            cls.item_id == item_id, cls.storage_id == storage_id
        ).first()

    @classmethod
    def find_low_stock(cls, household_id: int) -> list[Self]:
        from app.models.item import Item

        return (
            cls.query.filter(
                cls.household_id == household_id,
                cls.quantity.isnot(None),
                cls.low_stock_threshold.isnot(None),
                cls.quantity <= cls.low_stock_threshold,
            )
            .join(cls.item)
            .order_by(Item.name)
            .all()
        )

    @classmethod
    def find_expiring(cls, household_id: int, days: int = 7) -> list[Self]:
        from datetime import datetime, timedelta, timezone
        from app.models.item import Item

        cutoff = datetime.now(timezone.utc) + timedelta(days=days)
        return (
            cls.query.filter(
                cls.household_id == household_id,
                cls.expires_at.isnot(None),
                cls.expires_at <= cutoff,
            )
            .join(cls.item)
            .order_by(cls.expires_at, Item.name)
            .all()
        )

    @classmethod
    def search_by_item_name(cls, household_id: int, query: str) -> list[Self]:
        from app.models.item import Item

        return (
            cls.query.filter(cls.household_id == household_id)
            .join(cls.item)
            .filter(Item.name.ilike(f"%{query}%"))
            .order_by(Item.name)
            .all()
        )
