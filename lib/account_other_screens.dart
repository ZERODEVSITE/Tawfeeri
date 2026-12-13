import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/ocr_service.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final tiles = [
      (icon: LucideIcons.users, title: l10n.householdTitle, route: '/household'),
      (icon: LucideIcons.wallet, title: l10n.budgetTitle, route: '/budget'),
      (icon: LucideIcons.store, title: l10n.storesTitle, route: '/stores'),
      (icon: LucideIcons.tag, title: l10n.productsTitle, route: '/products'),
      (icon: LucideIcons.bookOpen, title: l10n.recipesTitle, route: '/recipes'),
      (icon: LucideIcons.chefHat, title: l10n.whatCanICook, route: '/smart-cook'),
      (icon: LucideIcons.scanLine, title: l10n.invoiceScannerTitle, route: '/invoice-scanner'),
      (icon: LucideIcons.bell, title: l10n.notificationsTitle, route: '/notifications'),
      (icon: LucideIcons.databaseBackup, title: l10n.backupTitle, route: '/backup'),
      (icon: LucideIcons.settings, title: l10n.settingsTitle, route: '/settings'),
      (icon: LucideIcons.info, title: l10n.aboutTitle, route: '/about'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navAccount)),
      body: ListView.separated(
        padding: const EdgeInsets.all(Tk.s16),
        itemCount: tiles.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, idx) {
          final t = tiles[idx];
          return Card(
            child: ListTile(
              leading: Icon(t.icon, color: context.cs.primary),
              title: Text(t.title, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
              trailing: const Icon(LucideIcons.chevronRight, size: 18),
              onTap: () => context.push(t.route),
            ),
          );
        },
      ),
    );
  }
}

class HouseholdScreen extends ConsumerWidget {
  const HouseholdScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final membersAsync = ref.watch(householdMembersProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.householdTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showMemberDialog(context, ref),
        child: const Icon(LucideIcons.userPlus),
      ),
      body: membersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(l10n.errorGeneric)),
        data: (members) {
          if (members.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(Tk.s16),
              child: EmptyStateCard(
                icon: LucideIcons.users,
                message: l10n.noDataYet,
                actionLabel: l10n.addMember,
                onAction: () => _showMemberDialog(context, ref),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(Tk.s16),
            itemCount: members.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final m = members[idx];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(m.name.isNotEmpty ? m.name[0] : '?')),
                  title: Text(m.name, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  subtitle: Text('${l10n.portionFactor}: ${m.portionFactor}${m.allergies != null ? ' • ${m.allergies}' : ''}'),
                  trailing: IconButton(
                    icon: const Icon(LucideIcons.trash2, size: 18),
                    onPressed: () async {
                      if (m.id == null) return;
                      await ref.read(householdRepoProvider).deleteMember(m.id!);
                      refreshAllData(ref);
                    },
                  ),
                  onTap: () => _showMemberDialog(context, ref, existing: m),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showMemberDialog(BuildContext context, WidgetRef ref, {HouseholdMember? existing}) async {
    final l10n = AppL10n.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final factorCtrl = TextEditingController(text: (existing?.portionFactor ?? 1.0).toString());
    final allergyCtrl = TextEditingController(text: existing?.allergies ?? '');
    String ageGroup = existing?.ageGroup ?? 'adult';
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing == null ? l10n.addMember : l10n.editMember),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: l10n.memberName),
                  validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: ageGroup,
                  items: [
                    DropdownMenuItem(value: 'child', child: Text(l10n.ageChild)),
                    DropdownMenuItem(value: 'teen', child: Text(l10n.ageTeen)),
                    DropdownMenuItem(value: 'adult', child: Text(l10n.ageAdult)),
                    DropdownMenuItem(value: 'senior', child: Text(l10n.ageSenior)),
                  ],
                  onChanged: (v) => setS(() => ageGroup = v ?? 'adult'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: factorCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l10n.portionFactor),
                ),
                const SizedBox(height: 10),
                TextFormField(controller: allergyCtrl, decoration: InputDecoration(labelText: l10n.allergies)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await ref.read(householdRepoProvider).saveMember(
            HouseholdMember(
              id: existing?.id,
              name: nameCtrl.text.trim(),
              ageGroup: ageGroup,
              portionFactor: double.tryParse(factorCtrl.text.trim()) ?? 1.0,
              allergies: allergyCtrl.text.trim().isEmpty ? null : allergyCtrl.text.trim(),
              createdAt: existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
            ),
          );
      refreshAllData(ref);
    }
  }
}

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

  Future<void> _scan(ImageSource source) async {
    final l10n = AppL10n.of(context);
    try {
      final file = await _picker.pickImage(source: source);
      if (file == null) return;
      setState(() => _scanning = true);
      final res = await ref.read(ocrServiceProvider).extractFromImage(file.path);
      setState(() {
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.invoiceScannerTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Tk.s16),
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _scanning ? null : () => _scan(ImageSource.camera),
                  icon: const Icon(LucideIcons.camera, size: 18),
                  label: Text(l10n.pickFromCamera),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _scanning ? null : () => _scan(ImageSource.gallery),
                  icon: const Icon(LucideIcons.image, size: 18),
                  label: Text(l10n.pickFromGallery),
                ),
              ),
            ],
          ),
          if (_scanning) ...[
            const SizedBox(height: Tk.s16),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(l10n.ocrExtracting, textAlign: TextAlign.center),
          ],
          if (_ocrResult != null && _ocrResult!.items.isNotEmpty) ...[
            const SizedBox(height: Tk.s16),
            Card(
              child: Column(
                children: _ocrResult!.items
                    .map((i) => ListTile(
                          title: Text(i.name),
                          trailing: Text(formatMoney(i.price, context)),
                        ))
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: Tk.s20),
          TextField(
            controller: _totalCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l10n.invoiceTotal),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            decoration: InputDecoration(labelText: l10n.expenseNote),
          ),
          const SizedBox(height: Tk.s20),
          FilledButton.icon(
            onPressed: _saveExpense,
            icon: const Icon(LucideIcons.check, size: 18),
            label: Text(l10n.saveInvoiceExpense),
          ),
        ],
      ),
    );
  }
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final notifsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(notificationRepoProvider).markAllRead();
              refreshAllData(ref);
            },
            child: Text(l10n.markAllRead),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(Tk.s16),
        children: [
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(l10n.notifMealPlan),
                  value: settings.notifMealPlan,
                  onChanged: (v) => ref.read(settingsControllerProvider.notifier).updateNotifications(mealPlan: v),
                ),
                SwitchListTile(
                  title: Text(l10n.notifExpiry),
                  value: settings.notifExpiry,
                  onChanged: (v) => ref.read(settingsControllerProvider.notifier).updateNotifications(expiry: v),
                ),
                SwitchListTile(
                  title: Text(l10n.notifLowStock),
                  value: settings.notifLowStock,
                  onChanged: (v) => ref.read(settingsControllerProvider.notifier).updateNotifications(lowStock: v),
                ),
                SwitchListTile(
                  title: Text(l10n.notifBudget),
                  value: settings.notifBudget,
                  onChanged: (v) => ref.read(settingsControllerProvider.notifier).updateNotifications(budget: v),
                ),
                SwitchListTile(
                  title: Text(l10n.notifShopping),
                  value: settings.notifShopping,
                  onChanged: (v) => ref.read(settingsControllerProvider.notifier).updateNotifications(shopping: v),
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),
          notifsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Text(l10n.errorGeneric),
            data: (list) {
              if (list.isEmpty) {
                return EmptyStateCard(icon: LucideIcons.bellOff, message: l10n.noDataYet);
              }
              return Card(
                child: Column(
                  children: list
                      .map((n) => ListTile(
                            leading: Icon(LucideIcons.bell, color: n.isRead ? context.sem.mutedText : context.cs.primary),
                            title: Text(n.title),
                            subtitle: Text(n.body),
                          ))
                      .toList(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class BackupScreen extends ConsumerWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Tk.s16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(LucideIcons.upload, color: context.cs.primary),
                  title: Text(l10n.exportJson),
                  onTap: () async {
                    final json = await ref.read(backupServiceProvider).exportFullBackupJson();
                    await ref.read(backupServiceProvider).writeAndShare(json, 'tawfeeri_backup.json');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.backupSuccess)));
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Icon(LucideIcons.download, color: context.cs.primary),
                  title: Text(l10n.importJson),
                  onTap: () async {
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
                    if (confirm != true) return;
                    final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
                    if (picked == null || picked.files.single.path == null) return;
                    final content = await File(picked.files.single.path!).readAsString();
                    await ref.read(backupServiceProvider).importFullBackupJson(content);
                    refreshAllData(ref);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.restoreSuccess)));
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Icon(LucideIcons.fileSpreadsheet, color: context.cs.primary),
                  title: Text(l10n.exportCsv),
                  onTap: () async {
                    final csv = await ref.read(backupServiceProvider).exportExpensesCsv();
                    await ref.read(backupServiceProvider).writeAndShare(csv, 'tawfeeri_expenses.csv');
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final settings = ref.watch(settingsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Tk.s16),
        children: [
          Text(l10n.language, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'ar', label: Text(l10n.arabic)),
              ButtonSegment(value: 'en', label: Text(l10n.english)),
            ],
            selected: {settings.localeCode},
            onSelectionChanged: (s) => ref.read(settingsControllerProvider.notifier).setLocale(s.first),
          ),
          const SizedBox(height: Tk.s24),
          Text(l10n.themeMode, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(value: ThemeMode.system, label: Text(l10n.themeSystem)),
              ButtonSegment(value: ThemeMode.light, label: Text(l10n.themeLight)),
              ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (s) => ref.read(settingsControllerProvider.notifier).setThemeMode(s.first),
          ),
          const SizedBox(height: Tk.s24),
          Card(
            child: ListTile(
              leading: Icon(LucideIcons.coins, color: context.cs.primary),
              title: Text(l10n.currency),
              subtitle: Text(l10n.currencyEgp),
            ),
          ),
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Tk.s16),
        children: [
          Center(
            child: Column(
              children: [
                Image.asset('assets/logo_mark_gold.png', width: 84, height: 84),
                const SizedBox(height: 12),
                Text(l10n.appTitle, style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(l10n.appTagline, style: context.tt.bodyMedium?.copyWith(color: context.cs.primary)),
                const SizedBox(height: 8),
                Chip(label: Text(l10n.offlineBadge)),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Tk.s16),
              child: Text(l10n.aboutDescription, style: context.tt.bodyMedium),
            ),
          ),
          const SizedBox(height: Tk.s12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(LucideIcons.userCheck),
                  title: Text(l10n.developerLabel),
                  subtitle: Text(l10n.developerName),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(LucideIcons.globe),
                  title: Text(l10n.websiteLabel),
                  subtitle: Text(l10n.websiteUrl),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(LucideIcons.tag),
                  title: Text(l10n.versionLabel),
                  subtitle: const Text('1.0.0'),
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(LucideIcons.shieldCheck),
                  title: Text(l10n.privacyPolicy),
                  subtitle: Text(l10n.privacyPolicyBody),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(LucideIcons.fileText),
                  title: Text(l10n.licenses),
                  onTap: () => showLicensePage(context: context, applicationName: l10n.appTitle, applicationVersion: '1.0.0'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
