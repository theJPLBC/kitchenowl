import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/cubits/inventory_cubit.dart';
import 'package:kitchenowl/models/inventory.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _addItemController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _addItemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InventoryCubit, InventoryCubitState>(
      builder: (context, state) {
        if (state is LoadingInventoryCubitState) {
          return const Center(child: CircularProgressIndicator());
        }

        final itemsByStorage = state.itemsByStorage;

        return RefreshIndicator(
          onRefresh: () =>
              BlocProvider.of<InventoryCubit>(context).refresh(),
          child: CustomScrollView(
            slivers: [
              // Search bar
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: 'Search inventory...',
                    leading: const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(Icons.search),
                    ),
                    trailing: _searchController.text.isNotEmpty
                        ? [
                            IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                BlocProvider.of<InventoryCubit>(context)
                                    .search('');
                              },
                            ),
                          ]
                        : null,
                    onChanged: (query) {
                      BlocProvider.of<InventoryCubit>(context).search(query);
                    },
                  ),
                ),
              ),

              // Storage filter chips
              if (state.storages.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('All'),
                          selected: state.selectedStorageId == null,
                          onSelected: (_) =>
                              BlocProvider.of<InventoryCubit>(context)
                                  .setStorageFilter(null),
                        ),
                        ...state.storages.map((storage) => FilterChip(
                              label: Text(storage.name),
                              selected:
                                  state.selectedStorageId == storage.id,
                              onSelected: (_) =>
                                  BlocProvider.of<InventoryCubit>(context)
                                      .setStorageFilter(storage.id),
                            )),
                      ],
                    ),
                  ),
                ),

              // Items grouped by storage
              if (state.selectedStorageId == null)
                ...itemsByStorage.entries.expand((entry) => [
                      if (entry.value.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                            child: Row(
                              children: [
                                if (entry.key.icon != null)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Icon(
                                      _storageIcon(entry.key.icon),
                                      size: 20,
                                    ),
                                  ),
                                Text(
                                  entry.key.name,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '(${entry.value.length})',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) =>
                              _buildInventoryItemTile(context, entry.value[index]),
                          childCount: entry.value.length,
                        ),
                      ),
                    ])
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildInventoryItemTile(
                        context, state.filteredItems[index]),
                    childCount: state.filteredItems.length,
                  ),
                ),

              // Empty state
              if (state.items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'Your inventory is empty',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tap the + button to add items',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),

              // Bottom padding
              const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInventoryItemTile(BuildContext context, InventoryItem item) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        BlocProvider.of<InventoryCubit>(context).removeItem(item);
      },
      child: ListTile(
        leading: item.isLowStock
            ? const Icon(Icons.warning_amber_rounded, color: Colors.orange)
            : null,
        title: Text(item.item.name),
        subtitle: _buildSubtitle(item),
        trailing: item.quantity != null
            ? Chip(
                label: Text(
                  '${_formatQuantity(item.quantity!)}${item.unit != null ? ' ${item.unit}' : ''}',
                ),
                backgroundColor: item.isLowStock
                    ? Colors.orange.withValues(alpha: 0.2)
                    : null,
              )
            : const Chip(label: Text('In Stock')),
        onTap: () => _showItemDetails(context, item),
      ),
    );
  }

  Widget? _buildSubtitle(InventoryItem item) {
    final parts = <String>[];
    if (item.description.isNotEmpty) parts.add(item.description);
    if (item.expiresAt != null) {
      final daysUntilExpiry =
          item.expiresAt!.difference(DateTime.now()).inDays;
      if (daysUntilExpiry <= 0) {
        parts.add('Expired!');
      } else if (daysUntilExpiry <= 7) {
        parts.add('Expires in $daysUntilExpiry day${daysUntilExpiry == 1 ? '' : 's'}');
      }
    }
    if (parts.isEmpty) return null;
    return Text(parts.join(' - '));
  }

  String _formatQuantity(double qty) {
    if (qty == qty.roundToDouble()) {
      return qty.toInt().toString();
    }
    return qty.toStringAsFixed(1);
  }

  IconData _storageIcon(String? iconName) {
    switch (iconName) {
      case 'refrigerator':
      case 'fridge':
        return Icons.kitchen;
      case 'ac_unit':
      case 'freezer':
        return Icons.ac_unit;
      case 'kitchen':
      case 'pantry':
        return Icons.shelves;
      default:
        return Icons.inventory_2;
    }
  }

  void _showItemDetails(BuildContext context, InventoryItem item) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.item.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text('Storage: ${item.storage.name}'),
            if (item.description.isNotEmpty)
              Text('Notes: ${item.description}'),
            if (item.quantity != null)
              Text(
                  'Quantity: ${_formatQuantity(item.quantity!)}${item.unit != null ? ' ${item.unit}' : ''}'),
            if (item.lowStockThreshold != null)
              Text('Low stock at: ${_formatQuantity(item.lowStockThreshold!)}'),
            if (item.expiresAt != null)
              Text(
                  'Expires: ${item.expiresAt!.toLocal().toString().split(' ')[0]}'),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (item.quantity != null)
                  FilledButton.tonalIcon(
                    onPressed: () {
                      BlocProvider.of<InventoryCubit>(context)
                          .decrementItem(item, 1);
                      Navigator.of(sheetContext).pop();
                    },
                    icon: const Icon(Icons.remove),
                    label: const Text('Use 1'),
                  ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    BlocProvider.of<InventoryCubit>(context)
                        .removeItem(item);
                    Navigator.of(sheetContext).pop();
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove'),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
