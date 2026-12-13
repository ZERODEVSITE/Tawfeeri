import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/budget_repository.dart';
import 'package:tawfeeri/inventory_repository.dart';
import 'package:tawfeeri/notification_repository.dart';
import 'package:tawfeeri/settings_repository.dart';

const _kLastCheckKey = 'last_alert_check';

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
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

  /// Runs the expiry / budget checks at most once per day when the app opens.
  /// Alerts are stored in the notifications table and shown as a system notification.
  Future<void> runDailyChecks(AppDatabase db) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().substring(0, 10);
      if (prefs.getString(_kLastCheckKey) == today) return;
      await prefs.setString(_kLastCheckKey, today);

      final settings = await SettingsRepository().load();
      final isAr = settings.localeCode == 'ar';
      final notifRepo = NotificationRepository(db);

      if (settings.notifExpiry) {
        final items = await InventoryRepository(db).getAll();
        final expiring = items.where((i) => i.isExpiringSoon()).length;
        if (expiring > 0) {
          final title = isAr ? 'تنبيه صلاحية المنتجات' : 'Product Expiry Alert';
          final body = isAr
              ? 'يوجد $expiring منتجات قاربت على انتهاء الصلاحية.'
              : '$expiring items are expiring soon.';
          await notifRepo.add(type: 'expiry', title: title, body: body);
          await showInstant(id: 1, title: title, body: body);
        }
      }

      if (settings.notifBudget) {
        final summary = await BudgetRepository(db).getSummary();
        if (summary.isExceeded) {
          final title = isAr ? 'تجاوز الميزانية' : 'Budget Exceeded';
          final body = isAr
              ? 'لقد تجاوزت ميزانية الطعام المحددة لهذه الفترة.'
              : 'You have exceeded your active food budget.';
          await notifRepo.add(type: 'budget', title: title, body: body);
          await showInstant(id: 2, title: title, body: body);
        }
      }
    } catch (_) {
      // Alerts are best-effort and must never block app start.
    }
  }
}
