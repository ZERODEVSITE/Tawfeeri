import 'package:flutter/material.dart';

/// A browsing category for recipes. [plannerMealType] says which meal slot the
/// weekly planner may use recipes of this category for (null = never planned
/// automatically, e.g. drinks and side dishes).
class RecipeCategoryDef {
  const RecipeCategoryDef(this.code, this.ar, this.en, this.icon, this.plannerMealType);
  final String code;
  final String ar;
  final String en;
  final IconData icon;
  final String? plannerMealType;

  String label(String lang) => lang == 'ar' ? ar : en;
}

const List<RecipeCategoryDef> kRecipeCategories = [
  RecipeCategoryDef('breakfast', 'فطار', 'Breakfast', Icons.breakfast_dining_rounded, 'breakfast'),
  RecipeCategoryDef('lunch', 'غداء', 'Main dishes', Icons.lunch_dining_rounded, 'lunch'),
  RecipeCategoryDef('dinner', 'عشاء', 'Dinner', Icons.dinner_dining_rounded, 'dinner'),
  RecipeCategoryDef('soup', 'شوربة', 'Soups', Icons.soup_kitchen_rounded, 'dinner'),
  RecipeCategoryDef('seafood', 'مأكولات بحرية', 'Seafood', Icons.set_meal_rounded, 'lunch'),
  RecipeCategoryDef('side', 'سلطات وجنبات', 'Salads & sides', Icons.eco_rounded, null),
  RecipeCategoryDef('bakery', 'معجنات وخبز', 'Bakery', Icons.bakery_dining_rounded, 'snack'),
  RecipeCategoryDef('dessert', 'حلويات', 'Desserts', Icons.cake_rounded, 'snack'),
  RecipeCategoryDef('drink', 'مشروبات', 'Drinks', Icons.local_cafe_rounded, null),
  RecipeCategoryDef('snack', 'سناكس', 'Snacks', Icons.fastfood_rounded, 'snack'),
];

/// Quick filters based on recipe tags.
class RecipeTagDef {
  const RecipeTagDef(this.tag, this.ar, this.en, this.icon);
  final String tag;
  final String ar;
  final String en;
  final IconData icon;

  String label(String lang) => lang == 'ar' ? ar : en;
}

const List<RecipeTagDef> kRecipeTagFilters = [
  RecipeTagDef('ramadan', 'رمضان', 'Ramadan', Icons.nights_stay_rounded),
  RecipeTagDef('suhoor', 'سحور', 'Suhoor', Icons.free_breakfast_rounded),
  RecipeTagDef('kids', 'للأطفال', 'Kids', Icons.child_care_rounded),
  RecipeTagDef('healthy', 'صحي', 'Healthy', Icons.spa_rounded),
  RecipeTagDef('budget', 'اقتصادي', 'Budget', Icons.savings_rounded),
  RecipeTagDef('vegetarian', 'نباتي', 'Vegetarian', Icons.eco_rounded),
  RecipeTagDef('quick', 'سريع', 'Quick', Icons.bolt_rounded),
];

const List<String> _kMealTypes = ['breakfast', 'lunch', 'dinner', 'snack'];

RecipeCategoryDef? recipeCategoryByCode(String code) {
  for (final c in kRecipeCategories) {
    if (c.code == code) return c;
  }
  return null;
}

String recipeCategoryLabel(String code, String lang) {
  final def = recipeCategoryByCode(code);
  return def == null ? code : def.label(lang);
}

/// The planner meal slot (breakfast/lunch/dinner/snack) a recipe category may
/// fill, or null when it should not be planned automatically.
String? plannerMealTypeFor(String category) {
  final def = recipeCategoryByCode(category);
  if (def != null) return def.plannerMealType;
  return _kMealTypes.contains(category) ? category : null;
}

/// Splits the comma separated `tags` column.
List<String> recipeTags(String? tags) {
  if (tags == null || tags.trim().isEmpty) return const [];
  return tags.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();
}
