import 'package:cad_model/cad_model.dart';

/// The curve element (type 11 in both versions): a smooth curve through
/// [pts], of which the first two and last two only shape its ends. Needs
/// six points or more.
///
/// It is Akima's interpolation done on each axis against distance along the
/// chords, as the ISFF notes set out: a point's slope is a mean of the
/// slopes of the chords either side, each weighted by how much the slope
/// changes on the other side. Returned as a cubic B-spline whose pieces are
/// the curve's own, so it is exact.
CadSpline dgnCurve(CadEntityProps props, List<CadVec3> pts) {
  // A repeated point adds nothing to the path, and has no slope.
  final chord = [
    for (var i = 0; i + 1 < pts.length; i++) (pts[i + 1] - pts[i]).length,
  ];
  final slope = [
    for (final (i, d) in chord.indexed)
      d == 0 ? CadVec3.zero : (pts[i + 1] - pts[i]) * (1 / d),
  ];
  CadVec3 tangent(int i) {
    double axis(double Function(CadVec3) of) {
      final [a, b, c, d] = [for (var k = i - 2; k < i + 2; k++) of(slope[k])];
      final before = (b - a).abs(), after = (d - c).abs();
      final sum = before + after;
      return sum < 1e-12 ? (b + c) / 2 : (b * after + c * before) / sum;
    }

    return CadVec3(axis((v) => v.x), axis((v) => v.y), axis((v) => v.z));
  }

  final last = pts.length - 3;
  final control = [pts[2]];
  final knots = [0.0, 0.0, 0.0, 0.0];
  for (var i = 2; i < last; i++) {
    final d = chord[i];
    if (d == 0) continue;
    control
      ..add(pts[i] + tangent(i) * (d / 3))
      ..add(pts[i + 1] - tangent(i + 1) * (d / 3))
      ..add(pts[i + 1]);
    final t = knots.last + d;
    knots.addAll([t, t, t]);
  }
  knots.add(knots.last);
  return CadSpline(props, degree: 3, knots: knots, controlPoints: control);
}
