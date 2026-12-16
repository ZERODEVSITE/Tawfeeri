import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/ocr_service.dart';
import 'package:tawfeeri/recipe_categories.dart';
import 'package:tawfeeri/recipe_repository.dart';
import 'package:tawfeeri/recommendation_engine.dart';
import 'package:tawfeeri/text_utils.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/voice_input.dart';

void main() {
  sqfliteFfiInit();

  group('Arabic-friendly search', () {
    test('ignores hamza, ta marbuta, diacritics and Arabic digits', () {
      expect(normalizeText('أرز'), normalizeText('ارز'));
      expect(normalizeText('إسكالوب'), normalizeText('اسكالوب'));
      expect(normalizeText('مَلوخية'), normalizeText('ملوخيه'));
      expect(normalizeText('٤٥'), '45');
      expect(normalizeText('Rice'), 'rice');
    });

    test('matchesQuery needs every word to match', () {
      expect(matchesQuery('ارز فراخ', ['أرز بالفراخ', 'Chicken rice']), isTrue);
      expect(matchesQuery('ارز سمك', ['أرز بالفراخ']), isFalse);
      expect(matchesQuery('', ['anything']), isTrue);
    });
  });

  group('Recipe categories', () {
    test('map to planner meal types', () {
      expect(plannerMealTypeFor('soup'), 'dinner');
      expect(plannerMealTypeFor('seafood'), 'lunch');
      expect(plannerMealTypeFor('dessert'), 'snack');
      expect(plannerMealTypeFor('drink'), isNull);
      expect(plannerMealTypeFor('lunch'), 'lunch');
      expect(plannerMealTypeFor('something-else'), isNull);
    });

    test('recipeTags splits the tag column', () {
      expect(recipeTags('a, b,,c'), ['a', 'b', 'c']);
      expect(recipeTags(null), isEmpty);
    });
  });

  group('Voice phrase parser', () {
    test('Arabic: name, quantity, unit and price', () {
      final item = parseVoiceItem('لبن 2 لتر ب 40 جنيه');
      expect(item.name, 'لبن');
      expect(item.quantity, 2);
      expect(item.unit, Unit.l);
      expect(item.price, 40);
    });

    test('English phrase', () {
      final item = parseVoiceItem('bought 2 kg rice for 60');
      expect(item.name, 'rice');
      expect(item.quantity, 2);
      expect(item.unit, Unit.kg);
      expect(item.price, 60);
    });

    test('"كيلو ونص" means 1.5 kg and Arabic digits work', () {
      final half = parseVoiceItem('كيلو ونص طماطم');
      expect(half.quantity, 1.5);
      expect(half.unit, Unit.kg);
      expect(half.name, 'طماطم');
      final packs = parseVoiceItem('٣ علب زبادي');
      expect(packs.quantity, 3);
      expect(packs.unit, Unit.pack);
      expect(packs.name, 'زبادي');
    });
  });

  group('OCR parser (Arabic and English)', () {
    final ocr = OcrService();

    test('Arabic-Indic digits and Arabic total word', () {
      final r = ocr.parseRawText('لبن ٤٢٫٥٠\nعيش 10\nالإجمالي 52.50');
      expect(r.succeeded, isTrue);
      expect(r.items.length, 2);
      expect(r.detectedTotal, const Money(5250));
    });

    test('price printed before the product name', () {
      final r = ocr.parseRawText('15 عيش بلدي');
      expect(r.items.length, 1);
      expect(r.items.first.name, 'عيش بلدي');
      expect(r.items.first.price, const Money(1500));
    });
  });

  group('Catalogue refresh', () {
    Future<AppDatabase> open() async {
      final raw = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      return AppDatabase.forTesting(raw);
    }

    Future<void> seed(AppDatabase db) => db.seedFromJsonStrings(
          categoriesJson: File('assets/categories.json').readAsStringSync(),
          productsJson: File('assets/products.json').readAsStringSync(),
          recipesJson: File('assets/recipes.json').readAsStringSync(),
        );

    test('seeding twice is idempotent and records the content version', () async {
      final db = await open();
      await seed(db);
      final first = await RecipeRepository(db).getRecipes();
      final productCount = (await db.db.rawQuery('SELECT COUNT(*) AS c FROM products')).first['c'];
      await seed(db);
      final second = await RecipeRepository(db).getRecipes();
      final productCount2 = (await db.db.rawQuery('SELECT COUNT(*) AS c FROM products')).first['c'];
      expect(second.length, first.length);
      expect(productCount2, productCount);
      final version = await db.db.query('settings', where: 'key = ?', whereArgs: [kSeedVersionKey]);
      expect(version.first['value'], '$kSeedContentVersion');
      await db.db.close();
    });

    test('Ramadan plan uses iftar, sweets and suhoor slots', () async {
      final db = await open();
      await seed(db);
      final recipes = await RecipeRepository(db).getRecipes();
      const engine = RecommendationEngine();
      final plan = engine.generatePlan(
        allRecipes: recipes,
        inventory: const [],
        householdServings: 4,
        daysCount: 2,
        startDateIso: '2027-02-08',
        lang: 'ar',
        ramadanMode: true,
      );
      expect(plan.length, 6);
      expect(plan.map((p) => p.mealType).toSet(), {'dinner', 'snack', 'breakfast'});
      await db.db.close();
    });
  });
}
