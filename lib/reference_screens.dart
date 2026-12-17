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
  int _group = -1; // -1 = all groups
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
  static const _pad = EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32);

  Widget _empty(BuildContext context) =>
      GlassEmpty(icon: Icons.search_off_rounded, message: tr(context, 'لا نتائج مطابقة', 'Nothing found'));

  Widget _title2(BuildContext context, String title, int count, [Color color = Tk.accent]) => Padding(
        padding: const EdgeInsets.only(top: Tk.s20, bottom: 10),
        child: Row(children: [
          Container(width: 5, height: 20, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
          _badge(context, '$count', color),
        ]),
      );

  Widget _badge(BuildContext context, String text, Color color, [IconData? icon]) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 15, color: color), const SizedBox(width: 5)],
          Flexible(child: Text(text, style: context.tt.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w800))),
        ]),
      );

  Widget _muted(BuildContext context, String text) => text.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(text, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.5)),
        );

  Widget _card(Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassCard(radius: 22, padding: const EdgeInsets.all(Tk.s16), child: child),
      );

  Widget _heading(BuildContext context, String text) =>
      Text(text, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.4));

  Widget _chips(BuildContext context, List<Map<String, dynamic>> groups, String lang) => SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (var i = -1; i < groups.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: GlassPill(
                label: i < 0 ? tr(context, 'الكل', 'All') : _txt(groups[i], 'group', lang),
                filled: _group == i,
                onTap: () => setState(() => _group = i),
              ),
            ),
        ]),
      );

  Widget _noteCard(BuildContext context, String title, List<String> lines) => Padding(
        padding: const EdgeInsets.only(top: Tk.s16),
        child: GlassCard(
          glow: true,
          padding: const EdgeInsets.all(Tk.s16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const IconOrb(icon: Icons.lightbulb_rounded, size: 40),
              const SizedBox(width: 10),
              Expanded(child: _heading(context, title)),
            ]),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.check_circle_rounded, size: 18, color: Tk.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l, style: context.tt.bodyMedium?.copyWith(height: 1.55))),
                ]),
              ),
          ]),
        ),
      );

  // ------------------------------------------------------- cooking & storage
  /// Shared layout for grouped tables: hero, group chips, then one card per item.
  Widget _grouped(BuildContext context, List<Map<String, dynamic>> groups, String lang, Widget hero, List<String> keys,
      Widget Function(Map<String, dynamic>) card, [Widget? footer]) {
    final searching = _query.trim().isNotEmpty;
    final children = <Widget>[];
    for (var i = 0; i < groups.length; i++) {
      if (!searching && _group >= 0 && _group != i) continue;
      final rows = _list(groups[i]['rows'])
          .where((r) => matchesQuery(_query, [for (final k in keys) ...[_txt(r, k, 'ar'), _txt(r, k, 'en')]]))
          .toList();
      if (rows.isEmpty) continue;
      children.add(_title2(context, _txt(groups[i], 'group', lang), rows.length));
      children.addAll(rows.map(card));
    }
    if (children.isEmpty) return _empty(context);
    return ListView(padding: _pad, children: [
      if (!searching) ...[hero, const SizedBox(height: Tk.s16), _chips(context, groups, lang)],
      ...children,
      if (!searching && footer != null) footer,
    ]);
  }

  Widget _cooking(BuildContext context, Map<String, dynamic> data, String lang) => _grouped(
        context,
        _list(data['cooking_times']),
        lang,
        _hero(context, Icons.timer_rounded, tr(context, 'اضبط التوقيت صح', 'Get the timing right'),
            tr(context, 'اختار القسم أو ابحث عن الصنف', 'Pick a group or search for a food')),
        const ['item', 'method'],
        (r) => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _heading(context, _txt(r, 'item', lang)),
          const SizedBox(height: 10),
          _badge(context, _txt(r, 'time', lang), Tk.accent, Icons.timer_outlined),
          if (_txt(r, 'method', lang).isNotEmpty) ...[
            const SizedBox(height: 8),
            _badge(context, _txt(r, 'method', lang), Tk.warning, Icons.local_fire_department_rounded),
          ],
          _muted(context, _txt(r, 'note', lang)),
        ])),
      );

  Widget _storage(BuildContext context, Map<String, dynamic> data, String lang) {
    final storage = data['storage'] as Map<String, dynamic>;
    Widget cell(IconData icon, String label, String value, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Flexible(child: Text(label, style: context.tt.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w800))),
              ]),
              const SizedBox(height: 6),
              Text(value, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.4)),
            ]),
          ),
        );
    return _grouped(
      context,
      _list(storage['groups']),
      lang,
      _hero(context, Icons.kitchen_rounded, tr(context, 'احفظ أكلك بأمان', 'Store food safely'),
          tr(context, 'مدة الحفظ في الثلاجة والفريزر', 'Fridge and freezer times')),
      const ['item'],
      (r) => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(context, _txt(r, 'item', lang)),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            cell(Icons.kitchen_rounded, tr(context, 'الثلاجة', 'Fridge'), _txt(r, 'fridge', lang), Tk.accent),
            const SizedBox(width: 8),
            cell(Icons.ac_unit_rounded, tr(context, 'الفريزر', 'Freezer'), _txt(r, 'freezer', lang), Tk.info),
          ]),
        ),
        _muted(context, _txt(r, 'note', lang)),
      ])),
      _noteCard(context, tr(context, 'قواعد عامة', 'General rules'),
          _list(storage['notes']).map((n) => _pairTxt(n, lang)).toList()),
    );
  }

  // ----------------------------------------------------------------- knives
  Widget _knives(BuildContext context, Map<String, dynamic> data, String lang) {
    final knives = data['knives'] as Map<String, dynamic>;
    final doneness = data['doneness'] as Map<String, dynamic>;
    List<String> tips(Map<String, dynamic> m) => _list(m['tips']).map((t) => _pairTxt(t, lang)).toList();

    Widget info(Map<String, dynamic> m, IconData icon) => _card(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconOrb(icon: icon, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _heading(context, _txt(m, 'name', lang)),
              _muted(context, _txt(m, 'desc', lang)),
            ]),
          ),
        ]));

    Widget temp(Map<String, dynamic> m, String title, String sub, Color color) => _card(Row(children: [
          Container(
            width: 74,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
            child: Column(children: [
              Text('${m['temp_c']}°C', style: context.tt.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
              Text('${m['temp_f']}°F', style: context.tt.labelSmall?.copyWith(color: Colors.white)),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_heading(context, title), _muted(context, sub)]),
          ),
        ]));

    // Meat colours, from rare (red) to well done (brown).
    const meat = [Color(0xFFB3263A), Color(0xFFC4495A), Color(0xFFB96A68), Color(0xFF99705F), Color(0xFF6E4C3B)];
    final levels = _list(doneness['levels']);
    final safe = _list(doneness['safe']);
    return ListView(padding: _pad, children: [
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
      if (_section == 'tools') ...[
        for (final t in _list(knives['tools'])) info(t, Icons.restaurant_rounded),
        _noteCard(context, tr(context, 'نصائح الأمان والعناية', 'Safety and care tips'), tips(knives)),
      ] else if (_section == 'cuts') ...[
        for (final c in _list(knives['cuts'])) info(c, Icons.content_cut_rounded),
      ] else ...[
        _title2(context, tr(context, 'درجات استواء اللحم', 'Meat doneness'), levels.length),
        for (var i = 0; i < levels.length; i++)
          temp(levels[i], _txt(levels[i], 'level', lang), _txt(levels[i], 'cue', lang), meat[i.clamp(0, meat.length - 1)]),
        _title2(context, tr(context, 'درجات الأمان الدنيا', 'Minimum safe temperatures'), safe.length, Tk.warning),
        for (final s in safe) temp(s, _txt(s, 'item', lang), _txt(s, 'note', lang), const Color(0xFF9A6B00)),
        _noteCard(context, tr(context, 'نصائح', 'Tips'), tips(doneness)),
      ],
    ]);
  }

  // --------------------------------------------------------------- glossary
  Widget _glossary(BuildContext context, Map<String, dynamic> data, String lang) {
    final other = lang == 'ar' ? 'en' : 'ar';
    String key(Map<String, dynamic> t) => normalizeText(_txt(t, 'term', lang));
    final terms = _list(data['glossary']).where((t) {
      return matchesQuery(_query, [_txt(t, 'term', 'ar'), _txt(t, 'term', 'en'), _txt(t, 'def', 'ar'), _txt(t, 'def', 'en')]);
    }).toList()
      ..sort((a, b) => key(a).compareTo(key(b)));
    if (terms.isEmpty) return _empty(context);

    final children = <Widget>[
      _hero(context, Icons.menu_book_rounded, tr(context, 'افهم لغة المطبخ', 'Speak kitchen'),
          '${tr(context, 'عدد المصطلحات', 'Terms')}: ${terms.length}'),
    ];
    var letter = '';
    for (final t in terms) {
      final k = key(t);
      final first = k.isEmpty ? '#' : k.substring(0, 1).toUpperCase();
      if (first != letter) {
        letter = first;
        children.add(Padding(
          padding: const EdgeInsets.only(top: Tk.s20, bottom: 10),
          child: Align(alignment: AlignmentDirectional.centerStart, child: _badge(context, letter, Tk.accent)),
        ));
      }
      children.add(_card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(context, _txt(t, 'term', lang)),
        Text(_txt(t, 'term', other), style: context.tt.labelMedium?.copyWith(color: Tk.accent)),
        const SizedBox(height: 8),
        Text(_txt(t, 'def', lang), style: context.tt.bodyMedium?.copyWith(height: 1.6)),
      ])));
    }
    return ListView(padding: _pad, children: children);
  }

  // ---------------------------------------------------------------- seasons
  Widget _seasons(BuildContext context, Map<String, dynamic> data, String lang) {
    const monthsAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    const monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final names = lang == 'ar' ? monthsAr : monthsEn;
    final items = _list(data['seasons']).where((s) => (s['months'] as List).contains(_month)).toList();

    List<Widget> section(String title, String type, IconData icon, Color color) {
      final rows = items.where((s) => s['type'] == type).toList();
      if (rows.isEmpty) return const [];
      return [
        _title2(context, title, rows.length, color),
        LayoutBuilder(
          builder: (context, box) => Wrap(spacing: 10, runSpacing: 10, children: [
            for (final r in rows)
              SizedBox(
                width: (box.maxWidth - 10) / 2,
                child: GlassCard(
                  radius: 22,
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    IconOrb(icon: icon, size: 40, color: color),
                    const SizedBox(height: 10),
                    _heading(context, _txt(r, 'name', lang)),
                    _muted(context, _txt(r, 'note', lang)),
                  ]),
                ),
              ),
          ]),
        ),
      ];
    }

    return ListView(padding: _pad, children: [
      _hero(context, Icons.eco_rounded, names[_month - 1],
          tr(context, 'المواسم تقريبية لمصر وقد تختلف حسب المنطقة والعام.', 'Seasons are approximate for Egypt and vary by region and year.')),
      const SizedBox(height: Tk.s16),
      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        for (var m = 1; m <= 12; m++) GlassPill(label: names[m - 1], filled: _month == m, onTap: () => setState(() => _month = m)),
      ]),
      ...section(tr(context, 'خضار في موسمها', 'Vegetables in season'), 'veg', Icons.eco_rounded, Tk.accent),
      ...section(tr(context, 'فاكهة في موسمها', 'Fruit in season'), 'fruit', Icons.spa_rounded, Tk.warning),
    ]);
  }
}

/// Green banner that opens each kitchen guide.
Widget _hero(BuildContext context, IconData icon, String title, String sub) => Container(
      padding: const EdgeInsets.all(Tk.s20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Tk.r28),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFF12874F), Color(0xFF07432A)],
        ),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.tt.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.3)),
            const SizedBox(height: 6),
            Text(sub, style: context.tt.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85), height: 1.5)),
          ]),
        ),
        const SizedBox(width: 12),
        Icon(icon, size: 64, color: Colors.white.withValues(alpha: 0.28)),
      ]),
    );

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
              _hero(context, Icons.scale_rounded, tr(context, 'حوّل مقاديرك', 'Convert your measures'),
                  tr(context, 'من الكوب والملعقة إلى الجرام والعكس', 'Cups and spoons to grams and back')),
              const SizedBox(height: Tk.s16),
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
                    Text(result, style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: Tk.accent, height: 1.5)),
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
