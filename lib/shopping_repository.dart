import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/store_product_repository.dart';
import 'package:tawfeeri/text_utils.dart';

class ShoppingRepository {
  ShoppingRepository(this._db);
  final AppDatabase _db;

  Future<ShoppingList?> getActiveList() async {
    final rows = await _db.db.query('shopping_lists', where: 'is_active = 1', orderBy: 'id DESC', limit: 1);
    if (rows.isEmpty) return null;
    return ShoppingList.fromMap(rows.first);
  }

  Future<List<ShoppingListItem>> getItems(int listId) async {
    final rows = await _db.db.rawQuery('''
      SELECT sli.*, s.name as suggested_store_name
      FROM shopping_list_items sli
      LEFT JOIN stores s ON s.id = sli.suggested_store_id
      WHERE sli.list_id = ?
      ORDER BY sli.is_bought ASC, sli.id ASC
    ''', [listId]);
    return rows.map(ShoppingListItem.fromMap).toList();
  }

  /// Makes a new active list. Items the person typed themselves and items
  /// already ticked as bought move over from the old list, and ticked
  /// quantities are not asked for a second time.
  Future<int> createListWithItems({
    int? planId,
    required String title,
    required List<({int? productId, String name, double quantity, Unit unit, Money estPrice, int? suggestedStoreId, bool isManual})> items,
  }) async {
    return _db.db.transaction((txn) async {
      final active = await txn.query('shopping_lists', columns: ['id'], where: 'is_active = 1');
      final oldIds = [for (final r in active) r['id'] as int];
      await txn.update('shopping_lists', {'is_active': 0}, where: 'is_active = 1');
      final listId = await txn.insert('shopping_lists', {
        'plan_id': planId,
        'title': title,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'is_active': 1,
      });

      final kept = <ShoppingListItem>[];
      for (final oldId in oldIds) {
        final rows = await txn.query(
          'shopping_list_items',
          where: 'list_id = ? AND (is_manual = 1 OR is_bought = 1)',
          whereArgs: [oldId],
          orderBy: 'id ASC',
        );
        kept.addAll(rows.map(ShoppingListItem.fromMap));
        await txn.update(
          'shopping_list_items',
          {'list_id': listId},
          where: 'list_id = ? AND (is_manual = 1 OR is_bought = 1)',
          whereArgs: [oldId],
        );
      }
      // What is already in the basket (bought, not yet recorded).
      final inBasket = [for (final k in kept) if (k.isBought) (item: k, left: [k.quantity])];

      for (final item in items) {
        var quantity = item.quantity;
        for (final b in inBasket) {
          final same = (item.productId != null && b.item.productId == item.productId) ||
              normalizeText(b.item.name) == normalizeText(item.name);
          if (!same || quantity <= 0 || b.left[0] <= 0) continue;
          final have = Unit.convert(b.left[0], b.item.unit, item.unit);
          if (have == null) continue;
          final used = have < quantity ? have : quantity;
          quantity -= used;
          b.left[0] -= Unit.convert(used, item.unit, b.item.unit)!;
        }
        if (quantity <= 0.001) continue;
        await txn.insert('shopping_list_items', {
          'list_id': listId,
          'product_id': item.productId,
          'name': item.name,
          'quantity': quantity,
          'unit': item.unit.code,
          'est_price': item.estPrice.times(quantity / item.quantity).minor,
          'suggested_store_id': item.suggestedStoreId,
          'is_bought': 0,
          'is_manual': item.isManual ? 1 : 0,
        });
      }
      return listId;
    });
  }

  /// Adds a typed item. A name found in the product guide is linked to it, so
  /// it gets an estimated price and a suggested store.
  Future<void> addManualItem({
    required int listId,
    required String name,
    required double quantity,
    required Unit unit,
    Money estPrice = Money.zero,
  }) async {
    final products = StoreProductRepository(_db);
    final product = await products.findProductByName(name);
    var price = estPrice;
    int? storeId;
    if (product != null) {
      final estimate = await products.estimate(product.id!, quantity, unit);
      storeId = estimate.storeId;
      if (price.minor == 0) price = estimate.price;
    }
    await _db.db.insert('shopping_list_items', {
      'list_id': listId,
      'product_id': product?.id,
      'name': name,
      'quantity': quantity,
      'unit': unit.code,
      'est_price': price.minor,
      'suggested_store_id': storeId,
      'is_bought': 0,
      'is_manual': 1,
    });
  }

  /// Refreshes the unbought estimates after store prices change. A price the
  /// person typed on their own item is left alone.
  Future<void> repriceActiveList() async {
    final list = await getActiveList();
    if (list?.id == null) return;
    final products = StoreProductRepository(_db);
    for (final item in await getItems(list!.id!)) {
      if (item.isBought || item.productId == null) continue;
      final estimate = await products.estimate(item.productId!, item.quantity, item.unit);
      final keep = item.isManual && item.estPrice.minor > 0;
      await _db.db.update(
        'shopping_list_items',
        {'est_price': keep ? item.estPrice.minor : estimate.price.minor, 'suggested_store_id': estimate.storeId},
        where: 'id = ?',
        whereArgs: [item.id],
      );
    }
  }

  /// Records the shopping trip in one transaction: the money becomes an
  /// expense, the bought items go into the home inventory and leave the list,
  /// so the same purchase can never be recorded twice. Returns the item count.
  Future<int> checkout({required int listId, required Money paid, required String note}) async {
    return _db.db.transaction((txn) async {
      final rows = await txn.query('shopping_list_items', where: 'list_id = ? AND is_bought = 1', whereArgs: [listId]);
      final bought = rows.map(ShoppingListItem.fromMap).toList();
      if (bought.isEmpty) return 0;

      final now = DateTime.now();
      final today = now.toIso8601String().substring(0, 10);
      if (paid.minor > 0) {
        await txn.insert('expenses', {
          'amount': paid.minor,
          'category_code': 'groceries',
          'spent_at': now.toUtc().toIso8601String(),
          'note': '$note (${bought.length})',
        });
      }

      for (final item in bought) {
        Map<String, Object?>? product;
        if (item.productId != null) {
          final found = await txn.query('products', where: 'id = ?', whereArgs: [item.productId]);
          if (found.isNotEmpty) product = found.first;
        }
        final names = {
          normalizeText(item.name),
          if (product != null) normalizeText(product['name_ar'] as String),
          if (product != null) normalizeText(product['name_en'] as String),
        };

        InventoryItem? target;
        double added = 0;
        final stock = await txn.query('inventory', orderBy: 'id DESC');
        for (final candidate in stock.map(InventoryItem.fromMap)) {
          final same = (item.productId != null && candidate.productId == item.productId) ||
              names.contains(normalizeText(candidate.name));
          final converted = same ? Unit.convert(item.quantity, item.unit, candidate.unit) : null;
          // Fresh goods are never poured into an expired entry.
          if (converted == null || (candidate.quantity > 0 && candidate.isExpired(now))) continue;
          target = candidate;
          added = converted;
          break;
        }

        if (target == null) {
          await txn.insert('inventory', {
            'product_id': item.productId,
            'name': item.name,
            'category_id': product?['category_id'],
            'quantity': item.quantity,
            'unit': item.unit.code,
            'purchase_price': item.estPrice.minor > 0 ? item.estPrice.minor : null,
            'purchase_date': today,
          });
        } else {
          await txn.update(
            'inventory',
            {
              'quantity': target.quantity + added,
              'product_id': target.productId ?? item.productId,
              'purchase_date': today,
              // Old stock left: keep its (earlier) date. None left: it is gone.
              if (target.quantity <= 0) 'expiry_date': null,
            },
            where: 'id = ?',
            whereArgs: [target.id],
          );
        }
      }

      await txn.delete('shopping_list_items', where: 'list_id = ? AND is_bought = 1', whereArgs: [listId]);
      return bought.length;
    });
  }

  Future<void> toggleBought(int itemId, bool bought) async {
    await _db.db.update('shopping_list_items', {'is_bought': bought ? 1 : 0}, where: 'id = ?', whereArgs: [itemId]);
  }

  Future<void> deleteItem(int itemId) async {
    await _db.db.delete('shopping_list_items', where: 'id = ?', whereArgs: [itemId]);
  }
}
