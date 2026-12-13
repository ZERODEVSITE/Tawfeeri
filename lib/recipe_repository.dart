import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';

class RecipeRepository {
  RecipeRepository(this._db);
  final AppDatabase _db;

  Future<List<Recipe>> getRecipes({
    String? query,
    String? cuisine,
    String? category,
    bool favoritesOnly = false,
  }) async {
    final favRows = await _db.db.query('favorite_recipes');
    final favIds = {for (final r in favRows) r['recipe_id'] as int};

    final prodRows = await _db.db.query('products');
    final prodPrices = <int, ({Money price, Unit unit})>{};
    for (final p in prodRows) {
      if (p['default_price'] != null) {
        prodPrices[p['id'] as int] = (
          price: Money(p['default_price'] as int),
          unit: Unit.fromCode(p['unit'] as String?) ?? Unit.piece,
        );
      }
    }

    final where = <String>[];
    final args = <Object?>[];
    if (cuisine != null && cuisine.isNotEmpty && cuisine != 'all') {
      where.add('r.cuisine = ?');
      args.add(cuisine);
    }
    if (category != null && category.isNotEmpty && category != 'all') {
      where.add('r.category = ?');
      args.add(category);
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = '%${query.trim()}%';
      where.add('''(r.name_ar LIKE ? OR r.name_en LIKE ? OR EXISTS (
        SELECT 1 FROM recipe_ingredients ri
        WHERE ri.recipe_id = r.id AND (ri.name_ar LIKE ? OR ri.name_en LIKE ?)
      ))''');
      args.addAll([q, q, q, q]);
    }

    final rows = await _db.db.rawQuery('''
      SELECT r.* FROM recipes r
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY r.is_user DESC, r.id ASC
    ''', args);

    final ingRows = await _db.db.query('recipe_ingredients');
    final ingByRecipe = <int, List<RecipeIngredient>>{};
    for (final m in ingRows) {
      final ing = RecipeIngredient.fromMap(m);
      ingByRecipe.putIfAbsent(ing.recipeId, () => []).add(ing);
    }

    final results = <Recipe>[];
    for (final m in rows) {
      final id = m['id'] as int;
      final isFav = favIds.contains(id);
      if (favoritesOnly && !isFav) continue;
      final ings = ingByRecipe[id] ?? const [];
      final estCost = _estimateCost(ings, prodPrices);
      final base = Recipe.fromMap(m, isFavorite: isFav);
      results.add(Recipe(
        id: base.id,
        code: base.code,
        nameAr: base.nameAr,
        nameEn: base.nameEn,
        descriptionAr: base.descriptionAr,
        descriptionEn: base.descriptionEn,
        category: base.category,
        cuisine: base.cuisine,
        prepMinutes: base.prepMinutes,
        cookMinutes: base.cookMinutes,
        difficulty: base.difficulty,
        servings: base.servings,
        calories: base.calories,
        tags: base.tags,
        equipment: base.equipment,
        imageAsset: base.imageAsset,
        isSeed: base.isSeed,
        isUser: base.isUser,
        isFavorite: base.isFavorite,
        ingredients: ings,
        estimatedCost: estCost,
      ));
    }
    return results;
  }

  Future<Recipe?> getRecipeDetail(int id) async {
    final rows = await _db.db.query('recipes', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final fav = await _db.db.query('favorite_recipes', where: 'recipe_id = ?', whereArgs: [id]);
    final ingRows = await _db.db.query('recipe_ingredients', where: 'recipe_id = ?', whereArgs: [id]);
    final stepRows = await _db.db.query('recipe_steps', where: 'recipe_id = ?', whereArgs: [id], orderBy: 'step_no ASC');

    final prodRows = await _db.db.query('products');
    final prodPrices = <int, ({Money price, Unit unit})>{};
    for (final p in prodRows) {
      if (p['default_price'] != null) {
        prodPrices[p['id'] as int] = (
          price: Money(p['default_price'] as int),
          unit: Unit.fromCode(p['unit'] as String?) ?? Unit.piece,
        );
      }
    }

    final ings = ingRows.map(RecipeIngredient.fromMap).toList();
    final steps = stepRows.map(RecipeStep.fromMap).toList();
    final base = Recipe.fromMap(rows.first, isFavorite: fav.isNotEmpty);
    return Recipe(
      id: base.id,
      code: base.code,
      nameAr: base.nameAr,
      nameEn: base.nameEn,
      descriptionAr: base.descriptionAr,
      descriptionEn: base.descriptionEn,
      category: base.category,
      cuisine: base.cuisine,
      prepMinutes: base.prepMinutes,
      cookMinutes: base.cookMinutes,
      difficulty: base.difficulty,
      servings: base.servings,
      calories: base.calories,
      tags: base.tags,
      equipment: base.equipment,
      imageAsset: base.imageAsset,
      isSeed: base.isSeed,
      isUser: base.isUser,
      isFavorite: base.isFavorite,
      ingredients: ings,
      steps: steps,
      estimatedCost: _estimateCost(ings, prodPrices),
    );
  }

  Money _estimateCost(List<RecipeIngredient> ings, Map<int, ({Money price, Unit unit})> prodPrices) {
    var totalMinor = 0;
    for (final ing in ings) {
      if (ing.productId == null) continue;
      final p = prodPrices[ing.productId!];
      if (p == null) continue;
      final qtyInProdUnit = Unit.convert(ing.quantity, ing.unit, p.unit);
      if (qtyInProdUnit == null) continue;
      totalMinor += (p.price.minor * qtyInProdUnit).round();
    }
    return Money(totalMinor);
  }

  Future<void> toggleFavorite(int recipeId) async {
    final existing = await _db.db.query('favorite_recipes', where: 'recipe_id = ?', whereArgs: [recipeId]);
    if (existing.isEmpty) {
      await _db.db.insert('favorite_recipes', {
        'recipe_id': recipeId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    } else {
      await _db.db.delete('favorite_recipes', where: 'recipe_id = ?', whereArgs: [recipeId]);
    }
  }

  Future<int> saveRecipe({
    int? id,
    required String nameAr,
    required String nameEn,
    String? descriptionAr,
    String? descriptionEn,
    required String category,
    required String cuisine,
    required int prepMinutes,
    required int cookMinutes,
    required String difficulty,
    required int servings,
    required List<({String nameAr, String nameEn, double quantity, Unit unit, int? productId})> ingredients,
    required List<({String textAr, String textEn})> steps,
  }) async {
    return _db.db.transaction((txn) async {
      final data = {
        'name_ar': nameAr,
        'name_en': nameEn,
        'description_ar': descriptionAr,
        'description_en': descriptionEn,
        'category': category,
        'cuisine': cuisine,
        'prep_minutes': prepMinutes,
        'cook_minutes': cookMinutes,
        'difficulty': difficulty,
        'servings': servings,
        'is_seed': 0,
        'is_user': 1,
      };
      int recipeId;
      if (id == null) {
        recipeId = await txn.insert('recipes', data);
      } else {
        await txn.update('recipes', data, where: 'id = ?', whereArgs: [id]);
        recipeId = id;
        await txn.delete('recipe_ingredients', where: 'recipe_id = ?', whereArgs: [recipeId]);
        await txn.delete('recipe_steps', where: 'recipe_id = ?', whereArgs: [recipeId]);
      }

      for (final ing in ingredients) {
        await txn.insert('recipe_ingredients', {
          'recipe_id': recipeId,
          'product_id': ing.productId,
          'name_ar': ing.nameAr,
          'name_en': ing.nameEn,
          'quantity': ing.quantity,
          'unit': ing.unit.code,
          'optional': 0,
        });
      }
      for (var i = 0; i < steps.length; i++) {
        await txn.insert('recipe_steps', {
          'recipe_id': recipeId,
          'step_no': i + 1,
          'text_ar': steps[i].textAr,
          'text_en': steps[i].textEn,
        });
      }
      return recipeId;
    });
  }

  Future<void> deleteRecipe(int id) async {
    await _db.db.delete('recipes', where: 'id = ?', whereArgs: [id]);
  }
}
