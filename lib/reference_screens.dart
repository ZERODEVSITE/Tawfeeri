import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/text_utils.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// Loads assets/reference.json once and keeps it in memory.
class ReferenceData {
  ReferenceData._();
  static Map<String, dynamic>? _cache;

  static Future<Map<String, dynamic>> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/reference.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _cache = data;
    return data;
  }
}

String _txt(Map<String, dynamic> m, String key, String lang) {
  final v = m['${key}_$lang'] ?? m['${key}_en'] ?? m['${key}_ar'];
  return v is String ? v : '';
}

/// Text of a {ar: ..., en: ...} pair.
String _pairTxt(Map<String, dynamic> m, String lang) {
  final v = m[lang] ?? m['en'] ?? m['ar'];
  return v is String ? v : '';
}

List<Map<String, dynamic>> _list(Object? v) => (v as List? ?? const []).cast<Map<String, dynamic>>();

/// One screen for every cooking reference: boil/grill times, food storage,
/// knife and doneness guide, cooking glossary and seasonal produce.
class ReferenceScreen extends StatefulWidget {
  const ReferenceScreen({super.key, required this.kind});
  final String kind; // cooking | storage | knives | glossary | seasons

  @override
  State<ReferenceScreen> createState() => _ReferenceScreenState();
}

class _ReferenceScreenState extends State<ReferenceScreen> {
  late final Future<Map<String, dynamic>> _future;
  String _query = '';
  String _section = 'tools';
  int _month = DateTime.now().month;

  @override
  void initState() {
    super.initState();
    _future = ReferenceData.load();
  }

  bool get _searchable => widget.kind == 'cooking' || widget.kind == 'storage' || widget.kind == 'glossary';

  String _title(BuildContext context) => switch (widget.kind) {
        'cooking' => tr(context, 'أزمنة السلق والشوي', 'Boiling and grilling times'),
        'storage' => tr(context, 'جدول حفظ الطعام', 'Food storage guide'),
        'knives' => tr(context, 'السكاكين ودرجات الاستواء', 'Knives and doneness'),
        'glossary' => tr(context, 'قاموس مصطلحات الطبخ', 'Cooking glossary'),
        _ => tr(context, 'مواسم الخضار والفاكهة', 'Seasonal produce'),
      };

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
    return GlassPage(
      title: _title(context),
      header: _searchable
          ? Padding(
              padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
              child: GlassSearch(
                hint: tr(context, 'ابحث (يتجاهل الهمزات والتشكيل)', 'Search'),
                onChanged: (v) => setState(() => _query = v),
              ),
            )
          : null,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return GlassEmpty(icon: Icons.error_outline_rounded, message: tr(context, 'تعذر تحميل البيانات', 'Could not load data'));
          }
          if (!snap.hasData) return const SkeletonList(count: 5, itemHeight: 90);
          final data = snap.data!;
          return switch (widget.kind) {
            'cooking' => _cooking(context, data, lang),
            'storage' => _storage(context, data, lang),
            'knives' => _knives(context, data, lang),
            'glossary' => _glossary(context, data, lang),
            _ => _seasons(context, data, lang),
          };
        },
      ),
    );
  }

  // ---------------------------------------------------------------- helpers
  Widget _empty(BuildContext context) =>
      GlassEmpty(icon: Icons.search_off_rounded, message: tr(context, 'لا نتائج مطابقة', 'Nothing found'));

  Widget _line(BuildContext context, IconData icon, String text, {Color? color}) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color ?? context.sem.mutedText),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: context.tt.bodySmall?.copyWith(height: 1.45, color: color))),
        ],
      ),
    );
  }

  Widget _noteCard(BuildContext context, String title, List<String> lines) {
    return GlassCard(
      padding: const EdgeInsets.all(Tk.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('• $l', style: context.tt.bodyMedium?.copyWith(height: 1.55)),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- cooking
  Widget _cooking(BuildContext context, Map<String, dynamic> data, String lang) {
    final groups = _list(data['cooking_times']);
    final children = <Widget>[];
    for (final g in groups) {
      final rows = _list(g['rows']).where((r) {
        return matchesQuery(_query, [_txt(r, 'item', 'ar'), _txt(r, 'item', 'en'), _txt(r, 'method', 'ar'), _txt(r, 'method', 'en')]);
      }).toList();
      if (rows.isEmpty) continue;
      children.add(GlassSection(_txt(g, 'group', lang)));
      children.add(GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: context.sem.softBorder),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_txt(rows[i], 'item', lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    _line(context, Icons.timer_outlined, _txt(rows[i], 'time', lang), color: Tk.accent),
                    _line(context, Icons.local_fire_department_outlined, _txt(rows[i], 'method', lang)),
                    _line(context, Icons.info_outline_rounded, _txt(rows[i], 'note', lang)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ));
      children.add(const SizedBox(height: Tk.s12));
    }
    if (children.isEmpty) return _empty(context);
    return ListView(padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32), children: children);
  }

  // ---------------------------------------------------------------- storage
  Widget _storage(BuildContext context, Map<String, dynamic> data, String lang) {
    final storage = data['storage'] as Map<String, dynamic>;
    final groups = _list(storage['groups']);
    final children = <Widget>[];
    for (final g in groups) {
      final rows = _list(g['rows']).where((r) => matchesQuery(_query, [_txt(r, 'item', 'ar'), _txt(r, 'item', 'en')])).toList();
      if (rows.isEmpty) continue;
      children.add(GlassSection(_txt(g, 'group', lang)));
      children.add(GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: context.sem.softBorder),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_txt(rows[i], 'item', lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    _line(context, Icons.kitchen_rounded, '${tr(context, 'الثلاجة', 'Fridge')}: ${_txt(rows[i], 'fridge', lang)}', color: Tk.accent),
                    _line(context, Icons.ac_unit_rounded, '${tr(context, 'الفريزر', 'Freezer')}: ${_txt(rows[i], 'freezer', lang)}'),
                    _line(context, Icons.info_outline_rounded, _txt(rows[i], 'note', lang)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ));
      children.add(const SizedBox(height: Tk.s12));
    }
    if (children.isEmpty) return _empty(context);
    if (_query.trim().isEmpty) {
      final notes = _list(storage['notes']).map((n) => _pairTxt(n, lang)).toList();
      children.add(_noteCard(context, tr(context, 'قواعد عامة', 'General rules'), notes));
    }
    return ListView(padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32), children: children);
  }

  // ----------------------------------------------------------------- knives
  Widget _knives(BuildContext context, Map<String, dynamic> data, String lang) {
    final knives = data['knives'] as Map<String, dynamic>;
    final doneness = data['doneness'] as Map<String, dynamic>;
    final children = <Widget>[
      GlassSegments<String>(
        value: _section,
        onChanged: (v) => setState(() => _section = v),
        items: [
          (value: 'tools', label: tr(context, 'السكاكين', 'Knives')),
          (value: 'cuts', label: tr(context, 'التقطيع', 'Cuts')),
          (value: 'doneness', label: tr(context, 'الاستواء', 'Doneness')),
        ],
      ),
      const SizedBox(height: Tk.s16),
    ];

    Widget infoList(List<Map<String, dynamic>> items) => GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) Divider(height: 1, color: context.sem.softBorder),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_txt(items[i], 'name', lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(_txt(items[i], 'desc', lang), style: context.tt.bodyMedium?.copyWith(height: 1.5)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );

    final tips = _list(knives['tips']).map((t) => _pairTxt(t, lang)).toList();
    if (_section == 'tools') {
      children.add(infoList(_list(knives['tools'])));
      children.add(const SizedBox(height: Tk.s12));
      children.add(_noteCard(context, tr(context, 'نصائح الأمان والعناية', 'Safety and care tips'), tips));
    } else if (_section == 'cuts') {
      children.add(infoList(_list(knives['cuts'])));
    } else {
      children.add(GlassSection(tr(context, 'درجات استواء اللحم (الحرارة الداخلية)', 'Meat doneness (internal temperature)')));
      children.add(GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (final lv in _list(doneness['levels']))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_txt(lv, 'level', lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                          Text(_txt(lv, 'cue', lang), style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.4)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusTag(label: '${lv['temp_c']}°C / ${lv['temp_f']}°F', color: Tk.accent),
                  ],
                ),
              ),
          ],
        ),
      ));
      children.add(const SizedBox(height: Tk.s16));
      children.add(GlassSection(tr(context, 'درجات الأمان الدنيا', 'Minimum safe temperatures')));
      children.add(GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (final s in _list(doneness['safe']))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_txt(s, 'item', lang), style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                          if (_txt(s, 'note', lang).isNotEmpty)
                            Text(_txt(s, 'note', lang), style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusTag(label: '${s['temp_c']}°C / ${s['temp_f']}°F', color: context.sem.warning),
                  ],
                ),
              ),
          ],
        ),
      ));
      children.add(const SizedBox(height: Tk.s12));
      children.add(_noteCard(
        context,
        tr(context, 'نصائح', 'Tips'),
        _list(doneness['tips']).map((t) => _pairTxt(t, lang)).toList(),
      ));
    }
    return ListView(padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32), children: children);
  }

  // --------------------------------------------------------------- glossary
  Widget _glossary(BuildContext context, Map<String, dynamic> data, String lang) {
    final other = lang == 'ar' ? 'en' : 'ar';
    final terms = _list(data['glossary']).where((t) {
      return matchesQuery(_query, [_txt(t, 'term', 'ar'), _txt(t, 'term', 'en'), _txt(t, 'def', 'ar'), _txt(t, 'def', 'en')]);
    }).toList();
    if (terms.isEmpty) return _empty(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
      itemCount: terms.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final t = terms[i];
        return GlassCard(
          padding: const EdgeInsets.all(Tk.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(_txt(t, 'term', lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: Tk.accent))),
                  Text(_txt(t, 'term', other), style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
                ],
              ),
              const SizedBox(height: 6),
              Text(_txt(t, 'def', lang), style: context.tt.bodyMedium?.copyWith(height: 1.55)),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------- seasons
  Widget _seasons(BuildContext context, Map<String, dynamic> data, String lang) {
    const monthsAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    const monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final names = lang == 'ar' ? monthsAr : monthsEn;
    final items = _list(data['seasons']).where((s) => (s['months'] as List).contains(_month)).toList();
    final veg = items.where((s) => s['type'] == 'veg').toList();
    final fruit = items.where((s) => s['type'] == 'fruit').toList();

    Widget section(String title, List<Map<String, dynamic>> rows) {
      if (rows.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassSection(title),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: context.sem.softBorder),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 18, color: Tk.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_txt(rows[i], 'name', lang), style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                              if (_txt(rows[i], 'note', lang).isNotEmpty)
                                Text(_txt(rows[i], 'note', lang), style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Tk.s12),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
      children: [
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var m = 1; m <= 12; m++) ...[
                GlassPill(label: names[m - 1], filled: _month == m, onTap: () => setState(() => _month = m)),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: Tk.s16),
        section(tr(context, 'خضار في موسمها', 'Vegetables in season'), veg),
        section(tr(context, 'فاكهة في موسمها', 'Fruit in season'), fruit),
        Text(
          tr(context, 'المواسم تقريبية لمصر وقد تختلف حسب المنطقة والعام.', 'Seasons are approximate for Egypt and vary by region and year.'),
          style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText),
        ),
      ],
    );
  }
}

/// Kitchen converter: cups / spoons / ml to grams for common ingredients,
/// plus a temperature converter and common oven settings.
class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  late final Future<Map<String, dynamic>> _future;
  int _selected = 0;
  String _unit = 'cup'; // cup | tbsp | tsp | ml
  String _dir = 'toGrams'; // toGrams | fromGrams
  final TextEditingController _amount = TextEditingController(text: '1');
  final TextEditingController _celsius = TextEditingController(text: '180');
  final TextEditingController _fahrenheit = TextEditingController(text: '356');

  @override
  void initState() {
    super.initState();
    _future = ReferenceData.load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _celsius.dispose();
    _fahrenheit.dispose();
    super.dispose();
  }

  double? _parse(String s) => double.tryParse(normalizeText(s).replaceAll(',', '.').replaceAll('٫', '.'));

  String _fmt(double v) {
    if (v >= 100) return v.round().toString();
    final s = v.toStringAsFixed(v >= 10 ? 1 : 2);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  Future<void> _pick(List<Map<String, dynamic>> items, String lang) async {
    final idx = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView.builder(
        itemCount: items.length,
        itemBuilder: (_, i) => ListTile(
          title: Text(_txt(items[i], 'name', lang)),
          selected: i == _selected,
          onTap: () => Navigator.of(ctx).pop(i),
        ),
      ),
    );
    if (idx != null) setState(() => _selected = idx);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
    return GlassPage(
      title: tr(context, 'محوّل المقادير والحرارة', 'Measure and temperature converter'),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const SkeletonList(count: 3, itemHeight: 110);
          final items = _list(snap.data!['converter']);
          if (items.isEmpty) return const SizedBox.shrink();
          final item = items[_selected.clamp(0, items.length - 1)];
          final perCup = (item['g_per_cup'] as num).toDouble();
          final perTbsp = (item['g_per_tbsp'] as num).toDouble();
          final perTsp = (item['g_per_tsp'] as num).toDouble();
          final amount = _parse(_amount.text);

          String result = '—';
          if (amount != null && amount >= 0) {
            if (_dir == 'toGrams') {
              final grams = switch (_unit) {
                'cup' => amount * perCup,
                'tbsp' => amount * perTbsp,
                'tsp' => amount * perTsp,
                _ => amount * perCup / 240.0,
              };
              result = '${_fmt(grams)} ${tr(context, 'جرام', 'g')}';
            } else {
              result = '${_fmt(amount / perCup)} ${tr(context, 'كوب', 'cup')}   •   '
                  '${_fmt(amount / perTbsp)} ${tr(context, 'ملعقة كبيرة', 'tbsp')}   •   '
                  '${_fmt(amount / perTsp)} ${tr(context, 'ملعقة صغيرة', 'tsp')}';
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
            children: [
              GlassSegments<String>(
                value: _dir,
                onChanged: (v) => setState(() => _dir = v),
                items: [
                  (value: 'toGrams', label: tr(context, 'كوب/ملعقة ← جرام', 'Cups/spoons → grams')),
                  (value: 'fromGrams', label: tr(context, 'جرام ← كوب/ملعقة', 'Grams → cups/spoons')),
                ],
              ),
              const SizedBox(height: Tk.s16),
              GlassTile(
                leading: const IconOrb(icon: Icons.scale_rounded, size: 46),
                title: _txt(item, 'name', lang),
                subtitle: tr(context, 'اضغط لاختيار مكوّن آخر', 'Tap to choose another ingredient'),
                trailing: const Icon(Icons.unfold_more_rounded),
                onTap: () => _pick(items, lang),
              ),
              const SizedBox(height: Tk.s12),
              TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: _dir == 'toGrams' ? tr(context, 'الكمية', 'Amount') : tr(context, 'الوزن بالجرام', 'Weight in grams'),
                ),
              ),
              if (_dir == 'toGrams') ...[
                const SizedBox(height: Tk.s12),
                GlassSegments<String>(
                  value: _unit,
                  onChanged: (v) => setState(() => _unit = v),
                  items: [
                    (value: 'cup', label: tr(context, 'كوب', 'Cup')),
                    (value: 'tbsp', label: tr(context, 'ملعقة ك', 'Tbsp')),
                    (value: 'tsp', label: tr(context, 'ملعقة ص', 'Tsp')),
                    (value: 'ml', label: tr(context, 'مل', 'ml')),
                  ],
                ),
              ],
              const SizedBox(height: Tk.s16),
              GlassCard(
                glow: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(context, 'النتيجة', 'Result'), style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
                    const SizedBox(height: 6),
                    Text(result, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: Tk.accent, height: 1.5)),
                    const SizedBox(height: 8),
                    Text(
                      tr(context, 'الكوب = 240 مل. الأوزان تقريبية وتختلف حسب الكبس والنوع.',
                          '1 cup = 240 ml. Weights are approximate and vary with packing and brand.'),
                      style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Tk.s20),
              GlassSection(tr(context, 'تحويل درجة الحرارة', 'Temperature')),
              GlassCard(
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _celsius,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        onChanged: (v) {
                          final n = _parse(v);
                          if (n != null) _fahrenheit.text = _fmt(n * 9 / 5 + 32);
                          setState(() {});
                        },
                        decoration: const InputDecoration(labelText: '°C'),
                      ),
                    ),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Icon(Icons.swap_horiz_rounded)),
                    Expanded(
                      child: TextField(
                        controller: _fahrenheit,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        onChanged: (v) {
                          final n = _parse(v);
                          if (n != null) _celsius.text = _fmt((n - 32) * 5 / 9);
                          setState(() {});
                        },
                        decoration: const InputDecoration(labelText: '°F'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Tk.s12),
              GlassCard(
                padding: const EdgeInsets.all(Tk.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(context, 'درجات الفرن الشائعة', 'Common oven settings'),
                        style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    for (final row in [
                      ('150° C / 300° F', tr(context, 'هادئ: خبز بطيء ومرينج', 'Low: slow baking, meringue')),
                      ('170° C / 340° F', tr(context, 'معتدل: بسكويت وكيك', 'Moderate: cookies and cakes')),
                      ('180° C / 355° F', tr(context, 'عام: كيك وخبز ومخبوزات', 'General: cakes, breads, bakes')),
                      ('200° C / 390° F', tr(context, 'عالٍ: دجاج وخضار', 'Hot: chicken and vegetables')),
                      ('220° C / 430° F', tr(context, 'عالٍ جدا: تحمير وبطاطس', 'Very hot: browning, potatoes')),
                      ('240° C / 465° F', tr(context, 'قوي: بيتزا وعيش', 'Fierce: pizza and flatbread')),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(width: 130, child: Text(row.$1, style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800, color: Tk.accent))),
                            Expanded(child: Text(row.$2, style: context.tt.bodySmall)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
