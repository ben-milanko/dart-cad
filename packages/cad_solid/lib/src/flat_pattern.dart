import 'dart:math' as math;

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

  /// A stamp, louvre or bead runs into an edge, a bend, a cut-out or another one.
  formNoRoom,
}

/// Where a stamp, louvre or bead goes on the flat pattern.
class FlatForm {
  const FlatForm({
    required this.outline,
    required this.depth,
    required this.down,
  });

  /// Counter-clockwise.
  final Loop outline;
  final double depth;
  final bool down;
}

/// A thread to cut in a hole of the flat pattern.
class FlatThread {
  const FlatThread({
    required this.center,
    required this.diameter,
    required this.pitch,
  });

  final CadVec3 center;
  final double diameter, pitch;
}

/// One bend of a flat pattern.
class FlatBend {
  const FlatBend({
    required this.path,
    this.fold,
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

  /// Which bend across that piece it is; null for the flange's own.
  final int? fold;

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
    this.forms = const [],
    this.threads = const [],
    required this.thickness,
    this.problems = const [],
  });

  static const outlineLayer = 'OUTLINE';
  static const holeLayer = 'HOLES';
  static const bendUpLayer = 'BEND_UP';
  static const bendDownLayer = 'BEND_DOWN';
  static const formLayer = 'FORMS';
  static const threadLayer = 'THREADS';

  /// Counter-clockwise.
  final Loop outline;

  /// Clockwise.
  final List<Loop> holes;

  /// The bend table, in the order the outline meets them.
  final List<FlatBend> bends;

  /// Pressed after cutting. They don't change the area.
  final List<FlatForm> forms;

  /// Cut after the holes they are in, which are as large as those are
  /// drilled.
  final List<FlatThread> threads;
  final double thickness;

  /// Empty when the blank can be cut and bent.
  final List<FlatPatternProblem> problems;

  /// Area of one face.
  double get area =>
      holes.fold(loopArea(outline), (sum, h) => sum - loopArea(h).abs());

  /// The cuts, bend lines and forms as drawing entities, closed shapes to
  /// go on drawing with: circles and polylines. `lasercutDrawing` makes the
  /// file to cut from.
  List<CadEntity> entities() {
    CadEntity cut(Loop loop, String layer) {
      final props = CadEntityProps(layer: layer);
      return switch (loopEntities(loop, props)) {
        [final CadCircle circle] => circle,
        _ => CadPolyline(props, vertices: loop, closed: true),
      };
    }

    return [
      cut(outline, outlineLayer),
      for (final h in holes) cut(h, holeLayer),
      for (final b in bends)
        CadLine(
          CadEntityProps(layer: b.down ? bendDownLayer : bendUpLayer),
          start: b.start,
          end: b.end,
        ),
      for (final f in forms) cut(f.outline, formLayer),
      // As drawings show a thread in a hole, seen from its end.
      for (final t in threads)
        CadArc(
          const CadEntityProps(layer: threadLayer),
          center: t.center,
          radius: t.diameter / 2,
          startAngle: math.pi / 2,
          endAngle: 2 * math.pi,
        ),
    ];
  }

  /// The layers [entities] uses, with bends dashed.
  static const layers = [
    CadLayer(outlineLayer),
    CadLayer(holeLayer),
    CadLayer(bendUpLayer, color: CadIndexColor(3), linetype: 'DASHED'),
    CadLayer(bendDownLayer, color: CadIndexColor(1), linetype: 'DASHED'),
    CadLayer(formLayer, color: CadIndexColor(5)),
    CadLayer(threadLayer, color: CadIndexColor(8)),
  ];

  /// The linetype of the bend layers, with dashes 6 mm long in a drawing
  /// that has [unitsPerMm] units to the millimetre.
  static CadLinetype dashed([double unitsPerMm = 1]) => CadLinetype(
    'DASHED',
    description: '__ __ __',
    pattern: [6 * unitsPerMm, -3 * unitsPerMm],
  );
}
