import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/backup_service.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/invoices_screen.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// Backs up on app start or return when the chosen period has passed.
class AutoBackup with WidgetsBindingObserver {
  AutoBackup(this._db);
  final AppDatabase _db;

  static const _frequencyKey = 'auto_backup_frequency';
  static const _lastKey = 'auto_backup_last';
  static const _prefix = 'tawfeeri_auto';
  static const _keep = 10;
  static const _days = {'daily': 1, 'weekly': 7, 'monthly': 30};
  static bool _running = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) runIfDue(_db);
  }

  static Future<void> runIfDue(AppDatabase db) async {
    if (_running) return;
    _running = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final days = _days[prefs.getString(_frequencyKey)];
      if (days == null) return;
      final last = DateTime.tryParse(prefs.getString(_lastKey) ?? '');
      final now = DateTime.now();
      if (last != null) {
        final passed = DateTime(now.year, now.month, now.day)
            .difference(DateTime(last.year, last.month, last.day))
            .inDays;
        if (passed >= 0 && passed < days) return;
      }
      final json = await BackupService(db).exportFullBackupJson();
      if (await StorageService.saveBackup(json, prefix: _prefix) == null) return;
      await prefs.setString(_lastKey, now.toIso8601String());
      final old = (await StorageService.listBackups()).where((f) => f.name.startsWith(_prefix)).skip(_keep);
      for (final f in old) {
        await File(f.uri).delete();
      }
    } catch (_) {
      // A failed automatic backup must never stop the app; it retries later.
    } finally {
      _running = false;
    }
  }
}

class AutoBackupCard extends ConsumerStatefulWidget {
  const AutoBackupCard({super.key});

  @override
  ConsumerState<AutoBackupCard> createState() => _AutoBackupCardState();
}

class _AutoBackupCardState extends ConsumerState<AutoBackupCard> {
  String _frequency = 'off';
  String _last = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _frequency = prefs.getString(AutoBackup._frequencyKey) ?? 'off';
      _last = (prefs.getString(AutoBackup._lastKey) ?? '').split('.').first.replaceFirst('T', ' ');
    });
  }

  Future<void> _choose(String value) async {
    final db = ref.read(databaseProvider);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AutoBackup._frequencyKey, value);
    if (!mounted) return;
    setState(() => _frequency = value);
    if (value == 'off' || !await ensureStorageAccess(context)) return;
    await AutoBackup.runIfDue(db);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final options = {
      'off': tr(context, 'متوقف', 'Off'),
      'daily': tr(context, 'كل يوم', 'Daily'),
      'weekly': tr(context, 'كل أسبوع', 'Weekly'),
      'monthly': tr(context, 'كل شهر', 'Monthly'),
    };
    return GlassCard(
      padding: const EdgeInsets.all(Tk.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(context, 'النسخ الاحتياطي التلقائي', 'Automatic backup')),
          Wrap(
            spacing: 8,
            children: [
              for (final o in options.entries)
                ChoiceChip(label: Text(o.value), selected: _frequency == o.key, onSelected: (_) => _choose(o.key)),
            ],
          ),
          Text(
            tr(context, 'يتم عند فتح التطبيق إذا حان الموعد، ونحتفظ بآخر 10 نسخ. لا يشمل صور الفواتير.',
                'Runs when the app is opened and a backup is due. Keeps the last 10. Invoice photos are not included.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_last.isNotEmpty) Text('${tr(context, 'آخر نسخة', 'Last backup')}: $_last'),
        ],
      ),
    );
  }
}
