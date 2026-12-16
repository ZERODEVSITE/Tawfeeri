import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/budget_repository.dart';
import 'package:tawfeeri/inventory_repository.dart';
import 'package:tawfeeri/recipe_repository.dart';
import 'package:tawfeeri/store_product_repository.dart';
import 'package:tawfeeri/backup_service.dart';
import 'package:tawfeeri/ocr_service.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/recommendation_engine.dart';
import 'package:tawfeeri/shopping_list_generator.dart';

void main() {
  sqfliteFfiInit();

  test('Seed data: distinct, complete and consistent recipes', () {
    final list = (jsonDecode(File('assets/recipes.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
    final products = (jsonDecode(File('assets/products.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
    final productByCode = {for (final p in products) p['code'] as String: p};
    expect(productByCode.length, products.length, reason: 'product codes must be unique');
    expect(products.map((p) => p['name_ar']).toSet().length, products.length, reason: 'product Arabic names must be unique');

    expect(list.length, greaterThanOrEqualTo(200));
    expect(list.map((r) => r['code']).toSet().length, list.length);
    expect(list.map((r) => r['name_ar']).toSet().length, list.length);
    expect(list.map((r) => r['name_en']).toSet().length, list.length);
    expect(list.where((r) => r['cuisine'] == 'egyptian_arab'), isNotEmpty);
    expect(list.where((r) => r['cuisine'] == 'western_world'), isNotEmpty);

    const categories = {'breakfast', 'lunch', 'dinner', 'soup', 'seafood', 'side', 'bakery', 'dessert', 'drink', 'snack'};
    for (final c in categories) {
      expect(list.where((r) => r['category'] == c), isNotEmpty, reason: 'no recipes in category $c');
    }
    for (final r in list) {
      final code = r['code'];
      expect(categories.contains(r['category']), isTrue, reason: '$code category');
      expect(['egyptian_arab', 'western_world'].contains(r['cuisine']), isTrue, reason: '$code cuisine');
      final ings = (r['ingredients'] as List).cast<Map<String, dynamic>>();
      final steps = (r['steps'] as List).cast<Map<String, dynamic>>();
      expect(ings, isNotEmpty, reason: '$code ingredients');
      expect(steps.length, greaterThanOrEqualTo(3), reason: '$code steps');
      for (var i = 0; i < steps.length; i++) {
        expect(steps[i]['step_no'], i + 1, reason: '$code step numbering');
        expect((steps[i]['text_ar'] as String).trim(), isNotEmpty);
        expect((steps[i]['text_en'] as String).trim(), isNotEmpty);
      }
      for (final ing in ings) {
        final product = productByCode[ing['product_code']];
        expect(product, isNotNull, reason: '$code uses unknown product ${ing['product_code']}');
        expect(ing['unit'], product!['unit'], reason: '$code unit mismatch for ${ing['product_code']}');
        expect((ing['quantity'] as num) > 0, isTrue, reason: '$code quantity');
      }
    }
  });

  test('Database, Budget, Recommendation, Shopping List, Inventory Deduction, OCR & Backup', () async {
    final rawDb = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    final appDb = await AppDatabase.forTesting(rawDb);

    await appDb.seedFromJsonStrings(
      categoriesJson: File('assets/categories.json').readAsStringSync(),
      productsJson: File('assets/products.json').readAsStringSync(),
      recipesJson: File('assets/recipes.json').readAsStringSync(),
    );

    final recipeRepo = RecipeRepository(appDb);
    final invRepo = InventoryRepository(appDb);
    final budgetRepo = BudgetRepository(appDb);
    final storeRepo = StoreProductRepository(appDb);
    final backupSvc = BackupService(appDb);

    final expectedCount = (jsonDecode(File('assets/recipes.json').readAsStringSync()) as List).length;
    final recipes = await recipeRepo.getRecipes();
    expect(recipes.length, expectedCount);

    // Budget edge cases: zero & normal budget
    await budgetRepo.setBudget(
      Budget(period: 'weekly', amount: Money.zero, startDate: DateTime.now().toIso8601String().substring(0, 10)),
    );
    var sum = await budgetRepo.getSummary();
    expect(sum.remaining, Money.zero);

    await budgetRepo.setBudget(
      Budget(period: 'weekly', amount: Money.fromMajor(1000), startDate: DateTime.now().toIso8601String().substring(0, 10)),
    );
    await budgetRepo.saveExpense(
      Expense(amount: Money.fromMajor(250), spentAt: DateTime.now().toUtc().toIso8601String(), note: 'Test'),
    );
    sum = await budgetRepo.getSummary();
    expect(sum.spentInPeriod, Money.fromMajor(250));
    expect(sum.remaining, Money.fromMajor(750));

    // Inventory & Deduction
    final prods = await storeRepo.getProducts(query: 'Rice');
    expect(prods, isNotEmpty);
    final rice = prods.first;
    await invRepo.save(InventoryItem(productId: rice.id, name: rice.nameEn, quantity: 2.0, unit: Unit.kg));

    final detail = await recipeRepo.getRecipeDetail(recipes.first.id!);
    expect(detail, isNotNull);

    // Shopping list generator deducts inventory
    final generator = ShoppingListGenerator(storeRepo);
    final needs = await generator.generateFromRecipes(
      plannedRecipes: [(recipe: detail!, servings: detail.servings)],
      inventory: await invRepo.getAll(),
      lang: 'en',
    );
    expect(needs.any((n) => n.productId == rice.id), isFalse);

    // Recommendation engine
    const engine = RecommendationEngine();
    final plan = engine.generatePlan(
      allRecipes: recipes,
      inventory: await invRepo.getAll(),
      householdServings: 4,
      daysCount: 2,
      startDateIso: '2026-12-13',
      lang: 'ar',
      totalPeriodBudget: Money.fromMajor(500),
    );
    expect(plan.length, 6);

    // OCR pure parser & fallback
    final ocr = OcrService();
    final parsed = ocr.parseRawText('Milk 42.00\nBread 10.00\nTotal 52.00');
    expect(parsed.succeeded, isTrue);
    expect(parsed.detectedTotal, Money.fromMajor(52));
    expect(ocr.parseRawText('unreadable').succeeded, isFalse);

    // Backup & Restore round-trip
    final jsonBackup = await backupSvc.exportFullBackupJson();
    await budgetRepo.saveExpense(Expense(amount: Money.fromMajor(999), spentAt: DateTime.now().toUtc().toIso8601String()));
    await backupSvc.importFullBackupJson(jsonBackup);
    final restoredSum = await budgetRepo.getSummary();
    expect(restoredSum.spentInPeriod, Money.fromMajor(250));

    await rawDb.close();
  });
}
