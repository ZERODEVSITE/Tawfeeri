import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tr.dart';

typedef Restore = Future<void> Function();

/// Rows removed together with their parent (ON DELETE CASCADE).
const _cascades = {
  'household_members': [('food_preferences', 'member_id')],
  'stores': [('store_products', 'store_id')],
  'products': [('store_products', 'product_id')],
  'recipes': [('recipe_ingredients', 'recipe_id'), ('recipe_steps', 'recipe_id'), ('favorite_recipes', 'recipe_id')],
};

/// Links that are blanked when the parent goes (ON DELETE SET NULL).
const _links = {
  'stores': [('shopping_list_items', 'suggested_store_id'), ('invoices', 'store_id'), ('purchases', 'store_id')],
  'products': [
    ('inventory', 'product_id'),
    ('recipe_ingredients', 'product_id'),
    ('shopping_list_items', 'product_id'),
    ('purchase_items', 'product_id'),
  ],
  'recipes': [('meal_plan_items', 'recipe_id')],
};

/// Deletes one row and returns a function that puts it back exactly as it was,
/// including dependent rows and links. Returns null if nothing was deleted.
Future<Restore?> deleteRow(Database db, String table, int id, {String? onlyIf}) async {
  final where = onlyIf == null ? 'id = ?' : 'id = ? AND $onlyIf';
  final rows = <Map<String, Object?>>[];
  final children = <String, List<Map<String, Object?>>>{};
  final linked = <(String, String), List<Object?>>{};

  await db.transaction((txn) async {
    rows.addAll(await txn.query(table, where: where, whereArgs: [id]));
    if (rows.isEmpty) return;
    for (final (child, column) in _cascades[table] ?? const <(String, String)>[]) {
      children[child] = await txn.query(child, where: '$column = ?', whereArgs: [id]);
    }
    for (final (child, column) in _links[table] ?? const <(String, String)>[]) {
      final refs = await txn.query(child, columns: ['id'], where: '$column = ?', whereArgs: [id]);
      linked[(child, column)] = [for (final r in refs) r['id']];
    }
    await txn.delete(table, where: 'id = ?', whereArgs: [id]);
  });
  if (rows.isEmpty) return null;

  return () => db.transaction((txn) async {
        await txn.insert(table, rows.first);
        for (final entry in children.entries) {
          for (final row in entry.value) {
            await txn.insert(entry.key, row);
          }
        }
        for (final entry in linked.entries) {
          final (child, column) = entry.key;
          for (final childId in entry.value) {
            await txn.update(child, {column: id}, where: 'id = ?', whereArgs: [childId]);
          }
        }
      });
}

/// Shows "Deleted - Undo". Take [messenger] and [container] before any await,
/// because the row's own widget is usually gone after the delete.
void showUndo(
  ScaffoldMessengerState messenger,
  ProviderContainer container,
  Restore restore,
) {
  final context = messenger.context;
  final undoLabel = tr(context, 'تراجع', 'Undo');
  final failed = tr(context, 'تعذّر التراجع', 'Could not undo');
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      content: Text(tr(context, 'تم الحذف', 'Deleted')),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(
        label: undoLabel,
        onPressed: () async {
          try {
            await restore();
          } catch (_) {
            messenger.showSnackBar(SnackBar(content: Text(failed)));
          }
          refreshContainer(container);
        },
      ),
    ));
}

/// The delete button of every list: delete, refresh, offer to undo.
Future<void> deleteWithUndo(
  BuildContext context,
  WidgetRef ref,
  String table,
  int id, {
  String? onlyIf,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final restore = await deleteRow(ref.read(databaseProvider).db, table, id, onlyIf: onlyIf);
  refreshContainer(container);
  if (restore != null) showUndo(messenger, container, restore);
}
