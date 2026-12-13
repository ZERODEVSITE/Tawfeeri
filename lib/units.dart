/// Units supported by the spec: kg, g, L, mL, piece, pack, bag.
/// Conversion is only allowed inside the same dimension; mass and volume
/// are never mixed, and count units (piece/pack/bag) never convert to each other.
enum UnitDim { mass, volume, count }

enum Unit {
  kg('kg', UnitDim.mass, 1000),
  g('g', UnitDim.mass, 1),
  l('l', UnitDim.volume, 1000),
  ml('ml', UnitDim.volume, 1),
  piece('piece', UnitDim.count, 1),
  pack('pack', UnitDim.count, 1),
  bag('bag', UnitDim.count, 1);

  const Unit(this.code, this.dim, this.toBase);
  final String code;
  final UnitDim dim;
  final double toBase; // grams, millilitres, or 1 for count units

  static Unit? fromCode(String? c) {
    for (final u in Unit.values) {
      if (u.code == c) return u;
    }
    return null;
  }

  /// Can [from] be converted into [to]? Count units only match themselves.
  static bool compatible(Unit a, Unit b) {
    if (a == b) return true;
    if (a.dim != b.dim) return false;
    return a.dim != UnitDim.count;
  }

  /// Returns null if the units are not compatible (caller must not mix them).
  static double? convert(double qty, Unit from, Unit to) {
    if (!compatible(from, to)) return null;
    if (from == to) return qty;
    return qty * from.toBase / to.toBase;
  }

}

/// Picks a friendlier unit for a quantity expressed in base units.
({double qty, Unit unit}) humanize(double qty, Unit unit) {
  if (unit == Unit.g && qty >= 1000) return (qty: qty / 1000, unit: Unit.kg);
  if (unit == Unit.ml && qty >= 1000) return (qty: qty / 1000, unit: Unit.l);
  if (unit == Unit.kg && qty < 1) return (qty: qty * 1000, unit: Unit.g);
  if (unit == Unit.l && qty < 1) return (qty: qty * 1000, unit: Unit.ml);
  return (qty: qty, unit: unit);
}
