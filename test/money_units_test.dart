import 'package:flutter_test/flutter_test.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';

void main() {
  group('Money', () {
    test('parses English and Arabic-Indic numerals into integer piasters', () {
      expect(Money.tryParse('12.5')?.minor, 1250);
      expect(Money.tryParse('١٢٫٥')?.minor, 1250);
      expect(Money.tryParse('0')?.minor, 0);
      expect(Money.tryParse('abc'), isNull);
    });

    test('arithmetic avoids floating point drift', () {
      final a = Money.fromMajor(10.10);
      final b = Money.fromMajor(20.20);
      expect((a + b).minor, 3030);
      expect((b - a).minor, 1010);
      expect(a.perServing(0), Money.zero);
    });
  });

  group('Units', () {
    test('converts within mass and volume, rejects incompatible dimensions', () {
      expect(Unit.convert(1.5, Unit.kg, Unit.g), 1500);
      expect(Unit.convert(500, Unit.ml, Unit.l), 0.5);
      expect(Unit.convert(1, Unit.kg, Unit.l), isNull);
      expect(Unit.convert(2, Unit.piece, Unit.pack), isNull);
    });
  });
}
