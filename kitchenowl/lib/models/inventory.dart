import 'package:kitchenowl/models/item.dart';
import 'package:kitchenowl/models/model.dart';

class InventoryStorage extends Model {
  final int? id;
  final String name;
  final String? icon;
  final int ordering;
  final int? householdId;
  final bool isDefault;

  const InventoryStorage({
    this.id,
    required this.name,
    this.icon,
    this.ordering = 0,
    this.householdId,
    this.isDefault = false,
  });

  factory InventoryStorage.fromJson(Map<String, dynamic> map) =>
      InventoryStorage(
        id: map['id'],
        name: map['name'],
        icon: map['icon'],
        ordering: map['ordering'] ?? 0,
        householdId: map['household_id'],
        isDefault: map['default'] ?? false,
      );

  InventoryStorage copyWith({
    String? name,
    String? icon,
    int? ordering,
  }) =>
      InventoryStorage(
        id: id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        ordering: ordering ?? this.ordering,
        householdId: householdId,
        isDefault: isDefault,
      );

  @override
  List<Object?> get props => [id, name, icon, ordering, householdId, isDefault];

  @override
  Map<String, dynamic> toJson() => {
        "name": name,
        if (icon != null) "icon": icon,
        "ordering": ordering,
      };

  @override
  Map<String, dynamic> toJsonWithId() => toJson()
    ..addAll({
      "id": id,
      "household_id": householdId,
      "default": isDefault,
    });
}

class InventoryItem extends Model {
  final int? id;
  final Item item;
  final InventoryStorage storage;
  final int? householdId;
  final String description;
  final double? quantity;
  final String? unit;
  final double? lowStockThreshold;
  final String? lowStockUnit;
  final DateTime? expiresAt;
  final int? addedBy;

  const InventoryItem({
    this.id,
    required this.item,
    required this.storage,
    this.householdId,
    this.description = '',
    this.quantity,
    this.unit,
    this.lowStockThreshold,
    this.lowStockUnit,
    this.expiresAt,
    this.addedBy,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> map) => InventoryItem(
        id: map['id'],
        item: Item.fromJson(map['item']),
        storage: InventoryStorage.fromJson(map['storage']),
        householdId: map['household_id'],
        description: map['description'] ?? '',
        quantity: map['quantity']?.toDouble(),
        unit: map['unit'],
        lowStockThreshold: map['low_stock_threshold']?.toDouble(),
        lowStockUnit: map['low_stock_unit'],
        expiresAt: map['expires_at'] != null
            ? DateTime.tryParse(map['expires_at'].toString())
            : null,
        addedBy: map['added_by'],
      );

  InventoryItem copyWith({
    InventoryStorage? storage,
    String? description,
    double? quantity,
    String? unit,
    double? lowStockThreshold,
    String? lowStockUnit,
    DateTime? expiresAt,
  }) =>
      InventoryItem(
        id: id,
        item: item,
        storage: storage ?? this.storage,
        householdId: householdId,
        description: description ?? this.description,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
        lowStockUnit: lowStockUnit ?? this.lowStockUnit,
        expiresAt: expiresAt ?? this.expiresAt,
        addedBy: addedBy,
      );

  bool get isLowStock =>
      quantity != null &&
      lowStockThreshold != null &&
      quantity! <= lowStockThreshold!;

  @override
  List<Object?> get props => [
        id,
        item,
        storage,
        householdId,
        description,
        quantity,
        unit,
        lowStockThreshold,
        lowStockUnit,
        expiresAt,
        addedBy,
      ];

  @override
  Map<String, dynamic> toJson() => {
        "item_id": item.id,
        "storage_id": storage.id,
        "description": description,
        if (quantity != null) "quantity": quantity,
        if (unit != null) "unit": unit,
        if (lowStockThreshold != null) "low_stock_threshold": lowStockThreshold,
        if (lowStockUnit != null) "low_stock_unit": lowStockUnit,
        if (expiresAt != null) "expires_at": expiresAt!.toIso8601String(),
      };

  @override
  Map<String, dynamic> toJsonWithId() => toJson()
    ..addAll({
      "id": id,
      "household_id": householdId,
      "added_by": addedBy,
    });
}
