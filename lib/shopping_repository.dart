import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';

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

  Future<int> createListWithItems({
    int? planId,
    required String title,
    required List<({int? productId, String name, double quantity, Unit unit, Money estPrice, int? suggestedStoreId, bool isManual})> items,
  }) async {
    return _db.db.transaction((txn) async {
      await txn.update('shopping_lists', {'is_active': 0}, where: 'is_active = 1');
      final listId = await txn.insert('shopping_lists', {
        'plan_id': planId,
        'title': title,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'is_active': 1,
      });
      for (final item in items) {
        await txn.insert('shopping_list_items', {
          'list_id': listId,
          'product_id': item.productId,
          'name': item.name,
          'quantity': item.quantity,
          'unit': item.unit.code,
          'est_price': item.estPrice.minor,
          'suggested_store_id': item.suggestedStoreId,
          'is_bought': 0,
          'is_manual': item.isManual ? 1 : 0,
        });
      }
      return listId;
    });
  }

  Future<void> addManualItem({
    required int listId,
    required String name,
    required double quantity,
    required Unit unit,
    Money estPrice = Money.zero,
  }) async {
    await _db.db.insert('shopping_list_items', {
      'list_id': listId,
      'name': name,
      'quantity': quantity,
      'unit': unit.code,
      'est_price': estPrice.minor,
      'is_bought': 0,
      'is_manual': 1,
    });
  }

  Future<void> toggleBought(int itemId, bool bought) async {
    await _db.db.update('shopping_list_items', {'is_bought': bought ? 1 : 0}, where: 'id = ?', whereArgs: [itemId]);
  }

  Future<void> deleteItem(int itemId) async {
    await _db.db.delete('shopping_list_items', where: 'id = ?', whereArgs: [itemId]);
  }
}
