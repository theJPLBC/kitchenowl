import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/inventory.dart';
import 'package:kitchenowl/services/api/api_service.dart';

class InventoryCubit extends Cubit<InventoryCubitState> {
  final Household household;
  Future<void>? _refreshThread;

  InventoryCubit(this.household)
      : super(const LoadingInventoryCubitState()) {
    refresh();
    ApiService.getInstance().onInventoryItemAdd(_onInventoryUpdate);
    ApiService.getInstance().onInventoryItemUpdate(_onInventoryUpdate);
    ApiService.getInstance().onInventoryItemRemove(_onInventoryUpdate);
    ApiService.getInstance().onInventoryRefresh(_onInventoryUpdate);
  }

  @override
  Future<void> close() {
    ApiService.getInstance().offInventoryItemAdd(_onInventoryUpdate);
    ApiService.getInstance().offInventoryItemUpdate(_onInventoryUpdate);
    ApiService.getInstance().offInventoryItemRemove(_onInventoryUpdate);
    ApiService.getInstance().offInventoryRefresh(_onInventoryUpdate);
    return super.close();
  }

  void _onInventoryUpdate(dynamic data) {
    refresh();
  }

  Future<void> refresh({String? query}) {
    if (_refreshThread != null) return _refreshThread!;

    _refreshThread = _refresh(query: query);

    return _refreshThread!;
  }

  Future<void> _refresh({String? query}) async {
    try {
      final storages =
          await ApiService.getInstance().getInventoryStorages(household);
      List<InventoryItem>? items;

      if (query != null && query.isNotEmpty) {
        items = await ApiService.getInstance()
            .searchInventory(household, query);
      } else {
        items = await ApiService.getInstance().getInventoryItems(household);
      }

      if (storages != null && items != null) {
        emit(InventoryCubitState(
          storages: storages,
          items: items,
          selectedStorageId: state.selectedStorageId,
          query: query ?? '',
        ));
      }
    } finally {
      _refreshThread = null;
    }
  }

  void setStorageFilter(int? storageId) {
    emit(state.copyWith(
      selectedStorageId: storageId,
      clearStorageFilter: storageId == null,
    ));
  }

  Future<void> search(String query) => refresh(query: query);

  Future<void> addItemByName({
    required String name,
    required int storageId,
    String? description,
    double? quantity,
    String? unit,
  }) async {
    await ApiService.getInstance().addInventoryItemByName(
      household,
      name: name,
      storageId: storageId,
      description: description,
      quantity: quantity,
      unit: unit,
    );
    await refresh();
  }

  Future<void> updateItem(
      InventoryItem item, Map<String, dynamic> updates) async {
    await ApiService.getInstance().updateInventoryItem(item, updates);
    await refresh();
  }

  Future<void> decrementItem(InventoryItem item, double amount) async {
    await ApiService.getInstance().decrementInventoryItem(item, amount);
    await refresh();
  }

  Future<void> removeItem(InventoryItem item) async {
    await ApiService.getInstance().deleteInventoryItem(item);
    await refresh();
  }

  Future<void> addStorage(String name, {String? icon}) async {
    await ApiService.getInstance().addInventoryStorage(
      household,
      InventoryStorage(name: name, icon: icon),
    );
    await refresh();
  }

  Future<void> deleteStorage(InventoryStorage storage) async {
    await ApiService.getInstance().deleteInventoryStorage(storage);
    await refresh();
  }
}

class InventoryCubitState extends Equatable {
  final List<InventoryStorage> storages;
  final List<InventoryItem> items;
  final int? selectedStorageId;
  final String query;

  const InventoryCubitState({
    this.storages = const [],
    this.items = const [],
    this.selectedStorageId,
    this.query = '',
  });

  List<InventoryItem> get filteredItems {
    if (selectedStorageId == null) return items;
    return items
        .where((item) => item.storage.id == selectedStorageId)
        .toList();
  }

  Map<InventoryStorage, List<InventoryItem>> get itemsByStorage {
    final map = <InventoryStorage, List<InventoryItem>>{};
    for (final storage in storages) {
      map[storage] = items
          .where((item) => item.storage.id == storage.id)
          .toList();
    }
    return map;
  }

  InventoryCubitState copyWith({
    List<InventoryStorage>? storages,
    List<InventoryItem>? items,
    int? selectedStorageId,
    bool clearStorageFilter = false,
    String? query,
  }) =>
      InventoryCubitState(
        storages: storages ?? this.storages,
        items: items ?? this.items,
        selectedStorageId:
            clearStorageFilter ? null : (selectedStorageId ?? this.selectedStorageId),
        query: query ?? this.query,
      );

  @override
  List<Object?> get props => [storages, items, selectedStorageId, query];
}

class LoadingInventoryCubitState extends InventoryCubitState {
  const LoadingInventoryCubitState();
}
