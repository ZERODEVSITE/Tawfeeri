import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final invAsync = ref.watch(inventoryListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.inventoryTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showItemDialog(context),
        child: const Icon(LucideIcons.plus),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Tk.s16),
            child: TextField(
              decoration: InputDecoration(
                hintText: l10n.search,
                prefixIcon: const Icon(LucideIcons.search, size: 18),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: invAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(child: Text(l10n.errorGeneric)),
              data: (all) {
                final q = _query.trim().toLowerCase();
                final items = q.isEmpty ? all : all.where((i) => i.name.toLowerCase().contains(q)).toList();
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(Tk.s16),
                    child: EmptyStateCard(
                      icon: LucideIcons.package,
                      message: l10n.noDataYet,
                      actionLabel: l10n.addInventoryItem,
                      onAction: () => _showItemDialog(context),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, 80),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final item = items[idx];
                    final expired = item.isExpired();
                    final expiring = item.isExpiringSoon();
                    return Card(
                      child: ListTile(
                        title: Text(item.name, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${item.quantity} ${localizedUnit(item.unit, l10n)}'),
                            if (expired || expiring || item.isLowStock)
                              Text(
                                expired
                                    ? l10n.expired
                                    : (expiring ? l10n.expiringSoon : l10n.lowStock),
                                style: context.tt.labelSmall?.copyWith(
                                  color: expired ? context.sem.danger : context.sem.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(LucideIcons.minusCircle, size: 20),
                              onPressed: () async {
                                if (item.id == null) return;
                                await ref.read(inventoryRepoProvider).adjustQuantity(item.id!, -1);
                                refreshAllData(ref);
                              },
                            ),
                            IconButton(
                              icon: const Icon(LucideIcons.plusCircle, size: 20),
                              onPressed: () async {
                                if (item.id == null) return;
                                await ref.read(inventoryRepoProvider).adjustQuantity(item.id!, 1);
                                refreshAllData(ref);
                              },
                            ),
                            IconButton(
                              icon: const Icon(LucideIcons.trash2, size: 18),
                              onPressed: () async {
                                if (item.id == null) return;
                                await ref.read(inventoryRepoProvider).delete(item.id!);
                                refreshAllData(ref);
                              },
                            ),
                          ],
                        ),
                        onTap: () => _showItemDialog(context, existing: item),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showItemDialog(BuildContext context, {InventoryItem? existing}) async {
    final l10n = AppL10n.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final qtyCtrl = TextEditingController(text: (existing?.quantity ?? 1).toString());
    final expiryCtrl = TextEditingController(text: existing?.expiryDate ?? '');
    final priceCtrl = TextEditingController(
      text: existing?.purchasePrice != null ? existing!.purchasePrice!.major.toString() : '',
    );
    Unit unit = existing?.unit ?? Unit.kg;
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing == null ? l10n.addInventoryItem : l10n.editInventoryItem),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: l10n.productName),
                    validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(labelText: l10n.quantity),
                          validator: (v) => double.tryParse(v ?? '') == null ? l10n.invalidNumber : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<Unit>(
                          initialValue: unit,
                          items: Unit.values.map((u) => DropdownMenuItem(value: u, child: Text(localizedUnit(u, l10n)))).toList(),
                          onChanged: (u) => setS(() => unit = u ?? Unit.kg),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: '${l10n.purchasePrice} (${l10n.optional})'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: expiryCtrl,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: '${l10n.expiryDate} (${l10n.optional})',
                      suffixIcon: const Icon(LucideIcons.calendar, size: 18),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now().subtract(const Duration(days: 30)),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (picked != null) {
                        expiryCtrl.text = picked.toIso8601String().substring(0, 10);
                      }
                    },
                  ),
                ],
              ),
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
      await ref.read(inventoryRepoProvider).save(
            InventoryItem(
              id: existing?.id,
              productId: existing?.productId,
              name: nameCtrl.text.trim(),
              quantity: double.parse(qtyCtrl.text.trim()),
              unit: unit,
              purchasePrice: Money.tryParse(priceCtrl.text),
              purchaseDate: existing?.purchaseDate ?? DateTime.now().toIso8601String().substring(0, 10),
              expiryDate: expiryCtrl.text.trim().isEmpty ? null : expiryCtrl.text.trim(),
              lowThreshold: existing?.lowThreshold ?? 1.0,
            ),
          );
      refreshAllData(ref);
    }
  }
}
