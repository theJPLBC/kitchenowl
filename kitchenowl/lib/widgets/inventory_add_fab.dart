import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/cubits/inventory_cubit.dart';
import 'package:kitchenowl/models/inventory.dart';

class InventoryAddFab extends StatelessWidget {
  const InventoryAddFab({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: () => _showAddDialog(context),
      child: const Icon(Icons.add),
    );
  }

  void _showAddDialog(BuildContext context) {
    final cubit = BlocProvider.of<InventoryCubit>(context);
    final nameController = TextEditingController();
    final quantityController = TextEditingController();
    final unitController = TextEditingController();
    InventoryStorage? selectedStorage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(sheetContext).viewInsets.bottom + 16,
        ),
        child: BlocBuilder<InventoryCubit, InventoryCubitState>(
          bloc: cubit,
          builder: (context, state) {
            if (selectedStorage == null && state.storages.isNotEmpty) {
              selectedStorage = state.storages.first;
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add to Inventory',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Item name',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),
                if (state.storages.isNotEmpty)
                  DropdownButtonFormField<InventoryStorage>(
                    value: selectedStorage,
                    decoration: const InputDecoration(
                      labelText: 'Storage location',
                      border: OutlineInputBorder(),
                    ),
                    items: state.storages
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.name),
                            ))
                        .toList(),
                    onChanged: (v) => selectedStorage = v,
                  )
                else
                  Text(
                    'No storage locations. Create one in settings first.',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: quantityController,
                        decoration: const InputDecoration(
                          labelText: 'Quantity (optional)',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: unitController,
                        decoration: const InputDecoration(
                          labelText: 'Unit (optional)',
                          border: OutlineInputBorder(),
                          hintText: 'lbs, oz, count...',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    final name = nameController.text.trim();
                    if (name.isEmpty || selectedStorage == null) return;

                    final qty = double.tryParse(quantityController.text);
                    final unit = unitController.text.trim();

                    cubit.addItemByName(
                      name: name,
                      storageId: selectedStorage!.id!,
                      quantity: qty,
                      unit: unit.isNotEmpty ? unit : null,
                    );
                    Navigator.of(sheetContext).pop();
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add Item'),
                ),
                const SizedBox(height: 8),
              ],
            );
          },
        ),
      ),
    );
  }
}
