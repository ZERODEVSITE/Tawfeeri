/// Money is stored as integer minor units (piasters for EGP: 1 EGP = 100).
/// This avoids floating point drift in all financial calculations.
class Money {
  const Money(this.minor);
  final int minor;

  static const zero = Money(0);

  factory Money.fromMajor(num major) => Money((major * 100).round());

  /// Parses user text such as "12.5" or Arabic-Indic digits "١٢٫٥". Returns null if invalid.
  static Money? tryParse(String input) {
    var s = input.trim();
    if (s.isEmpty) return null;
    const ar = '٠١٢٣٤٥٦٧٨٩';
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = ar.indexOf(ch);
      final j = fa.indexOf(ch);
      if (i >= 0) {
        b.write(i);
      } else if (j >= 0) {
        b.write(j);
      } else if (ch == '٫' || ch == ',') {
        b.write('.');
      } else if (ch == '٬' || ch == ' ') {
        continue;
      } else {
        b.write(ch);
      }
    }
    s = b.toString();
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(s)) return null;
    final parts = s.split('.');
    final whole = int.parse(parts[0]);
    final frac = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
    return Money(whole * 100 + frac);
  }

  Money operator +(Money o) => Money(minor + o.minor);
  Money operator -(Money o) => Money(minor - o.minor);

  /// Multiply by a quantity, rounding half away from zero to the nearest piaster.
  Money times(num factor) => Money((minor * factor).round());

  /// Divide evenly (e.g. cost per serving); servings <= 0 yields zero.
  Money perServing(int servings) => servings <= 0 ? zero : Money((minor / servings).round());

  bool get isNegative => minor < 0;
  double get major => minor / 100;

  @override
  bool operator ==(Object other) => other is Money && other.minor == minor;
  @override
  int get hashCode => minor.hashCode;
  @override
  String toString() => 'Money($minor)';
}
