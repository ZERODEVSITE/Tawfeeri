import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/text_utils.dart';
import 'package:tawfeeri/tr.dart';
import 'package:tawfeeri/units.dart';

/// What the app understood from a spoken phrase such as
/// "لبن 2 لتر بـ 40 جنيه" or "bought 2 kg rice for 60".
class VoiceItem {
  const VoiceItem({required this.name, this.quantity, this.unit, this.price});
  final String name;
  final double? quantity;
  final Unit? unit;
  final double? price;
}

const Map<String, double> _numberWords = {
  'واحد': 1, 'واحده': 1, 'اثنين': 2, 'اتنين': 2, 'اثنان': 2,
  'ثلاثه': 3, 'تلاته': 3, 'اربعه': 4, 'اربع': 4, 'خمسه': 5, 'خمس': 5,
  'سته': 6, 'ست': 6, 'سبعه': 7, 'سبع': 7, 'ثمانيه': 8, 'تمانيه': 8,
  'تسعه': 9, 'تسع': 9, 'عشره': 10, 'عشر': 10, 'نص': 0.5, 'نصف': 0.5, 'ربع': 0.25,
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6,
  'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10, 'half': 0.5, 'quarter': 0.25,
};

const Map<String, Unit> _unitWords = {
  'كيلو': Unit.kg, 'كجم': Unit.kg, 'كغ': Unit.kg, 'كيلوجرام': Unit.kg,
  'kg': Unit.kg, 'kilo': Unit.kg, 'kilos': Unit.kg, 'kilogram': Unit.kg, 'kilograms': Unit.kg,
  'جرام': Unit.g, 'غرام': Unit.g, 'جم': Unit.g, 'g': Unit.g, 'gram': Unit.g, 'grams': Unit.g,
  'لتر': Unit.l, 'لترات': Unit.l, 'l': Unit.l, 'liter': Unit.l, 'liters': Unit.l, 'litre': Unit.l, 'litres': Unit.l,
  'مل': Unit.ml, 'ملي': Unit.ml, 'ml': Unit.ml,
  'علبه': Unit.pack, 'علب': Unit.pack, 'عبوه': Unit.pack, 'باكو': Unit.pack, 'باكيت': Unit.pack,
  'pack': Unit.pack, 'packs': Unit.pack, 'box': Unit.pack, 'can': Unit.pack, 'cans': Unit.pack,
  'كيس': Unit.bag, 'اكياس': Unit.bag, 'bag': Unit.bag, 'bags': Unit.bag,
  'حبه': Unit.piece, 'حبات': Unit.piece, 'قطعه': Unit.piece, 'قطع': Unit.piece, 'بيضه': Unit.piece,
  'piece': Unit.piece, 'pieces': Unit.piece, 'pcs': Unit.piece,
};

const Set<String> _priceMarkers = {'ب', 'بسعر', 'سعر', 'at', 'for', 'price', '@'};
const Set<String> _currencyWords = {'جنيه', 'جنيها', 'جنيهات', 'ج', 'pound', 'pounds', 'egp', 'le'};
const Set<String> _halfWords = {'ونص', 'ونصف'};
const Set<String> _stopWords = {
  'اشتريت', 'اشتري', 'اشترى', 'عايز', 'عاوز', 'عايزه', 'عاوزه', 'اضف', 'اضافه', 'ضيف', 'سجل',
  'محتاج', 'احتاج', 'من', 'و', 'علي', 'على', 'في', 'لي', 'لو', 'سمحت', 'جبت', 'هات', 'خد', 'انا',
  'صرفت', 'دفعت', 'buy', 'bought', 'add', 'want', 'need', 'of', 'the', 'a', 'an', 'and', 'to', 'my', 'some',
  'spent', 'paid',
};

/// Turns a spoken phrase into a name, quantity, unit and price.
VoiceItem parseVoiceItem(String raw) {
  var text = normalizeDigits(raw.trim());
  text = text.replaceAllMapped(RegExp(r'(\p{L})(\d)', unicode: true), (m) => '${m[1]} ${m[2]}');
  text = text.replaceAllMapped(RegExp(r'(\d)(\p{L})', unicode: true), (m) => '${m[1]} ${m[2]}');
  final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  final norm = tokens.map(normalizeText).toList();
  final used = List<bool>.filled(tokens.length, false);

  double? numberAt(int i) {
    if (i < 0 || i >= tokens.length) return null;
    return double.tryParse(norm[i].replaceAll(',', '.')) ?? _numberWords[norm[i]];
  }

  // 1) price: "<marker> 40 [جنيه]" or "40 جنيه"
  double? price;
  for (var i = 0; i + 1 < tokens.length && price == null; i++) {
    if (!_priceMarkers.contains(norm[i])) continue;
    final n = numberAt(i + 1);
    if (n == null) continue;
    price = n;
    used[i] = true;
    used[i + 1] = true;
    if (i + 2 < tokens.length && _currencyWords.contains(norm[i + 2])) used[i + 2] = true;
  }
  for (var i = 0; i + 1 < tokens.length && price == null; i++) {
    final n = numberAt(i);
    if (n != null && !used[i] && _currencyWords.contains(norm[i + 1])) {
      price = n;
      used[i] = true;
      used[i + 1] = true;
    }
  }

  // 2) quantity and unit: "2 لتر", "كيلو ونص", or a lone number
  double? quantity;
  Unit? unit;
  for (var i = 0; i + 1 < tokens.length && quantity == null; i++) {
    if (used[i] || used[i + 1]) continue;
    final n = numberAt(i);
    final u = _unitWords[norm[i + 1]];
    if (n != null && u != null) {
      quantity = n;
      unit = u;
      used[i] = true;
      used[i + 1] = true;
      if (i + 2 < tokens.length && _halfWords.contains(norm[i + 2])) {
        quantity = n + 0.5;
        used[i + 2] = true;
      }
    }
  }
  if (quantity == null) {
    for (var i = 0; i < tokens.length; i++) {
      final u = _unitWords[norm[i]];
      if (used[i] || u == null) continue;
      unit = u;
      quantity = 1;
      used[i] = true;
      if (i + 1 < tokens.length && _halfWords.contains(norm[i + 1])) {
        quantity = 1.5;
        used[i + 1] = true;
      }
      break;
    }
  }
  if (quantity == null) {
    for (var i = 0; i < tokens.length; i++) {
      final n = numberAt(i);
      if (used[i] || n == null) continue;
      quantity = n;
      used[i] = true;
      break;
    }
  }

  // 3) name = the remaining words
  final nameParts = <String>[];
  for (var i = 0; i < tokens.length; i++) {
    if (used[i] || _stopWords.contains(norm[i]) || _halfWords.contains(norm[i])) continue;
    nameParts.add(tokens[i]);
  }
  return VoiceItem(name: nameParts.join(' ').trim(), quantity: quantity, unit: unit, price: price);
}

/// A "speak to add" button. When speech has been recognised it calls
/// [onResult] with the full phrase. Recognition is requested on-device first
/// so it works without internet when the phone has the language pack.
class VoiceMicButton extends StatefulWidget {
  const VoiceMicButton({super.key, required this.onResult, this.label});
  final ValueChanged<String> onResult;
  final String? label;

  @override
  State<VoiceMicButton> createState() => _VoiceMicButtonState();
}

class _VoiceMicButtonState extends State<VoiceMicButton> {
  final SpeechToText _speech = SpeechToText();
  bool _ready = false;
  bool _listening = false;
  bool _onDevice = true;
  bool _delivered = false;
  String _heard = '';

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggle() async {
    if (_listening) {
      await _speech.stop();
      return;
    }
    if (!_ready) {
      _ready = await _speech.initialize(onError: _onError, onStatus: _onStatus);
      if (!mounted) return;
      if (!_ready) {
        _toast(tr(context, 'التعرف على الصوت غير متاح أو لم يُسمح باستخدام الميكروفون',
            'Speech recognition is unavailable or microphone permission was denied'));
        return;
      }
    }
    await _begin();
  }

  Future<void> _begin() async {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final locales = await _speech.locales();
    String? localeId;
    for (final l in locales) {
      final id = l.localeId.toLowerCase().replaceAll('-', '_');
      if (id == (arabic ? 'ar_eg' : 'en_us')) {
        localeId = l.localeId;
        break;
      }
    }
    if (localeId == null) {
      for (final l in locales) {
        if (l.localeId.toLowerCase().startsWith(arabic ? 'ar' : 'en')) {
          localeId = l.localeId;
          break;
        }
      }
    }
    if (!mounted) return;
    _delivered = false;
    setState(() {
      _listening = true;
      _heard = '';
    });
    await _speech.listen(
      onResult: _onResult,
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 25),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        onDevice: _onDevice,
        cancelOnError: true,
      ),
    );
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    setState(() => _heard = result.recognizedWords);
    if (result.finalResult) _deliver();
  }

  void _onStatus(String status) {
    if (!mounted) return;
    if (status == 'done' || status == 'notListening') {
      if (_listening) setState(() => _listening = false);
      _deliver();
    }
  }

  void _onError(SpeechRecognitionError error) {
    if (!mounted) return;
    if (_onDevice && error.errorMsg.contains('language')) {
      // The offline language pack is not installed: fall back to the online engine.
      _onDevice = false;
      _toast(tr(context, 'لتشغيل الصوت بدون إنترنت نزّل حزمة اللغة العربية من إعدادات الصوت في هاتفك.',
          'For offline voice input, download the language pack in your phone\'s voice settings.'));
      _begin();
      return;
    }
    setState(() => _listening = false);
    if (error.errorMsg.contains('no_match') || error.errorMsg.contains('timeout')) {
      _toast(tr(context, 'لم أسمع شيئا، حاول مرة أخرى', 'I did not catch that, please try again'));
    } else {
      _toast(tr(context, 'تعذّر التعرف على الصوت (${error.errorMsg})', 'Could not recognise speech (${error.errorMsg})'));
    }
  }

  void _deliver() {
    final words = _heard.trim();
    if (_delivered || words.isEmpty) return;
    _delivered = true;
    if (_listening) setState(() => _listening = false);
    widget.onResult(words);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassPill(
          label: _listening
              ? tr(context, 'أسمعك... تكلّم الآن', 'Listening… speak now')
              : (widget.label ?? tr(context, 'أضف بالصوت', 'Add by voice')),
          icon: _listening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
          filled: _listening,
          onTap: _toggle,
        ),
        if (_listening && _heard.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
            child: Text(_heard, style: Theme.of(context).textTheme.bodyMedium),
          ),
      ],
    );
  }
}
