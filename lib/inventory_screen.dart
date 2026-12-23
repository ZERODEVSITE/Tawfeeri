import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _query = '';
  String _filter = 'all'; // all | low | expiring

  Future<void> _openForm({InventoryItem? existing}) async {
    final item = await InventoryForm.show(context, existing: existing);
    if (item == null) return;
    await ref.read(inventoryRepoProvider).save(item);
    refreshAllData(ref);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppL10n.of(context).savedSuccess)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final invAsync = ref.watch(inventoryListProvider);
    final count = invAsync.valueOrNull?.length;

    return AppPage(
      title: l10n.inventoryTitle,
      subtitle: count == null ? null : '$count ${ds.itemsInList}',
      fab: AppFab(label: l10n.add, onPressed: () => _openForm()),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
        child: Column(
          children: [
            AppSearch(hint: l10n.search, onChanged: (v) => setState(() => _query = v)),
            const SizedBox(height: 10),
            AppSegments<String>(
              value: _filter,
              onChanged: (v) => setState(() => _filter = v),
              items: [
                (value: 'all', label: l10n.all),
                (value: 'low', label: l10n.lowStock),
                (value: 'expiring', label: l10n.expiringSoon),
              ],
            ),
          ],
        ),
      ),
      body: invAsync.when(
        loading: () => const SkeletonList(count: 6),
        error: (_, __) => AppEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (all) {
          final q = _query.trim().toLowerCase();
          var items = q.isEmpty ? all : all.where((i) => i.name.toLowerCase().contains(q)).toList();
          if (_filter == 'low') items = items.where((i) => i.isLowStock).toList();
          if (_filter == 'expiring') items = items.where((i) => i.isExpiringSoon() || i.isExpired()).toList();

          if (items.isEmpty) {
            return AppEmpty(
              icon: LucideIcons.package,
              message: all.isEmpty ? l10n.noDataYet : ds.nothingFound,
              actionLabel: all.isEmpty ? l10n.addInventoryItem : null,
              onAction: all.isEmpty ? () => _openForm() : null,
            );
          }

          final lang = Localizations.localeOf(context).languageCode;
          String dg(Object v) => localizeDigits('$v', lang);
          final lowCount = all.where((i) => i.isLowStock).length;
          final expCount = all.where((i) => i.isExpiringSoon() || i.isExpired()).length;

          /// Days until expiry (negative once expired), or null when no date is set.
          int? daysLeft(InventoryItem i) {
            final d = i.expiryDate == null ? null : DateTime.tryParse(i.expiryDate!);
            if (d == null) return null;
            final today = DateTime.now();
            return DateTime(d.year, d.month, d.day).difference(DateTime(today.year, today.month, today.day)).inDays;
          }

          Widget summary(String filter, IconData icon, String label, int n, Color color) {
            final selected = _filter == filter;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _filter = filter),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                  decoration: BoxDecoration(
                    color: context.sem.cardFill,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: selected ? Tk.accent : context.sem.cardBorder, width: selected ? 2 : 1.2),
                  ),
                  child: Column(
                    children: [
                      Icon(icon, size: 20, color: readableOn(context, color)),
                      const SizedBox(height: 6),
                      Text(dg(n), style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w900, height: 1.1)),
                      const SizedBox(height: 2),
                      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                    ],
                  ),
                ),
              ),
            );
          }

          Widget stepButton(IconData icon, VoidCallback onTap, {bool strong = false}) => Material(
                color: strong ? Tk.accent : context.sem.raised,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onTap,
                  child: SizedBox(width: 38, height: 38, child: Icon(icon, size: 20, color: strong ? Colors.white : null)),
                ),
              );

          return ListView(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            children: [
              Row(
                children: [
                  summary('all', LucideIcons.package, l10n.all, all.length, Tk.accent),
                  const SizedBox(width: 10),
                  summary('low', Icons.trending_down_rounded, l10n.lowStock, lowCount, context.sem.warning),
                  const SizedBox(width: 10),
                  summary('expiring', Icons.timer_outlined, l10n.expiringSoon, expCount, context.sem.danger),
                ],
              ),
              const SizedBox(height: Tk.s16),
              for (final item in items) ...[
                Builder(builder: (context) {
                  final expired = item.isExpired();
                  final expiring = item.isExpiringSoon();
                  final low = item.isLowStock;
                  final warn = expired || expiring || low;
                  final statusColor = expired ? context.sem.danger : (expiring || low ? context.sem.warning : Tk.accent);
                  final days = daysLeft(item);
                  final daysText = days == null
                      ? null
                      : (days < 0
                          ? tr(context, 'منتهي منذ ${dg(-days)} يوم', 'Expired ${-days} d ago')
                          : (days == 0 ? tr(context, 'ينتهي اليوم', 'Expires today') : tr(context, 'باقي ${dg(days)} يوم', '$days d left')));
                  return AppCard(
                    radius: 22,
                    glow: false,
                    padding: const EdgeInsets.all(14),
                    onTap: () => _openForm(existing: item),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(16)),
                              child: const Icon(LucideIcons.package, color: Colors.white, size: 26),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.name, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900, fontSize: 16, height: 1.3)),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      if (warn)
                                        StatusTag(
                                          label: expired ? l10n.expired : (expiring ? l10n.expiringSoon : l10n.lowStock),
                                          color: statusColor,
                                        ),
                                      if (daysText != null) AppChip(label: daysText, icon: Icons.timer_outlined, color: expired ? context.sem.danger : null),
                                      if (item.expiryDate != null) AppChip(label: dg(item.expiryDate!), icon: LucideIcons.calendar),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            MiniAction(
                              icon: LucideIcons.trash2,
                              color: context.sem.danger,
                              onTap: () async {
                                if (item.id == null) return;
                                await deleteWithUndo(context, ref, 'inventory', item.id!);
                              },
                            ),
                          ],
                        ),
                        if (item.lowThreshold != null && item.lowThreshold! > 0) ...[
                          const SizedBox(height: 12),
                          AppProgress(
                            value: (item.quantity / (item.lowThreshold! * 3)).clamp(0.04, 1.0),
                            color: low || expired ? statusColor : Tk.accent,
                            height: 8,
                          ),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            children: [
                              stepButton(LucideIcons.minusCircle, () async {
                                if (item.id == null) return;
                                await ref.read(inventoryRepoProvider).adjustQuantity(item.id!, -1);
                                refreshAllData(ref);
                              }),
                              Expanded(
                                child: Center(
                                  child: Text(
                                    '${dg(fmtNum(item.quantity))} ${localizedUnit(item.unit, l10n)}',
                                    style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ),
                              stepButton(LucideIcons.plusCircle, () async {
                                if (item.id == null) return;
                                await ref.read(inventoryRepoProvider).adjustQuantity(item.id!, 1);
                                refreshAllData(ref);
                              }, strong: true),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}
