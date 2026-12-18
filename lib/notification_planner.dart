import 'package:tawfeeri/models.dart';

/// One reminder to be handed to Android ahead of time.
class PlannedNotification {
  const PlannedNotification({required this.id, required this.at, required this.title, required this.body});
  final int id;
  final DateTime at;
  final String title;
  final String body;
}

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _names(Iterable<String> names, bool ar) {
  final list = names.toSet().toList();
  final shown = list.take(3).join(ar ? '، ' : ', ');
  return list.length > 3 ? '$shown +${list.length - 3}' : shown;
}

/// Builds the reminders for the next [days] days from the data as it is now.
/// Pure function: no plugin and no database, so it can be unit tested.
List<PlannedNotification> planNotifications({
  required DateTime now,
  required String lang,
  required bool mealPlan,
  required bool expiry,
  required bool lowStock,
  required bool budget,
  required bool shopping,
  List<MealPlanItem> meals = const [],
  Set<int> unsafeRecipeIds = const {},
  List<InventoryItem> inventory = const [],
  int unboughtCount = 0,
  bool budgetExceeded = false,
  bool budgetNear = false,
  int days = 14,
}) {
  final ar = lang == 'ar';
  final out = <PlannedNotification>[];

  void add(int type, DateTime date, int hour, String title, String body) {
    final at = DateTime(date.year, date.month, date.day, hour);
    if (!at.isAfter(now)) return;
    // Stable per type and calendar day, so re-planning replaces, never doubles.
    final serial = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/ 86400000;
    out.add(PlannedNotification(id: serial * 10 + type, at: at, title: title, body: body));
  }

  var askedToPlan = false;
  for (var i = 0; i < days; i++) {
    final date = DateTime(now.year, now.month, now.day + i);
    final key = _day(date);

    if (mealPlan) {
      final today = meals.where((m) => m.day == key && !m.cooked).toList();
      if (today.isNotEmpty) {
        final unsafe = today.any((m) => unsafeRecipeIds.contains(m.recipeId));
        final names = _names(today.map((m) => m.displayTitle(lang)), ar);
        final warning = !unsafe ? '' : (ar ? ' تنبيه: فيها وجبة لا تناسب حساسية مسجلة.' : ' Note: one meal conflicts with an allergy.');
        add(1, date, 9, ar ? 'وجبات النهارده' : 'Today’s meals', '$names$warning');
      } else if (!askedToPlan && !meals.any((m) => m.day.compareTo(key) >= 0)) {
        final before = out.length;
        add(1, date, 9, ar ? 'خطط وجباتك' : 'Plan your meals',
            ar ? 'لا توجد خطة وجبات للأيام القادمة.' : 'There is no meal plan for the coming days.');
        askedToPlan = out.length > before;
      }
    }

    if (expiry) {
      final soon = inventory.where((item) {
        if (item.quantity <= 0) return false;
        final exp = DateTime.tryParse(item.expiryDate ?? '');
        if (exp == null) return false;
        final left = DateTime.utc(exp.year, exp.month, exp.day)
            .difference(DateTime.utc(date.year, date.month, date.day))
            .inDays;
        return left >= 0 && left <= 3;
      }).map((item) => item.name);
      if (soon.isNotEmpty) {
        add(2, date, 11, ar ? 'تنبيه صلاحية المنتجات' : 'Expiring soon',
            ar ? 'قربت تنتهي صلاحية: ${_names(soon, ar)}' : 'Expiring: ${_names(soon, ar)}');
      }
    }

    if (lowStock && i % 3 == 0) {
      final low = inventory.where((item) => item.isLowStock).map((item) => item.name);
      if (low.isNotEmpty) {
        add(3, date, 17, ar ? 'المخزون قرب يخلص' : 'Running low', _names(low, ar));
      }
    }

    if (shopping && i % 2 == 0 && unboughtCount > 0) {
      add(4, date, 18, ar ? 'تذكير التسوق' : 'Shopping reminder',
          ar ? 'عندك $unboughtCount صنف في قائمة المشتريات.' : '$unboughtCount items are on your shopping list.');
    }

    if (budget && i == 0 && (budgetExceeded || budgetNear)) {
      add(
        5,
        date,
        20,
        ar ? 'تنبيه الميزانية' : 'Budget alert',
        budgetExceeded
            ? (ar ? 'تجاوزت ميزانية الطعام.' : 'You have exceeded your food budget.')
            : (ar ? 'اقتربت من استهلاك الميزانية.' : 'You are close to your budget limit.'),
      );
    }
  }
  return out;
}
