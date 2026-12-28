import 'dart:math' as math;

/// How much flat material a bend uses up.
sealed class BendRule {
  const BendRule();

  /// Length of the bend in the flat pattern, between its two tangent lines.
  ///
  /// [angle] is how far the sheet turns, in radians; [radius] is the inside
  /// radius.
  double allowance({
    required double angle,
    required double radius,
    required double thickness,
  });

  Map<String, Object?> toJson() => switch (this) {
    KFactorRule(:final k) => {'type': 'k', 'k': k},
    Din6935Rule() => {'type': 'din6935'},
    BendTableRule(:final rows, :final otherwise) => {
      'type': 'table',
      'rows': [for (final r in rows) r._toJson()],
      'otherwise': otherwise.toJson(),
    },
  };

  /// Reads what [toJson] wrote.
  static BendRule fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    double number(Object? v) => (v as num).toDouble();
    return switch (m['type']) {
      'k' => KFactorRule(number(m['k'])),
      'din6935' => const Din6935Rule(),
      'table' => BendTableRule([
        for (final r in m['rows'] as List) BendTableRow._fromJson(r),
      ], otherwise: fromJson(m['otherwise'])),
      _ => throw const FormatException('An unknown bend rule'),
    };
  }
}

/// The neutral line lies at a fixed fraction of the thickness from the
/// inside of the bend.
class KFactorRule extends BendRule {
  const KFactorRule([this.k = 0.44]);

  /// 0 (inside face) to 1 (outside face); usually 0.3 to 0.5.
  final double k;

  @override
  double allowance({
    required double angle,
    required double radius,
    required double thickness,
  }) => angle * (radius + k * thickness);
}

/// DIN 6935: the neutral line moves outwards as the radius grows compared
/// with the thickness, reaching the middle at five times the thickness.
class Din6935Rule extends BendRule {
  const Din6935Rule();

  @override
  double allowance({
    required double angle,
    required double radius,
    required double thickness,
  }) {
    final ratio = radius / thickness;
    // The formula goes negative for a nearly sharp bend.
    final k = ratio > 5
        ? 1.0
        : math.max(0.0, 0.65 + 0.5 * math.log(ratio) / math.ln10);
    return angle * (radius + k * thickness / 2);
  }
}

/// What a [BendTableRow] says about its bend.
enum BendValue {
  /// See [KFactorRule].
  kFactor,

  /// The length of the bend in the flat pattern.
  allowance,

  /// What to take off the two outside lengths to get the flat length.
  deduction,
}

/// One measured bend in a [BendTableRule].
class BendTableRow {
  const BendTableRow({
    required this.thickness,
    required this.radius,
    required this.angle,
    required double deduction,
  }) : by = BendValue.deduction,
       value = deduction;

  const BendTableRow.of(
    this.by,
    this.value, {
    required this.thickness,
    required this.radius,
    required this.angle,
  });

  final double thickness, radius;

  /// Radians turned; less than half a turn for a deduction.
  final double angle;

  final BendValue by;
  final double value;

  BendTableRow copyWith({
    double? thickness,
    double? radius,
    double? angle,
    BendValue? by,
    double? value,
  }) => BendTableRow.of(
    by ?? this.by,
    value ?? this.value,
    thickness: thickness ?? this.thickness,
    radius: radius ?? this.radius,
    angle: angle ?? this.angle,
  );

  /// The same bend given by its [by], or null where that can't be: a half
  /// turn has no deduction.
  BendTableRow? as(BendValue by) {
    if (by == this.by) return this;
    final k = _kOf(this.by, value, angle, radius, thickness);
    if (!k.isFinite) return null;
    final allowance = angle * (radius + k * thickness);
    final v = switch (by) {
      BendValue.kFactor => k,
      BendValue.allowance => allowance,
      BendValue.deduction =>
        2 * outsideSetback(angle, radius, thickness) - allowance,
    };
    return v.isFinite ? copyWith(by: by, value: v) : null;
  }

  /// Whether there can be such a bend.
  bool get isValid =>
      thickness > 0 &&
      radius >= 0 &&
      angle > 0 &&
      angle < (by == BendValue.deduction ? math.pi : 2 * math.pi) &&
      value.isFinite;

  /// Its deduction, K-factor and allowance, of which one is there. The
  /// deduction comes first, as it was the only one once: a version that knows
  /// no other then refuses the table instead of misreading it.
  List<double?> _toJson() => [
    thickness,
    radius,
    angle,
    if (by == BendValue.deduction) value else null,
    if (by == BendValue.kFactor) value,
    if (by == BendValue.allowance) ...[null, value],
  ];

  static BendTableRow _fromJson(Object? json) {
    final r = json as List;
    double number(int i) => (r[i] as num).toDouble();
    final (by, at) = r[3] != null
        ? (BendValue.deduction, 3)
        : r.elementAtOrNull(4) != null
        ? (BendValue.kFactor, 4)
        : (BendValue.allowance, 5);
    return BendTableRow.of(
      by,
      number(at),
      thickness: number(0),
      radius: number(1),
      angle: number(2),
    );
  }
}

/// The K-factor of a bend whose [by] is [v].
double _kOf(
  BendValue by,
  double v,
  double angle,
  double radius,
  double thickness,
) {
  if (by == BendValue.kFactor) return v;
  final allowance = by == BendValue.allowance
      ? v
      : 2 * outsideSetback(angle, radius, thickness) - v;
  return (allowance / angle - radius) / thickness;
}

/// A workshop's own measured bends.
///
/// The thickness has to be one of the table's. Angles and inside radii
/// between two rows are interpolated, and a K-factor also holds for angles
/// beyond its rows. Anything else uses [otherwise].
class BendTableRule extends BendRule {
  const BendTableRule(this.rows, {this.otherwise = const KFactorRule()});

  final List<BendTableRow> rows;
  final BendRule otherwise;

  BendTableRule copyWith({List<BendTableRow>? rows, BendRule? otherwise}) =>
      BendTableRule(rows ?? this.rows, otherwise: otherwise ?? this.otherwise);

  @override
  double allowance({
    required double angle,
    required double radius,
    required double thickness,
  }) {
    final k = _k(angle, radius, thickness);
    return k == null
        ? otherwise.allowance(
            angle: angle,
            radius: radius,
            thickness: thickness,
          )
        : angle * (radius + k * thickness);
  }

  /// Whether the table has an answer for this bend.
  bool covers({
    required double angle,
    required double radius,
    required double thickness,
  }) => _k(angle, radius, thickness) != null;

  double? _k(double angle, double radius, double thickness) {
    if (angle <= 0) return null;
    // The rows of each radius that say something about this angle.
    final byRadius = <double, List<BendTableRow>>{};
    for (final r in rows) {
      if ((r.thickness - thickness).abs() > 1e-6 || r.angle <= 0) continue;
      if (r.by == BendValue.deduction && r.angle >= math.pi - 1e-9) continue;
      final same = byRadius.keys.where((v) => (v - r.radius).abs() < 1e-6);
      (byRadius[same.firstOrNull ?? r.radius] ??= []).add(r);
    }
    (double, double)? below, above;
    for (final MapEntry(key: at, value: list) in byRadius.entries) {
      final k = _across(list, angle);
      if (k == null) continue;
      if (at <= radius + 1e-6 && at >= (below?.$1 ?? 0)) below = (at, k);
      if (at >= radius - 1e-6 && at <= (above?.$1 ?? double.infinity)) {
        above = (at, k);
      }
    }
    if (below == null || above == null) return null;
    // At one angle this is the same as a straight line between the two
    // allowances, or the two deductions.
    return _between(below, above, radius);
  }

  /// The K-factor at [angle] from rows of one thickness and radius.
  static double? _across(List<BendTableRow> rows, double angle) {
    BendTableRow? below, above;
    for (final r in rows) {
      if (r.angle <= angle + 1e-9 && r.angle >= (below?.angle ?? 0)) below = r;
      if (r.angle >= angle - 1e-9 &&
          r.angle <= (above?.angle ?? double.infinity)) {
        above = r;
      }
    }
    if (below == null || above == null) {
      final end = below ?? above;
      return end?.by == BendValue.kFactor ? end!.value : null;
    }
    double k(BendValue by, double v, double angle) =>
        _kOf(by, v, angle, below!.radius, below.thickness);
    if (below.by == above.by) {
      final v = _between(
        (below.angle, below.value),
        (above.angle, above.value),
        angle,
      );
      return k(below.by, v, angle);
    }
    return _between(
      (below.angle, k(below.by, below.value, below.angle)),
      (above.angle, k(above.by, above.value, above.angle)),
      angle,
    );
  }

  static double _between((double, double) a, (double, double) b, double x) {
    final span = b.$1 - a.$1;
    return span < 1e-9 ? a.$2 : a.$2 + (b.$2 - a.$2) * (x - a.$1) / span;
  }

  /// The table as a CSV file: lengths in the part's units, angles in degrees.
  String toCsv() {
    String number(double v) {
      final s = v.toStringAsFixed(6);
      return s.replaceFirst(RegExp(r'\.?0+$'), '');
    }

    return [
      'Thickness,Radius,Angle,K-factor,Allowance,Deduction',
      for (final r in rows)
        [
          number(r.thickness),
          number(r.radius),
          number(r.angle * 180 / math.pi),
          for (final by in BendValue.values) by == r.by ? number(r.value) : '',
        ].join(','),
      '',
    ].join('\r\n');
  }

  /// Reads the rows of a CSV file with a line of column names: thickness,
  /// radius, angle in degrees, and a K-factor, bend allowance or bend
  /// deduction. The columns can be in any order, between commas, semicolons or
  /// tabs, with decimal commas between the last two. Other columns are left
  /// out. Throws a [BendTableException] for anything else.
  static List<BendTableRow> rowsFromCsv(String text) {
    final lines = text.replaceFirst('\ufeff', '').split(RegExp(r'\r\n?|\n'));
    final first = lines.indexWhere((l) => l.trim().isNotEmpty);
    if (first < 0) throw const BendTableException(null);
    final head = lines[first];
    final mark = ['\t', ';', ','].firstWhere(
      head.contains,
      orElse: () => throw const BendTableException(null),
    );
    List<String> cells(String line) => [
      for (final c in line.split(mark)) c.replaceAll('"', '').trim(),
    ];

    final names = [
      for (final c in cells(head))
        c.toLowerCase().replaceAll(RegExp(r'\(.*?\)|\[.*?\]|[^a-z]'), ''),
    ];
    int column(List<String> words) => names.indexWhere(words.contains);
    final thickness = column(const ['thickness', 'gauge', 't']);
    final radius = column(const [
      'radius',
      'bendradius',
      'insideradius',
      'innerradius',
      'r',
    ]);
    final angle = column(const ['angle', 'bendangle', 'a']);
    final values = {
      BendValue.kFactor: column(const ['kfactor', 'k']),
      BendValue.allowance: column(const ['allowance', 'bendallowance', 'ba']),
      BendValue.deduction: column(const ['deduction', 'benddeduction', 'bd']),
    }..removeWhere((_, at) => at < 0);
    if (thickness < 0 || radius < 0 || angle < 0 || values.isEmpty) {
      throw const BendTableException(null);
    }

    final out = <BendTableRow>[];
    for (var i = first + 1; i < lines.length; i++) {
      final row = cells(lines[i]);
      if (row.every((c) => c.isEmpty)) continue;
      double? number(int at) {
        final c = row.elementAtOrNull(at) ?? '';
        final v = double.tryParse(mark == ',' ? c : c.replaceFirst(',', '.'));
        return v != null && v.isFinite ? v : null;
      }

      final t = number(thickness), r = number(radius), a = number(angle);
      final by = values.entries.where((e) => number(e.value) != null);
      if (t == null || r == null || a == null || by.isEmpty) {
        throw BendTableException(i + 1);
      }
      final line = BendTableRow.of(
        by.first.key,
        number(by.first.value)!,
        thickness: t,
        radius: r,
        angle: a * math.pi / 180,
      );
      if (!line.isValid) throw BendTableException(i + 1);
      out.add(line);
    }
    return out;
  }
}

/// A file that isn't a bend table.
class BendTableException implements Exception {
  const BendTableException(this.line);

  /// The line that can't be read, from 1. Null when it is the column names.
  final int? line;

  @override
  String toString() => line == null
      ? 'The first line has to name the columns: Thickness, Radius, Angle, '
            'and K-factor, Allowance or Deduction'
      : 'Line $line of the bend table can\'t be read';
}

/// Distance from a bend's tangent line to where the outside faces would
/// meet if extended. Infinite for a half turn.
double outsideSetback(double angle, double radius, double thickness) =>
    angle >= math.pi - 1e-9
    ? double.infinity
    : (radius + thickness) * math.tan(angle / 2);
