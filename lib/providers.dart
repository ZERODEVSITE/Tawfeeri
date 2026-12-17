import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/allergy.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/budget_repository.dart';
import 'package:tawfeeri/household_repository.dart';
import 'package:tawfeeri/inventory_repository.dart';
import 'package:tawfeeri/meal_plan_repository.dart';
import 'package:tawfeeri/notification_repository.dart';
import 'package:tawfeeri/recipe_repository.dart';
import 'package:tawfeeri/settings_repository.dart';
import 'package:tawfeeri/shopping_repository.dart';
import 'package:tawfeeri/store_product_repository.dart';
import 'package:tawfeeri/backup_service.dart';
import 'package:tawfeeri/ocr_service.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/recommendation_engine.dart';
import 'package:tawfeeri/shopping_list_generator.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('databaseProvider must be overridden in main()');
});

final settingsRepoProvider = Provider<SettingsRepository>((_) => SettingsRepository());

class SettingsController extends StateNotifier<AppSettings> {
  SettingsController(this._repo, AppSettings initial) : super(initial);
  final SettingsRepository _repo;

  Future<void> setLocale(String code) async {
    state = state.copyWith(localeCode: code);
    await _repo.save(state);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _repo.save(state);
  }

  Future<void> setUserName(String name) async {
    state = state.copyWith(userName: name.trim());
    await _repo.save(state);
  }

  Future<void> setAvatarPath(String path) async {
    state = state.copyWith(avatarPath: path);
    await _repo.save(state);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingDone: true);
    await _repo.save(state);
  }

  Future<void> setRamadanMode(bool on) async {
    state = state.copyWith(ramadanMode: on);
    await _repo.save(state);
  }

  Future<void> setRamadanPlan({String? start, int? budgetMinor}) async {
    state = state.copyWith(ramadanStart: start, ramadanBudgetMinor: budgetMinor);
    await _repo.save(state);
  }

  Future<void> updateNotifications({
    bool? mealPlan,
    bool? expiry,
    bool? lowStock,
    bool? budget,
    bool? shopping,
  }) async {
    state = state.copyWith(
      notifMealPlan: mealPlan,
      notifExpiry: expiry,
      notifLowStock: lowStock,
      notifBudget: budget,
      notifShopping: shopping,
    );
    await _repo.save(state);
  }
}

final settingsControllerProvider = StateNotifierProvider<SettingsController, AppSettings>((ref) {
  throw UnimplementedError('settingsControllerProvider must be overridden in main()');
});

// Repositories
final householdRepoProvider = Provider((ref) => HouseholdRepository(ref.watch(databaseProvider)));
final budgetRepoProvider = Provider((ref) => BudgetRepository(ref.watch(databaseProvider)));
final inventoryRepoProvider = Provider((ref) => InventoryRepository(ref.watch(databaseProvider)));
final storeProductRepoProvider = Provider((ref) => StoreProductRepository(ref.watch(databaseProvider)));
final recipeRepoProvider = Provider((ref) => RecipeRepository(ref.watch(databaseProvider)));
final mealPlanRepoProvider = Provider((ref) => MealPlanRepository(ref.watch(databaseProvider)));
final shoppingRepoProvider = Provider((ref) => ShoppingRepository(ref.watch(databaseProvider)));
final notificationRepoProvider = Provider((ref) => NotificationRepository(ref.watch(databaseProvider)));

// Services
final backupServiceProvider = Provider((ref) => BackupService(ref.watch(databaseProvider)));
final ocrServiceProvider = Provider((_) => OcrService());
final recommendationEngineProvider = Provider((_) => const RecommendationEngine());
final shoppingGeneratorProvider = Provider((ref) => ShoppingListGenerator(ref.watch(storeProductRepoProvider)));

// Reactive Data Providers
final budgetSummaryProvider = FutureProvider<BudgetSummary>((ref) => ref.watch(budgetRepoProvider).getSummary());

/// Spending recorded from the first day of Ramadan until 30 days later.
final ramadanSpendProvider = FutureProvider<Money>((ref) async {
  final settings = ref.watch(settingsControllerProvider);
  final start = DateTime.tryParse(settings.ramadanStart.isEmpty ? '2027-02-08' : settings.ramadanStart);
  if (start == null) return Money.zero;
  final from = DateTime(start.year, start.month, start.day);
  final until = from.add(const Duration(days: 30));
  final expenses = await ref.watch(expensesProvider.future);
  var total = Money.zero;
  for (final e in expenses) {
    final at = DateTime.tryParse(e.spentAt);
    if (at == null || at.isBefore(from) || !at.isBefore(until)) continue;
    total = total + e.amount;
  }
  return total;
});

final dailySpendProvider = FutureProvider<List<({String day, Money total})>>((ref) => ref.watch(budgetRepoProvider).getDailySpendLast7Days());
final expensesProvider = FutureProvider<List<Expense>>((ref) => ref.watch(budgetRepoProvider).getExpenses());
final householdMembersProvider = FutureProvider<List<HouseholdMember>>((ref) => ref.watch(householdRepoProvider).getMembers());
final allergyCheckerProvider =
    FutureProvider<AllergyChecker>((ref) async => AllergyChecker.fromMembers(await ref.watch(householdMembersProvider.future)));
final inventoryListProvider = FutureProvider<List<InventoryItem>>((ref) => ref.watch(inventoryRepoProvider).getAll());
final storesProvider = FutureProvider<List<Store>>((ref) => ref.watch(storeProductRepoProvider).getStores());
final productsProvider = FutureProvider<List<Product>>((ref) => ref.watch(storeProductRepoProvider).getProducts());
final categoriesProvider = FutureProvider<List<CategoryItem>>((ref) => ref.watch(storeProductRepoProvider).getCategories());
final recipesProvider = FutureProvider<List<Recipe>>((ref) => ref.watch(recipeRepoProvider).getRecipes());
final notificationsProvider = FutureProvider<List<AppNotification>>((ref) => ref.watch(notificationRepoProvider).getAll());

final activeMealPlanProvider = FutureProvider<({MealPlan? plan, List<MealPlanItem> items})>((ref) async {
  final repo = ref.watch(mealPlanRepoProvider);
  final plan = await repo.getActivePlan();
  if (plan == null || plan.id == null) return (plan: null, items: <MealPlanItem>[]);
  final items = await repo.getItemsForPlan(plan.id!);
  return (plan: plan, items: items);
});

final activeShoppingListProvider = FutureProvider<({ShoppingList? list, List<ShoppingListItem> items})>((ref) async {
  final repo = ref.watch(shoppingRepoProvider);
  final list = await repo.getActiveList();
  if (list == null || list.id == null) return (list: null, items: <ShoppingListItem>[]);
  final items = await repo.getItems(list.id!);
  return (list: list, items: items);
});

void refreshAllData(WidgetRef ref) {
  ref.invalidate(budgetSummaryProvider);
  ref.invalidate(dailySpendProvider);
  ref.invalidate(expensesProvider);
  ref.invalidate(householdMembersProvider);
  ref.invalidate(inventoryListProvider);
  ref.invalidate(storesProvider);
  ref.invalidate(productsProvider);
  ref.invalidate(recipesProvider);
  ref.invalidate(activeMealPlanProvider);
  ref.invalidate(activeShoppingListProvider);
  ref.invalidate(notificationsProvider);
}

/// Same refresh for code that may outlive its widget (undo).
void refreshContainer(ProviderContainer container) {
  container.invalidate(budgetSummaryProvider);
  container.invalidate(dailySpendProvider);
  container.invalidate(expensesProvider);
  container.invalidate(householdMembersProvider);
  container.invalidate(inventoryListProvider);
  container.invalidate(storesProvider);
  container.invalidate(productsProvider);
  container.invalidate(recipesProvider);
  container.invalidate(activeMealPlanProvider);
  container.invalidate(activeShoppingListProvider);
  container.invalidate(notificationsProvider);
}
