import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/ocr_service.dart';
import 'package:tawfeeri/native_bridge.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

// ═════════════════════════════════════════════════════════════════════════
// Settings hub: profile, management, customization, notifications, data
// ═════════════════════════════════════════════════════════════════════════

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);
    final name = settings.userName.trim();

    Widget tile(IconData icon, String title, String sub, String route) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GlassTile(
            onTap: () => context.push(route),
            leading: IconOrb(icon: icon, size: 46),
            title: title,
            subtitle: sub,
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
          ),
        );

    Widget quick(IconData icon, String label, String route) => Expanded(
          child: GlassCard(
            radius: 24,
            onTap: () => context.push(route),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
            child: Column(
              children: [
                IconOrb(icon: icon, size: 50),
                const SizedBox(height: 10),
                Text(label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis,
                    style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.3)),
              ],
            ),
          ),
        );

    Widget themeCard(ThemeMode mode, IconData icon, String label) {
      final sel = settings.themeMode == mode;
      return Expanded(
        child: GestureDetector(
          onTap: () => notifier.setThemeMode(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: sel ? Tk.mint.withValues(alpha: 0.16) : Colors.transparent,
              border: Border.all(color: sel ? Tk.mint : context.sem.softBorder, width: sel ? 1.6 : 1),
              boxShadow: sel ? [BoxShadow(color: Tk.mint.withValues(alpha: 0.3), blurRadius: 16, spreadRadius: -4)] : null,
            ),
            child: Column(
              children: [
                Icon(icon, size: 26, color: sel ? Tk.mint : context.sem.mutedText),
                const SizedBox(height: 8),
                Text(label, style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w800, color: sel ? Tk.mint : null)),
              ],
            ),
          ),
        ),
      );
    }

    Widget switchRow(String label, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          title: Text(label, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          value: value,
          onChanged: onChanged,
        );

    return GlassPage(
      title: l10n.settingsTitle,
      subtitle: ds.settingsSub,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          // ── Profile ──
          Reveal(
            child: GlassCard(
              glow: true,
              child: Row(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [Tk.mint, Tk.teal], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.4), blurRadius: 22, spreadRadius: -2)],
                    ),
                    child: Container(
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Tk.glassFill),
                      alignment: Alignment.center,
                      child: name.isEmpty
                          ? const Icon(LucideIcons.user, size: 30, color: Tk.mint)
                          : Text(name.characters.first.toUpperCase(),
                              style: context.tt.headlineSmall?.copyWith(color: Tk.mint, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CardEyebrow(ds.profile),
                        const SizedBox(height: 2),
                        Text(name.isEmpty ? ds.setName : name,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        GlassPill(
                          label: ds.editName,
                          icon: LucideIcons.edit,
                          onTap: () async {
                            final n = await NameForm.show(context, name);
                            if (n == null) return;
                            await notifier.setUserName(n);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ds.nameSaved)));
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Tk.s16),

          // ── Quick tools ──
          GlassSection(ds.quickTools),
          Row(
            children: [
              quick(LucideIcons.chefHat, l10n.smartCookTitle, '/smart-cook'),
              const SizedBox(width: 10),
              quick(LucideIcons.scanLine, l10n.invoiceScannerTitle, '/invoice-scanner'),
              const SizedBox(width: 10),
              quick(LucideIcons.bell, ds.notifCenter, '/notifications'),
            ],
          ),
          const SizedBox(height: Tk.s16),

          // ── Ramadan mode ──
          GlassSection(tr(context, 'وضع رمضان', 'Ramadan mode')),
          GlassCard(
            radius: 26,
            glow: settings.ramadanMode,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const IconOrb(icon: Icons.nights_stay_rounded, size: 44),
                  title: Text(tr(context, 'وضع رمضان', 'Ramadan mode'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(tr(context, 'خطة إفطار وسحور، وصفات رمضان وميزانية الشهر',
                      'Iftar and suhoor plan, Ramadan recipes and monthly budget')),
                  value: settings.ramadanMode,
                  onChanged: (v) => notifier.setRamadanMode(v),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => context.push('/ramadan'),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: Text(tr(context, 'ميزانية رمضان والتفاصيل', 'Ramadan budget and details')),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),

          // ── Kitchen guides ──
          GlassSection(tr(context, 'أدلة المطبخ', 'Kitchen guides')),
          tile(Icons.timer_rounded, tr(context, 'أزمنة السلق والشوي', 'Boiling and grilling times'),
              tr(context, 'بيض ولحوم ودجاج وأسماك وخضار وحبوب', 'Eggs, meat, poultry, fish, vegetables, grains'), '/reference/cooking'),
          tile(Icons.kitchen_rounded, tr(context, 'جدول حفظ الطعام', 'Food storage guide'),
              tr(context, 'كم يوما في الثلاجة والفريزر', 'How long in the fridge and freezer'), '/reference/storage'),
          tile(Icons.restaurant_rounded, tr(context, 'السكاكين ودرجات الاستواء', 'Knives and doneness'),
              tr(context, 'أنواع السكاكين والتقطيع ودرجات حرارة اللحوم', 'Knife types, cuts and meat temperatures'), '/reference/knives'),
          tile(Icons.menu_book_rounded, tr(context, 'قاموس مصطلحات الطبخ', 'Cooking glossary'),
              tr(context, 'معاني المصطلحات والتقنيات', 'Meaning of cooking terms and techniques'), '/reference/glossary'),
          tile(Icons.calendar_month_rounded, tr(context, 'مواسم الخضار والفاكهة', 'Seasonal produce'),
              tr(context, 'ماذا يُزرع ويُحصد في كل شهر', 'What is in season each month'), '/reference/seasons'),
          tile(Icons.scale_rounded, tr(context, 'محوّل المقادير والحرارة', 'Measure and temperature converter'),
              tr(context, 'كوب وملعقة إلى جرام، وسيليزيوس وفهرنهايت', 'Cups and spoons to grams, °C and °F'), '/converter'),
          const SizedBox(height: Tk.s8),

          // ── Management ──
          GlassSection(ds.management),
          tile(LucideIcons.users, l10n.householdTitle, ds.householdSub, '/household'),
          tile(LucideIcons.wallet, l10n.budgetTitle, ds.budgetSub, '/budget'),
          tile(LucideIcons.store, l10n.storesTitle, ds.storesSub, '/stores'),
          tile(LucideIcons.tag, l10n.productsTitle, ds.productsSub, '/products'),
          tile(LucideIcons.bookOpen, l10n.recipesTitle, ds.recipesSub, '/recipes'),
          const SizedBox(height: Tk.s8),

          // ── Customization ──
          GlassSection(ds.customization),
          GlassCard(
            radius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.language, style: context.tt.labelLarge?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                GlassSegments<String>(
                  value: settings.localeCode,
                  onChanged: (v) => notifier.setLocale(v),
                  items: [
                    (value: 'ar', label: l10n.arabic),
                    (value: 'en', label: l10n.english),
                  ],
                ),
                const SizedBox(height: Tk.s20),
                Text(ds.appearance, style: context.tt.labelLarge?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    themeCard(ThemeMode.system, LucideIcons.settings, l10n.themeSystem),
                    const SizedBox(width: 10),
                    themeCard(ThemeMode.light, Icons.light_mode_rounded, l10n.themeLight),
                    const SizedBox(width: 10),
                    themeCard(ThemeMode.dark, Icons.dark_mode_rounded, l10n.themeDark),
                  ],
                ),
                const SizedBox(height: Tk.s16),
                Row(
                  children: [
                    const IconOrb(icon: LucideIcons.coins, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.currency, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                          Text(l10n.currencyEgp, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),

          // ── Notifications ──
          GlassSection(ds.notifSection),
          GlassCard(
            radius: 26,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              children: [
                switchRow(l10n.notifMealPlan, settings.notifMealPlan, (v) => notifier.updateNotifications(mealPlan: v)),
                switchRow(l10n.notifExpiry, settings.notifExpiry, (v) => notifier.updateNotifications(expiry: v)),
                switchRow(l10n.notifLowStock, settings.notifLowStock, (v) => notifier.updateNotifications(lowStock: v)),
                switchRow(l10n.notifBudget, settings.notifBudget, (v) => notifier.updateNotifications(budget: v)),
                switchRow(l10n.notifShopping, settings.notifShopping, (v) => notifier.updateNotifications(shopping: v)),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),

          // ── Data ──
          GlassSection(ds.dataSection),
          tile(LucideIcons.databaseBackup, l10n.backupTitle, ds.backupSub, '/backup'),
          const SizedBox(height: Tk.s8),

          // ── About ──
          GlassSection(ds.aboutSection),
          tile(LucideIcons.info, l10n.aboutTitle, '${l10n.versionLabel} 1.0.0', '/about'),
        ],
      ),
    );
  }
}

// ═════════════════════════════ Household ═════════════════════════════════

class HouseholdScreen extends ConsumerWidget {
  const HouseholdScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, {HouseholdMember? existing}) async {
    final m = await MemberForm.show(context, existing: existing);
    if (m == null) return;
    await ref.read(householdRepoProvider).saveMember(m);
    refreshAllData(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final membersAsync = ref.watch(householdMembersProvider);

    return GlassPage(
      title: l10n.householdTitle,
      fab: GlowFab(label: l10n.addMember, icon: LucideIcons.userPlus, onPressed: () => _open(context, ref)),
      body: membersAsync.when(
        loading: () => const SkeletonList(count: 4),
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (members) {
          if (members.isEmpty) {
            return GlassEmpty(
              icon: LucideIcons.users,
              message: l10n.noDataYet,
              actionLabel: l10n.addMember,
              onAction: () => _open(context, ref),
            );
          }
          final portions = members.fold<double>(0, (s, m) => s + m.portionFactor);
          return ListView(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            children: [
              Reveal(
                child: GlassCard(
                  glow: true,
                  child: Row(
                    children: [
                      const IconOrb(icon: LucideIcons.users, size: 54),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CardEyebrow(l10n.householdCount),
                            Text(l10n.membersCount(members.length), style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          CardEyebrow(l10n.portionFactor),
                          Text(fmtNum(portions), style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: Tk.mint)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Tk.s16),
              ...members.map((m) {
                final age = switch (m.ageGroup) {
                  'child' => l10n.ageChild,
                  'teen' => l10n.ageTeen,
                  'senior' => l10n.ageSenior,
                  _ => l10n.ageAdult,
                };
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassTile(
                    onTap: () => _open(context, ref, existing: m),
                    leading: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(colors: [Tk.mint, Tk.teal]),
                        boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.3), blurRadius: 12, spreadRadius: -2)],
                      ),
                      child: Text(m.name.isNotEmpty ? m.name.characters.first.toUpperCase() : '?',
                          style: const TextStyle(color: Color(0xFF03211A), fontWeight: FontWeight.w800, fontSize: 18)),
                    ),
                    title: m.name,
                    subtitle: '$age • ${l10n.portionFactor}: ${fmtNum(m.portionFactor)}',
                    extra: m.allergies != null ? StatusTag(label: m.allergies!, color: context.sem.warning) : null,
                    trailing: MiniAction(
                      icon: LucideIcons.trash2,
                      color: context.sem.danger,
                      onTap: () async {
                        if (m.id == null) return;
                        await ref.read(householdRepoProvider).deleteMember(m.id!);
                        refreshAllData(ref);
                      },
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

// ═════════════════════════════ Invoice scanner ═══════════════════════════

class InvoiceScannerScreen extends ConsumerStatefulWidget {
  const InvoiceScannerScreen({super.key});

  @override
  ConsumerState<InvoiceScannerScreen> createState() => _InvoiceScannerScreenState();
}

class _InvoiceScannerScreenState extends ConsumerState<InvoiceScannerScreen> {
  final _picker = ImagePicker();
  final _totalCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _scanning = false;
  OcrParseResult? _ocrResult;
  String? _savedImagePath;

  @override
  void dispose() {
    _totalCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _scan(ImageSource source) async {
    final l10n = AppL10n.of(context);
    try {
      final file = await _picker.pickImage(source: source);
      if (file == null) return;
      setState(() => _scanning = true);
      // Every photographed invoice is kept in Download/Tawfeeri/Invoices.
      final savedTo = await StorageService.saveInvoiceImage(file.path);
      final res = await ref.read(ocrServiceProvider).extractFromImage(file.path);
      setState(() {
        _savedImagePath = savedTo;
        _ocrResult = res;
        if (res.detectedTotal != null) {
          _totalCtrl.text = res.detectedTotal!.major.toString();
        }
      });
      if (!res.succeeded && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.ocrFallbackMsg)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.ocrFallbackMsg)));
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _saveExpense() async {
    final l10n = AppL10n.of(context);
    final total = Money.tryParse(_totalCtrl.text);
    if (total == null || total.minor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.invalidNumber)));
      return;
    }
    await ref.read(budgetRepoProvider).saveExpense(
          Expense(
            amount: total,
            categoryCode: 'groceries',
            spentAt: DateTime.now().toUtc().toIso8601String(),
            note: _noteCtrl.text.trim().isEmpty ? l10n.invoiceScannerTitle : _noteCtrl.text.trim(),
          ),
        );
    refreshAllData(ref);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.savedSuccess)));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return GlassPage(
      title: l10n.invoiceScannerTitle,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          Row(
            children: [
              Expanded(
                child: GlassCard(
                  glow: true,
                  radius: 26,
                  onTap: _scanning ? null : () => _scan(ImageSource.camera),
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: Column(
                    children: [
                      const IconOrb(icon: LucideIcons.camera, size: 56),
                      const SizedBox(height: 10),
                      Text(l10n.pickFromCamera, textAlign: TextAlign.center, style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassCard(
                  radius: 26,
                  onTap: _scanning ? null : () => _scan(ImageSource.gallery),
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: Column(
                    children: [
                      const IconOrb(icon: LucideIcons.image, size: 56),
                      const SizedBox(height: 10),
                      Text(l10n.pickFromGallery, textAlign: TextAlign.center, style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            tr(context, 'يقرأ الفاتورة بالعربية والإنجليزية معا بدون إنترنت.', 'Reads invoices in Arabic and English together, offline.'),
            textAlign: TextAlign.center,
            style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText),
          ),
          if (_savedImagePath != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 18, color: Tk.mint),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr(context, 'حُفظت صورة الفاتورة في $_savedImagePath', 'Invoice photo saved to $_savedImagePath'),
                    style: context.tt.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          if (_scanning) ...[
            const SizedBox(height: Tk.s16),
            const Shimmer(
              child: Column(
                children: [
                  SkeletonBox(height: 14),
                  SizedBox(height: 10),
                  SkeletonBox(height: 14, width: 220),
                  SizedBox(height: 10),
                  SkeletonBox(height: 14, width: 160),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(l10n.ocrExtracting, textAlign: TextAlign.center, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
          ],
          if (_ocrResult != null && _ocrResult!.items.isNotEmpty) ...[
            const SizedBox(height: Tk.s16),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: _ocrResult!.items
                    .map((i) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            children: [
                              Expanded(child: Text(i.name, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
                              Text(formatMoney(i.price, context), style: context.tt.labelLarge?.copyWith(color: Tk.mint, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: Tk.s20),
          GField(
            controller: _totalCtrl,
            label: l10n.invoiceTotal,
            icon: LucideIcons.receipt,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          GField(controller: _noteCtrl, label: l10n.expenseNote, icon: LucideIcons.fileText),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: _saveExpense,
            style: FilledButton.styleFrom(
              backgroundColor: Tk.mint,
              foregroundColor: const Color(0xFF03211A),
              minimumSize: const Size(64, 58),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            ),
            icon: const Icon(LucideIcons.check, size: 20),
            label: Text(l10n.saveInvoiceExpense, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════ Notifications ═════════════════════════════

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);
    final notifsAsync = ref.watch(notificationsProvider);

    Widget row(String label, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          title: Text(label, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          value: value,
          onChanged: onChanged,
        );

    return GlassPage(
      title: l10n.notificationsTitle,
      actions: [
        BarAction(
          icon: LucideIcons.checkCircle2,
          tooltip: l10n.markAllRead,
          onTap: () async {
            await ref.read(notificationRepoProvider).markAllRead();
            refreshAllData(ref);
          },
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          GlassCard(
            radius: 26,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              children: [
                row(l10n.notifMealPlan, settings.notifMealPlan, (v) => notifier.updateNotifications(mealPlan: v)),
                row(l10n.notifExpiry, settings.notifExpiry, (v) => notifier.updateNotifications(expiry: v)),
                row(l10n.notifLowStock, settings.notifLowStock, (v) => notifier.updateNotifications(lowStock: v)),
                row(l10n.notifBudget, settings.notifBudget, (v) => notifier.updateNotifications(budget: v)),
                row(l10n.notifShopping, settings.notifShopping, (v) => notifier.updateNotifications(shopping: v)),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),
          notifsAsync.when(
            loading: () => const SizedBox(height: 300, child: SkeletonList(count: 3, padding: EdgeInsets.zero)),
            error: (_, __) => Text(l10n.errorGeneric),
            data: (list) {
              if (list.isEmpty) {
                return SizedBox(height: 280, child: GlassEmpty(icon: LucideIcons.bellOff, message: l10n.noDataYet));
              }
              return Column(
                children: list
                    .map((n) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassTile(
                            leading: IconOrb(icon: LucideIcons.bell, size: 44, color: n.isRead ? context.sem.mutedText : Tk.mint),
                            title: n.title,
                            subtitle: n.body,
                          ),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════ Backup ════════════════════════════════════

class BackupScreen extends ConsumerWidget {
  const BackupScreen({super.key});

  Future<bool> _confirmRestore(BuildContext context, AppL10n l10n) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.restoreConfirmTitle),
        content: Text(l10n.restoreConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.confirm)),
        ],
      ),
    );
    return confirm == true;
  }

  void _snack(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return GlassPage(
      title: l10n.backupTitle,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          GlassCard(
            glow: true,
            padding: const EdgeInsets.all(Tk.s16),
            child: Row(
              children: [
                const IconOrb(icon: Icons.folder_special_rounded, size: 50),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(context, 'مجلد توفيري على هاتفك', 'Your Tawfeeri folder'),
                          style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          context,
                          '${StorageService.rootHint}\nفيه صور الفواتير (Invoices) والنسخ الاحتياطية (Backups) ويُنشأ تلقائيا.',
                          '${StorageService.rootHint}\nHolds your scanned invoices (Invoices) and backups (Backups); created automatically.',
                        ),
                        style: context.tt.bodySmall?.copyWith(height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),
          GlassTile(
            leading: const IconOrb(icon: Icons.save_alt_rounded, size: 50),
            title: tr(context, 'حفظ نسخة في مجلد توفيري', 'Save a backup to the Tawfeeri folder'),
            subtitle: '${StorageService.rootHint}/${StorageService.backupsFolder}',
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              final json = await ref.read(backupServiceProvider).exportFullBackupJson();
              final saved = await StorageService.saveBackup(json);
              _snack(
                context,
                saved == null
                    ? tr(context, 'تعذّر الحفظ في المجلد، جرّب التصدير والمشاركة', 'Could not save to the folder; try export and share')
                    : '${l10n.backupSuccess}: $saved',
              );
            },
          ),
          const SizedBox(height: 10),
          GlassTile(
            leading: const IconOrb(icon: Icons.folder_open_rounded, size: 50),
            title: tr(context, 'استعادة من مجلد توفيري', 'Restore from the Tawfeeri folder'),
            subtitle: tr(context, 'اختر إحدى النسخ المحفوظة هناك', 'Choose one of the backups saved there'),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              final files = await StorageService.listBackups();
              if (!context.mounted) return;
              if (files.isEmpty) {
                _snack(
                  context,
                  tr(context, 'لا توجد نسخ في مجلد توفيري. يمكنك اختيار ملف يدويا من الزر التالي.',
                      'No backups in the Tawfeeri folder. You can pick a file manually with the next button.'),
                );
                return;
              }
              final chosen = await showModalBottomSheet<PublicFile>(
                context: context,
                showDragHandle: true,
                builder: (ctx) => ListView(
                  shrinkWrap: true,
                  children: [
                    for (final f in files)
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(f.name),
                        subtitle: Text(
                            '${f.modified.toIso8601String().substring(0, 16).replaceFirst('T', ' ')} • ${(f.size / 1024).toStringAsFixed(0)} KB'),
                        onTap: () => Navigator.of(ctx).pop(f),
                      ),
                  ],
                ),
              );
              if (chosen == null || !context.mounted) return;
              if (!await _confirmRestore(context, l10n)) return;
              final content = await StorageService.readBackup(chosen);
              if (content == null) {
                _snack(context, tr(context, 'تعذّرت قراءة الملف', 'Could not read the file'));
                return;
              }
              await ref.read(backupServiceProvider).importFullBackupJson(content);
              refreshAllData(ref);
              _snack(context, l10n.restoreSuccess);
            },
          ),
          const SizedBox(height: 10),
          GlassTile(
            leading: const IconOrb(icon: LucideIcons.upload, size: 50),
            title: l10n.exportJson,
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              final json = await ref.read(backupServiceProvider).exportFullBackupJson();
              await StorageService.saveBackup(json);
              await ref.read(backupServiceProvider).writeAndShare(json, 'tawfeeri_backup.json');
              _snack(context, l10n.backupSuccess);
            },
          ),
          const SizedBox(height: 10),
          GlassTile(
            leading: const IconOrb(icon: LucideIcons.download, size: 50),
            title: l10n.importJson,
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              if (!await _confirmRestore(context, l10n)) return;
              final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
              if (picked == null || picked.files.single.path == null) return;
              final content = await File(picked.files.single.path!).readAsString();
              await ref.read(backupServiceProvider).importFullBackupJson(content);
              refreshAllData(ref);
              _snack(context, l10n.restoreSuccess);
            },
          ),
          const SizedBox(height: 10),
          GlassTile(
            leading: const IconOrb(icon: LucideIcons.fileSpreadsheet, size: 50),
            title: l10n.exportCsv,
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              final csv = await ref.read(backupServiceProvider).exportExpensesCsv();
              await ref.read(backupServiceProvider).writeAndShare(csv, 'tawfeeri_expenses.csv');
            },
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════ About ═════════════════════════════════════

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return GlassPage(
      title: l10n.aboutTitle,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          Reveal(
            child: GlassCard(
              glow: true,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.28), blurRadius: 44, spreadRadius: 2)],
                    ),
                    child: Image.asset('assets/logo_mark_gold.png', width: 120, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.appTitle, style: context.tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(l10n.appTagline, style: context.tt.bodyMedium?.copyWith(color: Tk.gold)),
                  const SizedBox(height: 12),
                  StatusTag(label: l10n.offlineBadge, color: Tk.mint),
                ],
              ),
            ),
          ),
          const SizedBox(height: Tk.s16),
          GlassCard(child: Text(l10n.aboutDescription, style: context.tt.bodyMedium?.copyWith(height: 1.7))),
          const SizedBox(height: Tk.s12),
          GlassTile(leading: const IconOrb(icon: LucideIcons.userCheck, size: 44), title: l10n.developerLabel, subtitle: l10n.developerName),
          const SizedBox(height: 10),
          GlassTile(leading: const IconOrb(icon: LucideIcons.globe, size: 44), title: l10n.websiteLabel, subtitle: l10n.websiteUrl),
          const SizedBox(height: 10),
          GlassTile(leading: const IconOrb(icon: LucideIcons.tag, size: 44), title: l10n.versionLabel, subtitle: '1.0.0'),
          const SizedBox(height: 10),
          GlassTile(leading: const IconOrb(icon: LucideIcons.shieldCheck, size: 44), title: l10n.privacyPolicy, subtitle: l10n.privacyPolicyBody),
          const SizedBox(height: 10),
          GlassTile(
            leading: const IconOrb(icon: LucideIcons.fileText, size: 44),
            title: l10n.licenses,
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () => showLicensePage(context: context, applicationName: l10n.appTitle, applicationVersion: '1.0.0'),
          ),
        ],
      ),
    );
  }
}
