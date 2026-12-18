import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tr.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/units.dart';

/// Bottom sheet to record and compare one product's price in each store.
Future<void> showStorePrices(BuildContext context, Product product) {
  final router = GoRouter.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _StorePricesSheet(product: product, router: router),
  );
}

class _StorePricesSheet extends ConsumerStatefulWidget {
  const _StorePricesSheet({required this.product, required this.router});
  final Product product;
  final GoRouter router;

  @override
  ConsumerState<_StorePricesSheet> createState() => _StorePricesSheetState();
}

class _StorePricesSheetState extends ConsumerState<_StorePricesSheet> {
  final _price = TextEditingController();
  int? _storeId;
  bool _invalid = false;
  List<StoreProductPrice> _prices = const [];

  /// Prices are typed per kg / litre even for products counted in g / ml.
  Unit get _unit => switch (widget.product.unit) {
        Unit.g => Unit.kg,
        Unit.ml => Unit.l,
        final u => u,
      };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prices = await ref.read(storeProductRepoProvider).comparePricesForProduct(widget.product.id!);
    if (mounted) setState(() => _prices = prices);
  }

  Future<void> _changed() async {
    await ref.read(shoppingRepoProvider).repriceActiveList();
    if (!mounted) return;
    refreshAllData(ref);
    await _load();
  }

  Future<void> _save() async {
    final money = Money.tryParse(_price.text);
    if (_storeId == null || money == null || money.minor <= 0) {
      setState(() => _invalid = true);
      return;
    }
    await ref.read(storeProductRepoProvider).recordStorePrice(
          storeId: _storeId!,
          productId: widget.product.id!,
          price: money,
          unit: _unit,
        );
    if (!mounted) return;
    _price.clear();
    setState(() => _invalid = false);
    await _changed();
  }

  /// Removes every recorded price of this product in one store, so an older
  /// price does not silently come back.
  Future<void> _remove(StoreProductPrice price) async {
    final db = ref.read(databaseProvider).db;
    final rows = await db.query(
      'store_products',
      columns: ['id'],
      where: 'store_id = ? AND product_id = ?',
      whereArgs: [price.storeId, price.productId],
    );
    final restores = <Restore>[];
    for (final row in rows) {
      final restore = await deleteRow(db, 'store_products', row['id'] as int);
      if (restore != null) restores.add(restore);
    }
    if (!mounted) return;
    await _changed();
    _removed = restores;
    if (mounted) setState(() {});
  }

  /// Kept inside the sheet: a snack bar would be hidden behind it.
  List<Restore> _removed = const [];

  Future<void> _undo() async {
    for (final restore in _removed) {
      await restore();
    }
    if (!mounted) return;
    setState(() => _removed = const []);
    await _changed();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final stores = ref.watch(storesProvider).valueOrNull ?? const <Store>[];
    final unit = localizedUnit(_unit, l10n);

    return Padding(
      // Keyboard height when it is open, otherwise the system navigation bar,
      // so the last button is never hidden under either.
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + (MediaQuery.viewInsetsOf(context).bottom > 0
            ? MediaQuery.viewInsetsOf(context).bottom
            : MediaQuery.viewPaddingOf(context).bottom),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'أسعار ${widget.product.localizedName(lang)} في المحلات',
                  '${widget.product.localizedName(lang)}: store prices'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (stores.isEmpty)
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.router.push('/stores');
                },
                child: Text(tr(context, 'أضف محلاً أولاً', 'Add a store first')),
              )
            else ...[
              DropdownButtonFormField<int>(
                initialValue: _storeId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.storeName),
                items: [for (final s in stores) DropdownMenuItem(value: s.id, child: Text(s.name))],
                onChanged: (v) => setState(() => _storeId = v),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: tr(context, 'السعر لكل $unit', 'Price per $unit'),
                  errorText: _invalid ? tr(context, 'اختر المحل واكتب سعراً صحيحاً', 'Pick a store and enter a price') : null,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _save, child: Text(l10n.recordStorePrice)),
            ],
            const SizedBox(height: 8),
            for (var i = 0; i < _prices.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_prices[i].storeName ?? ''),
                subtitle: Text('${formatMoney(_prices[i].price, context)} / ${localizedUnit(_prices[i].unit, l10n)}'
                    '${i == 0 && _prices.length > 1 ? tr(context, ' • الأرخص', ' • cheapest') : ''}'),
                trailing: IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _remove(_prices[i]),
                ),
              ),
            if (_removed.isNotEmpty)
              TextButton.icon(
                onPressed: _undo,
                icon: const Icon(Icons.undo),
                label: Text(tr(context, 'تم الحذف — تراجع', 'Deleted — undo')),
              ),
          ],
        ),
      ),
    );
  }
}
