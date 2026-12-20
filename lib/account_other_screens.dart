import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/auto_backup.dart';
import 'package:tawfeeri/common_widgets.dart' show localizeDigits;
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/invoices_screen.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/manage_widgets.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/native_bridge.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/profile_photo.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

// ═════════════════════════════════════════════════════════════════════════
// Settings hub: profile, quick tools, customization, notifications,
// Ramadan mode, management, kitchen guides, data, about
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

    Widget tile(IconData icon, String title, String sub, String route) => BentoTile(
          onTap: () => context.push(route),
          leading: IconBadge(icon: icon, size: 44),
          title: title,
          subtitle: sub,
          trailing: Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, size: 18),
          trailingTop: true,
        );

    Widget quick(IconData icon, String label, String route) => Expanded(
          child: AppCard(
            radius: 24,
            onTap: () => context.push(route),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
            child: Column(
              children: [
                IconBadge(icon: icon, size: 50),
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
              color: sel ? Tk.accent : Colors.transparent,
              border: Border.all(color: sel ? Tk.accent : context.sem.softBorder, width: 1.2),
            ),
            child: Column(
              children: [
                Icon(icon, size: 26, color: sel ? Tk.onAccent : context.sem.mutedText),
                const SizedBox(height: 8),
                Text(label, style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w800, color: sel ? Tk.onAccent : null)),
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

    return AppPage(
      title: l10n.settingsTitle,
      subtitle: ds.settingsSub,
      body: bentoList(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          // ── Profile ──
          Reveal(
            child: HeroCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  ProfileAvatar(
                    path: settings.avatarPath,
                    size: 72,
                    initial: name.isEmpty ? null : name.characters.first.toUpperCase(),
                    showBadge: true,
                    onTap: () => changeProfilePhoto(context, ref),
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
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            AppPill(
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
                            AppPill(
                              label: tr(context, 'تغيير الصورة', 'Change photo'),
                              icon: LucideIcons.camera,
                              onTap: () => changeProfilePhoto(context, ref),
                            ),
                          ],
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
          AppSection(ds.quickTools),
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

          // ── Customization ──
          AppSection(ds.customization),
          AppCard(
            radius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.language, style: context.tt.labelLarge?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                AppSegments<String>(
                  value: settings.localeCode,
                  onChanged: (v) => notifier.setLocale(v),
                  items: [
                    (value: 'ar', label: l10n.arabic),
                    (value: 'en', label: l10n.english),
                  ],
                ),
                const SizedBox(height: Tk.s12),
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
                    const IconBadge(icon: LucideIcons.coins, size: 44),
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
          AppSection(ds.notifSection),
          AppCard(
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

          // ── Ramadan mode ──
          AppSection(tr(context, 'وضع رمضان', 'Ramadan mode')),
          AppCard(
            radius: 26,
            glow: settings.ramadanMode,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const IconBadge(icon: Icons.nights_stay_rounded, size: 44),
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

          // ── Management ──
          AppSection(ds.management),
          tile(LucideIcons.users, l10n.householdTitle, ds.householdSub, '/household'),
          tile(LucideIcons.wallet, l10n.budgetTitle, ds.budgetSub, '/budget'),
          tile(LucideIcons.store, l10n.storesTitle, ds.storesSub, '/stores'),
          tile(LucideIcons.tag, l10n.productsTitle, ds.productsSub, '/products'),
          tile(LucideIcons.bookOpen, l10n.recipesTitle, ds.recipesSub, '/recipes'),
          const SizedBox(height: Tk.s8),

          // ── Kitchen guides ──
          AppSection(tr(context, 'أدلة المطبخ', 'Kitchen guides')),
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

          // ── Data ──
          AppSection(ds.dataSection),
          tile(LucideIcons.databaseBackup, l10n.backupTitle, ds.backupSub, '/backup'),
          const SizedBox(height: Tk.s8),

          // ── Support ──
          AppSection(tr(context, 'الدعم والمساعدة', 'Help & support')),
          tile(Icons.support_agent_rounded, tr(context, 'الدعم الفني', 'Technical support'),
              tr(context, 'أسئلة شائعة، تواصل معنا، بلّغ عن مشكلة', 'FAQ, contact us, report a problem'), '/support'),
          const SizedBox(height: Tk.s8),

          // ── About ──
          AppSection(ds.aboutSection),
          tile(LucideIcons.info, l10n.aboutTitle,
              '${l10n.versionLabel} $_appVersion  •  ${l10n.privacyPolicy}', '/about'),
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

    String ageLabel(String? g) => switch (g) {
          'child' => l10n.ageChild,
          'teen' => l10n.ageTeen,
          'senior' => l10n.ageSenior,
          _ => l10n.ageAdult,
        };
    String digits(String v) => localizeDigits(v, Localizations.localeOf(context).languageCode);

    return AppPage(
      title: l10n.householdTitle,
      fab: AppFab(label: l10n.addMember, icon: LucideIcons.userPlus, onPressed: () => _open(context, ref)),
      body: membersAsync.when(
        loading: () => const SkeletonList(count: 4),
        error: (_, __) => AppEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (members) {
          if (members.isEmpty) {
            return AppEmpty(
              icon: LucideIcons.users,
              message: l10n.noDataYet,
              actionLabel: l10n.addMember,
              onAction: () => _open(context, ref),
            );
          }
          final portions = members.fold<double>(0, (s, m) => s + m.portionFactor);
          // Count per age group, in a fixed order.
          final groups = <String, int>{};
          for (final m in members) {
            final g = m.ageGroup ?? 'adult';
            groups[g] = (groups[g] ?? 0) + 1;
          }
          final order = ['adult', 'teen', 'child', 'senior'].where(groups.containsKey).toList();
          final shown = members.take(4).toList();
          final more = members.length - shown.length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            children: [
              Reveal(
                child: HeroCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.householdCount, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(l10n.membersCount(members.length), style: context.tt.displaySmall?.copyWith(fontSize: 44, fontWeight: FontWeight.w900, height: 1.1)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Overlapping initials of the first members.
                          SizedBox(
                            height: 48,
                            width: 48.0 + (shown.length + (more > 0 ? 1 : 0) - 1) * 30,
                            child: Stack(
                              children: [
                                for (var i = 0; i < shown.length; i++)
                                  PositionedDirectional(
                                    start: i * 30.0,
                                    child: _MemberAvatar(name: shown[i].name, size: 48, ring: true),
                                  ),
                                if (more > 0)
                                  PositionedDirectional(
                                    start: shown.length * 30.0,
                                    child: Container(
                                      width: 48,
                                      height: 48,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: context.sem.raised,
                                        border: Border.all(color: context.sem.cardFill, width: 3),
                                      ),
                                      child: Text('+${digits('$more')}', style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w900)),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Tk.s16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final g in order) AppChip(label: '${ageLabel(g)}  ${digits('${groups[g]}')}', icon: LucideIcons.users),
                        ],
                      ),
                      const SizedBox(height: Tk.s16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          children: [
                            Icon(LucideIcons.utensils, size: 20, color: context.sem.accentText),
                            const SizedBox(width: 10),
                            Expanded(child: Text(l10n.portionFactor, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
                            Text(digits(fmtNum(portions)), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: context.sem.accentText)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Tk.s20),
              AppSection(l10n.householdTitle),
              for (final m in members) ...[
                AppCard(
                  radius: 22,
                  padding: const EdgeInsets.all(14),
                  onTap: () => _open(context, ref, existing: m),
                  child: Row(
                    children: [
                      _MemberAvatar(name: m.name, size: 54),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900, fontSize: 16)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                AppChip(label: ageLabel(m.ageGroup)),
                                AppChip(label: '×${digits(fmtNum(m.portionFactor))}', icon: LucideIcons.utensils),
                                if (m.allergies != null && m.allergies!.isNotEmpty) AppChip(label: m.allergies!, icon: LucideIcons.alertTriangle, color: context.sem.danger),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      MiniAction(
                        icon: LucideIcons.trash2,
                        color: context.sem.danger,
                        onTap: () async {
                          if (m.id == null) return;
                          await deleteWithUndo(context, ref, 'household_members', m.id!);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Round avatar with the member's initial on solid petrol.
class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({required this.name, required this.size, this.ring = false});
  final String name;
  final double size;
  final bool ring;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Tk.accent,
        border: ring ? Border.all(color: context.sem.cardFill, width: 3) : null,
      ),
      child: Text(
        name.isNotEmpty ? name.characters.first.toUpperCase() : '?',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: size * 0.4),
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

    return AppPage(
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
          AppCard(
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
                return SizedBox(height: 280, child: AppEmpty(icon: LucideIcons.bellOff, message: l10n.noDataYet));
              }
              return Column(
                children: list
                    .map((n) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppTile(
                            leading: IconBadge(icon: LucideIcons.bell, size: 44, color: n.isRead ? context.sem.mutedText : Tk.accent),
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
    return AppPage(
      title: l10n.backupTitle,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          AppCard(
            glow: true,
            padding: const EdgeInsets.all(Tk.s16),
            child: Row(
              children: [
                const IconBadge(icon: Icons.folder_special_rounded, size: 50),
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
          const AutoBackupCard(),
          const SizedBox(height: Tk.s16),
          AppTile(
            leading: const IconBadge(icon: Icons.save_alt_rounded, size: 50),
            title: tr(context, 'حفظ نسخة في مجلد توفيري', 'Save a backup to the Tawfeeri folder'),
            subtitle: '${StorageService.rootHint}/${StorageService.backupsFolder}',
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              if (!await ensureStorageAccess(context)) return;
              final json = await ref.read(backupServiceProvider).exportFullBackupJson();
              final saved = await StorageService.saveBackup(json);
              if (!context.mounted) return;
              _snack(
                context,
                saved == null
                    ? tr(context, 'تعذّر الحفظ في المجلد، جرّب التصدير والمشاركة', 'Could not save to the folder; try export and share')
                    : '${l10n.backupSuccess}: $saved',
              );
            },
          ),
          const SizedBox(height: 10),
          AppTile(
            leading: const IconBadge(icon: Icons.folder_open_rounded, size: 50),
            title: tr(context, 'استعادة من مجلد توفيري', 'Restore from the Tawfeeri folder'),
            subtitle: tr(context, 'اختر إحدى النسخ المحفوظة هناك', 'Choose one of the backups saved there'),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              if (!await ensureStorageAccess(context)) return;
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
                builder: (ctx) => SafeArea(
                  top: false,
                  child: ListView(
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
                ),
              );
              if (chosen == null || !context.mounted) return;
              if (!await _confirmRestore(context, l10n)) return;
              final content = await StorageService.readBackup(chosen);
              if (!context.mounted) return;
              if (content == null) {
                _snack(context, tr(context, 'تعذّرت قراءة الملف', 'Could not read the file'));
                return;
              }
              await ref.read(backupServiceProvider).importFullBackupJson(content);
              refreshAllData(ref);
              if (!context.mounted) return;
              _snack(context, l10n.restoreSuccess);
            },
          ),
          const SizedBox(height: 10),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.upload, size: 50),
            title: l10n.exportJson,
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              final json = await ref.read(backupServiceProvider).exportFullBackupJson();
              await StorageService.saveBackup(json);
              await ref.read(backupServiceProvider).writeAndShare(json, 'tawfeeri_backup.json');
              if (!context.mounted) return;
              _snack(context, l10n.backupSuccess);
            },
          ),
          const SizedBox(height: 10),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.download, size: 50),
            title: l10n.importJson,
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () async {
              if (!await _confirmRestore(context, l10n)) return;
              final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
              if (picked == null || picked.files.single.path == null) return;
              final content = await File(picked.files.single.path!).readAsString();
              await ref.read(backupServiceProvider).importFullBackupJson(content);
              refreshAllData(ref);
              if (!context.mounted) return;
              _snack(context, l10n.restoreSuccess);
            },
          ),
          const SizedBox(height: 10),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.fileSpreadsheet, size: 50),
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

const String _appVersion = '1.0.0';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);

    void copy(String text) {
      Clipboard.setData(ClipboardData(text: text));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tr(context, 'تم النسخ', 'Copied'))));
    }

    return AppPage(
      title: l10n.aboutTitle,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          Reveal(
            child: AppCard(
              glow: true,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  Image.asset('assets/logo_mark_gold.png', width: 120, fit: BoxFit.contain),
                  const SizedBox(height: 16),
                  Text(l10n.appTitle,
                      textAlign: TextAlign.center,
                      style: context.tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(l10n.appTagline,
                      textAlign: TextAlign.center,
                      style: context.tt.bodyMedium?.copyWith(color: context.sem.accentText)),
                  const SizedBox(height: 12),
                  StatusTag(label: l10n.offlineBadge, color: Tk.accent),
                ],
              ),
            ),
          ),
          const SizedBox(height: Tk.s16),
          AppCard(child: Text(l10n.aboutDescription, style: context.tt.bodyMedium?.copyWith(height: 1.7))),
          const SizedBox(height: Tk.s16),
          AppSection(tr(context, 'المطور', 'Developer')),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.userCheck, size: 44),
            title: l10n.developerLabel,
            subtitle: l10n.developerName,
          ),
          const SizedBox(height: 10),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.globe, size: 44),
            title: l10n.websiteLabel,
            subtitle: l10n.websiteUrl,
            trailing: const Icon(Icons.copy_rounded, size: 18),
            onTap: () => copy(l10n.websiteUrl),
          ),
          const SizedBox(height: 10),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.tag, size: 44),
            title: l10n.versionLabel,
            subtitle: _appVersion,
          ),
          const SizedBox(height: Tk.s16),
          AppSection(tr(context, 'القانونية', 'Legal')),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.shieldCheck, size: 44),
            title: l10n.privacyPolicy,
            subtitle: tr(context, 'اضغط لقراءة السياسة كاملة', 'Tap to read the full policy'),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════ Privacy policy ═════════════════════════════

class _PolicySection {
  const _PolicySection(this.titleAr, this.titleEn, this.ar, this.en);
  final String titleAr;
  final String titleEn;
  final List<String> ar;
  final List<String> en;
}

const List<_PolicySection> _policySections = [
  _PolicySection(
    'مقدمة',
    'Introduction',
    [
      'تطبيق «توفيري | TAWFEERI» هو تطبيق لتنظيم ميزانية الطعام وتخطيط الوجبات وإدارة مخزون المنزل وقوائم التسوق، يطوّره Ammar ZERODEV (Zero Dev).',
      'نحترم خصوصيتك، وصُمّم التطبيق ليعمل بالكامل على جهازك ودون اتصال بالإنترنت. توضّح هذه السياسة ما يحفظه التطبيق، وأين يحفظه، وما تتحكم فيه أنت.',
      'باستخدامك للتطبيق فأنت توافق على ما ورد في هذه السياسة.',
    ],
    [
      'Tawfeeri is an app for food budgeting, meal planning, home inventory and shopping lists, developed by Ammar ZERODEV (Zero Dev).',
      'We respect your privacy. The app is built to work entirely on your device and without an internet connection. This policy explains what the app stores, where it stores it, and what you control.',
      'By using the app you agree to this policy.',
    ],
  ),
  _PolicySection(
    'ملخص سريع',
    'Quick summary',
    [
      '•  لا يوجد حساب أو تسجيل دخول.',
      '•  لا توجد خوادم؛ لا نستلم أي بيانات منك.',
      '•  لا إعلانات ولا أدوات تحليل أو تتبع.',
      '•  التطبيق لا يطلب إذن الاتصال بالإنترنت.',
      '•  كل بياناتك تبقى على جهازك وتحت سيطرتك.',
      '•  لا نبيع بياناتك ولا نشاركها مع أي جهة.',
    ],
    [
      '•  No account or sign-in.',
      '•  No servers; we never receive any of your data.',
      '•  No ads, analytics or tracking tools.',
      '•  The app does not request the Internet permission.',
      '•  All your data stays on your device and under your control.',
      '•  We never sell or share your data with anyone.',
    ],
  ),
  _PolicySection(
    'البيانات التي يحفظها التطبيق',
    'Data the app stores',
    [
      'يحفظ التطبيق على جهازك فقط المعلومات التي تُدخلها أنت أو تنتج عن استخدامك له، وتشمل:',
      '•  الاسم والصورة الشخصية التي تختارها، واللغة والمظهر والعملة وإعدادات التطبيق.',
      '•  أفراد الأسرة وبياناتهم التي تضيفها (مثل الأسماء وعدد الأفراد وحالات الحساسية الغذائية).',
      '•  الميزانية والمصروفات والفواتير ومبالغ الشراء وأسعار المنتجات في المحلات.',
      '•  مخزون المنزل وتواريخ الصلاحية والكميات.',
      '•  قوائم التسوق وخطط الوجبات والوصفات المفضلة وما أضفته من وصفات أو منتجات.',
      '•  ميزانية وإعدادات وضع رمضان وتفضيلات الإشعارات.',
      'جميع هذه البيانات اختيارية، وأنت من يقرر ما تُدخله.',
    ],
    [
      'The app stores only the information you enter or that results from your use, on your device, including:',
      '•  Your name and chosen profile photo, plus language, theme, currency and other settings.',
      '•  Household members and the details you add (such as names, household size and food allergies).',
      '•  Budgets, expenses, invoices, purchase amounts and store prices.',
      '•  Home inventory, expiry dates and quantities.',
      '•  Shopping lists, meal plans, favourite recipes and any recipes or products you add.',
      '•  Ramadan mode budget and settings, and notification preferences.',
      'All of this is optional, and you decide what to enter.',
    ],
  ),
  _PolicySection(
    'أين تُخزَّن بياناتك',
    'Where your data is stored',
    [
      'تُحفظ بياناتك محلياً داخل قاعدة بيانات (SQLite) وملفات إعدادات خاصة بالتطبيق على جهازك.',
      'ولتسهيل الوصول إلى النسخ الاحتياطية وصور الفواتير، ينشئ التطبيق مجلداً باسم Tawfeeri APP في تخزين الجهاز يحتوي على صور الفواتير والنسخ الاحتياطية.',
      'لا تُرسل هذه الملفات إلى أي مكان إلا إذا قمت أنت بمشاركتها يدوياً.',
    ],
    [
      'Your data is stored locally in a database (SQLite) and app settings files on your device.',
      'To make backups and invoice photos easy to reach, the app creates a folder named Tawfeeri APP in the device storage that holds invoice photos and backups.',
      'These files are never sent anywhere unless you share them yourself.',
    ],
  ),
  _PolicySection(
    'الأذونات التي يطلبها التطبيق ولماذا',
    'Permissions the app requests and why',
    [
      '•  الكاميرا: لالتقاط صورة فاتورة أو صورة شخصية، ولا تُستخدم إلا عند ضغطك على الزر الخاص بذلك.',
      '•  الصور والملفات: لاختيار صورة من المعرض، وللاستيراد والتصدير.',
      '•  الميكروفون: للإدخال الصوتي عند إضافة عنصر أو مصروف بصوتك، ولا يعمل إلا عند ضغطك على زر الميكروفون.',
      '•  الإشعارات: لتذكيرك بوجبات اليوم وانتهاء الصلاحية ونفاد المخزون والميزانية والتسوق.',
      '•  تشغيل التذكيرات بعد إعادة تشغيل الجهاز: حتى تعود التذكيرات المجدولة للعمل بعد إعادة تشغيل الهاتف أو تحديث التطبيق.',
      '•  التخزين / الوصول إلى جميع الملفات: لإنشاء مجلد Tawfeeri APP وحفظ النسخ الاحتياطية وصور الفواتير فيه واستعادتها.',
      'يمكنك رفض أي إذن أو سحبه من إعدادات الجهاز في أي وقت، وستتوقف الميزة المرتبطة به فقط ويستمر باقي التطبيق في العمل.',
    ],
    [
      '•  Camera: to take an invoice photo or a profile photo; used only when you tap the related button.',
      '•  Photos and files: to pick an image from the gallery and for import and export.',
      '•  Microphone: for voice input when adding an item or expense by voice; used only when you tap the microphone button.',
      '•  Notifications: to remind you of today\'s meals, expiry, low stock, budget and shopping.',
      '•  Run reminders after device restart: so scheduled reminders come back after a phone restart or an app update.',
      '•  Storage / all files access: to create the Tawfeeri APP folder and save and restore backups and invoice photos there.',
      'You can deny or revoke any permission in your device settings at any time; only the related feature stops and the rest of the app keeps working.',
    ],
  ),
  _PolicySection(
    'الإدخال الصوتي',
    'Voice input',
    [
      'عند استخدام الميكروفون يعتمد التطبيق على خدمة التعرف على الكلام الموجودة في نظام أندرويد على جهازك، ويحوّلها إلى نص يُستخدم داخل التطبيق.',
      'التطبيق نفسه لا يسجّل الصوت ولا يحفظه ولا يرسله. أما معالجة الصوت داخل خدمة النظام (قد تتم على الجهاز أو عبر خدمة مزوّد النظام مثل Google حسب إعدادات هاتفك ولغتك) فتخضع لسياسة خصوصية مزوّد تلك الخدمة وإعداداتك، وليس لنا تحكم فيها.',
      'إن أردت تجنّب ذلك فلا تستخدم الإدخال الصوتي واكتب بدلاً منه، أو نزّل حزمة اللغة غير المتصلة من إعدادات جهازك.',
    ],
    [
      'When you use the microphone, the app relies on the speech recognition service built into Android on your device and turns your speech into text used inside the app.',
      'The app itself does not record, store or send audio. Audio processing inside the system service (which may happen on the device or through your system provider such as Google, depending on your phone and language settings) is governed by that provider\'s privacy policy and your settings, which we do not control.',
      'If you prefer to avoid this, do not use voice input and type instead, or download the offline language pack in your device settings.',
    ],
  ),
  _PolicySection(
    'الصور',
    'Photos',
    [
      'الصور التي تلتقطها أو تختارها (فواتير أو صورة شخصية) تُحفظ على جهازك فقط. لا يقوم التطبيق بتحليلها عبر الإنترنت ولا يرفعها لأي جهة.',
      'يمكنك حذف أي صورة من داخل التطبيق، أو حذف ملفات مجلد Tawfeeri APP يدوياً من الجهاز.',
    ],
    [
      'Photos you take or pick (invoices or a profile photo) are saved on your device only. The app does not analyse them online and does not upload them anywhere.',
      'You can delete any photo from inside the app, or delete the files in the Tawfeeri APP folder manually.',
    ],
  ),
  _PolicySection(
    'الإشعارات',
    'Notifications',
    [
      'كل الإشعارات محلية: يجدولها التطبيق على جهازك بناءً على بياناتك ولا تمر بأي خادم.',
      'يمكنك تشغيل أو إيقاف كل نوع من الإشعارات من صفحة الإعدادات في أي وقت.',
    ],
    [
      'All notifications are local: the app schedules them on your device based on your data and they never pass through any server.',
      'You can turn each type of notification on or off from Settings at any time.',
    ],
  ),
  _PolicySection(
    'النسخ الاحتياطي والتصدير والمشاركة',
    'Backup, export and sharing',
    [
      'يتيح لك التطبيق إنشاء نسخ احتياطية يدوية أو تلقائية داخل مجلد Tawfeeri APP على جهازك، واستعادتها لاحقاً.',
      'تحتوي النسخة الاحتياطية على بياناتك كاملة، فتعامل معها كملف شخصي واحتفظ بها في مكان آمن.',
      'مشاركة نسخة احتياطية أو قائمة تسوق أو صورة فاتورة تتم فقط عندما تضغط أنت زر المشاركة وتختار التطبيق الذي سيستلمها. ما يحدث للملف بعد ذلك يخضع لسياسة ذلك التطبيق.',
      'قد يتضمن النسخ الاحتياطي الخاص بنظام أندرويد أو بحسابك في Google (إن فعّلته أنت في إعدادات هاتفك) بيانات التطبيق. هذا الأمر يتحكم فيه نظام الجهاز وإعداداتك وليس التطبيق.',
    ],
    [
      'The app lets you create manual or automatic backups inside the Tawfeeri APP folder on your device and restore them later.',
      'A backup contains all your data, so treat it as a personal file and keep it somewhere safe.',
      'Sharing a backup, a shopping list or an invoice photo happens only when you tap the share button and choose the app that will receive it. What happens to the file afterwards is governed by that app\'s policy.',
      'Android\'s own backup, or your Google account backup (if you enabled it in your phone settings), may include app data. This is controlled by your device system and settings, not by the app.',
    ],
  ),
  _PolicySection(
    'عدم مشاركة البيانات مع أطراف ثالثة',
    'No sharing with third parties',
    [
      'لا يحتوي التطبيق على إعلانات، ولا على مكتبات تحليلات أو تتبع أو تقارير أعطال تُرسل بيانات إلى الخارج.',
      'لا نبيع بياناتك ولا نؤجرها ولا نشاركها مع أي شركة أو جهة، لأننا لا نستلمها أصلاً.',
    ],
    [
      'The app contains no ads and no analytics, tracking or crash-reporting libraries that send data out.',
      'We do not sell, rent or share your data with any company or party, because we never receive it in the first place.',
    ],
  ),
  _PolicySection(
    'بيانات الأسرة والحساسية الغذائية',
    'Household and food allergy information',
    [
      'قد تُدخل أسماء أفراد أسرتك وحالات الحساسية الغذائية لديهم لتنبيهك عند وجود مكوّن غير مناسب. هذه معلومات حساسة، لذلك تُحفظ على جهازك فقط ولا تغادره.',
      'أنت المسؤول عن إدخال بيانات الآخرين بموافقتهم أو بموافقة أولياء أمورهم.',
      'تنبيهات الحساسية مساعدة إضافية ولا تغني أبداً عن قراءة مكوّنات المنتج ولا عن استشارة الطبيب.',
    ],
    [
      'You may enter your household members\' names and food allergies so the app can warn you about unsuitable ingredients. This is sensitive information, so it is kept on your device only and never leaves it.',
      'You are responsible for entering other people\'s data with their consent, or their guardians\' consent.',
      'Allergy alerts are an extra aid only; they never replace reading product ingredients or consulting a doctor.',
    ],
  ),
  _PolicySection(
    'أمان البيانات',
    'Data security',
    [
      'بما أن بياناتك على جهازك، فأمانها يعتمد في الأساس على حماية جهازك. ننصحك بتفعيل قفل الشاشة، وتحديث نظام الهاتف، وعدم تركه مفتوحاً أمام الآخرين.',
      'وبما أن مجلد Tawfeeri APP قابل للوصول من تطبيقات إدارة الملفات، لا تحتفظ فيه بنسخ احتياطية إذا كنت تشارك جهازك مع أشخاص لا تثق بهم.',
    ],
    [
      'Because your data lives on your device, its safety mainly depends on protecting your device. We recommend using a screen lock, keeping your phone system updated and not leaving it unlocked around others.',
      'Since the Tawfeeri APP folder can be reached from file manager apps, do not keep backups there if you share your device with people you do not trust.',
    ],
  ),
  _PolicySection(
    'الاحتفاظ بالبيانات وحذفها',
    'Data retention and deletion',
    [
      'تبقى بياناتك على جهازك ما دمت تستخدم التطبيق. وأنت تملك السيطرة الكاملة عليها: تعدّلها وتحذفها وتصدّرها في أي وقت.',
      'عند حذف التطبيق من الجهاز تُحذف قاعدة البيانات والإعدادات الداخلية. أما الملفات الموجودة في مجلد Tawfeeri APP (نسخ احتياطية وصور فواتير) فقد تبقى على الجهاز، ويمكنك حذفها يدوياً من تطبيق الملفات إن لم تعد تريدها.',
      'ولأننا لا نحتفظ بأي نسخة من بياناتك، لا يمكننا استرجاعها لك إذا فقدتها دون نسخة احتياطية، فاحرص على إنشاء نسخ احتياطية بانتظام.',
    ],
    [
      'Your data stays on your device as long as you use the app, and you have full control: edit, delete and export it at any time.',
      'When you uninstall the app, its database and internal settings are removed. Files in the Tawfeeri APP folder (backups and invoice photos) may remain on the device, and you can delete them manually from your files app if you no longer want them.',
      'Because we keep no copy of your data, we cannot recover it if you lose it without a backup, so please back up regularly.',
    ],
  ),
  _PolicySection(
    'حقوقك',
    'Your rights',
    [
      'لأن البيانات كلها عندك، فلديك دائماً الحق في الاطلاع عليها وتعديلها وحذفها ونقلها (عبر النسخ الاحتياطي) وسحب أي إذن من إعدادات الجهاز، دون الحاجة إلى طلب ذلك منا.',
    ],
    [
      'Since all the data is with you, you can always view, edit, delete and move it (through backups) and withdraw any permission from your device settings, without needing to ask us.',
    ],
  ),
  _PolicySection(
    'خصوصية الأطفال',
    'Children\'s privacy',
    [
      'التطبيق موجّه لأرباب الأسر والبالغين، ولا نجمع عمداً أي بيانات عن الأطفال، ولا نجمع بيانات عن أي مستخدم أصلاً. إن استخدمه شخص دون السن القانونية فينبغي أن يكون ذلك بإشراف وليّ أمره.',
    ],
    [
      'The app is aimed at household managers and adults. We do not knowingly collect data about children, and we do not collect data about any user at all. A minor should use it under a parent or guardian\'s supervision.',
    ],
  ),
  _PolicySection(
    'دقة المعلومات والأسعار',
    'Accuracy of information and prices',
    [
      'الوصفات ومدد الطهي والتخزين والأسعار والمواسم والتقديرات والمقترحات في التطبيق إرشادية وتقريبية، وقد تختلف عن الواقع. الأسعار التي تراها هي التي أدخلتها أنت أو قيم تقريبية، وليست أسعاراً رسمية.',
      'يُقدَّم التطبيق «كما هو» لمساعدتك في التنظيم، وأنت المسؤول عن قراراتك الغذائية والمالية.',
    ],
    [
      'Recipes, cooking and storage times, prices, seasons, estimates and suggestions in the app are guidance and approximate, and may differ from reality. Prices you see are those you entered or approximate values, not official prices.',
      'The app is provided "as is" to help you stay organised, and you remain responsible for your food and financial decisions.',
    ],
  ),
  _PolicySection(
    'التغييرات على هذه السياسة',
    'Changes to this policy',
    [
      'قد نُحدّث هذه السياسة عند إضافة ميزات جديدة أو تغيّر المتطلبات القانونية. ستجد دائماً أحدث نسخة داخل التطبيق في هذه الصفحة، ويُعدّ استمرارك في استخدام التطبيق بعد التحديث موافقة عليه.',
      'تاريخ آخر تحديث: ديسمبر 2026.',
    ],
    [
      'We may update this policy when new features are added or legal requirements change. The latest version is always available inside the app on this page, and continuing to use the app after an update means you accept it.',
      'Last updated: December 2026.',
    ],
  ),
  _PolicySection(
    'التواصل معنا',
    'Contact us',
    [
      'لأي استفسار عن هذه السياسة أو عن خصوصيتك، تواصل مع المطوّر Ammar ZERODEV عبر الموقع: https://zerodev.site',
    ],
    [
      'For any question about this policy or your privacy, contact the developer Ammar ZERODEV through the website: https://zerodev.site',
    ],
  ),
];

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final l10n = AppL10n.of(context);
    return AppPage(
      title: l10n.privacyPolicy,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          Reveal(
            child: AppCard(
              glow: true,
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
              child: Column(
                children: [
                  const IconBadge(icon: LucideIcons.shieldCheck, size: 56),
                  const SizedBox(height: 12),
                  Text(l10n.privacyPolicy,
                      textAlign: TextAlign.center,
                      style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    tr(context, 'توفيري | TAWFEERI  •  الإصدار $_appVersion', 'Tawfeeri  •  Version $_appVersion'),
                    textAlign: TextAlign.center,
                    style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Tk.s12),
          for (var i = 0; i < _policySections.length; i++) ...[
            _PolicyBlock(index: i + 1, section: _policySections[i], isAr: isAr),
            const SizedBox(height: Tk.s12),
          ],
        ],
      ),
    );
  }
}

class _PolicyBlock extends StatelessWidget {
  const _PolicyBlock({required this.index, required this.section, required this.isAr});
  final int index;
  final _PolicySection section;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final paragraphs = isAr ? section.ar : section.en;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$index.  ${isAr ? section.titleAr : section.titleEn}',
            style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: context.sem.accentText),
          ),
          const SizedBox(height: 10),
          for (final p in paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(p, style: context.tt.bodyMedium?.copyWith(height: 1.7)),
            ),
        ],
      ),
    );
  }
}
