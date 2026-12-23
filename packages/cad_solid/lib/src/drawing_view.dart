import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'flat_pattern.dart';
import 'frame.dart';
import 'mesh.dart';
import 'projection.dart';
import 'solid_outline.dart';
import 'thread.dart';

/// How a part is shown in one view of a workshop drawing. The picture is
/// made from this and the part, again whenever the part changes.
class DrawingView {
  const DrawingView(
    this.direction, {
    this.hidden = true,
    this.tangent = true,
    this.section = false,
    this.depth,
    this.hatch = 3,
  });

  final ViewDirection direction;

  /// Whether lines behind something show, and those where a bend starts.
  final bool hidden, tangent;

  /// Whether what is nearest the viewer is cut away, [depth] into the part.
  final bool section;

  /// Null for halfway.
  final double? depth;

  /// Distance between the lines that hatch a section.
  final double hatch;

  static const visibleLayer = 'VISIBLE';
  static const threadLayer = FlatPattern.threadLayer;
  static const tangentLayer = 'TANGENT';
  static const hiddenLayer = 'HIDDEN';
  static const hatchLayer = 'HATCH';

  /// The layers of a view: thick outlines, thin lines for the rest.
  static const layers = [
    CadLayer(visibleLayer, lineweight: 50),
    CadLayer(threadLayer, lineweight: 18),
    CadLayer(tangentLayer, lineweight: 18),
    CadLayer(hiddenLayer, linetype: 'HIDDEN', lineweight: 18),
    CadLayer(hatchLayer, color: CadIndexColor(8), lineweight: 13),
  ];

  /// The linetype of hidden lines, with dashes 3 mm long on a sheet that has
  /// [unitsPerMm] units to the millimetre.
  static CadLinetype dashes([double unitsPerMm = 1]) => CadLinetype(
    'HIDDEN',
    description: '_ _ _ _',
    pattern: [3 * unitsPerMm, -1.5 * unitsPerMm],
  );

  /// Where the part is cut, with Z towards what is taken away. Null for a
  /// view that isn't a section.
  Frame3? plane(TriMesh mesh) {
    if (!section || mesh.points.isEmpty) return null;
    final f = direction.frame;
    var near = double.negativeInfinity, far = double.infinity;
    for (final p in mesh.points) {
      final z = p.dot(f.z);
      near = math.max(near, z);
      far = math.min(far, z);
    }
    final at = near - (depth ?? (near - far) / 2);
    return Frame3(f.z * at, f.x, f.y, f.z);
  }

  /// Draws [mesh] this way, at its own size and with the part's origin at
  /// the view's, so that views beside each other stay in line.
  /// With [rounds], the outlines of its round sides are exact. Its [threads]
  /// are drawn too.
  List<CadEntity> draw(
    TriMesh mesh, {
    RoundSides? rounds,
    List<PartThread> threads = const [],
  }) {
    final v = projectPart(
      mesh,
      direction.frame,
      section: plane(mesh),
      rounds: rounds,
      threads: threads,
    );
    return drawnView(v, hidden: hidden, tangent: tangent, hatch: hatch);
  }

  Map<String, Object?> toJson() => {
    'direction': direction.name,
    'hidden': hidden,
    'tangent': tangent,
    if (section) 'section': true,
    'depth': ?depth,
    'hatch': hatch,
  };

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything
  /// else.
  factory DrawingView.fromJson(Object? json) {
    if (json
        case {
          'direction': final String direction,
          'hidden': final bool hidden,
          'tangent': final bool tangent,
          'hatch': final num hatch,
        }
        when hatch > 0) {
      final way = ViewDirection.values.asNameMap()[direction];
      final depth = json['depth'];
      if (way != null && depth is num?) {
        return DrawingView(
          way,
          hidden: hidden,
          tangent: tangent,
          section: json['section'] == true,
          depth: depth?.toDouble(),
          hatch: hatch.toDouble(),
        );
      }
    }
    throw const FormatException('Not a view this app knows');
  }
}

/// The lines of [v] on the [DrawingView.layers], with those that are [hidden]
/// or [tangent] when they are to show, and its cut material hatched with lines
/// [hatch] apart. The dashes of hidden lines are [dashes] times as long as
/// those of the linetype. [plain] ones aren't on the layers, but look as the
/// block they are in does.
List<CadEntity> drawnView(
  PartView v, {
  required bool hidden,
  required bool tangent,
  required double hatch,
  double dashes = 1,
  bool plain = false,
}) => [
  for (final (i, r) in v.regions.indexed)
    CadHatch(
      plain
          ? _plain.copyWith(lineweight: 20)
          : const CadEntityProps(layer: DrawingView.hatchLayer),
      loops: [r.outer, ...r.holes],
      pattern: 'ANSI31',
      patternLines: [_hatching(hatch, v.owners.elementAtOrNull(i) ?? 0)],
    ),
  for (final (kind, layer, shown) in [
    (ViewLine.hidden, DrawingView.hiddenLayer, hidden),
    (ViewLine.tangent, DrawingView.tangentLayer, tangent),
    (ViewLine.thread, DrawingView.threadLayer, true),
    (ViewLine.visible, DrawingView.visibleLayer, true),
  ])
    if (shown)
      for (final e in v.lines[kind] ?? const <CadEntity>[])
        _withProps(e, switch (kind) {
          _ when !plain => CadEntityProps(
            layer: layer,
            linetypeScale: kind == ViewLine.hidden ? dashes : 1,
          ),
          ViewLine.hidden => _plain.copyWith(
            linetype: const CadLinetypeRef.named('HIDDEN'),
            linetypeScale: dashes,
          ),
          ViewLine.thread => _plain.copyWith(lineweight: 18),
          _ => _plain,
        }),
];

const _plain = CadEntityProps(
  color: CadColor.byBlock,
  linetype: CadLinetypeRef.named('Continuous'),
  lineweight: CadLineweight.byBlock,
  opacity: CadOpacity.byBlock,
);

CadEntity _withProps(CadEntity e, CadEntityProps p) => switch (e) {
  CadLine() => CadLine(p, start: e.start, end: e.end),
  CadCircle() => CadCircle(p, center: e.center, radius: e.radius),
  CadArc() => CadArc(
    p,
    center: e.center,
    radius: e.radius,
    startAngle: e.startAngle,
    endAngle: e.endAngle,
  ),
  CadEllipse() => CadEllipse(
    p,
    center: e.center,
    majorAxis: e.majorAxis,
    ratio: e.ratio,
    startParam: e.startParam,
    endParam: e.endParam,
  ),
  CadPolyline() => CadPolyline(p, vertices: e.vertices, closed: e.closed),
  _ => e,
};

/// Lines about [apart] for the part with this [number]: those after it lean
/// the other way or are closer together, so that they can be told apart.
CadHatchLine _hatching(double apart, int number) {
  final d = apart * const [1, 0.6, 1.5][number ~/ 2 % 3] * math.sqrt1_2;
  final left = number.isOdd;
  return CadHatchLine(
    angle: left ? 3 * math.pi / 4 : math.pi / 4,
    base: CadVec3.zero,
    offset: left ? CadVec3(-d, -d) : CadVec3(-d, d),
  );
}

/// The flat pattern as a view: its cuts and bend lines, each bend with the
/// number it has in the bend table, in letters [text] high.
List<CadEntity> drawFlatPattern(FlatPattern flat, {required double text}) => [
  ...flat.entities(),
  for (final (i, b) in flat.bends.indexed)
    () {
      final d = (b.end - b.start).normalized();
      // Read from below or from the right.
      final turn = d.x < -1e-9 || (d.x < 1e-9 && d.y < 0) ? d * -1.0 : d;
      final mid = (b.start + b.end) * 0.5;
      final at = mid + CadVec3(-turn.y, turn.x) * (text * 0.4);
      return CadText(
        CadEntityProps(
          layer: b.down ? FlatPattern.bendDownLayer : FlatPattern.bendUpLayer,
        ),
        text: 'B${i + 1}',
        position: at,
        alignPoint: at,
        height: text,
        rotation: math.atan2(turn.y, turn.x),
        hAlign: CadTextHAlign.center,
      );
    }(),
];
