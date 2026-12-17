import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';

class StoreProductRepository {
  StoreProductRepository(this._db);
  final AppDatabase _db;

  Future<List<CategoryItem>> getCategories({String? kind}) async {
    final rows = kind == null
        ? await _db.db.query('categories', orderBy: 'id ASC')
        : await _db.db.query('categories', where: 'kind = ?', whereArgs: [kind], orderBy: 'id ASC');
    return rows.map(CategoryItem.fromMap).toList();
  }

  Future<List<Product>> getProducts({String? query, int? categoryId}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (query != null && query.trim().isNotEmpty) {
      where.add('(name_ar LIKE ? OR name_en LIKE ?)');
      args.addAll(['%${query.trim()}%', '%${query.trim()}%']);
    }
    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }
    final rows = await _db.db.query(
      'products',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'id ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<int> saveProduct(Product p) async {
    if (p.id == null) {
      return _db.db.insert('products', p.toMap());
    }
    return _db.db.update('products', p.toMap(), where: 'id = ?', whereArgs: [p.id]);
  }

  /// Deletes a user-created product. Built-in products cannot be deleted
  /// (they would come back with the next catalogue refresh).
  Future<void> deleteProduct(int id) async {
    await _db.db.delete('products', where: 'id = ? AND is_seed = 0', whereArgs: [id]);
  }

  Future<void> updateProductDefaultPrice(int productId, Money price) async {
    await _db.db.update('products', {'default_price': price.minor}, where: 'id = ?', whereArgs: [productId]);
  }

  Future<List<Store>> getStores() async {
    final rows = await _db.db.query('stores', orderBy: 'is_favorite DESC, name ASC');
    return rows.map(Store.fromMap).toList();
  }

  Future<int> saveStore(Store s) async {
    if (s.id == null) {
      return _db.db.insert('stores', s.toMap());
    }
    return _db.db.update('stores', s.toMap(), where: 'id = ?', whereArgs: [s.id]);
  }

  Future<void> deleteStore(int id) async {
    await _db.db.delete('stores', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> toggleFavoriteStore(int id, bool fav) async {
    await _db.db.update('stores', {'is_favorite': fav ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> recordStorePrice({
    required int storeId,
    required int productId,
    required Money price,
    required Unit unit,
    String source = 'manual',
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _db.db.insert('store_products', {
      'store_id': storeId,
      'product_id': productId,
      'price': price.minor,
      'unit': unit.code,
      'source': source,
      'recorded_at': now,
    });
  }

  Future<List<StoreProductPrice>> getPricesForProduct(int productId) async {
    final rows = await _db.db.rawQuery('''
      SELECT sp.*, s.name as store_name
      FROM store_products sp
      JOIN stores s ON s.id = sp.store_id
      WHERE sp.product_id = ?
      ORDER BY sp.recorded_at DESC
    ''', [productId]);
    return rows.map(StoreProductPrice.fromMap).toList();
  }

  /// Returns latest price per store for a product, sorted cheapest first.
  Future<List<StoreProductPrice>> comparePricesForProduct(int productId) async {
    final all = await getPricesForProduct(productId);
    final latestByStore = <int, StoreProductPrice>{};
    for (final p in all) {
      latestByStore.putIfAbsent(p.storeId, () => p);
    }
    final list = latestByStore.values.toList();
    list.sort((a, b) => a.price.minor.compareTo(b.price.minor));
    return list;
  }

  Future<Money> resolveBestUnitPrice(int productId) async {
    final rows = await _db.db.query('products', where: 'id = ?', whereArgs: [productId], limit: 1);
    final defaultPrice = rows.isNotEmpty && rows.first['default_price'] != null
        ? Money(rows.first['default_price'] as int)
        : Money.zero;
    final storePrices = await comparePricesForProduct(productId);
    if (storePrices.isEmpty) return defaultPrice;
    return storePrices.first.price;
  }
}
