/// Text helpers shared by every search box in the app.
///
/// [normalizeText] makes Arabic and Latin text comparable: it ignores letter
/// case, diacritics (tashkeel), tatweel, and the common spelling variants of
/// alef/hamza, ta marbuta, alef maqsura and yeh, and maps Arabic-Indic digits
/// to Latin digits. So "أرز", "ارز" and "إرز" all match each other, as do
/// "فراخ" / "فراخ" and "مَلوخية" / "ملوخيه".
const Map<int, int> _kCharMap = {
  0x0622: 0x0627, // آ -> ا
  0x0623: 0x0627, // أ -> ا
  0x0625: 0x0627, // إ -> ا
  0x0671: 0x0627, // ٱ -> ا
  0x0629: 0x0647, // ة -> ه
  0x0649: 0x064A, // ى -> ي
  0x0626: 0x064A, // ئ -> ي
  0x06CC: 0x064A, // ی -> ي
  0x0624: 0x0648, // ؤ -> و
  0x06A9: 0x0643, // ک -> ك
  0x0660: 0x30, 0x0661: 0x31, 0x0662: 0x32, 0x0663: 0x33, 0x0664: 0x34,
  0x0665: 0x35, 0x0666: 0x36, 0x0667: 0x37, 0x0668: 0x38, 0x0669: 0x39,
  0x06F0: 0x30, 0x06F1: 0x31, 0x06F2: 0x32, 0x06F3: 0x33, 0x06F4: 0x34,
  0x06F5: 0x35, 0x06F6: 0x36, 0x06F7: 0x37, 0x06F8: 0x38, 0x06F9: 0x39,
};

String normalizeText(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x064B && rune <= 0x065F) continue; // tashkeel
    if (rune == 0x0670 || rune == 0x0640) continue; // dagger alef, tatweel
    buffer.writeCharCode(_kCharMap[rune] ?? rune);
  }
  return buffer.toString().toLowerCase().trim();
}

/// True when every word of [query] appears (after normalisation) in at least
/// one of [fields]. An empty query matches everything.
bool matchesQuery(String query, Iterable<String?> fields) {
  final tokens = normalizeText(query).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  if (tokens.isEmpty) return true;
  final haystack = fields.whereType<String>().map(normalizeText).join(' ');
  return tokens.every(haystack.contains);
}

/// Converts Arabic-Indic and Persian digits (and the Arabic decimal/thousands
/// separators) to plain ASCII so numbers can be parsed.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + (rune - 0x0660));
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + (rune - 0x06F0));
    } else if (rune == 0x066B) {
      buffer.write('.'); // Arabic decimal separator
    } else if (rune == 0x066C) {
      buffer.write(','); // Arabic thousands separator
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}
