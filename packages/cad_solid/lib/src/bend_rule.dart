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
      'rows': [
        for (final r in rows) [r.thickness, r.radius, r.angle, r.deduction],
      ],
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
        for (final r in (m['rows'] as List).cast<List<Object?>>())
          BendTableRow(
            thickness: number(r[0]),
            radius: number(r[1]),
            angle: number(r[2]),
            deduction: number(r[3]),
          ),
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

/// One measured bend in a [BendTableRule].
class BendTableRow {
  const BendTableRow({
    required this.thickness,
    required this.radius,
    required this.angle,
    required this.deduction,
  });

  final double thickness, radius;

  /// Radians turned, less than half a turn.
  final double angle;

  /// What to take off the two outside lengths to get the flat length.
  final double deduction;
}

/// A workshop's own bend deductions. Angles between two rows are
/// interpolated; anything the table doesn't cover uses [otherwise].
class BendTableRule extends BendRule {
  const BendTableRule(this.rows, {this.otherwise = const KFactorRule()});

  final List<BendTableRow> rows;
  final BendRule otherwise;

  @override
  double allowance({
    required double angle,
    required double radius,
    required double thickness,
  }) {
    bool close(double a, double b) => (a - b).abs() < 1e-6;
    BendTableRow? below, above;
    for (final r in rows) {
      if (!close(r.thickness, thickness) || !close(r.radius, radius)) continue;
      if (r.angle <= angle + 1e-9 && r.angle >= (below?.angle ?? 0)) below = r;
      if (r.angle >= angle - 1e-9 &&
          r.angle <= (above?.angle ?? double.infinity)) {
        above = r;
      }
    }
    // A deduction means nothing for a half turn: the outsides never meet.
    if (below == null || above == null || angle >= math.pi - 1e-9) {
      return otherwise.allowance(
        angle: angle,
        radius: radius,
        thickness: thickness,
      );
    }
    final span = above.angle - below.angle;
    final t = span < 1e-9 ? 0.0 : (angle - below.angle) / span;
    final deduction = below.deduction + (above.deduction - below.deduction) * t;
    return 2 * outsideSetback(angle, radius, thickness) - deduction;
  }
}

/// Distance from a bend's tangent line to where the outside faces would
/// meet if extended. Infinite for a half turn.
double outsideSetback(double angle, double radius, double thickness) =>
    angle >= math.pi - 1e-9
    ? double.infinity
    : (radius + thickness) * math.tan(angle / 2);
