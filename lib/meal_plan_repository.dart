import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/models.dart';

class MealPlanRepository {
  MealPlanRepository(this._db);
  final AppDatabase _db;

  Future<MealPlan?> getActivePlan() async {
    final rows = await _db.db.query(
      'meal_plans',
      where: 'is_active = 1',
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MealPlan.fromMap(rows.first);
  }

  Future<List<MealPlan>> getPastPlans() async {
    final rows = await _db.db.query('meal_plans', orderBy: 'id DESC');
    return rows.map(MealPlan.fromMap).toList();
  }

  Future<List<MealPlanItem>> getItemsForPlan(int planId) async {
    final rows = await _db.db.rawQuery('''
      SELECT mpi.*, r.name_ar as recipe_name_ar, r.name_en as recipe_name_en
      FROM meal_plan_items mpi
      LEFT JOIN recipes r ON r.id = mpi.recipe_id
      WHERE mpi.plan_id = ?
      ORDER BY mpi.day ASC,
        CASE mpi.meal_type
          WHEN 'breakfast' THEN 1
          WHEN 'lunch' THEN 2
          WHEN 'dinner' THEN 3
          ELSE 4
        END
    ''', [planId]);
    return rows.map(MealPlanItem.fromMap).toList();
  }

  Future<int> createPlanWithItems({
    required String period,
    required String startDate,
    required String endDate,
    required int servings,
    required List<({int? recipeId, String? customTitle, String day, String mealType, int servings, Money estCost, String? reason})> items,
  }) async {
    return _db.db.transaction((txn) async {
      await txn.update('meal_plans', {'is_active': 0}, where: 'is_active = 1');
      final planId = await txn.insert('meal_plans', {
        'period': period,
        'start_date': startDate,
        'end_date': endDate,
        'servings': servings,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'is_active': 1,
      });
      for (final item in items) {
        await txn.insert('meal_plan_items', {
          'plan_id': planId,
          'recipe_id': item.recipeId,
          'custom_title': item.customTitle,
          'day': item.day,
          'meal_type': item.mealType,
          'servings': item.servings,
          'est_cost': item.estCost.minor,
          'reason': item.reason,
          'cooked': 0,
        });
      }
      return planId;
    });
  }

  Future<void> addManualItem({
    required int planId,
    int? recipeId,
    String? customTitle,
    required String day,
    required String mealType,
    required int servings,
    Money estCost = Money.zero,
  }) async {
    await _db.db.insert('meal_plan_items', {
      'plan_id': planId,
      'recipe_id': recipeId,
      'custom_title': customTitle,
      'day': day,
      'meal_type': mealType,
      'servings': servings,
      'est_cost': estCost.minor,
      'cooked': 0,
    });
  }

  Future<void> replaceItemRecipe(int itemId, int newRecipeId, Money newCost, String? reason) async {
    await _db.db.update(
      'meal_plan_items',
      {'recipe_id': newRecipeId, 'custom_title': null, 'est_cost': newCost.minor, 'reason': reason, 'cooked': 0},
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  Future<void> deleteItem(int itemId) async {
    await _db.db.delete('meal_plan_items', where: 'id = ?', whereArgs: [itemId]);
  }

  Future<void> markCooked(int itemId) async {
    await _db.db.update('meal_plan_items', {'cooked': 1}, where: 'id = ?', whereArgs: [itemId]);
  }
}
