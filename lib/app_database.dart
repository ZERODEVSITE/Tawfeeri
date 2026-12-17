import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:tawfeeri/schema.dart';

/// Bump when assets/recipes.json or assets/products.json change so existing
/// installs pick up the new built-in catalogue on the next launch.
const int kSeedContentVersion = 3;
const String kSeedVersionKey = 'seed_content_version';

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
    if (count > 0 && await _storedSeedVersion() >= kSeedContentVersion) return;

    final catJson = await rootBundle.loadString('assets/categories.json');
    final prodJson = await rootBundle.loadString('assets/products.json');
    final recJson = await rootBundle.loadString('assets/recipes.json');
    await seedFromJsonStrings(
      categoriesJson: catJson,
      productsJson: prodJson,
      recipesJson: recJson,
    );
  }

  Future<int> _storedSeedVersion() async {
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [kSeedVersionKey]);
    if (rows.isEmpty) return 0;
    return int.tryParse('${rows.first['value']}') ?? 0;
  }

  /// Loads (or refreshes) the built-in catalogue. Safe to run on a fresh
  /// database and on an existing one: products are matched by name, recipes by
  /// code, user-created data is never touched, and favourites survive.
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
        final values = <String, Object?>{
          'code': c['code'],
          'name_ar': c['name_ar'],
          'name_en': c['name_en'],
          'kind': c['kind'],
          'icon': c['icon'],
        };
        final existing = await txn.query('categories', where: 'code = ?', whereArgs: [c['code']]);
        if (existing.isEmpty) {
          catIds[c['code'] as String] = await txn.insert('categories', values);
        } else {
          // Built-in categories are not user-editable: keep names/icons fresh.
          final id = existing.first['id'] as int;
          await txn.update(
            'categories',
            {'name_ar': c['name_ar'], 'name_en': c['name_en'], 'icon': c['icon']},
            where: 'id = ?',
            whereArgs: [id],
          );
          catIds[c['code'] as String] = id;
        }
      }

      // Built-in products are matched by their stable `code` (so renaming one
      // never creates a duplicate). Older installs have no code yet, so fall
      // back to the Arabic name once and backfill the code.
      final existingProducts = await txn.query(
        'products',
        columns: ['id', 'name_ar', 'code', 'category_id'],
        where: 'is_seed = 1',
      );
      final idByCode = <String, int>{};
      final idByLegacyName = <String, int>{};
      final categoryById = <int, int?>{};
      for (final row in existingProducts) {
        final id = row['id'] as int;
        categoryById[id] = row['category_id'] as int?;
        final rowCode = row['code'] as String?;
        if (rowCode != null) {
          idByCode[rowCode] = id;
        } else {
          idByLegacyName[row['name_ar'] as String] = id;
        }
      }

      final prodIds = <String, int>{};
      for (final pr in prods) {
        final code = pr['code'] as String;
        final catId = catIds[pr['category_code']];
        var known = idByCode[code];
        if (known == null) {
          final legacy = idByLegacyName[pr['name_ar'] as String];
          if (legacy != null) {
            known = legacy;
            await txn.update('products', {'code': code}, where: 'id = ?', whereArgs: [legacy]);
            idByLegacyName.remove(pr['name_ar'] as String);
            idByCode[code] = legacy;
          }
        }
        if (known != null) {
          prodIds[code] = known;
          // Re-file a built-in product into its refined category, but only if
          // the person has not moved it somewhere else themselves.
          final movedFrom = pr['moved_from'] as String?;
          if (movedFrom != null && catId != null && catIds[movedFrom] == categoryById[known]) {
            await txn.update('products', {'category_id': catId}, where: 'id = ?', whereArgs: [known]);
            categoryById[known] = catId;
          }
          continue;
        }
        final id = await txn.insert('products', {
          'name_ar': pr['name_ar'],
          'name_en': pr['name_en'],
          'category_id': catId,
          'unit': pr['unit'],
          'default_price': pr['default_price'],
          'is_seed': 1,
          'created_at': now,
          'code': code,
        });
        prodIds[code] = id;
        idByCode[code] = id;
      }

      final existingRecipes = await txn.query(
        'recipes',
        columns: ['id', 'code'],
        where: 'is_seed = 1 AND is_user = 0',
      );
      final recipeIdByCode = <String, int>{};
      final incomingCodes = recs.map((r) => r['code'] as String).toSet();
      for (final row in existingRecipes) {
        final code = row['code'] as String?;
        final id = row['id'] as int;
        if (code != null && incomingCodes.contains(code)) {
          recipeIdByCode[code] = id;
        } else {
          // Retired built-in recipe: keep planned meals readable, then remove it.
          await txn.rawUpdate(
            'UPDATE meal_plan_items SET custom_title = COALESCE(custom_title, '
            '(SELECT name_ar FROM recipes WHERE id = ?)) WHERE recipe_id = ?',
            [id, id],
          );
          await txn.delete('recipes', where: 'id = ?', whereArgs: [id]);
        }
      }

      for (final r in recs) {
        final values = <String, Object?>{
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
        };
        final knownId = recipeIdByCode[r['code'] as String];
        final int recId;
        if (knownId != null) {
          recId = knownId;
          await txn.update('recipes', values, where: 'id = ?', whereArgs: [recId]);
          await txn.delete('recipe_ingredients', where: 'recipe_id = ?', whereArgs: [recId]);
          await txn.delete('recipe_steps', where: 'recipe_id = ?', whereArgs: [recId]);
        } else {
          recId = await txn.insert('recipes', values, conflictAlgorithm: ConflictAlgorithm.ignore);
          if (recId <= 0) continue;
        }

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

      await txn.insert(
        'settings',
        {'key': kSeedVersionKey, 'value': '$kSeedContentVersion'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }
}
