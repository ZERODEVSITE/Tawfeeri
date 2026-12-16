import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/text_utils.dart';

class OcrLineCandidate {
  const OcrLineCandidate({required this.name, required this.price});
  final String name;
  final Money price;
}

class OcrParseResult {
  const OcrParseResult({
    required this.rawText,
    required this.items,
    required this.detectedTotal,
    required this.succeeded,
  });

  final String rawText;
  final List<OcrLineCandidate> items;
  final Money? detectedTotal;
  final bool succeeded;
}

class OcrService {
  static const List<String> _totalWords = [
    'total',
    'amount due',
    'grand total',
    'الاجمالي',
    'اجمالي',
    'المجموع',
    'مجموع',
    'الصافي',
    'المطلوب',
  ];

  /// Pure parser, also unit-tested without platform channels. Understands
  /// Arabic-Indic digits and prices placed at either end of the line.
  OcrParseResult parseRawText(String text) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final items = <OcrLineCandidate>[];
    Money? detectedTotal;
    final trailing = RegExp(r'(\d+(?:[.,]\d{1,2})?)\s*$');
    final leading = RegExp(r'^\s*(\d+(?:[.,]\d{1,2})?)\s+');

    for (final rawLine in lines) {
      final line = normalizeDigits(rawLine);
      String label;
      String priceText;
      final end = trailing.firstMatch(line);
      if (end != null) {
        priceText = end.group(1)!;
        label = line.substring(0, end.start).trim();
      } else {
        final start = leading.firstMatch(line);
        if (start == null) continue;
        priceText = start.group(1)!;
        label = line.substring(start.end).trim();
      }
      final price = Money.tryParse(priceText);
      if (price == null || price.minor <= 0) continue;

      final key = normalizeText(label);
      if (_totalWords.any((w) => key.contains(normalizeText(w)))) {
        detectedTotal = price;
        continue;
      }
      if (label.isNotEmpty) {
        items.add(OcrLineCandidate(name: label, price: price));
      }
    }

    if (detectedTotal == null && items.isNotEmpty) {
      detectedTotal = items.fold<Money>(Money.zero, (s, i) => s + i.price);
    }

    return OcrParseResult(
      rawText: text,
      items: items,
      detectedTotal: detectedTotal,
      succeeded: items.isNotEmpty || detectedTotal != null,
    );
  }
}
