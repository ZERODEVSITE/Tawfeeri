import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';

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

    return GlassPage(
      title: l10n.inventoryTitle,
      subtitle: count == null ? null : '$count ${ds.itemsInList}',
      fab: GlowFab(label: l10n.add, onPressed: () => _openForm()),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
        child: Column(
          children: [
            GlassSearch(hint: l10n.search, onChanged: (v) => setState(() => _query = v)),
            const SizedBox(height: 10),
            GlassSegments<String>(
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
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (all) {
          final q = _query.trim().toLowerCase();
          var items = q.isEmpty ? all : all.where((i) => i.name.toLowerCase().contains(q)).toList();
          if (_filter == 'low') items = items.where((i) => i.isLowStock).toList();
          if (_filter == 'expiring') items = items.where((i) => i.isExpiringSoon() || i.isExpired()).toList();

          if (items.isEmpty) {
            return GlassEmpty(
              icon: LucideIcons.package,
              message: all.isEmpty ? l10n.noDataYet : ds.nothingFound,
              actionLabel: all.isEmpty ? l10n.addInventoryItem : null,
              onAction: all.isEmpty ? () => _openForm() : null,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final item = items[idx];
              final expired = item.isExpired();
              final expiring = item.isExpiringSoon();
              final low = item.isLowStock;
              final tagColor = expired ? context.sem.danger : (expiring || low ? context.sem.warning : Tk.mint);
              final th = item.lowThreshold;
              return Reveal(
                delayMs: (idx.clamp(0, 8)) * 40,
                child: GlassTile(
                  onTap: () => _openForm(existing: item),
                  leading: IconOrb(icon: LucideIcons.package, size: 48, color: tagColor),
                  title: item.name,
                  subtitle: '${fmtNum(item.quantity)} ${localizedUnit(item.unit, l10n)}'
                      '${item.expiryDate != null ? ' • ${item.expiryDate}' : ''}',
                  extra: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (expired || expiring || low)
                        StatusTag(label: expired ? l10n.expired : (expiring ? l10n.expiringSoon : l10n.lowStock), color: tagColor),
                      if (th != null && th > 0) ...[
                        const SizedBox(height: 6),
                        GlowBar(value: (item.quantity / (th * 3)).clamp(0.04, 1.0), color: tagColor, height: 6),
                      ],
                    ],
                  ),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MiniAction(
                            icon: LucideIcons.minusCircle,
                            onTap: () async {
                              if (item.id == null) return;
                              await ref.read(inventoryRepoProvider).adjustQuantity(item.id!, -1);
                              refreshAllData(ref);
                            },
                          ),
                          MiniAction(
                            icon: LucideIcons.plusCircle,
                            color: Tk.mint,
                            onTap: () async {
                              if (item.id == null) return;
                              await ref.read(inventoryRepoProvider).adjustQuantity(item.id!, 1);
                              refreshAllData(ref);
                            },
                          ),
                        ],
                      ),
                      MiniAction(
                        icon: LucideIcons.trash2,
                        color: context.sem.danger,
                        onTap: () async {
                          if (item.id == null) return;
                          await ref.read(inventoryRepoProvider).delete(item.id!);
                          refreshAllData(ref);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
