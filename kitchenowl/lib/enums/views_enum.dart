import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/app.dart';
import 'package:kitchenowl/cubits/auth_cubit.dart';
import 'package:kitchenowl/cubits/household_cubit.dart';
import 'package:kitchenowl/kitchenowl.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/widgets/expense_create_fab.dart';
import 'package:kitchenowl/widgets/recipe_create_fab.dart';
import 'package:kitchenowl/widgets/inventory_add_fab.dart';
import 'package:kitchenowl/widgets/shoppinglist_confirm_remove_fab.dart';

enum ViewsEnum {
  items,
  recipes,
  planner,
  balances,
  inventory,
  more;

  String toLocalizedString(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    switch (this) {
      case ViewsEnum.items:
        return loc.shoppingList;
      case ViewsEnum.recipes:
        return loc.recipes;
      case ViewsEnum.planner:
        return loc.mealPlanner;
      case ViewsEnum.balances:
        return loc.balances;
      case ViewsEnum.inventory:
        return 'Inventory';
      case ViewsEnum.more:
        return loc.more;
    }
  }

  String toLocalizedShortString(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    switch (this) {
      case ViewsEnum.items:
        return loc.list;
      case ViewsEnum.recipes:
        return loc.recipes;
      case ViewsEnum.planner:
        return loc.planner;
      case ViewsEnum.balances:
        return loc.balances;
      case ViewsEnum.inventory:
        return 'Inventory';
      case ViewsEnum.more:
        return loc.more;
    }
  }

  Widget? toIconWidget(BuildContext context) {
    if (this == ViewsEnum.more) {
      Household? household = context.read<HouseholdCubit>().state.household;
      if (!App.isOffline && household.image != null)
        return CircleAvatar(
          radius: 16,
          foregroundImage: getImageProvider(
            context,
            household.image!,
          ),
        );
    }
    return null;
  }

  IconData toIcon(BuildContext context) {
    switch (this) {
      case ViewsEnum.items:
        return Icons.shopping_bag_outlined;
      case ViewsEnum.recipes:
        return Icons.receipt_outlined;
      case ViewsEnum.planner:
        return Icons.calendar_today_outlined;
      case ViewsEnum.balances:
        return Icons.account_balance_outlined;
      case ViewsEnum.inventory:
        return Icons.inventory_2_outlined;
      case ViewsEnum.more:
        return App.isOffline ? Icons.cloud_off_rounded : Icons.house_rounded;
    }
  }

  IconData toSelectedIcon(BuildContext context) {
    switch (this) {
      case ViewsEnum.items:
        return Icons.shopping_bag_rounded;
      case ViewsEnum.recipes:
        return Icons.receipt_rounded;
      case ViewsEnum.planner:
        return Icons.calendar_today_rounded;
      case ViewsEnum.balances:
        return Icons.account_balance_rounded;
      case ViewsEnum.inventory:
        return Icons.inventory_2_rounded;
      case ViewsEnum.more:
        return App.isOffline ? Icons.cloud_off_rounded : Icons.house_rounded;
    }
  }

  bool isOptional() {
    switch (this) {
      case ViewsEnum.planner:
      case ViewsEnum.balances:
      case ViewsEnum.inventory:
        return true;
      default:
        return false;
    }
  }

  Widget? floatingActionButton(BuildContext context) {
    switch (this) {
      case ViewsEnum.recipes:
        return !BlocProvider.of<AuthCubit>(context, listen: true)
                .state
                .isOffline
            ? RecipeCreateFab()
            : null;
      case ViewsEnum.balances:
        return !BlocProvider.of<AuthCubit>(context, listen: true)
                .state
                .isOffline
            ? const ExpenseCreateFab()
            : null;
      case ViewsEnum.items:
        return App.settings.shoppingListTapToRemove
            ? null
            : const ShoppingListConfirmRememoveFab();
      case ViewsEnum.inventory:
        return !BlocProvider.of<AuthCubit>(context, listen: true)
                .state
                .isOffline
            ? const InventoryAddFab()
            : null;
      default:
        return null;
    }
  }

  bool isViewActive(Household household) {
    if (this == ViewsEnum.planner) {
      return household.featurePlanner ?? true;
    }
    if (this == ViewsEnum.balances) {
      return household.featureExpenses ?? true;
    }
    if (this == ViewsEnum.inventory) {
      return household.featureInventory ?? true;
    }

    return true;
  }

  /// Adds all missing views
  static List<ViewsEnum> addMissing(Iterable<ViewsEnum> iterable) {
    final l = iterable.toList();
    l.addAll(ViewsEnum.values.where((e) => !iterable.contains(e)));

    return l;
  }

  static ViewsEnum? parse(String str) {
    switch (str) {
      case 'items':
        return ViewsEnum.items;
      case 'recipes':
        return ViewsEnum.recipes;
      case 'planner':
        return ViewsEnum.planner;
      case 'balances':
        return ViewsEnum.balances;
      case 'inventory':
        return ViewsEnum.inventory;
      case 'profile':
      case 'more':
        return ViewsEnum.more;
      default:
        return null;
    }
  }

  @override
  String toString() {
    return name;
  }
}
