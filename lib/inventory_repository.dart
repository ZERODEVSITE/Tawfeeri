import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';

class InventoryRepository {
  InventoryRepository(this._db);
  final AppDatabase _db;

  Future<List<InventoryItem>> getAll({String? query, int? categoryId}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (query != null && query.trim().isNotEmpty) {
      where.add('name LIKE ?');
      args.add('%${query.trim()}%');
    }
    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }
    final rows = await _db.db.query(
      'inventory',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'id DESC',
    );
    return rows.map(InventoryItem.fromMap).toList();
  }

  Future<int> save(InventoryItem item) async {
    if (item.id == null) {
      return _db.db.insert('inventory', item.toMap());
    }
    return _db.db.update('inventory', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> delete(int id) async {
    await _db.db.delete('inventory', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> adjustQuantity(int id, double delta) async {
    await _db.db.transaction((txn) async {
      final rows = await txn.query('inventory', where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) return;
      final current = (rows.first['quantity'] as num).toDouble();
      final next = (current + delta).clamp(0.0, 1000000.0);
      await txn.update('inventory', {'quantity': next}, where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Deducts recipe ingredients from inventory using compatible unit conversion.
  Future<void> deductIngredients(List<RecipeIngredient> ingredients, double scaleFactor) async {
    if (ingredients.isEmpty) return;
    await _db.db.transaction((txn) async {
      final rows = await txn.query('inventory');
      final invItems = rows.map(InventoryItem.fromMap).toList();
      for (final ing in ingredients) {
        final neededQty = ing.quantity * scaleFactor;
        InventoryItem? match;
        for (final item in invItems) {
          if (ing.productId != null && item.productId == ing.productId) {
            match = item;
            break;
          }
          if (item.name.toLowerCase() == ing.nameAr.toLowerCase() ||
              item.name.toLowerCase() == ing.nameEn.toLowerCase()) {
            match = item;
            break;
          }
        }
        if (match == null || match.id == null) continue;
        final converted = Unit.convert(neededQty, ing.unit, match.unit);
        if (converted == null) continue; // incompatible units, never mix
        final remaining = (match.quantity - converted).clamp(0.0, 1000000.0);
        await txn.update('inventory', {'quantity': remaining}, where: 'id = ?', whereArgs: [match.id]);
      }
    });
  }
}
