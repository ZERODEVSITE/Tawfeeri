import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' show Sqflite;
import 'package:tawfeeri/account_other_screens.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/native_bridge.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/support_faq.dart';
import 'package:tawfeeri/text_utils.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';
import 'package:url_launcher/url_launcher.dart';

// ═════════════════════════════════════════════════════════════════════════
// Technical support: Telegram contact, problem report, FAQ, self-check
// ═════════════════════════════════════════════════════════════════════════

/// Everything about the support channels lives here so it can be changed in
/// one place.
class SupportConfig {
  SupportConfig._();

  static const String supportGroupUrl = 'https://t.me/TawfeeriSupport';
  static const String supportGroupHandle = '@TawfeeriSupport';
  static const String channelUrl = 'https://t.me/Tawfeeri_Community';
  static const String channelHandle = '@Tawfeeri_Community';
  static const String websiteUrl = 'https://zerodev.site';

  /// Support hours in Cairo time: from [openHour] (inclusive) to [closeHour].
  static const int openHour = 10;
  static const int closeHour = 18;

  static const String _draftKey = 'support_report_draft';
  static const String _draftStepsKey = 'support_report_draft_steps';
}

// ───────────────────────────── helpers ─────────────────────────────

/// Current wall-clock time in Cairo (Egypt observes summer time from the last
/// Friday of April to the last Thursday of October). The returned value is
/// only meant to be read through hour / weekday.
DateTime _cairoNow([DateTime? now]) {
  final utc = (now ?? DateTime.now()).toUtc();
  final standard = utc.add(const Duration(hours: 2));

  DateTime lastWeekdayOf(int year, int month, int weekday) {
    var d = DateTime.utc(year, month + 1, 0);
    while (d.weekday != weekday) {
      d = d.subtract(const Duration(days: 1));
    }
    return d;
  }

  final start = lastWeekdayOf(standard.year, 4, DateTime.friday);
  final end = lastWeekdayOf(standard.year, 10, DateTime.thursday);
  final day = DateTime.utc(standard.year, standard.month, standard.day);
  final summer = !day.isBefore(start) && !day.isAfter(end);
  return utc.add(Duration(hours: summer ? 3 : 2));
}

bool _supportIsOpen() {
  final h = _cairoNow().hour;
  return h >= SupportConfig.openHour && h < SupportConfig.closeHour;
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 5)));
}

/// Opens [url] outside the app. When nothing can open it the link is copied
/// so the person can paste it into a browser.
Future<void> _openLink(BuildContext context, String url) async {
  var opened = false;
  try {
    opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      _toast(context, tr(context, 'تعذّر فتح الرابط، تم نسخه لتفتحه من المتصفح', 'Could not open the link; it was copied so you can open it in a browser'));
    }
  }
}

Future<void> _copy(BuildContext context, String text, {String? message}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    _toast(context, message ?? tr(context, 'تم النسخ', 'Copied'));
  }
}

// ───────────────────────────── app & device info ─────────────────────────────

class _AppInfo {
  const _AppInfo({
    required this.version,
    required this.build,
    required this.device,
    required this.android,
    required this.sdk,
  });

  final String version;
  final String build;
  final String device;
  final String android;
  final int sdk;

  static Future<_AppInfo>? _cache;
  static Future<_AppInfo> load() => _cache ??= _load();

  static Future<_AppInfo> _load() async {
    var version = '-';
    var build = '-';
    var device = '-';
    var android = '-';
    var sdk = 0;
    try {
      final p = await PackageInfo.fromPlatform();
      version = p.version;
      build = p.buildNumber;
    } catch (_) {}
    try {
      if (Platform.isAndroid) {
        final a = await DeviceInfoPlugin().androidInfo;
        device = '${a.manufacturer} ${a.model}'.trim();
        android = a.version.release;
        sdk = a.version.sdkInt;
      }
    } catch (_) {}
    return _AppInfo(version: version, build: build, device: device, android: android, sdk: sdk);
  }

  String get androidLabel => sdk > 0 ? '$android (API $sdk)' : android;
}

// ───────────────────────────── self check ─────────────────────────────

enum _Level { ok, warn, fail }

class _Check {
  const _Check({
    required this.level,
    required this.titleAr,
    required this.titleEn,
    required this.detailAr,
    required this.detailEn,
    this.action,
  });

  final _Level level;
  final String titleAr;
  final String titleEn;
  final String detailAr;
  final String detailEn;

  /// Optional fix the row can offer: 'storage'.
  final String? action;
}

Future<List<_Check>> _runChecks(AppDatabase database) async {
  final out = <_Check>[];

  // 1) Database integrity.
  try {
    final rows = await database.db.rawQuery('PRAGMA quick_check');
    final value = rows.isEmpty ? '' : '${rows.first.values.first}';
    final healthy = value.toLowerCase() == 'ok';
    out.add(_Check(
      level: healthy ? _Level.ok : _Level.fail,
      titleAr: 'قاعدة البيانات',
      titleEn: 'Database',
      detailAr: healthy ? 'سليمة وتعمل بشكل طبيعي' : 'فيها مشكلة، اعمل نسخة احتياطية وبلّغنا',
      detailEn: healthy ? 'Healthy and working normally' : 'Has a problem; make a backup and report it to us',
    ));
  } catch (_) {
    out.add(const _Check(
      level: _Level.fail,
      titleAr: 'قاعدة البيانات',
      titleEn: 'Database',
      detailAr: 'تعذّر فحصها، بلّغنا بالمشكلة',
      detailEn: 'Could not be checked; please report it',
    ));
  }

  // 2) Built-in catalogue.
  try {
    final recipes = Sqflite.firstIntValue(await database.db.rawQuery('SELECT COUNT(*) FROM recipes')) ?? 0;
    final products = Sqflite.firstIntValue(await database.db.rawQuery('SELECT COUNT(*) FROM products')) ?? 0;
    final healthy = recipes > 0 && products > 0;
    out.add(_Check(
      level: healthy ? _Level.ok : _Level.warn,
      titleAr: 'الوصفات والمنتجات',
      titleEn: 'Recipes and products',
      detailAr: healthy ? '$recipes وصفة و$products منتج' : 'المكتبة فاضية أو ناقصة',
      detailEn: healthy ? '$recipes recipes and $products products' : 'The library is empty or incomplete',
    ));
  } catch (_) {
    out.add(const _Check(
      level: _Level.warn,
      titleAr: 'الوصفات والمنتجات',
      titleEn: 'Recipes and products',
      detailAr: 'تعذّر الفحص',
      detailEn: 'Could not be checked',
    ));
  }

  // 3) Storage access.
  String? root;
  try {
    root = await NativeBridge.storageRoot();
  } catch (_) {
    root = null;
  }
  out.add(_Check(
    level: root != null ? _Level.ok : _Level.warn,
    titleAr: 'الوصول لمجلد Tawfeeri APP',
    titleEn: 'Access to the Tawfeeri APP folder',
    detailAr: root != null ? 'مسموح، النسخ والصور تُحفظ في المجلد' : 'غير مسموح، النسخ في المجلد وصور الفواتير مش هتتحفظ',
    detailEn: root != null ? 'Allowed; backups and photos are saved to the folder' : 'Not allowed; folder backups and invoice photos cannot be saved',
    action: root != null ? null : 'storage',
  ));

  // 4) Latest backup.
  try {
    final backups = await StorageService.listBackups();
    if (backups.isEmpty) {
      out.add(const _Check(
        level: _Level.warn,
        titleAr: 'النسخ الاحتياطي',
        titleEn: 'Backup',
        detailAr: 'مفيش نسخة احتياطية في المجلد، يُفضّل تعمل واحدة',
        detailEn: 'No backup found in the folder; we recommend making one',
      ));
    } else {
      var newest = backups.first.modified;
      for (final f in backups) {
        if (f.modified.isAfter(newest)) newest = f.modified;
      }
      final days = DateTime.now().difference(newest).inDays;
      final recent = days <= 30;
      out.add(_Check(
        level: recent ? _Level.ok : _Level.warn,
        titleAr: 'النسخ الاحتياطي',
        titleEn: 'Backup',
        detailAr: days <= 0 ? 'آخر نسخة: النهارده' : 'آخر نسخة من $days يوم',
        detailEn: days <= 0 ? 'Last backup: today' : 'Last backup: $days days ago',
      ));
    }
  } catch (_) {
    out.add(const _Check(
      level: _Level.warn,
      titleAr: 'النسخ الاحتياطي',
      titleEn: 'Backup',
      detailAr: 'تعذّر قراءة مجلد النسخ',
      detailEn: 'Could not read the backups folder',
    ));
  }

  // 5) Automatic backup setting.
  try {
    final prefs = await SharedPreferences.getInstance();
    final f = prefs.getString('auto_backup_frequency') ?? 'off';
    const labelsAr = {'daily': 'كل يوم', 'weekly': 'كل أسبوع', 'monthly': 'كل شهر'};
    const labelsEn = {'daily': 'daily', 'weekly': 'weekly', 'monthly': 'monthly'};
    final on = labelsAr.containsKey(f);
    out.add(_Check(
      level: on ? _Level.ok : _Level.warn,
      titleAr: 'النسخ التلقائي',
      titleEn: 'Automatic backup',
      detailAr: on ? 'مفعّل (${labelsAr[f]})' : 'متوقف، فعّله من صفحة النسخ الاحتياطي',
      detailEn: on ? 'On (${labelsEn[f]})' : 'Off; turn it on from the Backup page',
    ));
  } catch (_) {}

  // 6) Notifications.
  try {
    final android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final enabled = await android?.areNotificationsEnabled();
    if (enabled != null) {
      out.add(_Check(
        level: enabled ? _Level.ok : _Level.warn,
        titleAr: 'الإشعارات',
        titleEn: 'Notifications',
        detailAr: enabled ? 'مفعّلة للتطبيق' : 'مقفولة من إعدادات الأندرويد، فعّلها عشان توصلك التنبيهات',
        detailEn: enabled ? 'Enabled for the app' : 'Turned off in Android settings; enable them to receive reminders',
      ));
    }
  } catch (_) {}

  return out;
}

String _checksToText(List<_Check> checks, bool ar) {
  final b = StringBuffer();
  for (final c in checks) {
    final icon = switch (c.level) {
      _Level.ok => ar ? '[سليم]' : '[OK]',
      _Level.warn => ar ? '[تنبيه]' : '[WARN]',
      _Level.fail => ar ? '[خطأ]' : '[FAIL]',
    };
    b.writeln('$icon ${ar ? c.titleAr : c.titleEn}: ${ar ? c.detailAr : c.detailEn}');
  }
  return b.toString().trimRight();
}

// ═══════════════════════════════ Support screen ═══════════════════════════════

class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  final TextEditingController _search = TextEditingController();
  FaqCategory? _category;
  List<_Check>? _checks;
  bool _checking = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _runSelfCheck() async {
    if (_checking) return;
    setState(() => _checking = true);
    List<_Check> result;
    try {
      result = await _runChecks(ref.read(databaseProvider));
    } catch (_) {
      result = const [];
    }
    if (!mounted) return;
    setState(() {
      _checks = result;
      _checking = false;
    });
  }

  Future<void> _fix(String action) async {
    if (action == 'storage') {
      await NativeBridge.requestStorage();
      if (!mounted) return;
      _toast(context, tr(context, 'اسمح بالوصول ثم ارجع للتطبيق وأعد الفحص', 'Allow access, return to the app and run the check again'));
    }
  }

  void _openReport() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _ReportScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final query = _search.text;
    final faq = kFaqItems.where((f) {
      if (_category != null && f.category != _category) return false;
      return matchesQuery(query, [f.qAr, f.qEn, f.aAr, f.aEn]);
    }).toList();

    return AppPage(
      title: tr(context, 'الدعم الفني', 'Technical support'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          Reveal(child: _HeaderCard(isAr: isAr)),
          const SizedBox(height: Tk.s16),

          // ── Contact ──
          AppSection(tr(context, 'تواصل معنا', 'Contact us')),
          _LinkTile(
            icon: Icons.support_agent_rounded,
            title: tr(context, 'مجموعة الدعم على تليجرام', 'Support group on Telegram'),
            subtitle: '${SupportConfig.supportGroupHandle}  •  ${tr(context, 'اكتب مشكلتك وهنرد عليك', 'write your problem and we will reply')}',
            url: SupportConfig.supportGroupUrl,
            highlight: true,
          ),
          const SizedBox(height: 10),
          _LinkTile(
            icon: Icons.campaign_rounded,
            title: tr(context, 'قناة التحديثات والأخبار', 'Updates and news channel'),
            subtitle: '${SupportConfig.channelHandle}  •  ${tr(context, 'جديد التطبيق أولاً بأول', 'what is new in the app')}',
            url: SupportConfig.channelUrl,
          ),
          const SizedBox(height: 10),
          _LinkTile(
            icon: LucideIcons.globe,
            title: tr(context, 'الموقع الإلكتروني', 'Website'),
            subtitle: SupportConfig.websiteUrl,
            url: SupportConfig.websiteUrl,
          ),
          const SizedBox(height: Tk.s16),

          // ── Report ──
          AppSection(tr(context, 'بلّغ أو اقترح', 'Report or suggest')),
          AppCard(
            glow: true,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconBadge(icon: Icons.bug_report_rounded, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr(context, 'بلّغ عن مشكلة أو اقترح ميزة', 'Report a problem or suggest a feature'),
                        style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  tr(
                    context,
                    'اكتب التفاصيل وهنجهّز لك بلاغاً كاملاً فيه معلومات جهازك ونسخة التطبيق، وتبعته لمجموعة الدعم بضغطة واحدة. مفيش أي بيانات شخصية أو مالية بتتضاف.',
                    'Write the details and we prepare a full report with your device and app version, ready to send to the support group in one tap. No personal or financial data is added.',
                  ),
                  style: context.tt.bodyMedium?.copyWith(height: 1.6, color: context.sem.mutedText),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: AppPill(label: tr(context, 'اكتب البلاغ', 'Write the report'), icon: Icons.edit_note_rounded, filled: true, onTap: _openReport),
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),

          // ── FAQ ──
          AppSection(tr(context, 'الأسئلة الشائعة', 'Frequently asked questions')),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: tr(context, 'ابحث في الأسئلة...', 'Search the questions...'),
              prefixIcon: Icon(Icons.search_rounded, color: context.sem.accentText),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: AppPill(label: tr(context, 'الكل', 'All'), filled: _category == null, onTap: () => setState(() => _category = null)),
                ),
                for (final c in FaqCategory.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: AppPill(
                      icon: c.icon,
                      label: isAr ? c.ar : c.en,
                      filled: _category == c,
                      onTap: () => setState(() => _category = _category == c ? null : c),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (faq.isEmpty)
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Icon(Icons.search_off_rounded, size: 40, color: context.sem.accentText),
                  const SizedBox(height: 10),
                  Text(
                    tr(context, 'ما لقيناش إجابة مطابقة', 'No matching answer found'),
                    style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(context, 'جرّب كلمات تانية، أو اسألنا مباشرة وهنساعدك.', 'Try other words, or ask us directly and we will help.'),
                    textAlign: TextAlign.center,
                    style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText),
                  ),
                  const SizedBox(height: 12),
                  AppPill(label: tr(context, 'اكتب سؤالك', 'Write your question'), icon: Icons.edit_note_rounded, onTap: _openReport),
                ],
              ),
            )
          else
            for (final item in faq) ...[
              _FaqTile(item: item, isAr: isAr),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: Tk.s8),

          // ── Self check ──
          AppSection(tr(context, 'فحص التطبيق', 'App self-check')),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconBadge(icon: Icons.health_and_safety_rounded, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr(context, 'افحص حالة التطبيق على جهازك', 'Check the app status on your device'),
                        style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    context,
                    'يفحص قاعدة البيانات وإذن الملفات والنسخ الاحتياطية والإشعارات، ويقولك لو في حاجة محتاجة تتظبط. الفحص بيتم على جهازك فقط.',
                    'Checks the database, file access, backups and notifications and tells you if something needs fixing. The check runs on your device only.',
                  ),
                  style: context.tt.bodyMedium?.copyWith(height: 1.6, color: context.sem.mutedText),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: AppPill(
                    filled: true,
                    icon: _checking ? Icons.hourglass_top_rounded : Icons.play_arrow_rounded,
                    label: _checking ? tr(context, 'جاري الفحص...', 'Checking...') : tr(context, 'ابدأ الفحص', 'Start the check'),
                    onTap: _checking ? null : _runSelfCheck,
                  ),
                ),
                if (_checking)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ClipRRect(borderRadius: BorderRadius.circular(6), child: const LinearProgressIndicator(minHeight: 6)),
                  ),
                if (_checks != null) ...[
                  const SizedBox(height: 12),
                  if (_checks!.isEmpty)
                    Text(tr(context, 'تعذّر إجراء الفحص.', 'The check could not run.'))
                  else ...[
                    for (final c in _checks!) _CheckRow(check: c, isAr: isAr, onAction: _fix),
                    const SizedBox(height: 6),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AppPill(
                        icon: Icons.copy_rounded,
                        label: tr(context, 'نسخ النتيجة', 'Copy the result'),
                        onTap: () => _copy(context, _checksToText(_checks!, isAr)),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),

          // ── App info ──
          AppSection(tr(context, 'معلومات التطبيق والجهاز', 'App and device info')),
          const _InfoCard(),
          const SizedBox(height: Tk.s16),

          // ── Legal ──
          AppSection(tr(context, 'القانونية', 'Legal')),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.shieldCheck, size: 44),
            title: tr(context, 'سياسة الخصوصية', 'Privacy policy'),
            subtitle: tr(context, 'اعرف إزاي بنحمي بياناتك', 'Learn how your data is protected'),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyScreen()),
            ),
          ),
          const SizedBox(height: Tk.s16),
          Center(
            child: Text(
              tr(context, 'شكراً لثقتك في توفيري', 'Thank you for trusting Tawfeeri'),
              style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── header ─────────────────────────────

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.isAr});
  final bool isAr;

  Widget _pill(BuildContext context, Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final open = _supportIsOpen();
    final labelStyle = context.tt.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Tk.accent, borderRadius: BorderRadius.circular(Tk.r28)),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -18,
            bottom: -24,
            child: Icon(Icons.support_agent_rounded, size: 150, color: Colors.white.withValues(alpha: 0.15)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context, 'إحنا هنا عشان نساعدك', 'We are here to help'),
                  style: context.tt.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.3),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 60),
                  child: Text(
                    tr(context, 'أي مشكلة أو سؤال أو اقتراح؟ ابعته لنا وهنرد عليك.', 'Any problem, question or suggestion? Send it and we will reply.'),
                    style: context.tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.94), height: 1.6),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _pill(
                      context,
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: open ? const Color(0xFF7CF2A8) : const Color(0xFFFFD166)),
                        ),
                        const SizedBox(width: 8),
                        Text(open ? tr(context, 'متاحين الآن', 'Available now') : tr(context, 'خارج مواعيد العمل', 'Outside working hours'), style: labelStyle),
                      ]),
                    ),
                    _pill(
                      context,
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.schedule_rounded, size: 16, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(tr(context, 'يوميا 10 ص – 6 م (القاهرة)', 'Daily 10 AM – 6 PM (Cairo)'), style: labelStyle),
                      ]),
                    ),
                  ],
                ),
                if (!open) ...[
                  const SizedBox(height: 10),
                  Text(
                    tr(context, 'رسالتك هتوصلنا وهنرد عليها أول ما نبدأ الشغل.', 'Your message will reach us and we will reply as soon as we start.'),
                    style: context.tt.labelMedium?.copyWith(color: Colors.white.withValues(alpha: 0.92)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── link tile ─────────────────────────────

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.url,
    this.highlight = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String url;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      glow: highlight,
      radius: 22,
      padding: const EdgeInsets.all(14),
      onTap: () => _openLink(context, url),
      child: Row(
        children: [
          IconBadge(icon: icon, size: 50),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900, height: 1.3)),
                const SizedBox(height: 3),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.45)),
              ],
            ),
          ),
          IconButton(
            tooltip: tr(context, 'نسخ الرابط', 'Copy link'),
            icon: const Icon(Icons.copy_rounded, size: 20),
            onPressed: () => _copy(context, url),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: highlight ? Tk.accent : context.sem.raised, borderRadius: BorderRadius.circular(14)),
            child: Icon(Icons.open_in_new_rounded, size: 20, color: highlight ? Colors.white : context.sem.accentText),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── FAQ tile ─────────────────────────────

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.item, required this.isAr});
  final FaqItem item;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 20,
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: IconBadge(icon: item.category.icon, size: 40),
          title: Text(
            isAr ? item.qAr : item.qEn,
            style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.4),
          ),
          children: [
            Text(
              isAr ? item.aAr : item.aEn,
              style: context.tt.bodyMedium?.copyWith(height: 1.75),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── self-check row ─────────────────────────────

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check, required this.isAr, required this.onAction});
  final _Check check;
  final bool isAr;
  final Future<void> Function(String action) onAction;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (check.level) {
      _Level.ok => (Icons.check_circle_rounded, context.sem.success),
      _Level.warn => (Icons.warning_amber_rounded, context.sem.warning),
      _Level.fail => (Icons.error_rounded, context.sem.danger),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? check.titleAr : check.titleEn, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(isAr ? check.detailAr : check.detailEn, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.5)),
                if (check.action != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: AppPill(label: tr(context, 'منح الإذن', 'Grant access'), icon: Icons.lock_open_rounded, filled: true, onTap: () => onAction(check.action!)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── app info card ─────────────────────────────

class _InfoCard extends StatelessWidget {
  const _InfoCard();

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode == 'ar' ? 'العربية' : 'English';
    return FutureBuilder<_AppInfo>(
      future: _AppInfo.load(),
      builder: (context, snap) {
        final info = snap.data;
        Widget row(IconData icon, String label, String value, {bool last = false}) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 20, color: context.sem.accentText),
                      const SizedBox(width: 10),
                      SizedBox(width: 84, child: Text(label, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText))),
                      Expanded(child: Text(value, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.4))),
                    ],
                  ),
                ),
                if (!last) Container(height: 1, color: context.sem.softBorder),
              ],
            );
        final loading = tr(context, 'جاري التحميل...', 'Loading...');
        return AppCard(
          radius: 22,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              row(Icons.apps_rounded, tr(context, 'التطبيق', 'App'), info == null ? loading : '${info.version} (${info.build})'),
              row(Icons.smartphone_rounded, tr(context, 'الجهاز', 'Device'), info?.device ?? loading),
              row(Icons.android_rounded, tr(context, 'أندرويد', 'Android'), info?.androidLabel ?? loading),
              row(Icons.language_rounded, tr(context, 'اللغة', 'Language'), lang, last: true),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppPill(
                  icon: Icons.copy_rounded,
                  label: tr(context, 'نسخ المعلومات', 'Copy the info'),
                  onTap: info == null
                      ? null
                      : () => _copy(
                            context,
                            'Tawfeeri ${info.version} (${info.build})\n${info.device}\nAndroid ${info.androidLabel}\n$lang',
                          ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════ Report screen ═══════════════════════════════

enum _ReportType {
  problem('مشكلة', 'Problem', '#مشكلة', Icons.bug_report_rounded),
  suggestion('اقتراح', 'Suggestion', '#اقتراح', Icons.lightbulb_rounded),
  question('سؤال', 'Question', '#سؤال', Icons.help_rounded);

  const _ReportType(this.ar, this.en, this.tag, this.icon);
  final String ar;
  final String en;
  final String tag;
  final IconData icon;
}

enum _ReportArea {
  budget('الميزانية', 'Budget'),
  invoices('الفواتير', 'Invoices'),
  inventory('المخزن', 'Inventory'),
  shopping('التسوق', 'Shopping'),
  meals('الوجبات', 'Meals'),
  recipes('الوصفات', 'Recipes'),
  household('الأسرة والحساسية', 'Household & allergies'),
  notifications('الإشعارات', 'Notifications'),
  backup('النسخ الاحتياطي', 'Backup'),
  voice('الإدخال الصوتي', 'Voice input'),
  design('الشكل والتصميم', 'Look & design'),
  other('أخرى', 'Other');

  const _ReportArea(this.ar, this.en);
  final String ar;
  final String en;
}

class _ReportScreen extends ConsumerStatefulWidget {
  const _ReportScreen();

  @override
  ConsumerState<_ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<_ReportScreen> {
  static const int _minLength = 10;

  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _steps = TextEditingController();

  _ReportType _type = _ReportType.problem;
  _ReportArea _area = _ReportArea.other;
  bool _includeDevice = true;
  bool _includeCheck = false;
  bool _busy = false;
  bool _showPreview = false;
  _AppInfo? _info;

  @override
  void initState() {
    super.initState();
    _AppInfo.load().then((v) {
      if (mounted) setState(() => _info = v);
    });
    _restoreDraft();
  }

  @override
  void dispose() {
    _description.dispose();
    _steps.dispose();
    super.dispose();
  }

  Future<void> _restoreDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final d = prefs.getString(SupportConfig._draftKey) ?? '';
      final s = prefs.getString(SupportConfig._draftStepsKey) ?? '';
      if (!mounted) return;
      if (_description.text.isEmpty) _description.text = d;
      if (_steps.text.isEmpty) _steps.text = s;
      if (d.isNotEmpty || s.isNotEmpty) setState(() {});
    } catch (_) {}
  }

  Future<void> _saveDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(SupportConfig._draftKey, _description.text);
      await prefs.setString(SupportConfig._draftStepsKey, _steps.text);
    } catch (_) {}
  }

  Future<void> _clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(SupportConfig._draftKey);
      await prefs.remove(SupportConfig._draftStepsKey);
    } catch (_) {}
  }

  Future<String> _compose() async {
    final settings = ref.read(settingsControllerProvider);
    final b = StringBuffer()
      ..writeln(_type.tag)
      ..writeln('────────────')
      ..writeln('القسم: ${_area.ar}')
      ..writeln()
      ..writeln('الوصف:')
      ..writeln(_description.text.trim());
    final steps = _steps.text.trim();
    if (steps.isNotEmpty) {
      b
        ..writeln()
        ..writeln('خطوات التكرار:')
        ..writeln(steps);
    }
    if (_includeDevice) {
      final info = _info ?? await _AppInfo.load();
      final theme = switch (settings.themeMode) {
        ThemeMode.light => 'فاتح',
        ThemeMode.dark => 'داكن',
        ThemeMode.system => 'حسب النظام',
      };
      b
        ..writeln()
        ..writeln('────────────')
        ..writeln('معلومات الجهاز:')
        ..writeln('• التطبيق: توفيري ${info.version} (${info.build})')
        ..writeln('• الجهاز: ${info.device}')
        ..writeln('• أندرويد: ${info.androidLabel}')
        ..writeln('• اللغة: ${settings.localeCode == 'ar' ? 'العربية' : 'English'} | المظهر: $theme');
    }
    if (_includeCheck) {
      List<_Check> checks;
      try {
        checks = await _runChecks(ref.read(databaseProvider));
      } catch (_) {
        checks = const [];
      }
      if (checks.isNotEmpty) {
        b
          ..writeln()
          ..writeln('فحص التطبيق:')
          ..writeln(_checksToText(checks, true));
      }
    }
    // The report text is always Arabic so the support team reads one format.
    return b.toString().trimRight();
  }

  bool _validate() {
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) {
      _toast(context, tr(context, 'اكتب وصفاً أوضح للمشكلة (10 حروف على الأقل)', 'Write a clearer description (at least 10 characters)'));
    }
    return ok;
  }

  Future<void> _sendToGroup() async {
    if (_busy || !_validate()) return;
    setState(() => _busy = true);
    try {
      final text = await _compose();
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      _toast(context, tr(context, 'تم نسخ البلاغ. الصقه في مجموعة الدعم وابعته', 'Report copied. Paste it in the support group and send it'));
      await _openLink(context, SupportConfig.supportGroupUrl);
      await _clearDraft();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    if (_busy || !_validate()) return;
    setState(() => _busy = true);
    try {
      final text = await _compose();
      await Share.share(text, subject: 'Tawfeeri ${_type.en}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyOnly() async {
    if (_busy || !_validate()) return;
    final text = await _compose();
    if (!mounted) return;
    await _copy(context, text, message: tr(context, 'تم نسخ البلاغ', 'Report copied'));
  }

  void _togglePreview() => setState(() => _showPreview = !_showPreview);

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return AppPage(
      title: tr(context, 'بلّغ أو اقترح', 'Report or suggest'),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
          children: [
            AppSection(tr(context, 'نوع الرسالة', 'Message type')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _ReportType.values)
                  AppPill(icon: t.icon, label: isAr ? t.ar : t.en, filled: _type == t, onTap: () => setState(() => _type = t)),
              ],
            ),
            const SizedBox(height: Tk.s16),
            AppSection(tr(context, 'متعلقة بإيه؟', 'What is it about?')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in _ReportArea.values)
                  AppPill(label: isAr ? a.ar : a.en, filled: _area == a, onTap: () => setState(() => _area = a)),
              ],
            ),
            const SizedBox(height: Tk.s16),
            GField(
              controller: _description,
              label: tr(context, 'اشرح بالتفصيل', 'Describe in detail'),
              hint: tr(context, 'إيه اللي حصل؟ وإيه اللي كنت متوقعه؟', 'What happened? What did you expect?'),
              icon: Icons.edit_note_rounded,
              maxLines: 6,
              onChanged: (_) {
                _saveDraft();
                if (_showPreview && !_includeCheck) setState(() {});
              },
              validator: (v) => (v ?? '').trim().length < _minLength
                  ? tr(context, 'اكتب 10 حروف على الأقل', 'Write at least 10 characters')
                  : null,
            ),
            if (_type == _ReportType.problem)
              GField(
                controller: _steps,
                label: tr(context, 'خطوات تكرار المشكلة (اختياري)', 'Steps to reproduce (optional)'),
                hint: tr(context, 'ضغطت على إيه وبعدين إيه؟', 'What did you tap, then what?'),
                icon: Icons.format_list_numbered_rounded,
                maxLines: 4,
                onChanged: (_) => _saveDraft(),
              ),
            AppCard(
              radius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                    title: Text(tr(context, 'إضافة معلومات الجهاز', 'Include device info'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(tr(context, 'نسخة التطبيق وموديل الهاتف ونسخة أندرويد فقط', 'App version, phone model and Android version only')),
                    value: _includeDevice,
                    onChanged: (v) => setState(() => _includeDevice = v),
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                    title: Text(tr(context, 'إضافة نتيجة فحص التطبيق', 'Include the self-check result'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(tr(context, 'حالة قاعدة البيانات والأذونات والنسخ الاحتياطي (بدون بياناتك)', 'Database, permissions and backup status (without your data)')),
                    value: _includeCheck,
                    onChanged: (v) => setState(() => _includeCheck = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Tk.s12),
            AppCard(
              radius: 20,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 20, color: context.sem.accentText),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr(
                        context,
                        'مش بنضيف اسمك ولا ميزانيتك ولا فواتيرك ولا أي بيانات شخصية. لا تكتب بيانات حساسة في وصف المشكلة، ولا ترسل ملف النسخة الاحتياطية في المجموعة.',
                        'We never add your name, budget, invoices or any personal data. Do not write sensitive data in the description, and do not send a backup file in the group.',
                      ),
                      style: context.tt.bodySmall?.copyWith(height: 1.6, color: context.sem.mutedText),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Tk.s12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppPill(
                onTap: _togglePreview,
                icon: _showPreview ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                label: _showPreview ? tr(context, 'إخفاء المعاينة', 'Hide preview') : tr(context, 'معاينة البلاغ', 'Preview the report'),
              ),
            ),
            if (_showPreview)
              FutureBuilder<String>(
                future: _compose(),
                builder: (context, snap) => AppCard(
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: SelectableText(
                    snap.data ?? '...',
                    textDirection: TextDirection.rtl,
                    style: context.tt.bodySmall?.copyWith(height: 1.7),
                  ),
                ),
              ),
            const SizedBox(height: Tk.s16),
            AppPill(
              filled: true,
              icon: _busy ? Icons.hourglass_top_rounded : Icons.send_rounded,
              label: tr(context, 'نسخ وفتح مجموعة الدعم', 'Copy and open the support group'),
              onTap: _busy ? null : _sendToGroup,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: AppPill(icon: Icons.share_rounded, label: tr(context, 'مشاركة', 'Share'), onTap: _busy ? null : _share)),
                const SizedBox(width: 8),
                Expanded(child: AppPill(icon: Icons.copy_rounded, label: tr(context, 'نسخ فقط', 'Copy only'), onTap: _busy ? null : _copyOnly)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              tr(
                context,
                'بعد الضغط على «نسخ وفتح مجموعة الدعم» الصق البلاغ في المجموعة (اضغط مطولاً على خانة الكتابة ثم لصق) وابعته.',
                'After tapping "Copy and open the support group", paste the report in the group (long-press the message box, then paste) and send it.',
              ),
              textAlign: TextAlign.center,
              style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
