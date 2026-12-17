import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tawfeeri/allergy.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/budget_repository.dart';
import 'package:tawfeeri/household_repository.dart';
import 'package:tawfeeri/inventory_repository.dart';
import 'package:tawfeeri/meal_plan_repository.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/notification_planner.dart';
import 'package:tawfeeri/notification_repository.dart';
import 'package:tawfeeri/recipe_repository.dart';
import 'package:tawfeeri/settings_repository.dart';
import 'package:tawfeeri/shopping_repository.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

const _kLastCheckKey = 'last_alert_check';

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _scheduling = false;
  bool _again = false;

  Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: androidInit));
    _initialized = true;
  }

  Future<bool> requestPermissionIfNeeded() async {
    if (!Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Replaces every pending reminder with a fresh set for the next two weeks.
  /// Android shows them even when the app is closed.
  Future<void> reschedule(AppDatabase db) async {
    if (_scheduling) {
      _again = true; // data changed meanwhile: run once more afterwards
      return;
    }
    _scheduling = true;
    try {
      do {
        _again = false;
        await _schedule(db);
      } while (_again);
    } catch (e) {
      // Reminders are best-effort and must never break the app.
      debugPrint('Scheduling reminders failed: $e');
    } finally {
      _scheduling = false;
    }
  }

  Future<void> _schedule(AppDatabase db) async {
    if (!_initialized) await init();
    final planned = await _build(db);

    for (final pending in await _plugin.pendingNotificationRequests()) {
      await _plugin.cancel(pending.id);
    }

    for (final n in planned) {
      await _plugin.zonedSchedule(
        n.id,
        n.title,
        n.body,
        // A one-off instant, so UTC is exact whatever the phone's time zone.
        tz.TZDateTime.from(n.at.toUtc(), tz.UTC),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'tawfeeri_alerts',
            'TAWFEERI Alerts',
            channelDescription: 'Budget, inventory expiry, and meal planning reminders',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            styleInformation: BigTextStyleInformation(n.body),
          ),
        ),
        // Inexact: needs no "alarms" permission, may arrive a little late.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<List<PlannedNotification>> _build(AppDatabase db, [DateTime? at]) async {
    final settings = await SettingsRepository().load();

    final planRepo = MealPlanRepository(db);
    final plan = await planRepo.getActivePlan();
    final meals = plan?.id == null ? <MealPlanItem>[] : await planRepo.getItemsForPlan(plan!.id!);

    final checker = AllergyChecker.fromMembers(await HouseholdRepository(db).getMembers());
    final unsafe = <int>{};
    if (!checker.isEmpty) {
      for (final r in await RecipeRepository(db).getRecipes()) {
        if (!checker.isSafe(r)) unsafe.add(r.id!);
      }
    }

    final shopRepo = ShoppingRepository(db);
    final list = await shopRepo.getActiveList();
    final shopItems = list?.id == null ? <ShoppingListItem>[] : await shopRepo.getItems(list!.id!);

    final summary = await BudgetRepository(db).getSummary();

    return planNotifications(
      now: at ?? DateTime.now(),
      lang: settings.localeCode,
      mealPlan: settings.notifMealPlan,
      expiry: settings.notifExpiry,
      lowStock: settings.notifLowStock,
      budget: settings.notifBudget,
      shopping: settings.notifShopping,
      meals: meals,
      unsafeRecipeIds: unsafe,
      inventory: await InventoryRepository(db).getAll(),
      unboughtCount: shopItems.where((i) => !i.isBought).length,
      budgetExceeded: summary.isExceeded,
      budgetNear: summary.isNearLimit,
    );
  }

  /// Once a day, lists today's alerts in the in-app notification centre.
  Future<void> runDailyChecks(AppDatabase db) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = now.toIso8601String().substring(0, 10);
      if (prefs.getString(_kLastCheckKey) == today) return;
      await prefs.setString(_kLastCheckKey, today);

      final repo = NotificationRepository(db);
      // Planned as if it were midnight, so all of today's alerts are included.
      final midnight = DateTime(now.year, now.month, now.day);
      for (final n in await _build(db, midnight)) {
        if (n.at.toIso8601String().substring(0, 10) != today) continue;
        const types = {1: 'meal', 2: 'expiry', 3: 'low_stock', 4: 'shopping', 5: 'budget'};
        await repo.add(type: types[n.id % 10]!, title: n.title, body: n.body);
      }
    } catch (e) {
      debugPrint('Daily checks failed: $e');
    }
  }
}

/// Re-plans reminders whenever the app is left or reopened, so they follow the
/// latest data and notification switches.
class ReminderScheduler with WidgetsBindingObserver {
  ReminderScheduler(this._db);
  final AppDatabase _db;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      NotificationService.instance.reschedule(_db);
    } else if (state == AppLifecycleState.resumed) {
      NotificationService.instance.runDailyChecks(_db).then((_) => NotificationService.instance.reschedule(_db));
    }
  }
}
