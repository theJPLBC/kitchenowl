from marshmallow import fields, Schema, EXCLUDE, validate


class CreateStorage(Schema):
    name = fields.String(required=True, validate=lambda a: a and not a.isspace())
    icon = fields.String()
    ordering = fields.Integer()


class UpdateStorage(Schema):
    name = fields.String(validate=lambda a: a and not a.isspace())
    icon = fields.String(allow_none=True)
    ordering = fields.Integer()


class AddInventoryItem(Schema):
    item_id = fields.Integer(required=True)
    storage_id = fields.Integer(required=True)
    description = fields.String(load_default="")
    quantity = fields.Float(allow_none=True)
    unit = fields.String(allow_none=True)
    low_stock_threshold = fields.Float(allow_none=True)
    low_stock_unit = fields.String(allow_none=True)
    expires_at = fields.DateTime(allow_none=True)


class AddInventoryItemByName(Schema):
    name = fields.String(required=True, validate=lambda a: a and not a.isspace())
    storage_id = fields.Integer(required=True)
    description = fields.String(load_default="")
    quantity = fields.Float(allow_none=True)
    unit = fields.String(allow_none=True)
    low_stock_threshold = fields.Float(allow_none=True)
    low_stock_unit = fields.String(allow_none=True)
    expires_at = fields.DateTime(allow_none=True)


class UpdateInventoryItem(Schema):
    storage_id = fields.Integer()
    description = fields.String()
    quantity = fields.Float(allow_none=True)
    unit = fields.String(allow_none=True)
    low_stock_threshold = fields.Float(allow_none=True)
    low_stock_unit = fields.String(allow_none=True)
    expires_at = fields.DateTime(allow_none=True)


class DecrementInventoryItem(Schema):
    amount = fields.Float(
        required=True,
        validate=validate.Range(min=0, min_inclusive=False,
                                error="Amount must be greater than 0"),
    )


class GetExpiring(Schema):
    days = fields.Integer(load_default=7, validate=lambda x: x > 0 and x <= 365)


class SearchInventory(Schema):
    query = fields.String(required=True)


class FromShoppinglist(Schema):
    class ShoppinglistEntry(Schema):
        class Meta:
            unknown = EXCLUDE

        item_id = fields.Integer(required=True)
        storage_id = fields.Integer(required=True)
        description = fields.String(load_default="")
        quantity = fields.Float(allow_none=True)
        unit = fields.String(allow_none=True)

    items = fields.List(fields.Nested(ShoppinglistEntry), required=True)
