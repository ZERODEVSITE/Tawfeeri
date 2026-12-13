import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:tawfeeri/money.dart';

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
  Future<OcrParseResult> extractFromImage(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(inputImage);
      final text = recognized.text.trim();
      if (text.isEmpty) {
        return const OcrParseResult(rawText: '', items: [], detectedTotal: null, succeeded: false);
      }
      return parseRawText(text);
    } catch (_) {
      return const OcrParseResult(rawText: '', items: [], detectedTotal: null, succeeded: false);
    } finally {
      await recognizer.close();
    }
  }

  /// Pure parser also unit-tested without ML Kit platform channels.
  OcrParseResult parseRawText(String text) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final items = <OcrLineCandidate>[];
    Money? detectedTotal;
    final priceRegex = RegExp(r'(\d+(?:[.,]\d{1,2})?)\s*$');

    for (final line in lines) {
      final match = priceRegex.firstMatch(line);
      if (match == null) continue;
      final price = Money.tryParse(match.group(1)!);
      if (price == null || price.minor <= 0) continue;

      final label = line.substring(0, match.start).trim();
      final lower = label.toLowerCase();
      if (lower.contains('total') || lower.contains('الإجمالي') || lower.contains('المجموع')) {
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
