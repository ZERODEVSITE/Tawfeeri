import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/schema.dart';

class BackupService {
  BackupService(this._db);
  final AppDatabase _db;

  static const _tables = [
    'household_members',
    'food_preferences',
    'budgets',
    'stores',
    'store_products',
    'inventory',
    'favorite_recipes',
    'meal_plans',
    'meal_plan_items',
    'shopping_lists',
    'shopping_list_items',
    'invoices',
    'purchases',
    'purchase_items',
    'expenses',
    'notifications',
  ];

  Future<String> exportFullBackupJson() async {
    final data = <String, dynamic>{};
    for (final t in _tables) {
      data[t] = await _db.db.query(t);
    }
    data['user_products'] = await _db.db.query('products', where: 'is_seed = 0');
    final userRecipes = await _db.db.query('recipes', where: 'is_user = 1');
    data['user_recipes'] = userRecipes;
    if (userRecipes.isNotEmpty) {
      final ids = userRecipes.map((r) => r['id']).toList();
      final placeholders = List.filled(ids.length, '?').join(',');
      data['user_recipe_ingredients'] = await _db.db.rawQuery(
        'SELECT * FROM recipe_ingredients WHERE recipe_id IN ($placeholders)',
        ids,
      );
      data['user_recipe_steps'] = await _db.db.rawQuery(
        'SELECT * FROM recipe_steps WHERE recipe_id IN ($placeholders)',
        ids,
      );
    }

    final payload = {
      'app': 'TAWFEERI',
      'schema_version': kDbVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'data': data,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importFullBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'TAWFEERI' || decoded['data'] is! Map) {
      throw const FormatException('Invalid TAWFEERI backup format');
    }
    final data = decoded['data'] as Map<String, dynamic>;

    await _db.db.transaction((txn) async {
      // Clear tables in reverse dependency order
      for (final t in _tables.reversed) {
        await txn.delete(t);
      }
      await txn.delete('recipes', where: 'is_user = 1');
      await txn.delete('products', where: 'is_seed = 0');

      final userProducts = (data['user_products'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final pr in userProducts) {
        await txn.insert('products', pr);
      }
      final userRecipes = (data['user_recipes'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final r in userRecipes) {
        await txn.insert('recipes', r);
      }
      final userIngs = (data['user_recipe_ingredients'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final i in userIngs) {
        await txn.insert('recipe_ingredients', i);
      }
      final userSteps = (data['user_recipe_steps'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final s in userSteps) {
        await txn.insert('recipe_steps', s);
      }

      for (final t in _tables) {
        final rows = (data[t] as List?)?.cast<Map<String, dynamic>>() ?? const [];
        for (final row in rows) {
          await txn.insert(t, row);
        }
      }
    });
  }

  Future<String> exportExpensesCsv() async {
    final rows = await _db.db.query('expenses', orderBy: 'spent_at DESC');
    final buf = StringBuffer('id,amount_egp,category_code,spent_at,note\n');
    for (final r in rows) {
      final amountEgp = ((r['amount'] as int) / 100).toStringAsFixed(2);
      final cat = (r['category_code'] ?? '').toString().replaceAll(',', ' ');
      final date = (r['spent_at'] ?? '').toString();
      final note = (r['note'] ?? '').toString().replaceAll(',', ' ').replaceAll('\n', ' ');
      buf.writeln('${r['id']},$amountEgp,$cat,$date,$note');
    }
    return buf.toString();
  }

  Future<File> writeAndShare(String content, String fileName) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(content, encoding: utf8);
    await Share.shareXFiles([XFile(file.path)], text: fileName);
    return file;
  }
}
