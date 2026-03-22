import 'dart:convert';

import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/inventory.dart';
import 'package:kitchenowl/services/api/api_service.dart';

extension InventoryApi on ApiService {
  static const baseRoute = '/inventory';
  String inventoryRoute({Household? household}) =>
      "${household != null ? householdPath(household) : ""}$baseRoute";

  // ---- Storage ----

  Future<List<InventoryStorage>?> getInventoryStorages(
      Household household) async {
    final res = await get('${inventoryRoute(household: household)}/storage');
    if (res.statusCode != 200) return null;

    final body = List.from(jsonDecode(res.body));
    return body.map((e) => InventoryStorage.fromJson(e)).toList();
  }

  Future<InventoryStorage?> addInventoryStorage(
    Household household,
    InventoryStorage storage,
  ) async {
    final res = await post(
      '${inventoryRoute(household: household)}/storage',
      jsonEncode(storage.toJson()),
    );
    if (res.statusCode != 200) return null;

    return InventoryStorage.fromJson(jsonDecode(res.body));
  }

  Future<InventoryStorage?> updateInventoryStorage(
      InventoryStorage storage) async {
    final res = await post(
      '$baseRoute/storage/${storage.id}',
      jsonEncode(storage.toJson()),
    );
    if (res.statusCode != 200) return null;

    return InventoryStorage.fromJson(jsonDecode(res.body));
  }

  Future<bool> deleteInventoryStorage(InventoryStorage storage) async {
    final res = await delete('$baseRoute/storage/${storage.id}');
    return res.statusCode == 200;
  }

  // ---- Inventory Items ----

  Future<List<InventoryItem>?> getInventoryItems(
    Household household, {
    int? storageId,
  }) async {
    String url = inventoryRoute(household: household);
    if (storageId != null) {
      url += '?storage_id=$storageId';
    }
    final res = await get(url);
    if (res.statusCode != 200) return null;

    final body = List.from(jsonDecode(res.body));
    return body.map((e) => InventoryItem.fromJson(e)).toList();
  }

  Future<InventoryItem?> addInventoryItem(
    Household household,
    Map<String, dynamic> data,
  ) async {
    final res = await post(
      inventoryRoute(household: household),
      jsonEncode(data),
    );
    if (res.statusCode != 200) return null;

    return InventoryItem.fromJson(jsonDecode(res.body));
  }

  Future<InventoryItem?> addInventoryItemByName(
    Household household, {
    required String name,
    required int storageId,
    String? description,
    double? quantity,
    String? unit,
  }) async {
    final data = {
      'name': name,
      'storage_id': storageId,
      if (description != null) 'description': description,
      if (quantity != null) 'quantity': quantity,
      if (unit != null) 'unit': unit,
    };
    final res = await post(
      '${inventoryRoute(household: household)}/add-by-name',
      jsonEncode(data),
    );
    if (res.statusCode != 200) return null;

    return InventoryItem.fromJson(jsonDecode(res.body));
  }

  Future<InventoryItem?> updateInventoryItem(
    InventoryItem item,
    Map<String, dynamic> updates,
  ) async {
    final res = await post(
      '$baseRoute/${item.id}',
      jsonEncode(updates),
    );
    if (res.statusCode != 200) return null;

    return InventoryItem.fromJson(jsonDecode(res.body));
  }

  Future<bool> decrementInventoryItem(InventoryItem item, double amount) async {
    final res = await post(
      '$baseRoute/${item.id}/decrement',
      jsonEncode({'amount': amount}),
    );
    return res.statusCode == 200;
  }

  Future<bool> deleteInventoryItem(InventoryItem item) async {
    final res = await delete('$baseRoute/${item.id}');
    return res.statusCode == 200;
  }

  Future<List<InventoryItem>?> getLowStockItems(Household household) async {
    final res =
        await get('${inventoryRoute(household: household)}/low-stock');
    if (res.statusCode != 200) return null;

    final body = List.from(jsonDecode(res.body));
    return body.map((e) => InventoryItem.fromJson(e)).toList();
  }

  Future<List<InventoryItem>?> getExpiringItems(
    Household household, {
    int days = 7,
  }) async {
    final res = await get(
        '${inventoryRoute(household: household)}/expiring?days=$days');
    if (res.statusCode != 200) return null;

    final body = List.from(jsonDecode(res.body));
    return body.map((e) => InventoryItem.fromJson(e)).toList();
  }

  Future<List<InventoryItem>?> searchInventory(
    Household household,
    String query,
  ) async {
    final res = await get(
        '${inventoryRoute(household: household)}/search?query=$query');
    if (res.statusCode != 200) return null;

    final body = List.from(jsonDecode(res.body));
    return body.map((e) => InventoryItem.fromJson(e)).toList();
  }

  // ---- WebSocket Events ----

  void onInventoryItemAdd(dynamic Function(dynamic) handler) {
    socket.on("inventory_item:add", handler);
  }

  void offInventoryItemAdd(dynamic Function(dynamic) handler) {
    socket.off("inventory_item:add", handler);
  }

  void onInventoryItemUpdate(dynamic Function(dynamic) handler) {
    socket.on("inventory_item:update", handler);
  }

  void offInventoryItemUpdate(dynamic Function(dynamic) handler) {
    socket.off("inventory_item:update", handler);
  }

  void onInventoryItemRemove(dynamic Function(dynamic) handler) {
    socket.on("inventory_item:remove", handler);
  }

  void offInventoryItemRemove(dynamic Function(dynamic) handler) {
    socket.off("inventory_item:remove", handler);
  }

  void onInventoryRefresh(dynamic Function(dynamic) handler) {
    socket.on("inventory:refresh", handler);
  }

  void offInventoryRefresh(dynamic Function(dynamic) handler) {
    socket.off("inventory:refresh", handler);
  }
}
