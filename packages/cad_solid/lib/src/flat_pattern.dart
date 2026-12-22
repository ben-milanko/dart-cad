import 'package:cad_model/cad_model.dart';

import 'profile.dart';

/// Something about a flat pattern that the workshop would send back.
enum FlatPatternProblem {
  /// Two flanges need the same material once unfolded.
  overlap,

  /// A cut-out reaches past the edge of its piece.
  holeOutside,

  /// A cut-out is closer to a bend than its radius plus twice the
  /// thickness, so bending will distort it.
  holeNearBend,
}

/// One bend of a flat pattern.
class FlatBend {
  const FlatBend({
    required this.path,
    required this.start,
    required this.end,
    required this.angle,
    required this.radius,
    required this.down,
    required this.allowance,
    required this.deduction,
  });

  /// Which flange it belongs to, as in `SheetMetalPart`.
  final List<int> path;

  /// The bend's centre line.
  final CadVec3 start, end;

  /// Radians turned.
  final double angle;

  /// Inside radius.
  final double radius;
  final bool down;

  /// Flat length the bend uses.
  final double allowance;

  /// What the flat length is short of the two outside lengths, or null for
  /// a half turn, where that has no meaning.
  final double? deduction;

  double get length => (end - start).length;
}

/// The unfolded blank of a sheet metal part, seen from the top face.
class FlatPattern {
  const FlatPattern({
    required this.outline,
    required this.holes,
    required this.bends,
    required this.thickness,
    this.problems = const [],
  });

  static const outlineLayer = 'OUTLINE';
  static const holeLayer = 'HOLES';
  static const bendUpLayer = 'BEND_UP';
  static const bendDownLayer = 'BEND_DOWN';

  /// Counter-clockwise.
  final Loop outline;

  /// Clockwise.
  final List<Loop> holes;

  /// The bend table, in the order the outline meets them.
  final List<FlatBend> bends;
  final double thickness;

  /// Empty when the blank can be cut and bent.
  final List<FlatPatternProblem> problems;

  /// Area of one face.
  double get area =>
      holes.fold(loopArea(outline), (sum, h) => sum - loopArea(h).abs());

  /// The cuts and bend lines as drawing entities. Cuts are closed
  /// polylines, as cutting software expects.
  List<CadEntity> entities() => [
    CadPolyline(
      const CadEntityProps(layer: outlineLayer),
      vertices: outline,
      closed: true,
    ),
    for (final h in holes)
      CadPolyline(
        const CadEntityProps(layer: holeLayer),
        vertices: h,
        closed: true,
      ),
    for (final b in bends)
      CadLine(
        CadEntityProps(layer: b.down ? bendDownLayer : bendUpLayer),
        start: b.start,
        end: b.end,
      ),
  ];

  /// The layers [entities] uses, with bends dashed.
  static const layers = [
    CadLayer(outlineLayer),
    CadLayer(holeLayer),
    CadLayer(bendUpLayer, color: CadIndexColor(3), linetype: 'DASHED'),
    CadLayer(bendDownLayer, color: CadIndexColor(1), linetype: 'DASHED'),
  ];

  /// The linetype of the bend layers, with dashes 6 mm long in a drawing
  /// that has [unitsPerMm] units to the millimetre.
  static CadLinetype dashed([double unitsPerMm = 1]) => CadLinetype(
    'DASHED',
    description: '__ __ __',
    pattern: [6 * unitsPerMm, -3 * unitsPerMm],
  );

  /// A drawing of its own, ready to save as DXF.
  CadDrawing toDrawing({
    CadUnits units = CadUnits.millimeters,
    double unitsPerMm = 1,
  }) => CadDrawing(
    units: units,
    layers: {'0': const CadLayer('0'), for (final l in layers) l.name: l},
    linetypes: {
      'Continuous': const CadLinetype('Continuous'),
      'DASHED': dashed(unitsPerMm),
    },
    modelSpace: entities(),
  );
}
