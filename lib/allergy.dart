import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/text_utils.dart';

/// Turns the free text written in a member's "allergies" field into keywords
/// and checks recipes against them. It errs on the side of caution, but it can
/// only see names, tags and ingredients, never what is inside a packaged food.
class AllergyHit {
  const AllergyHit({required this.member, required this.term});
  final String member;
  final String term;

  String get label => member.isEmpty ? term : '$member: $term';
}

class _Group {
  const _Group(this.triggers, this.keywords, [this.excluded = const []]);
  final List<String> triggers;
  final List<String> keywords;

  /// Phrases that contain a keyword but are not this allergen.
  final List<String> excluded;
}

const _nutWords = [
  'مكسرات', 'لوز', 'عين جمل', 'جوز', 'فستق', 'بندق', 'كاجو', 'صنوبر', 'فول سوداني', 'سوداني',
  'nut', 'nuts', 'almond', 'almonds', 'walnut', 'walnuts', 'pistachio', 'pistachios',
  'hazelnut', 'hazelnuts', 'cashew', 'cashews', 'peanut', 'peanuts',
];

const _fishWords = [
  'سمك', 'سمكه', 'اسماك', 'تونه', 'سردين', 'رنجه', 'فسيخ', 'انشوجه', 'بوري', 'بلطي', 'سي فود', 'صياديه',
  'fish', 'tuna', 'sardine', 'sardines', 'herring', 'mullet', 'tilapia', 'anchovy', 'anchovies', 'seafood',
];

const _shellWords = [
  'جمبري', 'كابوريا', 'استاكوزا', 'كاليماري', 'كالاماري', 'سبيط', 'جندوفلي', 'سي فود',
  'shrimp', 'prawn', 'prawns', 'crab', 'lobster', 'calamari', 'squid', 'seafood',
];

const List<_Group> _groups = [
  // Dairy
  _Group(
    ['لبن', 'حليب', 'البان', 'لاكتوز', 'جبن', 'جبنه', 'زبادي', 'milk', 'dairy', 'lactose', 'cheese'],
    [
      'لبن', 'حليب', 'البان', 'جبن', 'جبنه', 'زبادي', 'زبده', 'سمن', 'سمنه', 'قشطه', 'كريمه', 'كريم', 'رايب',
      'بشاميل', 'موتزاريلا', 'ريكوتا', 'شيدر', 'كشك', 'مهلبيه',
      'milk', 'cheese', 'butter', 'ghee', 'yogurt', 'yoghurt', 'cream', 'cheddar', 'mozzarella', 'qishta',
      'bechamel', 'kishk', 'dairy',
    ],
    ['لبن جوز الهند', 'حليب جوز الهند', 'زبده الفول السوداني', 'coconut milk', 'peanut butter', 'cocoa butter'],
  ),
  // Eggs
  _Group(
    ['بيض', 'بيضه', 'egg', 'eggs'],
    ['بيض', 'بيضه', 'بيضتين', 'بيضات', 'مايونيز', 'egg', 'eggs', 'mayonnaise', 'mayo'],
  ),
  // Gluten / wheat
  _Group(
    ['جلوتين', 'غلوتين', 'قمح', 'سيلياك', 'gluten', 'wheat', 'celiac', 'coeliac'],
    [
      'قمح', 'دقيق', 'خبز', 'عيش', 'مكرونه', 'اسباجتي', 'سباجتي', 'شعريه', 'لسان عصفور', 'برغل', 'فريك',
      'سميد', 'شوفان', 'شعير', 'بقسماط', 'جلاش', 'رقاق', 'كنافه', 'قطايف', 'عجينه', 'لازانيا', 'كسكسي',
      'توست', 'فينو', 'كشك', 'بشاميل', 'صويا',
      'wheat', 'flour', 'bread', 'breadcrumbs', 'pasta', 'spaghetti', 'vermicelli', 'orzo', 'bulgur',
      'freekeh', 'semolina', 'oats', 'barley', 'phyllo', 'dough', 'pastry', 'kunafa', 'lasagna', 'samosa',
      'toast', 'kishk', 'bechamel', 'soy sauce',
    ],
    ['دقيق ذره', 'دقيق الذره', 'دقيق ارز', 'دقيق الرز', 'دقيق الارز', 'عيش الغراب', 'فول الصويا', 'corn flour', 'rice flour'],
  ),
  // Peanuts
  _Group(['فول سوداني', 'سوداني', 'peanut', 'peanuts'], ['فول سوداني', 'سوداني', 'peanut', 'peanuts']),
  // Tree nuts (peanuts are included on purpose)
  _Group(
    ['مكسرات', 'لوز', 'عين جمل', 'جوز', 'فستق', 'بندق', 'كاجو', 'nut', 'nuts', 'almond', 'walnut'],
    _nutWords,
    ['جوزه الطيب', 'جوز الطيب', 'جوز الهند', 'جوز هند'],
  ),
  // Fish
  _Group(['سمك', 'سمكه', 'اسماك', 'سي فود', 'بحريه', 'fish', 'seafood'], _fishWords),
  // Shellfish
  _Group(['جمبري', 'كابوريا', 'قشريات', 'سي فود', 'بحريه', 'shellfish', 'shrimp', 'seafood'], _shellWords),
  // Sesame
  _Group(['سمسم', 'طحينه', 'sesame', 'tahini'], ['سمسم', 'طحينه', 'طحينيه', 'sesame', 'tahini']),
  // Soy
  _Group(['صويا', 'soy', 'soya'], ['صويا', 'soy', 'soya']),
  // Fava beans (G6PD deficiency)
  _Group(
    ['فول', 'تفول', 'تكسر الدم', 'favism', 'g6pd', 'fava'],
    ['فول', 'طعميه', 'بيصاره', 'فلافل', 'fava', 'falafel'],
    ['فول سوداني', 'فول السوداني', 'الفول السوداني', 'فول الصويا', 'فول صويا'],
  ),
  // All legumes
  _Group(
    ['بقوليات', 'legume', 'legumes'],
    ['فول', 'طعميه', 'عدس', 'حمص', 'فاصوليا', 'لوبيا', 'بسله', 'بيصاره', 'fava', 'lentil', 'lentils', 'chickpeas', 'beans', 'peas'],
  ),
  // Mango spellings
  _Group(['مانجو', 'مانجه', 'مانجا', 'mango'], ['مانجو', 'مانجه', 'مانجا', 'mango']),
];

const _filler = {
  'حساسيه', 'الحساسيه', 'من', 'عنده', 'عندها', 'عندي', 'ممنوع', 'انيميا', 'منتجات', 'كل', 'انواع',
  'allergy', 'allergic', 'to', 'intolerance', 'free', 'products',
};

const _nothing = {'لا', 'لا يوجد', 'لايوجد', 'مفيش', 'ما فيش', 'مافيش', 'بدون', 'none', 'no', 'nothing', 'n/a'};

const _prefixes = ['وبال', 'وال', 'بال', 'فال', 'كال', 'لل', 'ال', 'و', 'ب'];

List<String> _tokens(String text) =>
    normalizeText(text).split(RegExp(r'[^a-z0-9\u0621-\u064A]+')).where((t) => t.isNotEmpty).toList();

/// A word together with its forms without the Arabic article / conjunction.
Set<String> _forms(String token) => {
      token,
      for (final p in _prefixes)
        if (token.startsWith(p) && token.length - p.length >= 2) token.substring(p.length),
    };

bool _containsPhrase(List<String> text, String phrase) {
  final words = _tokens(phrase);
  if (words.isEmpty) return false;
  for (var i = 0; i + words.length <= text.length; i++) {
    var ok = true;
    for (var j = 0; j < words.length; j++) {
      final forms = _forms(text[i + j]);
      if (!forms.any((f) => _forms(words[j]).contains(f) && f.length >= 2)) {
        ok = false;
        break;
      }
    }
    if (ok) return true;
  }
  return false;
}

/// Exact word match: the keyword itself is never stripped, so "بيض" does not
/// match "ابيض" and "بصل" never loses its first letter.
bool _containsKeyword(List<String> text, String keyword) {
  final words = _tokens(keyword);
  if (words.isEmpty) return false;
  for (var i = 0; i + words.length <= text.length; i++) {
    var ok = true;
    for (var j = 0; j < words.length; j++) {
      if (!_forms(text[i + j]).contains(words[j])) {
        ok = false;
        break;
      }
    }
    if (ok) return true;
  }
  return false;
}

List<String> _removeExcluded(List<String> text, List<String> excluded) {
  var out = text;
  for (final phrase in excluded) {
    final words = _tokens(phrase);
    final next = <String>[];
    var i = 0;
    while (i < out.length) {
      var match = i + words.length <= out.length;
      for (var j = 0; match && j < words.length; j++) {
        match = _forms(out[i + j]).any(_forms(words[j]).contains);
      }
      if (match) {
        next.add('|'); // keeps the neighbours from forming a new phrase
        i += words.length;
      } else {
        next.add(out[i]);
        i++;
      }
    }
    out = next;
  }
  return out;
}

/// Splits "لبن، بيض وسمك" into single terms.
List<String> _terms(String raw) {
  final out = <String>{};
  for (final part in raw.split(RegExp(r'[,،؛;/\n+.\-]| and '))) {
    final words = part.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty || _nothing.contains(normalizeText(words.join(' ')))) continue;
    var current = <String>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final joins = i > 0 && w.startsWith('و') && w.length > 2 && !w.startsWith('ورق') && !w.startsWith('ورا');
      if (w == 'و' || joins) {
        if (current.isNotEmpty) out.add(current.join(' '));
        current = [if (w != 'و') w.substring(1)];
      } else {
        current.add(w);
      }
    }
    if (current.isNotEmpty) out.add(current.join(' '));
  }
  return out.toList();
}

class _Rule {
  const _Rule(this.member, this.term, this.keywords, this.excluded);
  final String member;
  final String term;
  final List<String> keywords;
  final List<String> excluded;
}

class AllergyChecker {
  AllergyChecker(Iterable<({String member, String text})> entries) {
    for (final e in entries) {
      for (final term in _terms(e.text)) {
        final words = _tokens(term);
        var known = false;
        for (final g in _groups) {
          final scoped = _removeExcluded(words, g.excluded);
          if (!g.triggers.any((t) => _containsPhrase(scoped, t))) continue;
          known = true;
          _rules.add(_Rule(e.member, term, g.keywords, g.excluded));
        }
        if (!known) {
          // "الموز" must also find "موز".
          final phrase = words
              .where((w) => !_filler.contains(w))
              .map((w) => w.startsWith('ال') && w.length > 3 ? w.substring(2) : w)
              .join(' ');
          if (phrase.length >= 2) _rules.add(_Rule(e.member, term, [phrase], const []));
        }
      }
    }
  }

  factory AllergyChecker.fromMembers(List<HouseholdMember> members) => AllergyChecker([
        for (final m in members)
          if (m.allergies != null) (member: m.name, text: m.allergies!),
      ]);

  factory AllergyChecker.fromPreferences(List<FoodPreference> preferences) => AllergyChecker([
        for (final p in preferences)
          if (p.type == 'allergy') (member: '', text: p.value),
      ]);

  final List<_Rule> _rules = [];

  bool get isEmpty => _rules.isEmpty;

  List<AllergyHit> check(Iterable<String?> texts) {
    if (_rules.isEmpty) return const [];
    final lines = [for (final t in texts.whereType<String>()) _tokens(t)];
    final hits = <String, AllergyHit>{};
    for (final rule in _rules) {
      final found = lines.any((line) {
        final scoped = _removeExcluded(line, rule.excluded);
        return rule.keywords.any((k) => _containsKeyword(scoped, k));
      });
      if (found) {
        final hit = AllergyHit(member: rule.member, term: rule.term);
        hits[hit.label] = hit;
      }
    }
    return hits.values.toList();
  }

  List<AllergyHit> checkRecipe(Recipe r) => check([
        r.nameAr,
        r.nameEn,
        r.tags,
        for (final i in r.ingredients) i.nameAr,
        for (final i in r.ingredients) i.nameEn,
      ]);

  bool isSafe(Recipe r) => checkRecipe(r).isEmpty;
}
