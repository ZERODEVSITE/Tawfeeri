import 'package:flutter/material.dart';
import 'package:tawfeeri/tr.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/store_prices_sheet.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/add_forms.dart';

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
    // Also corrects the estimates of items carried over from the old list.
    await ref.read(shoppingRepoProvider).repriceActiveList();
    refreshAllData(ref);
  }

  Future<void> _recordPurchase(BuildContext context, WidgetRef ref, List<ShoppingListItem> items) async {
    final l10n = AppL10n.of(context);
    final bought = items.where((i) => i.isBought).toList();
    if (bought.isEmpty) return;
    final total = bought.fold<Money>(Money.zero, (s, i) => s + i.estPrice);
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final repo = ref.read(shoppingRepoProvider);
    final done = tr(context, 'تم تسجيل المشتريات وإضافتها للمخزون', 'Purchase recorded and added to inventory');

    final paid = await showDialog<Money>(
      context: context,
      builder: (_) => _PaidDialog(count: bought.length, estimate: total),
    );
    if (paid == null) return;
    await repo.checkout(listId: bought.first.listId, paid: paid, note: l10n.shoppingTitle);
    refreshContainer(container);
    messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final shopAsync = ref.watch(activeShoppingListProvider);

    return AppPage(
      title: l10n.shoppingTitle,
      fab: AppFab(label: l10n.add, onPressed: () => _addItem(context, ref, shopAsync.valueOrNull?.list)),
      actions: [
        BarAction(
          icon: LucideIcons.scanLine,
          tooltip: l10n.invoiceScannerTitle,
          onTap: () => context.push('/invoice-scanner'),
        ),
        BarAction(
          icon: LucideIcons.share2,
          tooltip: l10n.shareList,
          onTap: () {
            final items = shopAsync.valueOrNull?.items ?? [];
            if (items.isEmpty) return;
            final text = items.map((i) => '- ${i.name}: ${i.quantity} ${localizedUnit(i.unit, l10n)}').join('\n');
            Share.share('${l10n.shoppingTitle}\n$text');
          },
        ),
      ],
      body: shopAsync.when(
        loading: () => const SkeletonList(count: 6, itemHeight: 70),
        error: (_, __) => AppEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (data) {
          if (data.items.isEmpty) {
            return AppEmpty(
              icon: LucideIcons.shoppingCart,
              message: l10n.noDataYet,
              actionLabel: l10n.generateFromPlan,
              onAction: () => _generateFromMealPlan(context, ref),
            );
          }

          final lang = Localizations.localeOf(context).languageCode;
          String dg(Object v) => localizeDigits('$v', lang);
          final bought = data.items.where((i) => i.isBought).toList();
          final pending = data.items.where((i) => !i.isBought).toList();
          final boughtCount = bought.length;
          final totalEst = data.items.fold<Money>(Money.zero, (s, i) => s + i.estPrice);
          final pendingCost = pending.fold<Money>(Money.zero, (s, i) => s + i.estPrice);
          final boughtCost = bought.fold<Money>(Money.zero, (s, i) => s + i.estPrice);
          final progress = data.items.isEmpty ? 0.0 : boughtCount / data.items.length;

          Widget itemRow(ShoppingListItem item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Opacity(
                  opacity: item.isBought ? 0.7 : 1,
                  child: AppCard(
                    radius: 22,
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                    onTap: () async {
                      if (item.id == null) return;
                      await ref.read(shoppingRepoProvider).toggleBought(item.id!, !item.isBought);
                      refreshAllData(ref);
                    },
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: item.isBought ? Tk.accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: item.isBought ? Tk.accent : context.sem.mutedText, width: 2),
                          ),
                          child: item.isBought ? const Icon(LucideIcons.check, size: 20, color: Colors.white) : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: context.tt.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  height: 1.3,
                                  decoration: item.isBought ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  AppChip(label: '${dg(fmtNum(item.quantity))} ${localizedUnit(item.unit, l10n)}'),
                                  AppChip(label: formatMoney(item.estPrice, context), icon: LucideIcons.wallet),
                                  if (item.suggestedStoreName != null) AppChip(label: item.suggestedStoreName!, icon: LucideIcons.store),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (item.productId != null)
                          MiniAction(
                            icon: LucideIcons.store,
                            tooltip: l10n.recordStorePrice,
                            onTap: () async {
                              final product = await ref.read(storeProductRepoProvider).getProduct(item.productId!);
                              if (product != null && context.mounted) await showStorePrices(context, product);
                            },
                          ),
                        MiniAction(
                          icon: LucideIcons.trash2,
                          color: context.sem.danger,
                          onTap: () async {
                            if (item.id == null) return;
                            await deleteWithUndo(context, ref, 'shopping_list_items', item.id!);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );

          Widget sectionTitle(String title, int count, {Color color = Tk.accent}) => Padding(
                padding: const EdgeInsets.only(top: Tk.s8, bottom: 10),
                child: Row(
                  children: [
                    Container(width: 5, height: 24, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(title, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900))),
                    Container(
                      constraints: const BoxConstraints(minWidth: 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(12)),
                      child: Text(dg(count), textAlign: TextAlign.center, style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
              );

          return ListView(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            children: [
              Reveal(
                child: HeroCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.estCost, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(formatMoney(totalEst, context), style: context.tt.displaySmall?.copyWith(fontSize: 46, fontWeight: FontWeight.w900, height: 1.1)),
                      ),
                      const SizedBox(height: Tk.s16),
                      AppProgress(value: progress, height: 14),
                      const SizedBox(height: 8),
                      Text('${dg(boughtCount)} / ${dg(data.items.length)} • ${l10n.bought}', style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: Tk.s16),
                      Row(
                        children: [
                          Expanded(child: _ListStat(icon: LucideIcons.shoppingCart, label: tr(context, 'لسه هتشتريه', 'Still to buy'), value: formatMoney(pendingCost, context))),
                          const SizedBox(width: 10),
                          Expanded(child: _ListStat(icon: LucideIcons.check, label: tr(context, 'اشتريته', 'Bought'), value: formatMoney(boughtCost, context))),
                        ],
                      ),
                      const SizedBox(height: Tk.s16),
                      Row(
                        children: [
                          Expanded(
                            child: AppPill(
                              label: l10n.generateFromPlan,
                              icon: LucideIcons.sparkles,
                              onTap: () => _generateFromMealPlan(context, ref),
                            ),
                          ),
                          if (boughtCount > 0) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: AppPill(
                                label: l10n.confirmPurchase,
                                icon: LucideIcons.check,
                                filled: true,
                                onTap: () => _recordPurchase(context, ref, data.items),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Tk.s20),
              if (pending.isNotEmpty) ...[
                sectionTitle(tr(context, 'للشراء', 'To buy'), pending.length),
                for (final item in pending) itemRow(item),
              ],
              if (bought.isNotEmpty) ...[
                const SizedBox(height: Tk.s8),
                sectionTitle(l10n.bought, bought.length, color: context.sem.success),
                for (final item in bought) itemRow(item),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _addItem(BuildContext context, WidgetRef ref, ShoppingList? active) async {
    final l10n = AppL10n.of(context);
    final d = await ShoppingItemForm.show(context);
    if (d == null) return;
    final repo = ref.read(shoppingRepoProvider);
    final listId = active?.id ?? await repo.createListWithItems(title: l10n.shoppingTitle, items: const []);
    await repo.addManualItem(
      listId: listId,
      name: d.name,
      quantity: d.quantity,
      unit: d.unit,
      estPrice: d.price,
    );
    refreshAllData(ref);
  }
}

/// Asks what was actually paid before the purchase is recorded.
class _PaidDialog extends StatefulWidget {
  const _PaidDialog({required this.count, required this.estimate});
  final int count;
  final Money estimate;

  @override
  State<_PaidDialog> createState() => _PaidDialogState();
}

class _PaidDialogState extends State<_PaidDialog> {
  late final _paid = TextEditingController(
    text: widget.estimate.minor == 0 ? '' : widget.estimate.major.toStringAsFixed(2),
  );
  bool _invalid = false;

  @override
  void dispose() {
    _paid.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _paid.text.trim();
    final money = text.isEmpty ? Money.zero : Money.tryParse(text);
    if (money == null) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(money);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AlertDialog(
      title: Text(l10n.confirmPurchase),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr(context, '${widget.count} صنف هيتضافوا للمخزون ويتشالوا من القائمة.',
              '${widget.count} items will move to your inventory.')),
          const SizedBox(height: 12),
          TextField(
            controller: _paid,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: tr(context, 'المبلغ المدفوع (فارغ = بدون مصروف)', 'Amount paid (empty = no expense)'),
              errorText: _invalid ? l10n.invalidNumber : null,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(onPressed: _confirm, child: Text(l10n.confirm)),
      ],
    );
  }
}

/// A figure with an icon and caption, in a solid box.
class _ListStat extends StatelessWidget {
  const _ListStat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.sem.accentText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                const SizedBox(height: 2),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
