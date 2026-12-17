import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/models.dart';

class BudgetSummary {
  const BudgetSummary({
    required this.activeBudget,
    required this.spentInPeriod,
    required this.remaining,
    required this.avgDailySpend,
    required this.weeklySpend,
    required this.isExceeded,
    required this.isNearLimit,
  });

  final Budget? activeBudget;
  final Money spentInPeriod;
  final Money remaining;
  final Money avgDailySpend;
  final Money weeklySpend;
  final bool isExceeded;
  final bool isNearLimit;
}

class BudgetRepository {
  BudgetRepository(this._db);
  final AppDatabase _db;

  Future<Budget?> getActiveBudget() async {
    final rows = await _db.db.query(
      'budgets',
      where: 'is_active = 1',
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Budget.fromMap(rows.first);
  }

  Future<List<Budget>> getBudgetHistory() async {
    final rows = await _db.db.query('budgets', orderBy: 'id DESC');
    return rows.map(Budget.fromMap).toList();
  }

  Future<int> setBudget(Budget b) async {
    return _db.db.transaction((txn) async {
      await txn.update('budgets', {'is_active': 0}, where: 'is_active = 1');
      if (b.id != null) {
        await txn.update('budgets', b.toMap(), where: 'id = ?', whereArgs: [b.id]);
        return b.id!;
      }
      return txn.insert('budgets', b.toMap());
    });
  }

  Future<List<Expense>> getExpenses({String? fromIso, String? toIso}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (fromIso != null) {
      where.add('spent_at >= ?');
      args.add(fromIso);
    }
    if (toIso != null) {
      where.add('spent_at <= ?');
      args.add(toIso);
    }
    final rows = await _db.db.query(
      'expenses',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'spent_at DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> saveExpense(Expense e) async {
    if (e.id == null) {
      return _db.db.insert('expenses', e.toMap());
    }
    return _db.db.update('expenses', e.toMap(), where: 'id = ?', whereArgs: [e.id]);
  }

  /// Puts a deleted expense back with its original id.
  Future<void> restoreExpense(Expense e) async {
    await _db.db.insert('expenses', e.toMap());
  }

  Future<void> deleteExpense(int id) async {
    await _db.db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<BudgetSummary> getSummary([DateTime? now]) async {
    final ref = now ?? DateTime.now();
    final active = await getActiveBudget();

    DateTime periodStart;
    if (active != null) {
      final parsed = DateTime.tryParse(active.startDate);
      periodStart = parsed ?? DateTime(ref.year, ref.month, ref.day);
      if (active.period == 'daily') {
        periodStart = DateTime(ref.year, ref.month, ref.day);
      } else if (active.period == 'weekly') {
        periodStart = DateTime(ref.year, ref.month, ref.day).subtract(const Duration(days: 6));
      } else {
        periodStart = DateTime(ref.year, ref.month, 1);
      }
    } else {
      periodStart = DateTime(ref.year, ref.month, 1);
    }

    final startStr = periodStart.toIso8601String().substring(0, 10);
    final periodExpenses = await getExpenses(fromIso: startStr);
    final spent = periodExpenses.fold<Money>(Money.zero, (sum, e) => sum + e.amount);

    final weekStart = DateTime(ref.year, ref.month, ref.day)
        .subtract(const Duration(days: 6))
        .toIso8601String()
        .substring(0, 10);
    final weekExpenses = await getExpenses(fromIso: weekStart);
    final weeklySpend = weekExpenses.fold<Money>(Money.zero, (sum, e) => sum + e.amount);

    final daysElapsed = (ref.difference(periodStart).inDays + 1).clamp(1, 365);
    final avgDaily = Money((spent.minor / daysElapsed).round());

    final remaining = active == null ? Money.zero : active.amount - spent;
    final isExceeded = active != null && spent.minor > active.amount.minor;
    final isNear = active != null && !isExceeded && active.amount.minor > 0 && spent.minor >= (active.amount.minor * 0.85).round();

    return BudgetSummary(
      activeBudget: active,
      spentInPeriod: spent,
      remaining: remaining,
      avgDailySpend: avgDaily,
      weeklySpend: weeklySpend,
      isExceeded: isExceeded,
      isNearLimit: isNear,
    );
  }

  Future<List<({String day, Money total})>> getDailySpendLast7Days([DateTime? now]) async {
    final ref = now ?? DateTime.now();
    final from = DateTime(ref.year, ref.month, ref.day).subtract(const Duration(days: 6));
    final rows = await _db.db.rawQuery(
      '''SELECT substr(spent_at, 1, 10) as day, SUM(amount) as total
         FROM expenses
         WHERE spent_at >= ?
         GROUP BY substr(spent_at, 1, 10)
         ORDER BY day ASC''',
      [from.toIso8601String().substring(0, 10)],
    );
    final map = <String, Money>{
      for (final r in rows) r['day'] as String: Money((r['total'] as int?) ?? 0),
    };
    return List.generate(7, (i) {
      final d = from.add(Duration(days: i)).toIso8601String().substring(0, 10);
      return (day: d, total: map[d] ?? Money.zero);
    });
  }

  Future<List<({String name, int count, Money total})>> getTopPurchasedProducts() async {
    final rows = await _db.db.rawQuery('''
      SELECT name, COUNT(*) as cnt, SUM(line_total) as total
      FROM purchase_items
      GROUP BY name
      ORDER BY cnt DESC, total DESC
      LIMIT 5
    ''');
    return rows
        .map((r) => (
              name: r['name'] as String,
              count: (r['cnt'] as int?) ?? 0,
              total: Money((r['total'] as int?) ?? 0),
            ))
        .toList();
  }
}
