import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/store_product_repository.dart';
import 'package:tawfeeri/models.dart';

class AggregatedShoppingNeed {
  AggregatedShoppingNeed({
    this.productId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.estPrice,
    this.suggestedStoreId,
  });

  final int? productId;
  final String name;
  double quantity;
  final Unit unit;
  final Money estPrice;
  final int? suggestedStoreId;
}

class ShoppingListGenerator {
  ShoppingListGenerator(this._storeProductRepo);
  final StoreProductRepository _storeProductRepo;

  Future<List<({int? productId, String name, double quantity, Unit unit, Money estPrice, int? suggestedStoreId, bool isManual})>>
      generateFromRecipes({
    required List<({Recipe recipe, int servings})> plannedRecipes,
    required List<InventoryItem> inventory,
    required String lang,
  }) async {
    // Keyed by (productId or lower name) + unit dimension so incompatible units are never mixed.
    final aggregated = <String, AggregatedShoppingNeed>{};

    for (final entry in plannedRecipes) {
      final scale = entry.recipe.servings <= 0 ? 1.0 : entry.servings / entry.recipe.servings;
      for (final ing in entry.recipe.ingredients) {
        final neededQty = ing.quantity * scale;
        if (neededQty <= 0) continue;

        final baseKey = ing.productId != null ? 'p_${ing.productId}' : 'n_${ing.nameEn.toLowerCase()}';
        final dimKey = ing.unit.dim == UnitDim.count ? '${baseKey}_${ing.unit.code}' : '${baseKey}_${ing.unit.dim.name}';

        final existing = aggregated[dimKey];
        if (existing == null) {
          aggregated[dimKey] = AggregatedShoppingNeed(
            productId: ing.productId,
            name: ing.localizedName(lang),
            quantity: neededQty,
            unit: ing.unit,
            estPrice: Money.zero,
          );
        } else {
          final conv = Unit.convert(neededQty, ing.unit, existing.unit);
          if (conv != null) {
            existing.quantity += conv;
          }
        }
      }
    }

    final result = <({int? productId, String name, double quantity, Unit unit, Money estPrice, int? suggestedStoreId, bool isManual})>[];
    for (final need in aggregated.values) {
      var remaining = need.quantity;

      // Deduct home inventory if compatible
      for (final inv in inventory) {
        if (inv.quantity <= 0) continue;
        final matches = (need.productId != null && inv.productId == need.productId) ||
            inv.name.toLowerCase() == need.name.toLowerCase();
        if (!matches) continue;
        final conv = Unit.convert(inv.quantity, inv.unit, need.unit);
        if (conv != null) {
          remaining = (remaining - conv).clamp(0.0, 1000000.0);
        }
      }

      if (remaining <= 0.001) continue;

      final h = humanize(remaining, need.unit);
      Money estPrice = Money.zero;
      int? suggestedStoreId;

      if (need.productId != null) {
        final bestUnitPrice = await _storeProductRepo.resolveBestUnitPrice(need.productId!);
        estPrice = Money((bestUnitPrice.minor * h.qty).round());
        final comparisons = await _storeProductRepo.comparePricesForProduct(need.productId!);
        if (comparisons.isNotEmpty) {
          suggestedStoreId = comparisons.first.storeId;
        }
      }

      result.add((
        productId: need.productId,
        name: need.name,
        quantity: double.parse(h.qty.toStringAsFixed(2)),
        unit: h.unit,
        estPrice: estPrice,
        suggestedStoreId: suggestedStoreId,
        isManual: false,
      ));
    }

    return result;
  }
}
