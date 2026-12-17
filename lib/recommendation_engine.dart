import 'package:tawfeeri/allergy.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/recipe_categories.dart';

class RecommendationWeights {
  const RecommendationWeights({
    this.budgetFit = 0.35,
    this.inventoryMatch = 0.35,
    this.preferenceFit = 0.15,
    this.varietyBonus = 0.15,
  });

  final double budgetFit;
  final double inventoryMatch;
  final double preferenceFit;
  final double varietyBonus;
}

class ScoredRecipe {
  const ScoredRecipe({
    required this.recipe,
    required this.score,
    required this.scaledCost,
    required this.availableCount,
    required this.totalIngredients,
    required this.availableIngredients,
    required this.missingIngredients,
    required this.extraCost,
    required this.reasonAr,
    required this.reasonEn,
  });

  final Recipe recipe;
  final double score;
  final Money scaledCost;
  final int availableCount;
  final int totalIngredients;
  final List<RecipeIngredient> availableIngredients;
  final List<RecipeIngredient> missingIngredients;
  final Money extraCost;
  final String reasonAr;
  final String reasonEn;

  String reason(String lang) => lang == 'ar' ? reasonAr : reasonEn;
}

class RecommendationEngine {
  const RecommendationEngine({this.weights = const RecommendationWeights()});

  final RecommendationWeights weights;

  ScoredRecipe scoreRecipe({
    required Recipe recipe,
    required List<InventoryItem> inventory,
    required int householdServings,
    Money? mealBudgetCap,
    List<FoodPreference> preferences = const [],
    Set<int> recentlyUsedIds = const {},
    Map<int, Money> productUnitPrices = const {},
  }) {
    final scale = recipe.servings <= 0 ? 1.0 : householdServings / recipe.servings;
    final scaledCost = Money((recipe.estimatedCost.minor * scale).round());

    final available = <RecipeIngredient>[];
    final missing = <RecipeIngredient>[];
    var missingCostMinor = 0;

    for (final ing in recipe.ingredients) {
      final needed = ing.quantity * scale;
      final invMatch = _findInventoryMatch(ing, inventory);
      var hasEnough = false;
      var missingQty = needed;

      if (invMatch != null) {
        final conv = Unit.convert(invMatch.quantity, invMatch.unit, ing.unit);
        if (conv != null && conv > 0) {
          if (conv >= needed) {
            hasEnough = true;
            missingQty = 0;
          } else {
            missingQty = needed - conv;
          }
        }
      }

      if (hasEnough) {
        available.add(ing);
      } else {
        missing.add(ing);
        if (ing.productId != null && productUnitPrices.containsKey(ing.productId!)) {
          final pPrice = productUnitPrices[ing.productId!]!;
          missingCostMinor += (pPrice.minor * missingQty).round();
        }
      }
    }

    final totalIng = recipe.ingredients.isEmpty ? 1 : recipe.ingredients.length;
    final invRatio = available.length / totalIng;

    double budgetScore = 0.7;
    if (mealBudgetCap != null && mealBudgetCap.minor > 0) {
      if (scaledCost.minor <= mealBudgetCap.minor) {
        budgetScore = 1.0 - (scaledCost.minor / (mealBudgetCap.minor * 2)).clamp(0.0, 0.4);
      } else {
        final over = (scaledCost.minor - mealBudgetCap.minor) / mealBudgetCap.minor;
        budgetScore = (0.5 - over).clamp(0.0, 0.5);
      }
    }

    double prefScore = 0.5;
    final lowerName = '${recipe.nameAr} ${recipe.nameEn} ${recipe.tags ?? ''}'.toLowerCase();
    for (final pref in preferences) {
      final v = pref.value.toLowerCase();
      final matchesIng = recipe.ingredients.any(
        (i) => i.nameAr.toLowerCase().contains(v) || i.nameEn.toLowerCase().contains(v),
      );
      if (pref.type == 'allergy' && (matchesIng || lowerName.contains(v))) {
        prefScore = 0.0;
        break;
      } else if ((pref.type == 'dislike' || pref.type == 'avoid_tag') && (matchesIng || lowerName.contains(v))) {
        prefScore -= 0.3;
      } else if ((pref.type == 'like' || pref.type == 'prefer_tag') && (matchesIng || lowerName.contains(v))) {
        prefScore += 0.25;
      }
    }
    prefScore = prefScore.clamp(0.0, 1.0);

    final varietyScore = recentlyUsedIds.contains(recipe.id) ? 0.1 : 1.0;

    final totalScore = (budgetScore * weights.budgetFit) +
        (invRatio * weights.inventoryMatch) +
        (prefScore * weights.preferenceFit) +
        (varietyScore * weights.varietyBonus);

    final reasonAr = _buildReasonAr(invRatio, budgetScore, mealBudgetCap);
    final reasonEn = _buildReasonEn(invRatio, budgetScore, mealBudgetCap);

    return ScoredRecipe(
      recipe: recipe,
      score: totalScore,
      scaledCost: scaledCost,
      availableCount: available.length,
      totalIngredients: recipe.ingredients.length,
      availableIngredients: available,
      missingIngredients: missing,
      extraCost: Money(missingCostMinor),
      reasonAr: reasonAr,
      reasonEn: reasonEn,
    );
  }

  String _buildReasonAr(double invRatio, double budgetScore, Money? cap) {
    if (invRatio >= 0.6 && budgetScore >= 0.6) {
      return 'اقترحنا هذه الوجبة لأن معظم مكوناتها متوفرة في منزلك، وتكلفتها التقديرية مناسبة لميزانيتك.';
    }
    if (invRatio >= 0.5) {
      return 'أكثر من نصف مكونات هذه الوجبة متوفرة في مخزون منزلك.';
    }
    if (cap != null && budgetScore >= 0.7) {
      return 'تكلفتها التقديرية اقتصادية وتناسب ميزانيتك الحالية.';
    }
    return 'خيار متنوع ومناسب لعدد أفراد أسرتك.';
  }

  String _buildReasonEn(double invRatio, double budgetScore, Money? cap) {
    if (invRatio >= 0.6 && budgetScore >= 0.6) {
      return 'Suggested because most ingredients are already at home and the estimated cost fits your budget.';
    }
    if (invRatio >= 0.5) {
      return 'More than half of the ingredients are available in your home inventory.';
    }
    if (cap != null && budgetScore >= 0.7) {
      return 'Budget-friendly option that fits within your current spending limit.';
    }
    return 'A balanced, varied choice for your household size.';
  }

  InventoryItem? _findInventoryMatch(RecipeIngredient ing, List<InventoryItem> inventory) {
    for (final item in inventory) {
      if (item.quantity <= 0) continue;
      if (ing.productId != null && item.productId == ing.productId) return item;
      if (item.name.toLowerCase() == ing.nameAr.toLowerCase() ||
          item.name.toLowerCase() == ing.nameEn.toLowerCase()) {
        return item;
      }
    }
    return null;
  }

  List<({int? recipeId, String day, String mealType, int servings, Money estCost, String reason})> generatePlan({
    required List<Recipe> allRecipes,
    required List<InventoryItem> inventory,
    required int householdServings,
    required int daysCount,
    required String startDateIso,
    required String lang,
    Money? totalPeriodBudget,
    List<FoodPreference> preferences = const [],
    bool ramadanMode = false,
  }) {
    // Allergies are a hard filter, not a score: an unsafe recipe is never
    // planned, and a slot with no safe option stays empty.
    final checker = AllergyChecker.fromPreferences(preferences);
    final safe = allRecipes.where(checker.isSafe).toList();
    if (safe.isEmpty) return const [];
    // In Ramadan the day is iftar (stored as dinner), a sweet/snack slot and
    // suhoor (stored as breakfast) instead of breakfast / lunch / dinner.
    final mealTypes = ramadanMode ? ['dinner', 'snack', 'breakfast'] : ['breakfast', 'lunch', 'dinner'];
    final totalMeals = daysCount * mealTypes.length;
    final perMealCap = (totalPeriodBudget != null && totalPeriodBudget.minor > 0)
        ? Money((totalPeriodBudget.minor / totalMeals).round())
        : null;

    final start = DateTime.tryParse(startDateIso) ?? DateTime.now();
    final recentIds = <int>{};
    final planItems = <({int? recipeId, String day, String mealType, int servings, Money estCost, String reason})>[];

    for (var d = 0; d < daysCount; d++) {
      final dayStr = start.add(Duration(days: d)).toIso8601String().substring(0, 10);
      for (final mType in mealTypes) {
        final candidates = _candidatesFor(safe, mType, ramadanMode);
        final pool = candidates.isNotEmpty ? candidates : safe;

        final scored = pool
            .map((r) => scoreRecipe(
                  recipe: r,
                  inventory: inventory,
                  householdServings: householdServings,
                  mealBudgetCap: perMealCap,
                  preferences: preferences,
                  recentlyUsedIds: recentIds,
                ))
            .toList()
          ..sort((a, b) => b.score.compareTo(a.score));

        if (scored.isEmpty) continue;
        final pick = scored.first;
        if (pick.recipe.id != null) {
          recentIds.add(pick.recipe.id!);
          if (recentIds.length > 12) {
            recentIds.remove(recentIds.first);
          }
        }
        planItems.add((
          recipeId: pick.recipe.id,
          day: dayStr,
          mealType: mType,
          servings: householdServings,
          estCost: pick.scaledCost,
          reason: pick.reason(lang),
        ));
      }
    }
    return planItems;
  }

  List<Recipe> _candidatesFor(List<Recipe> all, String mealType, bool ramadanMode) {
    if (ramadanMode) {
      final tag = switch (mealType) {
        'dinner' => 'iftar',
        'breakfast' => 'suhoor',
        _ => 'ramadan_sweet',
      };
      final special = all.where((r) {
        if (!recipeTags(r.tags).contains(tag)) return false;
        // Iftar picks a main dish (not a lone soup or side).
        if (mealType == 'dinner') {
          return r.category == 'lunch' || r.category == 'dinner' || r.category == 'seafood';
        }
        return true;
      }).toList();
      if (special.isNotEmpty) return special;
    }
    return all.where((r) => plannerMealTypeFor(r.category) == mealType).toList();
  }

  List<ScoredRecipe> suggestFromAvailable({
    required List<Recipe> recipes,
    required List<InventoryItem> availableItems,
    required int householdServings,
  }) {
    final scored = recipes
        .map((r) => scoreRecipe(
              recipe: r,
              inventory: availableItems,
              householdServings: householdServings,
            ))
        .where((s) => s.availableCount > 0)
        .toList()
      ..sort((a, b) {
        final ratioA = a.totalIngredients == 0 ? 0.0 : a.availableCount / a.totalIngredients;
        final ratioB = b.totalIngredients == 0 ? 0.0 : b.availableCount / b.totalIngredients;
        final cmp = ratioB.compareTo(ratioA);
        return cmp != 0 ? cmp : b.score.compareTo(a.score);
      });
    return scored.take(30).toList();
  }
}
