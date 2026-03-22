from flask import jsonify, Blueprint, request
from flask_jwt_extended import current_user, jwt_required
from app import db
from app.models import (
    Item,
    InventoryStorage,
    InventoryItem,
)
from app.helpers import validate_args, authorize_household
from .schemas import (
    CreateStorage,
    UpdateStorage,
    AddInventoryItem,
    AddInventoryItemByName,
    UpdateInventoryItem,
    DecrementInventoryItem,
    GetExpiring,
    SearchInventory,
    FromShoppinglist,
)
from app.errors import NotFoundRequest, InvalidUsage
from app import socketio


inventory = Blueprint("inventory", __name__)
inventoryHousehold = Blueprint("inventory", __name__)


# ---- Storage Endpoints ----


@inventoryHousehold.route("/storage", methods=["GET"])
@jwt_required()
@authorize_household()
def getStorages(household_id):
    storages = InventoryStorage.all_from_household(household_id)
    return jsonify([s.obj_to_dict() for s in storages])


@inventoryHousehold.route("/storage", methods=["POST"])
@jwt_required()
@authorize_household()
@validate_args(CreateStorage)
def createStorage(args, household_id):
    storage = InventoryStorage(
        name=args["name"].strip()[:128],
        household_id=household_id,
    )
    if "icon" in args:
        storage.icon = args["icon"]
    if "ordering" in args:
        storage.ordering = args["ordering"]
    storage.save()
    storage_dict = storage.obj_to_dict()
    socketio.emit(
        "inventory_storage:add",
        {"storage": storage_dict},
        to="household/" + str(household_id),
    )
    return jsonify(storage_dict)


@inventory.route("/storage/<int:id>", methods=["POST"])
@jwt_required()
def updateStorage(id):
    storage = InventoryStorage.find_by_id(id)
    if not storage:
        raise NotFoundRequest()
    storage.checkAuthorized()

    args = UpdateStorage().load(request.json or {})

    if "name" in args:
        storage.name = args["name"].strip()[:128]
    if "icon" in args:
        storage.icon = args["icon"]
    if "ordering" in args:
        storage.ordering = args["ordering"]
    storage.save()

    storage_dict = storage.obj_to_dict()
    socketio.emit(
        "inventory_storage:update",
        {"storage": storage_dict},
        to="household/" + str(storage.household_id),
    )
    return jsonify(storage_dict)


@inventory.route("/storage/<int:id>", methods=["DELETE"])
@jwt_required()
def deleteStorage(id):
    storage = InventoryStorage.find_by_id(id)
    if not storage:
        raise NotFoundRequest()
    storage.checkAuthorized()

    household_id = storage.household_id
    storage_dict = storage.obj_to_dict()
    storage.delete()

    socketio.emit(
        "inventory_storage:delete",
        {"storage": storage_dict},
        to="household/" + str(household_id),
    )
    return jsonify({"msg": "DONE"})


# ---- Inventory Item Endpoints ----


@inventoryHousehold.route("", methods=["GET"])
@jwt_required()
@authorize_household()
def getInventoryItems(household_id):
    storage_id = request.args.get("storage_id", type=int)
    if storage_id:
        items = InventoryItem.find_by_storage(storage_id)
    else:
        items = InventoryItem.all_from_household(household_id)
    return jsonify([i.obj_to_dict() for i in items])


@inventoryHousehold.route("", methods=["POST"])
@jwt_required()
@authorize_household()
@validate_args(AddInventoryItem)
def addInventoryItem(args, household_id):
    item = Item.find_by_id(args["item_id"])
    if not item or item.household_id != household_id:
        raise NotFoundRequest()

    storage = InventoryStorage.find_by_id(args["storage_id"])
    if not storage or storage.household_id != household_id:
        raise NotFoundRequest()

    # Check if item already exists in this storage
    existing = InventoryItem.find_by_item_and_storage(item.id, storage.id)
    if existing:
        # Increment quantity if both have quantities
        if existing.quantity is not None and args.get("quantity") is not None:
            existing.quantity += args["quantity"]
        elif args.get("quantity") is not None:
            existing.quantity = args["quantity"]
        if args.get("description"):
            existing.description = args["description"]
        if args.get("unit"):
            existing.unit = args["unit"]
        existing.save()
        inv_item = existing
    else:
        inv_item = InventoryItem(
            item_id=item.id,
            storage_id=storage.id,
            household_id=household_id,
            description=args.get("description", ""),
            quantity=args.get("quantity"),
            unit=args.get("unit"),
            low_stock_threshold=args.get("low_stock_threshold"),
            low_stock_unit=args.get("low_stock_unit"),
            expires_at=args.get("expires_at"),
            added_by=current_user.id,
        )
        inv_item.save()

    inv_dict = inv_item.obj_to_dict()
    socketio.emit(
        "inventory_item:add",
        {"item": inv_dict},
        to="household/" + str(household_id),
    )
    return jsonify(inv_dict)


@inventoryHousehold.route("/add-by-name", methods=["POST"])
@jwt_required()
@authorize_household()
@validate_args(AddInventoryItemByName)
def addInventoryItemByName(args, household_id):
    storage = InventoryStorage.find_by_id(args["storage_id"])
    if not storage or storage.household_id != household_id:
        raise NotFoundRequest()

    name = args["name"].strip()[:128]
    item = Item.find_by_name(household_id, name)
    if not item:
        item = Item.create_by_name(household_id, name)

    # Check if item already exists in this storage
    existing = InventoryItem.find_by_item_and_storage(item.id, storage.id)
    if existing:
        if existing.quantity is not None and args.get("quantity") is not None:
            existing.quantity += args["quantity"]
        elif args.get("quantity") is not None:
            existing.quantity = args["quantity"]
        if args.get("description"):
            existing.description = args["description"]
        if args.get("unit"):
            existing.unit = args["unit"]
        existing.save()
        inv_item = existing
    else:
        inv_item = InventoryItem(
            item_id=item.id,
            storage_id=storage.id,
            household_id=household_id,
            description=args.get("description", ""),
            quantity=args.get("quantity"),
            unit=args.get("unit"),
            low_stock_threshold=args.get("low_stock_threshold"),
            low_stock_unit=args.get("low_stock_unit"),
            expires_at=args.get("expires_at"),
            added_by=current_user.id,
        )
        inv_item.save()

    inv_dict = inv_item.obj_to_dict()
    socketio.emit(
        "inventory_item:add",
        {"item": inv_dict},
        to="household/" + str(household_id),
    )
    return jsonify(inv_dict)


@inventory.route("/<int:id>", methods=["GET"])
@jwt_required()
def getInventoryItem(id):
    inv_item = InventoryItem.find_by_id(id)
    if not inv_item:
        raise NotFoundRequest()
    inv_item.checkAuthorized()
    return jsonify(inv_item.obj_to_dict())


@inventory.route("/<int:id>", methods=["POST"])
@jwt_required()
@validate_args(UpdateInventoryItem)
def updateInventoryItem(args, id):
    inv_item = InventoryItem.find_by_id(id)
    if not inv_item:
        raise NotFoundRequest()
    inv_item.checkAuthorized()

    if "storage_id" in args:
        storage = InventoryStorage.find_by_id(args["storage_id"])
        if not storage or storage.household_id != inv_item.household_id:
            raise NotFoundRequest()
        inv_item.storage_id = args["storage_id"]
    if "description" in args:
        inv_item.description = args["description"]
    if "quantity" in args:
        inv_item.quantity = args["quantity"]
    if "unit" in args:
        inv_item.unit = args["unit"]
    if "low_stock_threshold" in args:
        inv_item.low_stock_threshold = args["low_stock_threshold"]
    if "low_stock_unit" in args:
        inv_item.low_stock_unit = args["low_stock_unit"]
    if "expires_at" in args:
        inv_item.expires_at = args["expires_at"]
    inv_item.save()

    inv_dict = inv_item.obj_to_dict()
    socketio.emit(
        "inventory_item:update",
        {"item": inv_dict},
        to="household/" + str(inv_item.household_id),
    )
    return jsonify(inv_dict)


@inventory.route("/<int:id>/decrement", methods=["POST"])
@jwt_required()
@validate_args(DecrementInventoryItem)
def decrementInventoryItem(args, id):
    inv_item = InventoryItem.find_by_id(id)
    if not inv_item:
        raise NotFoundRequest()
    inv_item.checkAuthorized()

    if inv_item.quantity is None:
        raise InvalidUsage()

    inv_item.quantity -= args["amount"]
    household_id = inv_item.household_id

    if inv_item.quantity <= 0:
        inv_dict = inv_item.obj_to_dict()
        inv_item.delete()
        socketio.emit(
            "inventory_item:remove",
            {"item": inv_dict},
            to="household/" + str(household_id),
        )
        return jsonify({"msg": "REMOVED", "item": inv_dict})

    inv_item.save()
    inv_dict = inv_item.obj_to_dict()
    socketio.emit(
        "inventory_item:update",
        {"item": inv_dict},
        to="household/" + str(household_id),
    )
    return jsonify(inv_dict)


@inventory.route("/<int:id>", methods=["DELETE"])
@jwt_required()
def deleteInventoryItem(id):
    inv_item = InventoryItem.find_by_id(id)
    if not inv_item:
        raise NotFoundRequest()
    inv_item.checkAuthorized()

    household_id = inv_item.household_id
    inv_dict = inv_item.obj_to_dict()
    inv_item.delete()

    socketio.emit(
        "inventory_item:remove",
        {"item": inv_dict},
        to="household/" + str(household_id),
    )
    return jsonify({"msg": "DONE"})


@inventoryHousehold.route("/expiring", methods=["GET"])
@jwt_required()
@authorize_household()
@validate_args(GetExpiring)
def getExpiringItems(args, household_id):
    items = InventoryItem.find_expiring(household_id, args["days"])
    return jsonify([i.obj_to_dict() for i in items])


@inventoryHousehold.route("/low-stock", methods=["GET"])
@jwt_required()
@authorize_household()
def getLowStockItems(household_id):
    items = InventoryItem.find_low_stock(household_id)
    return jsonify([i.obj_to_dict() for i in items])


@inventoryHousehold.route("/search", methods=["GET"])
@jwt_required()
@authorize_household()
@validate_args(SearchInventory)
def searchInventory(args, household_id):
    items = InventoryItem.search_by_item_name(household_id, args["query"])
    return jsonify([i.obj_to_dict() for i in items])


@inventoryHousehold.route("/from-shoppinglist", methods=["POST"])
@jwt_required()
@authorize_household()
@validate_args(FromShoppinglist)
def fromShoppinglist(args, household_id):
    results = []
    for entry in args["items"]:
        item = Item.find_by_id(entry["item_id"])
        if not item or item.household_id != household_id:
            continue

        storage = InventoryStorage.find_by_id(entry["storage_id"])
        if not storage or storage.household_id != household_id:
            continue

        existing = InventoryItem.find_by_item_and_storage(item.id, storage.id)
        if existing:
            if existing.quantity is not None and entry.get("quantity") is not None:
                existing.quantity += entry["quantity"]
            elif entry.get("quantity") is not None:
                existing.quantity = entry["quantity"]
            if entry.get("description"):
                existing.description = entry["description"]
            existing.save()
            results.append(existing.obj_to_dict())
        else:
            inv_item = InventoryItem(
                item_id=item.id,
                storage_id=storage.id,
                household_id=household_id,
                description=entry.get("description", ""),
                quantity=entry.get("quantity"),
                unit=entry.get("unit"),
                added_by=current_user.id,
            )
            inv_item.save()
            results.append(inv_item.obj_to_dict())

    socketio.emit(
        "inventory:refresh",
        {},
        to="household/" + str(household_id),
    )
    return jsonify(results)
