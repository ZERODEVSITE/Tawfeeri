import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/budget_repository.dart';
import 'package:tawfeeri/inventory_repository.dart';
import 'package:tawfeeri/notification_repository.dart';
import 'package:tawfeeri/settings_repository.dart';

const kBackgroundDailyCheckTask = 'tawfeeri_daily_check';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == kBackgroundDailyCheckTask) {
      try {
        final db = await AppDatabase.instance();
        final settings = await SettingsRepository().load();
        final invRepo = InventoryRepository(db);
        final budgetRepo = BudgetRepository(db);
        final notifRepo = NotificationRepository(db);
        final isAr = settings.localeCode == 'ar';

        if (settings.notifExpiry) {
          final items = await invRepo.getAll();
          final expiring = items.where((i) => i.isExpiringSoon()).toList();
          if (expiring.isNotEmpty) {
            await notifRepo.add(
              type: 'expiry',
              title: isAr ? 'تنبيه صلاحية المنتجات' : 'Product Expiry Alert',
              body: isAr
                  ? 'يوجد ${expiring.length} منتجات قاربت على انتهاء الصلاحية.'
                  : '${expiring.length} items are expiring soon.',
            );
          }
        }

        if (settings.notifBudget) {
          final summary = await budgetRepo.getSummary();
          if (summary.isExceeded) {
            await notifRepo.add(
              type: 'budget',
              title: isAr ? 'تجاوز الميزانية' : 'Budget Exceeded',
              body: isAr
                  ? 'لقد تجاوزت ميزانية الطعام المحددة لهذه الفترة.'
                  : 'You have exceeded your active food budget.',
            );
          }
        }
      } catch (_) {
        // Respect OS background constraints without crashing
      }
    }
    return Future.value(true);
  });
}

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final tzName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  Future<bool> requestPermissionIfNeeded() async {
    if (!Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> showInstant({required int id, required String title, required String body}) async {
    if (!_initialized) await init();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'tawfeeri_alerts',
        'TAWFEERI Alerts',
        channelDescription: 'Budget, inventory expiry, and meal planning reminders',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    await _plugin.show(id, title, body, details);
  }

  Future<void> registerBackgroundChecks() async {
    if (!Platform.isAndroid) return;
    try {
      await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
      await Workmanager().registerPeriodicTask(
        'tawfeeri_daily_check_unique',
        kBackgroundDailyCheckTask,
        frequency: const Duration(hours: 12),
        existingWorkPolicy: ExistingWorkPolicy.keep,
      );
    } catch (_) {
      // Safe fallback if background registration is restricted by OS
    }
  }
}
