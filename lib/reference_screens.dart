import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tawfeeri/common_widgets.dart' show localizeDigits;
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

/// Display text: the raw text with digits in the app language.
String _tx(Map<String, dynamic> m, String key, String lang) => localizeDigits(_txt(m, key, lang), lang);

String _dg(Object v, String lang) => localizeDigits('$v', lang);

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
    return AppPage(
      title: _title(context),
      header: _searchable
          ? Padding(
              padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
              child: AppSearch(
                hint: tr(context, 'ابحث (يتجاهل الهمزات والتشكيل)', 'Search'),
                onChanged: (v) => setState(() => _query = v),
              ),
            )
          : null,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return AppEmpty(icon: Icons.error_outline_rounded, message: tr(context, 'تعذر تحميل البيانات', 'Could not load data'));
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

  Widget _empty(BuildContext context) => AppEmpty(icon: Icons.search_off_rounded, message: tr(context, 'لا نتائج مطابقة', 'Nothing found'));

  /// Section title: petrol bar, title, count.
  Widget _title2(BuildContext context, String title, int count, String lang, [Color color = Tk.accent]) => Padding(
        padding: const EdgeInsets.only(top: Tk.s20, bottom: 10),
        child: Row(children: [
          Container(width: 5, height: 24, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900, fontSize: 18))),
          Container(
            constraints: const BoxConstraints(minWidth: 34),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(12)),
            child: Text(_dg(count, lang), textAlign: TextAlign.center, style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w900)),
          ),
        ]),
      );

  /// Small icon + text chip on a solid raised fill (or solid petrol when [solid]).
  Widget _badge(BuildContext context, String text, {IconData? icon, bool solid = false, Color? color}) {
    final bg = solid ? (color ?? Tk.accent) : context.sem.raised;
    final fg = solid ? Colors.white : context.cs.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 16, color: solid ? Colors.white : context.sem.accentText), const SizedBox(width: 6)],
        Flexible(child: Text(text, style: context.tt.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w800, height: 1.3))),
      ]),
    );
  }

  Widget _muted(BuildContext context, String text) => text.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(text, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.55)),
        );

  Widget _card(Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppCard(radius: 22, padding: const EdgeInsets.all(Tk.s16), child: child),
      );

  Widget _heading(BuildContext context, String text) => Text(text, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900, fontSize: 16, height: 1.4));

  Widget _chips(BuildContext context, List<Map<String, dynamic>> groups, String lang) => SizedBox(
        height: 52,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (var i = -1; i < groups.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: AppPill(
                label: i < 0 ? tr(context, 'الكل', 'All') : _txt(groups[i], 'group', lang),
                filled: _group == i,
                onTap: () => setState(() => _group = i),
              ),
            ),
        ]),
      );

  Widget _noteCard(BuildContext context, String title, List<String> lines, String lang) => Padding(
        padding: const EdgeInsets.only(top: Tk.s20),
        child: AppCard(
          glow: true,
          radius: 24,
          padding: const EdgeInsets.all(Tk.s16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const IconBadge(icon: Icons.lightbulb_rounded, size: 44),
              const SizedBox(width: 12),
              Expanded(child: _heading(context, title)),
            ]),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(color: Tk.accent, shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(localizeDigits(l, lang), style: context.tt.bodyMedium?.copyWith(height: 1.6))),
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
      children.add(_title2(context, _txt(groups[i], 'group', lang), rows.length, lang));
      children.addAll(rows.map(card));
    }
    if (children.isEmpty) return _empty(context);
    return ListView(padding: _pad, children: [
      if (!searching) ...[hero, const SizedBox(height: Tk.s16), _chips(context, groups, lang)],
      ...children,
      if (!searching && footer != null) footer,
    ]);
  }

  int _rowCount(List<Map<String, dynamic>> groups) => groups.fold<int>(0, (a, g) => a + _list(g['rows']).length);

  Widget _cooking(BuildContext context, Map<String, dynamic> data, String lang) {
    final groups = _list(data['cooking_times']);
    return _grouped(
      context,
      groups,
      lang,
      _GuideHero(
        icon: Icons.timer_rounded,
        title: tr(context, 'اضبط التوقيت صح', 'Get the timing right'),
        sub: tr(context, 'اختار القسم أو ابحث عن الصنف', 'Pick a group or search for a food'),
        stats: [
          (label: tr(context, 'قسم', 'Groups'), value: _dg(groups.length, lang)),
          (label: tr(context, 'صنف', 'Foods'), value: _dg(_rowCount(groups), lang)),
        ],
      ),
      const ['item', 'method'],
      (r) => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconBadge(icon: Icons.restaurant_rounded, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _heading(context, _tx(r, 'item', lang)),
                if (_txt(r, 'note', lang).isNotEmpty) _muted(context, _tx(r, 'note', lang)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _badge(context, _tx(r, 'time', lang), icon: Icons.timer_rounded, solid: true),
          if (_txt(r, 'method', lang).isNotEmpty) _badge(context, _tx(r, 'method', lang), icon: Icons.local_fire_department_rounded),
        ]),
      ])),
    );
  }

  Widget _storage(BuildContext context, Map<String, dynamic> data, String lang) {
    final storage = data['storage'] as Map<String, dynamic>;
    final groups = _list(storage['groups']);
    Widget cell(IconData icon, String label, String value, {required bool solid}) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: solid ? Tk.accent : context.sem.raised, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 20, color: solid ? Colors.white : context.sem.accentText),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(label, style: context.tt.labelMedium?.copyWith(color: solid ? Colors.white : context.sem.mutedText, fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 8),
              Text(value, style: context.tt.titleSmall?.copyWith(color: solid ? Colors.white : null, fontWeight: FontWeight.w900, height: 1.4)),
            ]),
          ),
        );
    return _grouped(
      context,
      groups,
      lang,
      _GuideHero(
        icon: Icons.kitchen_rounded,
        title: tr(context, 'احفظ أكلك بأمان', 'Store food safely'),
        sub: tr(context, 'مدة الحفظ في الثلاجة والفريزر', 'Fridge and freezer times'),
        stats: [
          (label: tr(context, 'قسم', 'Groups'), value: _dg(groups.length, lang)),
          (label: tr(context, 'صنف', 'Foods'), value: _dg(_rowCount(groups), lang)),
        ],
      ),
      const ['item'],
      (r) => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(context, _tx(r, 'item', lang)),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            cell(Icons.kitchen_rounded, tr(context, 'الثلاجة', 'Fridge'), _tx(r, 'fridge', lang), solid: false),
            const SizedBox(width: 10),
            cell(Icons.ac_unit_rounded, tr(context, 'الفريزر', 'Freezer'), _tx(r, 'freezer', lang), solid: true),
          ]),
        ),
        _muted(context, _tx(r, 'note', lang)),
      ])),
      _noteCard(context, tr(context, 'قواعد عامة', 'General rules'), _list(storage['notes']).map((n) => _pairTxt(n, lang)).toList(), lang),
    );
  }

  // ----------------------------------------------------------------- knives
  Widget _knives(BuildContext context, Map<String, dynamic> data, String lang) {
    final knives = data['knives'] as Map<String, dynamic>;
    final doneness = data['doneness'] as Map<String, dynamic>;
    List<String> tips(Map<String, dynamic> m) => _list(m['tips']).map((t) => _pairTxt(t, lang)).toList();

    // Rare to well done: one solid colour per level.
    const palette = [Color(0xFFB3261E), Color(0xFFC2451F), Color(0xFFB5701A), Color(0xFF8A5A2B), Color(0xFF5A4636)];

    Widget temp(Map<String, dynamic> m, String title, String sub, Color color) => _card(Row(children: [
          Container(
            width: 84,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
            child: Column(children: [
              Text(_dg('${m['temp_c']}°C', lang), style: context.tt.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(_dg('${m['temp_f']}°F', lang), style: context.tt.labelSmall?.copyWith(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_heading(context, title), _muted(context, sub)]),
          ),
        ]));

    final tools = _list(knives['tools']);
    final cuts = _list(knives['cuts']);
    final levels = _list(doneness['levels']);
    final safe = _list(doneness['safe']);
    return ListView(padding: _pad, children: [
      _GuideHero(
        icon: Icons.restaurant_rounded,
        title: tr(context, 'أدواتك وحرارتك', 'Your tools and temperatures'),
        sub: tr(context, 'السكاكين والتقطيع ودرجات استواء اللحم', 'Knives, cuts and meat doneness'),
        stats: [
          (label: tr(context, 'سكين', 'Knives'), value: _dg(tools.length, lang)),
          (label: tr(context, 'تقطيعة', 'Cuts'), value: _dg(cuts.length, lang)),
          (label: tr(context, 'درجة', 'Levels'), value: _dg(levels.length, lang)),
        ],
      ),
      const SizedBox(height: Tk.s16),
      AppSegments<String>(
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
        for (var i = 0; i < tools.length; i++)
          _card(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Tk.accent, borderRadius: BorderRadius.circular(14)),
              child: Text(_dg(i + 1, lang), style: context.tt.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_heading(context, _tx(tools[i], 'name', lang)), _muted(context, _tx(tools[i], 'desc', lang))])),
          ])),
        _noteCard(context, tr(context, 'نصائح الأمان والعناية', 'Safety and care tips'), tips(knives), lang),
      ] else if (_section == 'cuts') ...[
        LayoutBuilder(
          builder: (context, box) => Wrap(spacing: 10, runSpacing: 10, children: [
            for (final c in cuts)
              SizedBox(
                width: (box.maxWidth - 10) / 2,
                child: AppCard(
                  radius: 22,
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const IconBadge(icon: Icons.content_cut_rounded, size: 42),
                    const SizedBox(height: 12),
                    _heading(context, _tx(c, 'name', lang)),
                    _muted(context, _tx(c, 'desc', lang)),
                  ]),
                ),
              ),
          ]),
        ),
      ] else ...[
        _title2(context, tr(context, 'درجات استواء اللحم', 'Meat doneness'), levels.length, lang),
        for (var i = 0; i < levels.length; i++) temp(levels[i], _tx(levels[i], 'level', lang), _tx(levels[i], 'cue', lang), palette[i % palette.length]),
        _title2(context, tr(context, 'درجات الأمان الدنيا', 'Minimum safe temperatures'), safe.length, lang),
        for (final s in safe) temp(s, _tx(s, 'item', lang), _tx(s, 'note', lang), Tk.accent),
        _noteCard(context, tr(context, 'نصائح', 'Tips'), tips(doneness), lang),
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
      if (_query.trim().isEmpty) ...[
        _GuideHero(
          icon: Icons.menu_book_rounded,
          title: tr(context, 'افهم لغة المطبخ', 'Speak kitchen'),
          sub: tr(context, 'معنى كل مصطلح وتقنية بشكل بسيط', 'What every term and technique means'),
          stats: [(label: tr(context, 'مصطلح', 'Terms'), value: _dg(terms.length, lang))],
        ),
        const SizedBox(height: Tk.s8),
      ],
    ];
    var letter = '';
    for (final t in terms) {
      final k = key(t);
      final first = k.isEmpty ? '#' : k.substring(0, 1).toUpperCase();
      if (first != letter) {
        letter = first;
        children.add(Padding(
          padding: const EdgeInsets.only(top: Tk.s16, bottom: 10),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Tk.accent, borderRadius: BorderRadius.circular(14)),
              child: Text(letter, style: context.tt.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
            ),
          ),
        ));
      }
      children.add(_card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: _heading(context, _tx(t, 'term', lang))),
          if (_txt(t, 'term', other).isNotEmpty) _badge(context, _txt(t, 'term', other)),
        ]),
        const SizedBox(height: 8),
        Text(_tx(t, 'def', lang), style: context.tt.bodyMedium?.copyWith(height: 1.65)),
      ])));
    }
    return ListView(padding: _pad, children: children);
  }

  // ---------------------------------------------------------------- seasons
  Widget _seasons(BuildContext context, Map<String, dynamic> data, String lang) {
    const monthsAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    const monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final names = lang == 'ar' ? monthsAr : monthsEn;
    final items = _list(data['seasons']).where((s) => (s['months'] as List).contains(_month)).toList()
      ..sort((a, b) => normalizeText(_txt(a, 'name', lang)).compareTo(normalizeText(_txt(b, 'name', lang))));
    final veg = items.where((s) => s['type'] == 'veg').toList();
    final fruit = items.where((s) => s['type'] == 'fruit').toList();
    final nowMonth = DateTime.now().month;

    /// "Nov - Jun" style text for the months a food is in season.
    String range(List<dynamic> months) {
      final ms = months.cast<int>().toSet();
      if (ms.length >= 12) return tr(context, 'طوال العام', 'All year');
      final runs = <String>[];
      for (final m in ms.toList()..sort()) {
        if (ms.contains(m == 1 ? 12 : m - 1)) continue;
        var e = m;
        while (ms.contains(e == 12 ? 1 : e + 1)) {
          e = e == 12 ? 1 : e + 1;
        }
        runs.add(m == e ? names[m - 1] : '${names[m - 1]} - ${names[e - 1]}');
      }
      return runs.join('  •  ');
    }

    // Every card has the same size, so the grid reads as one tidy block.
    const cardHeight = 150.0;
    List<Widget> section(String title, List<Map<String, dynamic>> rows, IconData icon, Color color) {
      if (rows.isEmpty) return const [];
      return [
        _title2(context, title, rows.length, lang, color),
        LayoutBuilder(
          builder: (context, box) => Wrap(spacing: 10, runSpacing: 10, children: [
            for (final r in rows)
              SizedBox(
                width: (box.maxWidth - 10) / 2,
                height: cardHeight,
                child: AppCard(
                  radius: 22,
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      IconBadge(icon: icon, size: 40, color: color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(_tx(r, 'name', lang),
                            maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900, height: 1.3)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Text(_tx(r, 'note', lang),
                          maxLines: 3, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.45)),
                    ),
                    Text(range(r['months'] as List),
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelMedium?.copyWith(color: context.sem.accentText, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ),
          ]),
        ),
      ];
    }

    return ListView(padding: _pad, children: [
      _GuideHero(
        icon: Icons.eco_rounded,
        title: names[_month - 1],
        sub: tr(context, 'المواسم تقريبية لمصر وقد تختلف حسب المنطقة والعام.', 'Seasons are approximate for Egypt and vary by region and year.'),
        stats: [
          (label: tr(context, 'خضار', 'Vegetables'), value: _dg(veg.length, lang)),
          (label: tr(context, 'فاكهة', 'Fruit'), value: _dg(fruit.length, lang)),
        ],
      ),
      const SizedBox(height: Tk.s16),
      // Month strip: the current month carries a dot.
      SizedBox(
        height: 70,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 12,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final m = i + 1;
            final sel = _month == m;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _month = m),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 66,
                decoration: BoxDecoration(
                  color: sel ? Tk.accent : context.sem.cardFill,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: sel ? Tk.accent : context.sem.cardBorder, width: 1.3),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(_dg(m, lang), style: context.tt.titleMedium?.copyWith(color: sel ? Colors.white : null, fontWeight: FontWeight.w900, height: 1.1)),
                  const SizedBox(height: 2),
                  Text(names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: sel ? Colors.white : context.sem.mutedText, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: m == nowMonth ? (sel ? Colors.white : Tk.accent) : Colors.transparent),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
      if (items.isEmpty)
        Padding(padding: const EdgeInsets.only(top: Tk.s32), child: _empty(context))
      else ...[
        ...section(tr(context, 'خضار في موسمها', 'Vegetables in season'), veg, Icons.eco_rounded, context.sem.success),
        ...section(tr(context, 'فاكهة في موسمها', 'Fruit in season'), fruit, Icons.spa_rounded, context.sem.warning),
      ],
    ]);
  }
}

/// Solid petrol banner that opens each kitchen guide: title, subtitle, a big
/// faded icon and up to three figures.
class _GuideHero extends StatelessWidget {
  const _GuideHero({required this.icon, required this.title, required this.sub, this.stats = const []});
  final IconData icon;
  final String title, sub;
  final List<({String label, String value})> stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Tk.accent, borderRadius: BorderRadius.circular(Tk.r28)),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -16,
            bottom: -22,
            child: Icon(icon, size: 130, color: Colors.white.withValues(alpha: 0.16)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.tt.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.3)),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 70),
                  child: Text(sub, style: context.tt.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.92), height: 1.55)),
                ),
                if (stats.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (var i = 0; i < stats.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(stats[i].value, style: context.tt.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.1)),
                              Text(stats[i].label, style: context.tt.labelSmall?.copyWith(color: Colors.white.withValues(alpha: 0.92))),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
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
      builder: (ctx) => SafeArea(
        top: false,
        child: ListView.builder(
          itemCount: items.length,
          itemBuilder: (_, i) => ListTile(
            title: Text(_txt(items[i], 'name', lang)),
            selected: i == _selected,
            onTap: () => Navigator.of(ctx).pop(i),
          ),
        ),
      ),
    );
    if (idx != null) setState(() => _selected = idx);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
    return AppPage(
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

          result = localizeDigits(result, lang);
          return ListView(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
            children: [
              _GuideHero(
                icon: Icons.scale_rounded,
                title: tr(context, 'حوّل مقاديرك', 'Convert your measures'),
                sub: tr(context, 'من الكوب والملعقة إلى الجرام والعكس', 'Cups and spoons to grams and back'),
                stats: [
                  (label: tr(context, 'مكوّن', 'Ingredients'), value: localizeDigits('${items.length}', lang)),
                ],
              ),
              const SizedBox(height: Tk.s16),
              AppSegments<String>(
                value: _dir,
                onChanged: (v) => setState(() => _dir = v),
                items: [
                  (value: 'toGrams', label: tr(context, 'كوب/ملعقة ← جرام', 'Cups/spoons → grams')),
                  (value: 'fromGrams', label: tr(context, 'جرام ← كوب/ملعقة', 'Grams → cups/spoons')),
                ],
              ),
              const SizedBox(height: Tk.s16),
              AppTile(
                leading: const IconBadge(icon: Icons.scale_rounded, size: 46),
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
                AppSegments<String>(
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Tk.accent, borderRadius: BorderRadius.circular(24)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(context, 'النتيجة', 'Result'), style: context.tt.labelLarge?.copyWith(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(result, style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: Colors.white, height: 1.5)),
                    const SizedBox(height: 10),
                    Text(
                      tr(context, 'الكوب = 240 مل. الأوزان تقريبية وتختلف حسب الكبس والنوع.',
                          '1 cup = 240 ml. Weights are approximate and vary with packing and brand.'),
                      style: context.tt.labelSmall?.copyWith(color: Colors.white.withValues(alpha: 0.9), height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Tk.s20),
              AppSection(tr(context, 'تحويل درجة الحرارة', 'Temperature')),
              AppCard(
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
              const SizedBox(height: Tk.s20),
              AppSection(tr(context, 'درجات الفرن الشائعة', 'Common oven settings')),
              for (final row in [
                ('150', '300', tr(context, 'هادئ: خبز بطيء ومرينج', 'Low: slow baking, meringue')),
                ('170', '340', tr(context, 'معتدل: بسكويت وكيك', 'Moderate: cookies and cakes')),
                ('180', '355', tr(context, 'عام: كيك وخبز ومخبوزات', 'General: cakes, breads, bakes')),
                ('200', '390', tr(context, 'عالٍ: دجاج وخضار', 'Hot: chicken and vegetables')),
                ('220', '430', tr(context, 'عالٍ جدا: تحمير وبطاطس', 'Very hot: browning, potatoes')),
                ('240', '465', tr(context, 'قوي: بيتزا وعيش', 'Fierce: pizza and flatbread')),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    radius: 20,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 92,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(color: Tk.accent, borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            children: [
                              Text(localizeDigits('${row.$1}°C', lang), style: context.tt.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
                              Text(localizeDigits('${row.$2}°F', lang), style: context.tt.labelSmall?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Text(row.$3, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.45))),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
