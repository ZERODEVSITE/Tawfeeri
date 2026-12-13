import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';

class ShoppingScreen extends ConsumerWidget {
  const ShoppingScreen({super.key});

  Future<void> _generateFromMealPlan(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final plan = await ref.read(mealPlanRepoProvider).getActivePlan();
    if (plan == null || plan.id == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.noMealPlanYet)));
      }
      return;
    }
    final planItems = await ref.read(mealPlanRepoProvider).getItemsForPlan(plan.id!);
    final plannedRecipes = <({Recipe recipe, int servings})>[];
    for (final pi in planItems) {
      if (pi.cooked || pi.recipeId == null) continue;
      final detail = await ref.read(recipeRepoProvider).getRecipeDetail(pi.recipeId!);
      if (detail != null) {
        plannedRecipes.add((recipe: detail, servings: pi.servings));
      }
    }
    final inv = await ref.read(inventoryRepoProvider).getAll();
    final needs = await ref.read(shoppingGeneratorProvider).generateFromRecipes(
          plannedRecipes: plannedRecipes,
          inventory: inv,
          lang: lang,
        );
    await ref.read(shoppingRepoProvider).createListWithItems(
          planId: plan.id,
          title: l10n.shoppingTitle,
          items: needs,
        );
    refreshAllData(ref);
  }

  Future<void> _recordPurchase(BuildContext context, WidgetRef ref, List<ShoppingListItem> items) async {
    final l10n = AppL10n.of(context);
    final bought = items.where((i) => i.isBought).toList();
    if (bought.isEmpty) return;
    final total = bought.fold<Money>(Money.zero, (s, i) => s + i.estPrice);
    if (total.minor <= 0) return;

    await ref.read(budgetRepoProvider).saveExpense(
          Expense(
            amount: total,
            categoryCode: 'groceries',
            spentAt: DateTime.now().toUtc().toIso8601String(),
            note: '${l10n.shoppingTitle} (${bought.length})',
          ),
        );
    refreshAllData(ref);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.savedSuccess)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final shopAsync = ref.watch(activeShoppingListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingTitle),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.scanLine),
            tooltip: l10n.invoiceScannerTitle,
            onPressed: () => context.push('/invoice-scanner'),
          ),
          IconButton(
            icon: const Icon(LucideIcons.share2),
            tooltip: l10n.shareList,
            onPressed: () {
              final items = shopAsync.valueOrNull?.items ?? [];
              if (items.isEmpty) return;
              final text = items.map((i) => '- ${i.name}: ${i.quantity} ${localizedUnit(i.unit, l10n)}').join('\n');
              Share.share('${l10n.shoppingTitle}\n$text');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s8, Tk.s16, Tk.s8),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _generateFromMealPlan(context, ref),
                    icon: const Icon(LucideIcons.sparkles, size: 18),
                    label: Text(l10n.generateFromPlan),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: l10n.addManualItem,
                  onPressed: () => _showAddManualDialog(context, ref, shopAsync.valueOrNull?.list),
                  icon: const Icon(LucideIcons.plus),
                ),
              ],
            ),
          ),
          Expanded(
            child: shopAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(child: Text(l10n.errorGeneric)),
              data: (data) {
                if (data.items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(Tk.s16),
                    child: EmptyStateCard(
                      icon: LucideIcons.shoppingCart,
                      message: l10n.noDataYet,
                      actionLabel: l10n.generateFromPlan,
                      onAction: () => _generateFromMealPlan(context, ref),
                    ),
                  );
                }

                final boughtCount = data.items.where((i) => i.isBought).length;
                final totalEst = data.items.fold<Money>(Money.zero, (s, i) => s + i.estPrice);

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: 4),
                      child: Row(
                        children: [
                          Text('${l10n.estCost}: ${formatMoney(totalEst, context)}', style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          const Spacer(),
                          if (boughtCount > 0)
                            TextButton.icon(
                              onPressed: () => _recordPurchase(context, ref, data.items),
                              icon: const Icon(LucideIcons.check, size: 16),
                              label: Text(l10n.confirmPurchase),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(Tk.s16),
                        itemCount: data.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, idx) {
                          final item = data.items[idx];
                          return Card(
                            child: CheckboxListTile(
                              value: item.isBought,
                              onChanged: (v) async {
                                if (item.id == null) return;
                                await ref.read(shoppingRepoProvider).toggleBought(item.id!, v ?? false);
                                refreshAllData(ref);
                              },
                              title: Text(
                                item.name,
                                style: TextStyle(
                                  decoration: item.isBought ? TextDecoration.lineThrough : null,
                                  color: item.isBought ? context.sem.mutedText : null,
                                ),
                              ),
                              subtitle: Text(
                                '${item.quantity} ${localizedUnit(item.unit, l10n)} • ${formatMoney(item.estPrice, context)}'
                                '${item.suggestedStoreName != null ? ' • ${item.suggestedStoreName}' : ''}',
                              ),
                              secondary: IconButton(
                                icon: const Icon(LucideIcons.trash2, size: 18),
                                onPressed: () async {
                                  if (item.id == null) return;
                                  await ref.read(shoppingRepoProvider).deleteItem(item.id!);
                                  refreshAllData(ref);
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddManualDialog(BuildContext context, WidgetRef ref, ShoppingList? active) async {
    final l10n = AppL10n.of(context);
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();
    Unit unit = Unit.piece;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(l10n.addManualItem),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: l10n.productName)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: l10n.quantity),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<Unit>(
                      initialValue: unit,
                      items: Unit.values.map((u) => DropdownMenuItem(value: u, child: Text(localizedUnit(u, l10n)))).toList(),
                      onChanged: (u) => setS(() => unit = u ?? Unit.piece),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: '${l10n.estCost} (${l10n.optional})'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
          ],
        ),
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final qty = double.tryParse(qtyCtrl.text.trim()) ?? 1.0;
      final price = Money.tryParse(priceCtrl.text) ?? Money.zero;
      if (active?.id != null) {
        await ref.read(shoppingRepoProvider).addManualItem(
              listId: active!.id!,
              name: nameCtrl.text.trim(),
              quantity: qty,
              unit: unit,
              estPrice: price,
            );
      } else {
        await ref.read(shoppingRepoProvider).createListWithItems(
          title: l10n.shoppingTitle,
          items: [
            (
              productId: null,
              name: nameCtrl.text.trim(),
              quantity: qty,
              unit: unit,
              estPrice: price,
              suggestedStoreId: null,
              isManual: true,
            ),
          ],
        );
      }
      refreshAllData(ref);
    }
  }
}
