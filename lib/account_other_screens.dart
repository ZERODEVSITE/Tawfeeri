import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/about_details_screen.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/auto_backup.dart';
import 'package:tawfeeri/common_widgets.dart' show localizeDigits;
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/invoices_screen.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/native_bridge.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/privacy_policy_screen.dart';
import 'package:tawfeeri/profile_photo.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

export 'package:tawfeeri/privacy_policy_screen.dart' show PrivacyPolicyScreen;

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
              tr(context, 'بيض ولحوم ودجاج وأسماك وخضار وحبوب ومخبوزات وطنجرة ضغط وقلاية', 'Eggs, meat, poultry, fish, vegetables, grains, baking, pressure cooker, air fryer'), '/reference/cooking'),
          tile(Icons.kitchen_rounded, tr(context, 'جدول حفظ الطعام', 'Food storage guide'),
              tr(context, 'كم يوما في الثلاجة والفريزر', 'How long in the fridge and freezer'), '/reference/storage'),
          tile(Icons.restaurant_rounded, tr(context, 'السكاكين ودرجات الحرارة', 'Knives and temperatures'),
              tr(context, 'السكاكين والتقطيع والعناية ودرجات الاستواء والقلي', 'Knives, cuts, care, doneness and frying temperatures'), '/reference/knives'),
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
              '${l10n.versionLabel} $kAppVersion  •  ${l10n.privacyPolicy}', '/about'),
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
          Reveal(
            child: HeroCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IconBadge(icon: Icons.folder_special_rounded, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          tr(context, 'مجلد توفيري على هاتفك', 'Your Tawfeeri folder'),
                          style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Tk.s16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        Icon(Icons.folder_rounded, size: 20, color: context.sem.accentText),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            StorageService.rootHint,
                            textDirection: TextDirection.ltr,
                            style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Tk.s12),
                  Text(
                    tr(
                      context,
                      'فيه صور الفواتير (Invoices) والنسخ الاحتياطية (Backups) ويُنشأ تلقائيا.',
                      'Holds your scanned invoices (Invoices) and backups (Backups); created automatically.',
                    ),
                    style: context.tt.bodySmall?.copyWith(height: 1.6, color: context.sem.mutedText),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Tk.s16),
          const AutoBackupCard(),
          const SizedBox(height: Tk.s20),
          AppSection(tr(context, 'داخل مجلد توفيري', 'In the Tawfeeri folder')),
          _ActionTile(
            icon: Icons.save_alt_rounded,
            title: tr(context, 'حفظ نسخة في مجلد توفيري', 'Save a backup to the Tawfeeri folder'),
            subtitle: '${StorageService.rootHint}/${StorageService.backupsFolder}',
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
          _ActionTile(
            icon: Icons.folder_open_rounded,
            warn: true,
            title: tr(context, 'استعادة من مجلد توفيري', 'Restore from the Tawfeeri folder'),
            subtitle: tr(context, 'اختر إحدى النسخ المحفوظة هناك', 'Choose one of the backups saved there'),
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
                        leading: const IconBadge(icon: Icons.description_outlined, size: 42),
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
          const SizedBox(height: 10),
          AppSection(tr(context, 'خارج التطبيق', 'Outside the app')),
          _ActionTile(
            icon: LucideIcons.upload,
            title: l10n.exportJson,
            subtitle: tr(context, 'احفظ نسخة وشاركها', 'Save a copy and share it'),
            onTap: () async {
              final json = await ref.read(backupServiceProvider).exportFullBackupJson();
              await StorageService.saveBackup(json);
              await ref.read(backupServiceProvider).writeAndShare(json, 'tawfeeri_backup.json');
              if (!context.mounted) return;
              _snack(context, l10n.backupSuccess);
            },
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: LucideIcons.download,
            warn: true,
            title: l10n.importJson,
            subtitle: tr(context, 'اختر ملف نسخة من جهازك', 'Pick a backup file from your device'),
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
          _ActionTile(
            icon: LucideIcons.fileSpreadsheet,
            title: l10n.exportCsv,
            subtitle: tr(context, 'جدول المصروفات للفتح في Excel', 'Expenses table to open in Excel'),
            onTap: () async {
              final csv = await ref.read(backupServiceProvider).exportExpensesCsv();
              await ref.read(backupServiceProvider).writeAndShare(csv, 'tawfeeri_expenses.csv');
            },
          ),
          const SizedBox(height: Tk.s16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(18)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 20, color: context.sem.warning),
                const SizedBox(width: 10),
                Expanded(child: Text(l10n.restoreConfirmBody, style: context.tt.bodySmall?.copyWith(height: 1.6, color: context.sem.mutedText))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One backup action: a solid square icon, title, hint and a chevron.
/// [warn] marks actions that replace the current data (amber icon).
class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.title, required this.subtitle, required this.onTap, this.warn = false});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 22,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: warn ? context.sem.warning : Tk.accent, borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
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
          Icon(LucideIcons.chevronRight, size: 20, color: context.sem.mutedText),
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
            child: HeroCard(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  Image.asset('assets/logo_mark_gold.png', width: 120, fit: BoxFit.contain),
                  const SizedBox(height: 16),
                  Text(l10n.appTitle, textAlign: TextAlign.center, style: context.tt.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(l10n.appTagline, textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.sem.accentText, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AppChip(label: l10n.offlineBadge, icon: Icons.wifi_off_rounded, color: context.sem.success),
                      AppChip(label: '${l10n.versionLabel} $kAppVersion', icon: LucideIcons.tag),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Tk.s16),
          AppCard(
            radius: 22,
            padding: const EdgeInsets.all(Tk.s16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 5, height: 56, margin: const EdgeInsetsDirectional.only(end: 12), decoration: BoxDecoration(color: Tk.accent, borderRadius: BorderRadius.circular(4))),
                Expanded(child: Text(l10n.aboutDescription, style: context.tt.bodyMedium?.copyWith(height: 1.75))),
              ],
            ),
          ),
          const SizedBox(height: Tk.s12),
          AppCard(
            glow: true,
            radius: 22,
            padding: const EdgeInsets.all(14),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutAppScreen())),
            child: Row(
              children: [
                const IconBadge(icon: LucideIcons.bookOpen, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(context, 'عن التطبيق بالتفصيل', 'About the app in detail'), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900, fontSize: 16)),
                      const SizedBox(height: 3),
                      Text(
                        tr(context, 'كل مميزاته وما يقدمه وأين تُحفظ بياناتك', 'All its features, what it offers and where your data lives'),
                        style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.5),
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronRight, size: 20, color: context.sem.mutedText),
              ],
            ),
          ),
          const SizedBox(height: Tk.s20),
          AppSection(tr(context, 'المطور', 'Developer')),
          AppCard(
            glow: true,
            radius: 22,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const IconBadge(icon: LucideIcons.userCheck, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.developerLabel, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                      const SizedBox(height: 2),
                      Text(l10n.developerName, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.globe, size: 46),
            title: l10n.websiteLabel,
            subtitle: l10n.websiteUrl,
            trailing: const Icon(Icons.copy_rounded, size: 20),
            onTap: () => copy(l10n.websiteUrl),
          ),
          const SizedBox(height: Tk.s20),
          AppSection(tr(context, 'القانونية', 'Legal')),
          AppTile(
            leading: const IconBadge(icon: LucideIcons.shieldCheck, size: 46),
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
