import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:tawfeeri/schema.dart';

class AppDatabase {
  AppDatabase._(this.db);

  final Database db;
  static AppDatabase? _instance;

  static Future<AppDatabase> instance() async {
    if (_instance != null) return _instance!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, kDbName);
    final db = await openDatabase(
      fullPath,
      version: kDbVersion,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (d, version) async {
        final batch = d.batch();
        for (final stmt in createStatements) {
          batch.execute(stmt);
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: (d, oldVersion, newVersion) async {
        for (var v = oldVersion + 1; v <= newVersion; v++) {
          final stmts = migrations[v];
          if (stmts != null) {
            final batch = d.batch();
            for (final s in stmts) {
              batch.execute(s);
            }
            await batch.commit(noResult: true);
          }
        }
      },
    );
    _instance = AppDatabase._(db);
    await _instance!.seedIfNeeded();
    return _instance!;
  }

  /// Creates an isolated database instance (useful for unit/integration tests).
  static Future<AppDatabase> forTesting(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    for (final stmt in createStatements) {
      await db.execute(stmt);
    }
    return AppDatabase._(db);
  }

  Future<void> seedIfNeeded() async {
    final countRes = await db.rawQuery('SELECT COUNT(*) as c FROM recipes');
    final count = (countRes.first['c'] as int?) ?? 0;
    if (count > 0) return;

    final catJson = await rootBundle.loadString('assets/categories.json');
    final prodJson = await rootBundle.loadString('assets/products.json');
    final recJson = await rootBundle.loadString('assets/recipes.json');
    await seedFromJsonStrings(
      categoriesJson: catJson,
      productsJson: prodJson,
      recipesJson: recJson,
    );
  }

  Future<void> seedFromJsonStrings({
    required String categoriesJson,
    required String productsJson,
    required String recipesJson,
  }) async {
    final cats = (jsonDecode(categoriesJson) as List).cast<Map<String, dynamic>>();
    final prods = (jsonDecode(productsJson) as List).cast<Map<String, dynamic>>();
    final recs = (jsonDecode(recipesJson) as List).cast<Map<String, dynamic>>();
    final now = DateTime.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      final catIds = <String, int>{};
      for (final c in cats) {
        final id = await txn.insert(
          'categories',
          {
            'code': c['code'],
            'name_ar': c['name_ar'],
            'name_en': c['name_en'],
            'kind': c['kind'],
            'icon': c['icon'],
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        if (id > 0) {
          catIds[c['code'] as String] = id;
        } else {
          final existing = await txn.query('categories', where: 'code = ?', whereArgs: [c['code']]);
          if (existing.isNotEmpty) catIds[c['code'] as String] = existing.first['id'] as int;
        }
      }

      final prodIds = <String, int>{};
      for (final pr in prods) {
        final catId = catIds[pr['category_code']];
        final id = await txn.insert('products', {
          'name_ar': pr['name_ar'],
          'name_en': pr['name_en'],
          'category_id': catId,
          'unit': pr['unit'],
          'default_price': pr['default_price'],
          'is_seed': 1,
          'created_at': now,
        });
        prodIds[pr['code'] as String] = id;
      }

      for (final r in recs) {
        final recId = await txn.insert(
          'recipes',
          {
            'code': r['code'],
            'name_ar': r['name_ar'],
            'name_en': r['name_en'],
            'description_ar': r['description_ar'],
            'description_en': r['description_en'],
            'category': r['category'],
            'cuisine': r['cuisine'],
            'prep_minutes': r['prep_minutes'],
            'cook_minutes': r['cook_minutes'],
            'difficulty': r['difficulty'],
            'servings': r['servings'],
            'calories': r['calories'],
            'tags': r['tags'],
            'equipment': r['equipment'],
            'image_asset': r['image_asset'],
            'is_seed': 1,
            'is_user': 0,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        if (recId <= 0) continue;

        final ings = (r['ingredients'] as List).cast<Map<String, dynamic>>();
        for (final ing in ings) {
          await txn.insert('recipe_ingredients', {
            'recipe_id': recId,
            'product_id': prodIds[ing['product_code']],
            'name_ar': ing['name_ar'],
            'name_en': ing['name_en'],
            'quantity': (ing['quantity'] as num).toDouble(),
            'unit': ing['unit'],
            'optional': (ing['optional'] == true) ? 1 : 0,
          });
        }

        final steps = (r['steps'] as List).cast<Map<String, dynamic>>();
        for (final st in steps) {
          await txn.insert('recipe_steps', {
            'recipe_id': recId,
            'step_no': st['step_no'],
            'text_ar': st['text_ar'],
            'text_en': st['text_en'],
          });
        }
      }
    });
  }
}
