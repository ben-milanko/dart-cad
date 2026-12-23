import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'bend_rule.dart';
import 'boolean.dart';
import 'curve.dart';
import 'flat_pattern.dart';
import 'fold_profile.dart';
import 'frame.dart';
import 'mesh.dart';
import 'profile.dart';
import 'ruled_shell.dart';
import 'sheet_fold.dart';
import 'sheet_form.dart';
import 'sheet_solid.dart';
import 'sheet_stiffener.dart';
import 'sketch.dart';
import 'solid.dart';
import 'solid_build.dart';
import 'solid_feature.dart';
import 'solid_mesh.dart';
import 'surface.dart';
import 'thread.dart';
import 'triangulate.dart';

part 'sheet_body.dart';
part 'sheet_cut.dart';
part 'sheet_folding.dart';
part 'sheet_ribs.dart';
part 'sheet_tap.dart';

/// A sheet metal part that can't be made as described. [message] says why,
/// in English.
class SheetMetalException implements Exception {
  SheetMetalException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Where a flange sits relative to the edge it grows from. The names give
/// what lines up with the original edge when the bend is 90 degrees.
enum FlangePosition {
  /// The bend starts at the edge, so the part grows by the bend.
  bendOutside,

  /// The inside face of the flange lines up with the edge.
  materialOutside,

  /// The outside face of the flange lines up with the edge, so the part
  /// keeps its overall size.
  materialInside,

  /// The outside face lines up with the edge where the bend goes furthest
  /// out: at its end up to 90 degrees, so that all of the bend is inside the
  /// edge. From there on the same as [materialInside].
  tangent,
}

/// What a flange's length measures.
enum FlangeLength {
  /// From the end of the bend: the flat part of the flange only.
  tangent,

  /// From where the outside faces would meet if extended, as an outside
  /// dimension on a drawing. Past 90 degrees, from the outermost point of
  /// the bend.
  outside,

  /// The same between the inside faces.
  inside,
}

enum ReliefShape {
  /// No cut: the sheet tears at the end of the bend.
  none,
  rectangular,

  /// Rectangular with a rounded end.
  obround,
}

/// The cut beside a bend that ends part-way along an edge.
class BendRelief {
  const BendRelief({
    this.shape = ReliefShape.rectangular,
    this.width,
    this.depth,
  });

  static const none = BendRelief(shape: ReliefShape.none);

  final ReliefShape shape;

  /// Width along the edge; the sheet thickness when null.
  final double? width;

  /// How far it goes past the start of the bend; the thickness plus the
  /// bend radius when null.
  final double? depth;
}

enum CornerStyle {
  /// Each flange stops where its bend does.
  open,

  /// Both reach the corner, their inside faces meeting.
  meet,

  /// The flange that comes first round the outline covers the end of the
  /// second.
  firstOver,
  secondOver,
}

/// How two flanges on neighbouring edges meet at the corner between them.
class CornerJoint {
  const CornerJoint({this.style = CornerStyle.open, this.gap = 0});

  final CornerStyle style;

  /// Space left between the two flanges, for welding or for the tools.
  final double gap;
}

/// The end of a bend that isn't square to it, as where two bends meet at a
/// corner without a relief. All of it makes the bend longer there, or
/// shorter where negative.
class BendEnd {
  const BendEnd({this.overhang = 0, this.flare = 0, this.miter = 0});

  /// How far it sticks out past the edge it grows from. Not negative: a
  /// bend that starts inside its edge has an inset instead.
  final double overhang;

  /// Added evenly on the way round, all of it at the end. The flat pattern
  /// has a straight cut there.
  final double flare;

  /// Added for each unit that the inside face goes out from the parent, in
  /// the parent's plane: a cut by a plane square to the parent. 1 where two
  /// walls meet at a square corner.
  final double miter;

  /// How much longer the bend is once [turn] (0 to 1) of [angle] is done.
  double at(double turn, double angle, double radius) =>
      overhang + flare * turn + miter * radius * math.sin(angle * turn);

  Map<String, Object?> toJson() => {
    if (overhang != 0) 'overhang': overhang,
    if (flare != 0) 'flare': flare,
    if (miter != 0) 'miter': miter,
  };

  static BendEnd? _from(Object? json) {
    if (json == null) return null;
    final m = json as Map<String, Object?>;
    return BendEnd(
      overhang: _number(m['overhang'] ?? 0),
      flare: _number(m['flare'] ?? 0),
      miter: _number(m['miter'] ?? 0),
    );
  }
}

/// A corner where two flanges could be closed: both reach it, bend the same
/// way, and it isn't an inside corner.
class SheetCorner {
  const SheetCorner({
    required this.first,
    required this.second,
    required this.joint,
  });

  /// Paths of the flanges before and after the corner, going round the
  /// piece counter-clockwise. The first one's [SheetFlange.endCorner] holds
  /// [joint].
  final List<int> first, second;
  final CornerJoint joint;
}

/// A bend along an edge and the flat piece beyond it.
///
/// The flat piece has its own coordinates: X along the bend from its start,
/// Y away from the bend. Its edges are numbered 0 (the bend), 1, 2 (the far
/// edge) and 3, so more flanges can grow from 1 to 3. At a closed corner
/// the piece is wider than its bend, and X can be negative. One with its own
/// [outline] has that outline's edges instead.
class SheetFlange {
  const SheetFlange({
    required this.edge,
    required this.length,
    this.angle = math.pi / 2,
    this.radius,
    this.radiusOutside = false,
    this.angleIncluded = false,
    this.kFactor,
    this.down = false,
    this.startInset = 0,
    this.endInset = 0,
    this.position = FlangePosition.bendOutside,
    this.offset = 0,
    this.measure = FlangeLength.outside,
    this.startMiter = 0,
    this.endMiter = 0,
    this.startExtension = 0,
    this.endExtension = 0,
    this.cornerRadius = 0,
    this.bendStart,
    this.bendEnd,
    this.endCorner = const CornerJoint(),
    this.relief = const BendRelief(),
    this.allowance,
    this.unbent = false,
    this.jog,
    this.outline,
    this.holes = const [],
    this.sketch,
    this.forms = const [],
    this.folds = const [],
    this.flanges = const [],
    this.stiffeners = const [],
    this.line,
  });

  /// The parent's edge it grows from: edge n runs from vertex n to the next.
  final int edge;

  /// See [measure]. For a jog, the flat part beyond it.
  final double length;

  /// How far the sheet turns, radians, up to a half turn (a hem).
  final double angle;

  /// Inside radius, or that of the outside if [radiusOutside]; the part's
  /// default when null. See [insideRadius].
  final double? radius;

  /// Whether [radius] is that of the outside face, which then stays the same
  /// when the thickness changes.
  final bool radiusOutside;

  /// Whether people give [angle] as the one between the parent and the
  /// flange, a half turn less how far the sheet turns. See [shownAngle].
  final bool angleIncluded;

  /// Where the neutral line of this bend is (see [KFactorRule]), overriding
  /// the part's [BendRule] and [allowance].
  final double? kFactor;

  /// Bends away from the top face instead of towards it.
  final bool down;

  /// Distance from each end of the edge, following the outline. Where it is
  /// negative the bend goes on past the end of the edge, which a jog can't.
  final double startInset, endInset;
  final FlangePosition position;

  /// How much further out than [position] puts it the bend is, or further in
  /// where negative. Has no effect on a jog.
  final double offset;
  final FlangeLength measure;

  /// Angles, radians, that narrow the flange towards its far edge. "Start"
  /// is the side nearer the start of the parent's edge.
  final double startMiter, endMiter;

  /// How much wider than its bend the flat piece is at either side. Like the
  /// miters it has no effect at a closed corner or on a jog. Not negative.
  final double startExtension, endExtension;

  /// Rounds the two corners at the far edge. A corner that another flange
  /// reaches stays as it is.
  final double cornerRadius;

  /// The ends of the bend; square when null. The flat piece starts as wide
  /// as the bend ends. A corner can't be closed at an end that has one, and
  /// they have no effect on a jog.
  final BendEnd? bendStart, bendEnd;

  /// Makes it a jog: a second bend turns the sheet back, so that the piece
  /// beyond is parallel to its parent and this much higher, or lower when
  /// it goes [down]. [measure] and corners have no effect on one.
  /// [FlangePosition.bendOutside] adds it to the part; the others move the
  /// edge in so that the folded part keeps its size.
  final double? jog;

  /// The flat piece's shape where it isn't a rectangle, in the piece's
  /// coordinates and counter-clockwise. Its first edge runs along the bend,
  /// from (0, 0) or before it to the bend's other end or past it. [length],
  /// [measure], the miters, the extensions, [cornerRadius] and [endCorner] have no effect on
  /// a flange with one, and the corners beside it can't be closed: [withLength] changes how
  /// long it is. On a jog it is the shape of the piece beyond.
  final Loop? outline;

  /// How it meets the flange after it, at the end of its edge. Has no
  /// effect where there is none (see [SheetMetalPart.corners]). A closed
  /// corner sets the angle of both flanges' sides there, in place of their
  /// miters.
  final CornerJoint endCorner;
  final BendRelief relief;

  /// This bend's flat length, overriding the part's [BendRule].
  final double? allowance;

  /// Shown flat in the folded part, as an unbend command leaves it.
  final bool unbent;

  /// Cut-outs, in the flat piece's coordinates.
  final List<Loop> holes;

  /// More cut-outs, held by constraints: every outline it closes, except
  /// one that runs along the bend, which the [outline] comes from. Its frame
  /// is the flat piece as it would be without an outline; see
  /// [SheetMetalPart.withSketch].
  final Sketch? sketch;

  /// The outline in [sketch] that the piece takes its shape from.
  static SketchLoop? _shapeOf(Sketch? sketch) {
    final first = sketch?.loops().firstOrNull;
    if (first == null) return null;
    final loop = first.loop, n = loop.length;
    int? bend;
    var longest = 1e-6;
    for (var i = 0; i < n; i++) {
      final a = loop[i], b = loop[(i + 1) % n];
      if (a.bulge != 0 || a.y.abs() > 1e-6 || b.y.abs() > 1e-6) continue;
      if (b.x - a.x > longest) (bend, longest) = (i, b.x - a.x);
    }
    if (bend == null) return null;
    List<T> turned<T>(List<T> l) => [...l.skip(bend!), ...l.take(bend)];
    return SketchLoop(turned(loop), turned(first.curves));
  }

  /// Whether the [sketch] sets the [outline], and not just cut-outs.
  bool get sketched => _shapeOf(sketch) != null;

  /// This flange with no more than a flat piece: [wide] enough for any bend,
  /// or as it is without an [outline] of its own.
  SheetFlange _bare({bool wide = false}) => _with(
    outline: wide ? rectangleLoop(-1e6, 0, 2e6, math.max(length, 1)) : null,
  );

  /// This flange with another [outline] or none. What is cut out of it and
  /// grows from it goes, unless given.
  SheetFlange _with({
    required Loop? outline,
    double? length,
    FlangeLength? measure,
    List<Loop> holes = const [],
    Sketch? sketch,
    List<SheetForm> forms = const [],
    List<SheetFold> folds = const [],
    List<SheetFlange> flanges = const [],
  }) => SheetFlange(
    edge: edge,
    length: length ?? this.length,
    angle: angle,
    radius: radius,
    radiusOutside: radiusOutside,
    angleIncluded: angleIncluded,
    kFactor: kFactor,
    down: down,
    startInset: startInset,
    endInset: endInset,
    position: position,
    offset: offset,
    measure: measure ?? this.measure,
    startMiter: startMiter,
    endMiter: endMiter,
    startExtension: startExtension,
    endExtension: endExtension,
    cornerRadius: cornerRadius,
    bendStart: bendStart,
    bendEnd: bendEnd,
    endCorner: endCorner,
    relief: relief,
    allowance: allowance,
    unbent: unbent,
    jog: jog,
    outline: outline,
    holes: holes,
    sketch: sketch,
    forms: forms,
    folds: folds,
    flanges: flanges,
    stiffeners: stiffeners,
    line: line,
  );

  /// [holes] and those of the [sketch].
  List<Loop> get cutouts => [
    ...holes,
    if (sketch case final s?)
      for (final l in s.loops().skip(sketched ? 1 : 0)) l.loop,
  ];

  /// Stamps and louvres, likewise.
  final List<SheetForm> forms;

  /// Bends across it.
  final List<SheetFold> folds;

  /// Further flanges on edges 1 to 3.
  final List<SheetFlange> flanges;

  /// Ribs pressed into its bend. A jog can't have any.
  final List<SheetStiffener> stiffeners;

  /// The line of the part's [SheetMetalPart.profile] that it comes from,
  /// which then sets its length and its bend.
  final int? line;

  Map<String, Object?> toJson() => {
    'edge': edge,
    'length': length,
    'angle': angle,
    'radius': ?radius,
    if (radiusOutside) 'radiusOutside': true,
    if (angleIncluded) 'angleIncluded': true,
    'kFactor': ?kFactor,
    'down': down,
    'startInset': startInset,
    'endInset': endInset,
    'position': position.name,
    if (offset != 0) 'offset': offset,
    'measure': measure.name,
    'startMiter': startMiter,
    'endMiter': endMiter,
    if (startExtension != 0) 'startExtension': startExtension,
    if (endExtension != 0) 'endExtension': endExtension,
    if (cornerRadius != 0) 'cornerRadius': cornerRadius,
    'bendStart': ?bendStart?.toJson(),
    'bendEnd': ?bendEnd?.toJson(),
    if (endCorner.style != CornerStyle.open)
      'endCorner': {'style': endCorner.style.name, 'gap': endCorner.gap},
    'relief': {
      'shape': relief.shape.name,
      'width': ?relief.width,
      'depth': ?relief.depth,
    },
    'allowance': ?allowance,
    'unbent': unbent,
    'jog': ?jog,
    if (outline case final o?) 'outline': loopToJson(o),
    'holes': [for (final h in holes) loopToJson(h)],
    'sketch': ?sketch?.toJson(),
    if (forms.isNotEmpty) 'forms': [for (final f in forms) f.toJson()],
    if (folds.isNotEmpty) 'folds': [for (final f in folds) f.toJson()],
    'flanges': [for (final f in flanges) f.toJson()],
    if (stiffeners.isNotEmpty)
      'stiffeners': [for (final s in stiffeners) s.toJson()],
    'line': ?line,
  };

  /// Reads what [toJson] wrote. Throws a [TypeError] or an [ArgumentError]
  /// for anything else.
  static SheetFlange fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    final r = m['relief'] as Map<String, Object?>;
    double? maybe(Object? v) => v == null ? null : _number(v);
    return SheetFlange(
      edge: m['edge'] as int,
      length: _number(m['length']),
      angle: _number(m['angle']),
      radius: maybe(m['radius']),
      radiusOutside: m['radiusOutside'] == true,
      angleIncluded: m['angleIncluded'] == true,
      kFactor: maybe(m['kFactor']),
      down: m['down'] as bool,
      startInset: _number(m['startInset']),
      endInset: _number(m['endInset']),
      position: FlangePosition.values.byName(m['position'] as String),
      offset: maybe(m['offset']) ?? 0,
      measure: FlangeLength.values.byName(m['measure'] as String),
      startMiter: _number(m['startMiter']),
      endMiter: _number(m['endMiter']),
      startExtension: maybe(m['startExtension']) ?? 0,
      endExtension: maybe(m['endExtension']) ?? 0,
      cornerRadius: maybe(m['cornerRadius']) ?? 0,
      bendStart: BendEnd._from(m['bendStart']),
      bendEnd: BendEnd._from(m['bendEnd']),
      endCorner: switch (m['endCorner']) {
        null => const CornerJoint(),
        final c => CornerJoint(
          style: CornerStyle.values.byName((c as Map)['style'] as String),
          gap: _number(c['gap']),
        ),
      },
      relief: BendRelief(
        shape: ReliefShape.values.byName(r['shape'] as String),
        width: maybe(r['width']),
        depth: maybe(r['depth']),
      ),
      allowance: maybe(m['allowance']),
      unbent: m['unbent'] as bool,
      jog: maybe(m['jog']),
      outline: switch (m['outline']) {
        null => null,
        final o => loopFromJson(o),
      },
      holes: [for (final h in m['holes'] as List) loopFromJson(h)],
      sketch: _sketch(m['sketch']),
      forms: _forms(m['forms']),
      folds: _folds(m['folds']),
      flanges: [for (final f in m['flanges'] as List) fromJson(f)],
      stiffeners: [
        for (final s in m['stiffeners'] as List? ?? const [])
          SheetStiffener.fromJson(s),
      ],
      line: m['line'] as int?,
    );
  }

  /// This flange as its [line] in the profile has it. The bend gets the
  /// part's own radius when the inside [radius] is null.
  SheetFlange shaped({
    required double length,
    required double angle,
    required double? radius,
    required double thickness,
    required bool down,
    required List<SheetFlange> flanges,
  }) => SheetFlange(
    edge: edge,
    length: length,
    angle: angle,
    radius: radius == null || !radiusOutside ? radius : radius + thickness,
    radiusOutside: radiusOutside,
    angleIncluded: angleIncluded,
    kFactor: kFactor,
    down: down,
    startInset: startInset,
    endInset: endInset,
    measure: FlangeLength.tangent,
    startMiter: startMiter,
    endMiter: endMiter,
    startExtension: startExtension,
    endExtension: endExtension,
    cornerRadius: cornerRadius,
    bendStart: bendStart,
    bendEnd: bendEnd,
    endCorner: endCorner,
    relief: relief,
    allowance: allowance,
    unbent: unbent,
    outline: withLength(length).outline,
    holes: holes,
    sketch: sketch,
    forms: forms,
    folds: folds,
    flanges: flanges,
    stiffeners: stiffeners,
    line: line,
  );

  /// A flange like this one on another [edge], set in by [startInset] and
  /// [endInset] more. It has nothing on it, and no shape of its own: one with
  /// an [outline] gives it its length.
  SheetFlange onEdge(int edge, {double startInset = 0, double endInset = 0}) =>
      SheetFlange(
        edge: edge,
        length: outline == null ? length : _height(outline!),
        angle: angle,
        radius: radius,
        radiusOutside: radiusOutside,
        angleIncluded: angleIncluded,
        kFactor: kFactor,
        down: down,
        startInset: this.startInset + startInset,
        endInset: this.endInset + endInset,
        position: position,
        offset: offset,
        measure: outline == null ? measure : FlangeLength.tangent,
        startMiter: startMiter,
        endMiter: endMiter,
        startExtension: startExtension,
        endExtension: endExtension,
        cornerRadius: cornerRadius,
        relief: relief,
        allowance: allowance,
        unbent: unbent,
        jog: jog,
      );

  /// This flange bent the other way, with all that is on it.
  SheetFlange get turnedOver => copyWith(
    down: !down,
    forms: [for (final f in forms) f.turnedOver],
    folds: [for (final f in folds) f.turnedOver],
    flanges: [for (final f in flanges) f.turnedOver],
  );

  /// This flange made [length] long. One with an [outline] is stretched: the
  /// half of it further from the bend moves. One from the [sketch] follows
  /// its frame, in [SheetMetalPart.followSketches].
  SheetFlange withLength(double length) {
    final loop = outline;
    if (loop == null || sketched) return copyWith(length: length);
    final now = _height(loop);
    return copyWith(
      length: length,
      outline: [
        for (final v in loop)
          v.y > now / 2
              ? CadPolylineVertex(v.x, v.y + length - now, bulge: v.bulge)
              : v,
      ],
    );
  }

  static double _height(Loop outline) =>
      outline.fold(0, (y, v) => math.max(y, v.y));

  /// The inside radius in a sheet of [thickness], or null for the part's
  /// default.
  double? insideRadius(double thickness) {
    final r = radius;
    if (r == null || !radiusOutside) return r;
    if (r < thickness * (1 - 1e-9)) {
      throw SheetMetalException(
        'A bend\'s outside radius can\'t be less than the thickness',
      );
    }
    return math.max(0, r - thickness);
  }

  /// The same bend with its [radius] given on the outside, or on the inside.
  SheetFlange measuredOutside(bool outside, double thickness) =>
      outside == radiusOutside
      ? this
      : copyWith(
          radiusOutside: outside,
          radius: switch (radius) {
            null => null,
            final r when outside => r + thickness,
            _ => insideRadius(thickness),
          },
        );

  /// [angle] as people give it, radians: see [angleIncluded].
  double get shownAngle => angleIncluded ? math.pi - angle : angle;

  /// This with [shownAngle] changed.
  SheetFlange withShownAngle(double angle) =>
      copyWith(angle: angleIncluded ? math.pi - angle : angle);

  /// This with some of it changed. [kFactor] is called for the new one, as
  /// that can be null.
  SheetFlange copyWith({
    int? edge,
    double? length,
    double? angle,
    double? radius,
    bool? radiusOutside,
    bool? angleIncluded,
    double? Function()? kFactor,
    bool? down,
    double? startInset,
    double? endInset,
    FlangePosition? position,
    double? offset,
    FlangeLength? measure,
    double? startMiter,
    double? endMiter,
    double? startExtension,
    double? endExtension,
    double? cornerRadius,
    BendEnd? bendStart,
    BendEnd? bendEnd,
    CornerJoint? endCorner,
    BendRelief? relief,
    double? allowance,
    bool? unbent,
    double? jog,
    Loop? outline,
    List<Loop>? holes,
    Sketch? sketch,
    List<SheetForm>? forms,
    List<SheetFold>? folds,
    List<SheetFlange>? flanges,
    List<SheetStiffener>? stiffeners,
  }) => SheetFlange(
    edge: edge ?? this.edge,
    length: length ?? this.length,
    angle: angle ?? this.angle,
    radius: radius ?? this.radius,
    radiusOutside: radiusOutside ?? this.radiusOutside,
    angleIncluded: angleIncluded ?? this.angleIncluded,
    kFactor: kFactor == null ? this.kFactor : kFactor(),
    down: down ?? this.down,
    startInset: startInset ?? this.startInset,
    endInset: endInset ?? this.endInset,
    position: position ?? this.position,
    offset: offset ?? this.offset,
    measure: measure ?? this.measure,
    startMiter: startMiter ?? this.startMiter,
    endMiter: endMiter ?? this.endMiter,
    startExtension: startExtension ?? this.startExtension,
    endExtension: endExtension ?? this.endExtension,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    bendStart: bendStart ?? this.bendStart,
    bendEnd: bendEnd ?? this.bendEnd,
    endCorner: endCorner ?? this.endCorner,
    relief: relief ?? this.relief,
    allowance: allowance ?? this.allowance,
    unbent: unbent ?? this.unbent,
    jog: jog ?? this.jog,
    outline: outline ?? this.outline,
    holes: holes ?? this.holes,
    sketch: sketch ?? this.sketch,
    forms: forms ?? this.forms,
    folds: folds ?? this.folds,
    flanges: flanges ?? this.flanges,
    stiffeners: stiffeners ?? this.stiffeners,
    line: line,
  );
}

/// A straight edge of a part, for picking where a flange goes.
class SheetEdge {
  const SheetEdge({
    required this.path,
    required this.edge,
    required this.start,
    required this.end,
    required this.used,
    this.from = 0,
  });

  /// The piece it belongs to, and its number there.
  final List<int> path;
  final int edge;
  final CadVec3 start, end;

  /// How far along the piece's edge it starts, where a bend across the piece
  /// cuts the edge up.
  final double from;

  /// Already has a flange, though there may be room for another.
  final bool used;
}

/// A part folded from one sheet: a flat base plate and the flanges bent up
/// or down from its edges. Immutable; the editing methods return new parts.
///
/// The base lies in XY with its underside at Z 0. A flange is named by its
/// path: the index of the base's flange, then of that flange's flange, and
/// so on. The empty path is the base.
class SheetMetalPart {
  /// [outline] may run either way; it is stored counter-clockwise, and
  /// flanges refer to the edges of the stored one.
  SheetMetalPart({
    required Loop outline,
    required this.thickness,
    double? radius,
    this.rule = const KFactorRule(),
    this.holes = const [],
    this.sketch,
    this.forms = const [],
    this.folds = const [],
    this.flanges = const [],
    this.profile,
    this.shell,
    this.cuts = const [],
    this.bodies = const [],
    this.taps = const [],
  }) : outline = _outline(
         shell
                 ?.layout(
                   thickness: _thick(thickness),
                   radius: _checkRadius(radius ?? thickness),
                   rule: rule,
                 )
                 .outline ??
             outline,
       ),
       radius = radius ?? thickness {
    _thick(thickness);
    _checkRadius(this.radius);
  }

  final Loop outline;
  final double thickness;

  /// Inside bend radius of flanges that don't give their own.
  final double radius;
  final BendRule rule;

  /// Cut-outs in the base, beside those of the [sketch].
  final List<Loop> holes;

  /// What the [outline] comes from, with the cut-outs drawn inside it. Set
  /// it with [withSketch], which keeps the two together.
  final Sketch? sketch;

  /// [holes] and those of the [sketch].
  List<Loop> get cutouts => [
    ...holes,
    if (sketch case final s?)
      for (final l in s.loops().skip(1)) l.loop,
  ];

  /// Stamps and louvres in the base.
  final List<SheetForm> forms;

  /// Bends across the base.
  final List<SheetFold> folds;
  final List<SheetFlange> flanges;

  /// The open sketch that the base and some of the flanges are folded from,
  /// if they are. Change it with [ProfiledPart.withProfile].
  final FoldProfile? profile;

  /// The two outlines that the base is bent between, if it is. The [outline]
  /// is then the whole blank of that, and the bends aren't among the [folds].
  final RuledShell? shell;

  late final ShellLayout? _shellLayout = shell?.layout(
    thickness: thickness,
    radius: radius,
    rule: rule,
  );

  /// Where the part is for its [shell] to stand on the bottom outline as that
  /// was drawn.
  Frame3? get shellFrame => _shellLayout?.frame;

  /// The direction that the side with the seam of the [shell] faces, if it
  /// has one.
  double? get shellSeam => _shellLayout?.seam;

  /// Solids cut out of the folded part, after everything else.
  final List<SheetCut> cuts;

  /// Solids joined to the folded part.
  final List<SheetBody> bodies;

  /// Threads in its round holes.
  final List<SheetTap> taps;

  late final _Piece _solved = _solve();

  /// The flat pattern with the [cuts] in it, if there are any.
  late final List<_Rib> _ribs = _findRibs();
  late final _CutFlat? _cut = cuts.isEmpty ? null : _cutFlat();

  /// The [bodies] on the folded part.
  late final List<Solid> _bodies = _placedBodies();

  late final List<(SheetTap, FlatThread)> _taps = taps.isEmpty
      ? const []
      : _tapped();

  static Loop _outline(Loop loop) {
    _noSplines([loop]);
    final clean = cleanLoop(loop);
    final area = clean.length < 2 ? 0.0 : loopArea(clean);
    if (!area.isFinite || area.abs() < 1e-9) {
      throw SheetMetalException('The outline has no area');
    }
    if (loopsCross(flattenLoop(clean))) {
      throw SheetMetalException('The outline crosses itself');
    }
    return area > 0 ? clean : reverseLoop(clean);
  }

  static void _noSplines(Iterable<Loop> loops) {
    if (loops.any(hasSplines)) {
      throw SheetMetalException(
        'Sheet metal can\'t have free curves; draw them as arcs',
      );
    }
  }

  static double _thick(double t) => t > 0 && t.isFinite
      ? t
      : throw SheetMetalException('The thickness must be more than zero');

  static double _checkRadius(double r) => r >= 0 && r.isFinite
      ? r
      : throw SheetMetalException('The bend radius can\'t be negative');

  SheetMetalPart copyWith({
    Loop? outline,
    double? thickness,
    double? radius,
    BendRule? rule,
    List<Loop>? holes,
    Sketch? sketch,
    List<SheetForm>? forms,
    List<SheetFold>? folds,
    List<SheetFlange>? flanges,
    FoldProfile? profile,
    RuledShell? shell,
    List<SheetCut>? cuts,
    List<SheetBody>? bodies,
    List<SheetTap>? taps,
  }) => SheetMetalPart(
    outline: outline ?? this.outline,
    thickness: thickness ?? this.thickness,
    radius: radius ?? this.radius,
    rule: rule ?? this.rule,
    holes: holes ?? this.holes,
    sketch: sketch ?? this.sketch,
    forms: forms ?? this.forms,
    folds: folds ?? this.folds,
    flanges: flanges ?? this.flanges,
    profile: profile ?? this.profile,
    shell: shell ?? this.shell,
    cuts: cuts ?? this.cuts,
    bodies: bodies ?? this.bodies,
    taps: taps ?? this.taps,
  );

  /// The opposite hand of this part: the same blank, bent the other way.
  /// Outlines, holes and sketches stay as they are, and so do the paths and
  /// edges of flanges. It is this part mirrored through the middle of the
  /// base's sheet; [mirroredFrame] says where it goes.
  SheetMetalPart get mirrored => copyWith(
    forms: [for (final f in forms) f.turnedOver],
    folds: [for (final f in folds) f.turnedOver],
    flanges: [for (final f in flanges) f.turnedOver],
    profile: profile?.turnedOver,
    shell: shell?.turnedOver,
    cuts: [for (final c in cuts) c.mirrored(thickness)],
    bodies: [for (final b in bodies) b.mirrored(thickness)],
  );

  /// Where [mirrored] has to be to look like this part at [place] mirrored
  /// in [plane].
  Frame3 mirroredFrame(Frame3 place, MirrorPlane plane) => plane.alongZ(
    Frame3(place.at(0, 0, thickness), place.x, place.y, place.z),
  );

  /// The flange at [path], which can't be empty.
  SheetFlange flangeAt(List<int> path) {
    var list = flanges;
    for (final i in path.take(path.length - 1)) {
      list = list[i].flanges;
    }
    return list[path.last];
  }

  /// Adds [flange] to the piece at [parent].
  SheetMetalPart addFlange(SheetFlange flange, {List<int> parent = const []}) =>
      parent.isEmpty
      ? copyWith(flanges: [...flanges, flange])
      : updateFlange(
          parent,
          (f) => f.copyWith(flanges: [...f.flanges, flange]),
        );

  /// Cuts [hole] out of the piece at [parent], in that piece's coordinates.
  SheetMetalPart addHole(Loop hole, {List<int> parent = const []}) =>
      parent.isEmpty
      ? copyWith(holes: [...holes, hole])
      : updateFlange(parent, (f) => f.copyWith(holes: [...f.holes, hole]));

  /// Presses [form] into the piece at [parent], in that piece's
  /// coordinates.
  SheetMetalPart addForm(SheetForm form, {List<int> parent = const []}) =>
      parent.isEmpty
      ? copyWith(forms: [...forms, form])
      : updateFlange(parent, (f) => f.copyWith(forms: [...f.forms, form]));

  /// Bends the piece at [parent] along a line.
  SheetMetalPart addFold(SheetFold fold, {List<int> parent = const []}) =>
      parent.isEmpty
      ? copyWith(folds: [...folds, fold])
      : updateFlange(parent, (f) => f.copyWith(folds: [...f.folds, fold]));

  /// Stiffens the bend of the flange at [path], or number [fold] of the bends
  /// across the piece there.
  SheetMetalPart addStiffener(
    SheetStiffener stiffener, {
    required List<int> path,
    int? fold,
  }) {
    if (fold == null) {
      return updateFlange(
        path,
        (f) => f.copyWith(stiffeners: [...f.stiffeners, stiffener]),
      );
    }
    List<SheetFold> with_(List<SheetFold> folds) => [
      for (final (i, f) in folds.indexed)
        i == fold ? f.copyWith(stiffeners: [...f.stiffeners, stiffener]) : f,
    ];
    return path.isEmpty
        ? copyWith(folds: with_(folds))
        : updateFlange(path, (f) => f.copyWith(folds: with_(f.folds)));
  }

  /// Adds [jog] to the piece at [parent]. Holes, stamps and louvres that
  /// are where the piece beyond it comes move onto that piece.
  SheetMetalPart addJog(SheetFlange jog, {List<int> parent = const []}) {
    final part = addFlange(jog, parent: parent);
    var piece = part._solve();
    for (final i in parent) {
      piece = piece.bend(i).beyond;
    }
    final index = (parent.isEmpty ? flanges : flangeAt(parent).flanges).length;
    // Past a fold, what is on the piece turned with it.
    piece = piece.withBend(index)!;
    final region = piece.region;
    final web = piece.bend(index),
        step = piece.path.indexWhere((s) => s.bend == web);
    final next = piece.path[(step + 1) % piece.path.length];
    final first = part._curve(
      web,
      Frame3.world,
      piece.path[step].vertex,
      next.vertex,
      1,
    );
    final far = web.child;
    final middle = far.path.indexWhere((s) => s.bend != null);
    final frame = part
        ._curve(
          far.path[middle].bend!,
          first.end,
          far.path[middle].vertex,
          far.path[(middle + 1) % far.path.length].vertex,
          1,
        )
        .end;
    CadPolylineVertex move(CadPolylineVertex u) {
      final v = region.place(u);
      final p = frame.local(CadVec3(v.x, v.y));
      return CadPolylineVertex(p.x, p.y, bulge: v.bulge);
    }

    final reach = web.beyondOutline;
    bool moves(Loop loop) => !loopReachesOutside(
      flattenLoop([for (final v in loop) move(v)]),
      reach,
    );
    final turn = region.turn + math.atan2(-frame.x.y, frame.x.x);
    final holes = parent.isEmpty ? part.holes : part.flangeAt(parent).holes;
    final forms = parent.isEmpty ? part.forms : part.flangeAt(parent).forms;
    final (goHoles, stayHoles) = _split(holes, moves);
    final (goForms, stayForms) = _split(forms, (f) => moves(f.footprint));
    // A sketch only draws on its own piece: cut-outs that leave it become
    // plain holes.
    var drawn = parent.isEmpty ? part.sketch : part.flangeAt(parent).sketch;
    for (final l in [...?drawn?.loops().skip(parent.isEmpty ? 1 : 0)]) {
      if (!moves(l.loop)) continue;
      goHoles.add(l.loop);
      drawn = drawn!.remove(l.curves.toSet());
    }
    final kept = parent.isEmpty
        ? part.copyWith(holes: stayHoles, forms: stayForms, sketch: drawn)
        : part.updateFlange(
            parent,
            (f) =>
                f.copyWith(holes: stayHoles, forms: stayForms, sketch: drawn),
          );
    return kept.updateFlange(
      [...parent, web.index!],
      (f) => f.copyWith(
        holes: [
          ...f.holes,
          for (final h in goHoles) [for (final v in h) move(v)],
        ],
        forms: [...f.forms, for (final g in goForms) g.moved(move, turn)],
      ),
    );
  }

  static (List<T>, List<T>) _split<T>(List<T> all, bool Function(T) first) => (
    [
      for (final v in all)
        if (first(v)) v,
    ],
    [
      for (final v in all)
        if (!first(v)) v,
    ],
  );

  SheetMetalPart updateFlange(
    List<int> path,
    SheetFlange Function(SheetFlange) change,
  ) => copyWith(flanges: _update(flanges, path, (f) => [change(f)]));

  /// Removes the flange at [path] and everything growing from it.
  SheetMetalPart removeFlange(List<int> path) =>
      copyWith(flanges: _update(flanges, path, (_) => const []));

  /// The outline of the piece at [path] in its own coordinates, as holes in
  /// it are placed, before any flange on it moves an edge in.
  Loop outlineAt(List<int> path) {
    var piece = _solve();
    var loop = outline;
    for (final i in path) {
      final bend = piece.bend(i);
      loop = bend.beyondOutline;
      piece = bend.beyond;
    }
    return loop;
  }

  /// The sketch to edit for the piece at [path]: its own, or a new one. A
  /// new one for the base has its outline and round it the holes there are;
  /// one for a flange has the flat piece as its frame, and its holes.
  Sketch sketchAt(List<int> path) {
    if (path.isEmpty) return sketch ?? Sketch.fromLoops([outline, ...holes]);
    final f = flangeAt(path);
    if (f.outline case final own? when !f.sketched) {
      return Sketch.fromLoops([own, ...f.cutouts])
          .withFrame(_measured(path)._frameAt(path));
    }
    final s = (f.sketch ?? Sketch.fromLoops(f.holes)).withFrame(_frameAt(path));
    return f.sketched ? s : s.withFrameOutline();
  }

  /// The part whose flange at [path] says in its length how far its own
  /// outline reaches.
  SheetMetalPart _measured(List<int> path) => updateFlange(
    path,
    (f) => f._with(
      outline: f.outline,
      length: SheetFlange._height(f.outline!),
      measure: FlangeLength.tangent,
      holes: f.holes,
      sketch: f.sketch,
      forms: f.forms,
      folds: f.folds,
      flanges: f.flanges,
    ),
  );

  /// The flat piece of the flange at [path] as it would be without an
  /// outline of its own. The outlines of flanges beside it, which may have
  /// to follow the same change yet, have no say in it.
  Loop _frameAt(List<int> path) {
    SheetFlange clear(SheetFlange f) => f.sketched
        ? f._bare(wide: true)
        : f.copyWith(flanges: [for (final g in f.flanges) clear(g)]);
    List<SheetFlange> visit(List<SheetFlange> list, List<int> path) => [
      for (final (i, f) in list.indexed)
        if (i != path.first)
          clear(f)
        else if (path.length == 1)
          f._bare()
        else
          f.copyWith(flanges: visit(f.flanges, path.sublist(1))),
    ];
    return copyWith(flanges: visit(flanges, path)).outlineAt(path);
  }

  /// [f] with [sketch], solved on the frame [plain], and the outline and
  /// cut-outs in it. [before] is the outline its own flanges grow from, and
  /// the curves it came from.
  static SheetFlange _sketchedFlange(
    SheetFlange f,
    Sketch sketch,
    Loop plain,
    SketchLoop before, {
    required List<Loop> holes,
  }) {
    final SketchLoop? shape;
    try {
      shape = SheetFlange._shapeOf(sketch);
    } on SketchException catch (e) {
      // Lines that only happened to meet have come apart.
      throw SheetMetalException(e.message);
    }
    bool near(double a, double b) => (a - b).abs() < 1e-9;
    final own =
        shape != null &&
        !(shape.loop.length == plain.length &&
            shape.loop.indexed.every((e) {
              final p = plain[e.$1];
              return near(e.$2.x, p.x) && near(e.$2.y, p.y) && e.$2.bulge == 0;
            }));
    final after = own
        ? shape
        : SketchLoop(plain, shape?.curves ?? sketch.frameLines);
    int moved(int edge) {
      final i = after.curves.indexOf(before.curves[edge]);
      if (i >= 0) return i;
      // Drawn again in the same place.
      final n = before.loop.length, m = after.loop.length;
      final a = before.loop[edge], b = before.loop[(edge + 1) % n];
      final dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
      for (var j = 1; j < m; j++) {
        final p = after.loop[j], q = after.loop[(j + 1) % m];
        double along(CadPolylineVertex v) =>
            ((v.x - a.x) * dx + (v.y - a.y) * dy) / l;
        double aside(CadPolylineVertex v) =>
            ((v.x - a.x) * dy - (v.y - a.y) * dx).abs() / math.sqrt(l);
        if (p.bulge == 0 &&
            aside(p) < 1e-6 &&
            aside(q) < 1e-6 &&
            math.min(along(q), 1) - math.max(along(p), 0) > 1e-6) {
          return j;
        }
      }
      throw SheetMetalException(
        'A flange or bend is on a line that was removed; delete it first',
      );
    }

    return f._with(
      outline: own ? after.loop : null,
      sketch: sketch,
      holes: holes,
      forms: f.forms,
      folds: [for (final g in f.folds) g.copyWith(edge: moved(g.edge))],
      flanges: [for (final g in f.flanges) g.copyWith(edge: moved(g.edge))],
    );
  }

  /// The part with [sketch] shaping the piece at [path]: its outline, which
  /// on a flange has to run along the bend, and its cut-outs. A flange whose
  /// sketch has no outline stays as its sizes make it. It takes the place of the holes
  /// that [sketchAt] put in a new one. Flanges stay on the lines they grow
  /// from, and sketches on them follow. Throws a [SheetMetalException] when
  /// that can't be.
  SheetMetalPart withSketch(Sketch sketch, {List<int> path = const []}) {
    if (shell != null && path.isEmpty) {
      throw SheetMetalException(
        'The blank of a ruled shell comes from its two outlines',
      );
    }
    final solved = sketch.solve();
    if (!solved.solved) {
      throw SheetMetalException('The sizes in the sketch can\'t all be met');
    }
    sketch = solved.sketch;
    final List<SketchLoop> loops;
    try {
      loops = sketch.loops();
    } on SketchException catch (e) {
      throw SheetMetalException(e.message);
    }
    final flat = [for (final l in loops) flattenLoop(l.loop)];
    final shaped = path.isEmpty || SheetFlange._shapeOf(sketch) != null;
    for (var i = shaped ? 1 : 0; i < flat.length; i++) {
      for (var j = i + 1; j < flat.length; j++) {
        final v = flat[j].first;
        if (loopContains(flat[i], v.x, v.y) || loopsCross(flat[i], flat[j])) {
          throw SheetMetalException('Two holes overlap');
        }
      }
      if (shaped && loopReachesOutside(flat[i], flat[0])) {
        throw SheetMetalException('The sketch has more than one outline');
      }
    }
    if (path.isNotEmpty) {
      final f = flangeAt(path);
      final part = f.outline != null && !f.sketched ? _measured(path) : this;
      final old = sketchAt(path);
      final plain = part._frameAt(path);
      final next = part
          .updateFlange(
            path,
            (g) => _sketchedFlange(
              g,
              sketch.withFrame(plain),
              plain,
              SheetFlange._shapeOf(old)!,
              // Those were put in the sketch.
              holes: f.sketch == null || f.outline != null && !f.sketched
                  ? const []
                  : f.holes,
            ),
          )
          .followSketches();
      // Whether it covers its bend shows only now.
      next.outlineAt(path);
      return next;
    }
    if (loops.isEmpty) {
      throw SheetMetalException('The sketch has no closed outline');
    }
    final before = sketchAt(path).loops().first.curves;
    final after = loops.first.curves;
    int moved(int edge) => switch (after.indexOf(before[edge])) {
      -1 => throw SheetMetalException(
        'A flange or bend is on a line that was removed; delete it first',
      ),
      final i => i,
    };
    return copyWith(
      outline: loops.first.loop,
      sketch: sketch,
      holes: this.sketch == null ? const [] : holes,
      folds: [for (final f in folds) f.copyWith(edge: moved(f.edge))],
      flanges: [for (final f in flanges) f.copyWith(edge: moved(f.edge))],
    ).followSketches();
  }

  /// The part with every flange's sketch solved again where the flat piece
  /// it is drawn on has changed. To be called after changing sizes.
  SheetMetalPart followSketches() {
    var part = this;
    void visit(List<SheetFlange> list, List<int> path) {
      for (final (i, f) in list.indexed) {
        final at = [...path, i];
        if (f.sketch case final old?) {
          final loop = part._frameAt(at);
          final same =
              old.frame.length == loop.length &&
              loop.indexed.every((e) {
                final p = old.point(old.frame[e.$1]);
                return p.x == e.$2.x && p.y == e.$2.y;
              });
          if (!same) {
            final solved = old.withFrame(loop).solve();
            if (!solved.solved) {
              throw SheetMetalException(
                'The sizes in a flange\'s sketch can\'t all be met',
              );
            }
            final before =
                SheetFlange._shapeOf(old) ??
                SketchLoop([
                  for (final p in old.frame)
                    CadPolylineVertex(old.point(p).x, old.point(p).y),
                ], old.frameLines);
            part = part.updateFlange(
              at,
              (f) => _sketchedFlange(
                f,
                solved.sketch,
                loop,
                before,
                holes: f.holes,
              ),
            );
          }
        }
        visit(f.flanges, at);
      }
    }

    visit(flanges, const []);
    return part;
  }

  /// The corners that can be closed, in every piece.
  List<SheetCorner> get corners {
    final out = <SheetCorner>[];
    void visit(_Piece piece, List<int> path) {
      for (final (a, b) in piece.corners) {
        out.add(
          SheetCorner(
            first: [...path, a.index!],
            second: [...path, b.index!],
            joint: a.flange.endCorner,
          ),
        );
      }
      for (final s in piece.path) {
        if (s.bend case final b?) visit(b.beyond, [...path, ?b.index]);
      }
    }

    visit(_solve(), const []);
    return out;
  }

  /// Sets how the flange at [first] meets the one after it.
  SheetMetalPart joinCorner(List<int> first, CornerJoint joint) =>
      updateFlange(first, (f) => f.copyWith(endCorner: joint));

  static List<SheetFlange> _update(
    List<SheetFlange> list,
    List<int> path,
    List<SheetFlange> Function(SheetFlange) change,
  ) => [
    for (final (i, f) in list.indexed)
      if (i != path.first)
        f
      else if (path.length == 1)
        ...change(f)
      else
        f.copyWith(flanges: _update(f.flanges, path.sublist(1), change)),
  ];

  /// The part as a closed mesh, with arcs drawn within [tolerance].
  ///
  /// [fold] goes from 0 (the flat pattern) to 1 (folded); in between, every
  /// bend is part-way.
  /// The stiffeners are only in the folded part.
  TriMesh mesh({double tolerance = 0.05, double fold = 1}) {
    if (bodies.isEmpty) return _sheetMesh(tolerance, fold);
    try {
      return _withBodies(tolerance, fold, () => _sheetMesh(tolerance, fold));
    } on SolidException catch (e) {
      throw SheetMetalException('The solid can\'t be joined: ${e.message}');
    }
  }

  /// The part with its [bodies], or null when the sheet can't be made exact.
  late final Solid? _whole = () {
    final Solid sheet;
    try {
      sheet = _solid;
    } on SolidException {
      return null;
    } on SheetMetalException {
      return null;
    }
    return _join(sheet);
  }();

  TriMesh _sheetMesh(double tolerance, double fold) {
    if (_ribbed && fold >= 1) {
      try {
        return meshSolid(_solid, tolerance: tolerance);
      } on SolidException catch (e) {
        throw SheetMetalException(e.message);
      }
    }
    if (_cut != null) return _cutMesh(tolerance, fold.clamp(0, 1));
    final root = _solved;
    final b = MeshBuilder();
    _meshPiece(b, root, Frame3.world, tolerance, fold.clamp(0, 1));
    return b.build();
  }

  /// [mesh] for showing the part being folded, many times a second. Its bends
  /// are as finely divided as when folded, and it has no stiffeners.
  SheetFolding folding({double tolerance = 0.05}) {
    final last = _folding[this];
    if (last != null && last._tolerance == tolerance) return last;
    return _folding[this] = SheetFolding._(this, tolerance);
  }

  static final _folding = Expando<SheetFolding>();

  /// Without the [bodies].
  late final Solid _solid = solidOfSheet(this);

  /// Throws a [SheetMetalException] when the part can't be made.
  void check({double tolerance = 0.05}) {
    // Whether the walls of stamps fit only shows when they are built.
    if (flatPattern(tolerance: tolerance).forms.isNotEmpty ||
        bodies.isNotEmpty) {
      mesh(tolerance: tolerance);
    }
  }

  /// The blank to cut, with its bend lines.
  FlatPattern flatPattern({double tolerance = 0.05}) {
    final root = _solved;
    final cut = _cut;
    final outline = <CadPolylineVertex>[];
    final holes = <Loop>[];
    final bends = <FlatBend>[];
    final forms = <FlatForm>[];
    _unfold(
      root,
      _Flat.identity,
      const [],
      outline,
      holes,
      bends,
      forms,
      tolerance,
    );
    final flat = flattenLoop(outline, tolerance: tolerance);
    return FlatPattern(
      outline: cut?.outline ?? cleanLoop(outline),
      holes: cut?.holes ?? holes,
      bends: cut == null ? bends : _cutBends(bends, cut),
      forms: forms,
      threads: [for (final (_, flat) in _taps) flat],
      thickness: thickness,
      problems: [
        if (loopsCross(flat)) FlatPatternProblem.overlap,
        if (_any(root, (p) => _holeOutside(p, tolerance)))
          FlatPatternProblem.holeOutside,
        if (_any(root, (p) => _holeNearBend(p, tolerance)) ||
            cut != null && _cutNearBend(cut))
          FlatPatternProblem.holeNearBend,
        if (_any(root, (p) => _formNoRoom(p, tolerance)))
          FlatPatternProblem.formNoRoom,
      ],
    );
  }

  // --- saving ---

  /// Everything needed to rebuild the part, for `jsonEncode`.
  Map<String, Object?> toJson() => {
    'version': 1,
    'thickness': thickness,
    'radius': radius,
    'rule': rule.toJson(),
    'outline': loopToJson(outline),
    'holes': [for (final h in holes) loopToJson(h)],
    'sketch': ?sketch?.toJson(),
    if (forms.isNotEmpty) 'forms': [for (final f in forms) f.toJson()],
    if (folds.isNotEmpty) 'folds': [for (final f in folds) f.toJson()],
    'flanges': [for (final f in flanges) f.toJson()],
    'profile': ?profile?.toJson(),
    'shell': ?shell?.toJson(),
    if (cuts.isNotEmpty) 'cuts': [for (final c in cuts) c.toJson()],
    if (bodies.isNotEmpty) 'bodies': [for (final b in bodies) b.toJson()],
    if (taps.isNotEmpty) 'taps': [for (final t in taps) t.toJson()],
  };

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything
  /// else, and a [SheetMetalException] for a part that can't exist.
  factory SheetMetalPart.fromJson(Object? json) {
    try {
      final m = json as Map<String, Object?>;
      if (m['version'] != 1) {
        throw const FormatException('Not a sheet metal part this app knows');
      }
      return SheetMetalPart(
        outline: loopFromJson(m['outline']),
        thickness: _number(m['thickness']),
        radius: _number(m['radius']),
        rule: BendRule.fromJson(m['rule']),
        holes: [for (final h in m['holes'] as List) loopFromJson(h)],
        sketch: _sketch(m['sketch']),
        forms: _forms(m['forms']),
        folds: _folds(m['folds']),
        flanges: [
          for (final f in m['flanges'] as List) SheetFlange.fromJson(f),
        ],
        profile: switch (m['profile']) {
          null => null,
          final p => FoldProfile.fromJson(p),
        },
        shell: switch (m['shell']) {
          null => null,
          final s => RuledShell.fromJson(s),
        },
        cuts: [
          for (final c in m['cuts'] as List? ?? const []) SheetCut.fromJson(c),
        ],
        bodies: [
          for (final b in m['bodies'] as List? ?? const [])
            SheetBody.fromJson(b),
        ],
        taps: [
          for (final t in m['taps'] as List? ?? const []) SheetTap.fromJson(t),
        ],
      );
    } on TypeError {
      throw const FormatException('The sheet metal part is damaged');
    } on ArgumentError {
      throw const FormatException('The sheet metal part is damaged');
    }
  }

  // --- solving ---

  _Piece _solve() => _piece(
    SheetRegion.of(
      outline,
      holes: cutouts,
      forms: forms,
      flanges: [...flanges.indexed],
      folds: folds,
      shell: _shellLayout?.bends ?? const [],
      name: 'the base',
    ),
    attached: false,
    name: 'the base',
  );

  /// Works out where the flanges on [whole] leave its outline, once it is
  /// split at its folds, trimming edges and cutting reliefs.
  _Piece _piece(
    SheetRegion whole, {
    required bool attached,
    required String name,
    double ownRadius = 0,
    double ownStart = 0,
    double ownEnd = 0,
    double cornerRadius = 0,
  }) {
    _noSplines([whole.loop, ...whole.holes]);
    var region = whole;
    while (region.folds) {
      region = region.split(this, attached: attached, name: name);
    }
    final loop = region.loop, n = loop.length;
    final byEdge = <int, List<_Bend>>{};
    for (final (:index, flange: f, :past) in region.flanges) {
      if (f.edge < (attached ? 1 : 0) || f.edge >= n) {
        throw SheetMetalException('There is no free edge ${f.edge} on $name');
      }
      if (loop[f.edge].bulge != 0) {
        throw SheetMetalException(
          'A flange needs a straight edge; edge ${f.edge} of $name is curved',
        );
      }
      (byEdge[f.edge] ??= []).add(_bend(f, index)..past = past);
    }

    // How far each edge moves in at its corners: only where a flange
    // reaches the corner. Beside a flange's own bend nothing moves, or the
    // bend would lose its full width.
    final edges = [
      for (var i = 0; i < n; i++) _Edge(loop[i], loop[(i + 1) % n]),
    ];
    final startShift = List.filled(n, 0.0), endShift = List.filled(n, 0.0);
    byEdge.forEach((i, bends) {
      bends.sort((a, b) => a.flange.startInset.compareTo(b.flange.startInset));
      for (final b in bends) {
        final f = b.flange;
        if (f.startInset < 0 || f.endInset < 0) {
          throw SheetMetalException('A flange can\'t be wider than its edge');
        }
        if (f.startInset < 1e-9 && !(attached && i == 1)) {
          startShift[i] = b.shift;
        }
        if (f.endInset < 1e-9 && !(attached && i == n - 1)) {
          endShift[i] = b.shift;
        }
      }
    });
    // Where edge i's trimmed ends are, along the edge.
    final from = List.filled(n, 0.0);
    final to = [for (final e in edges) e.length];
    // The vertices at the corner before edge i.
    final corners = List.generate(n, (i) => <CadPolylineVertex>[]);
    for (var i = 0; i < n; i++) {
      final p = (i + n - 1) % n;
      final a = edges[p], b = edges[i];
      final da = endShift[p], db = startShift[i];
      if (da == 0 && db == 0) {
        corners[i] = [CadPolylineVertex(b.a.x, b.a.y)];
        continue;
      }
      if (loop[p].bulge != 0 || loop[i].bulge != 0) {
        throw SheetMetalException(
          'A flange that moves its edge in can\'t reach the curved corner '
          'at edge $i of $name; inset it or start the bend at the edge',
        );
      }
      final turn = a.ux * b.uy - a.uy * b.ux;
      if (turn.abs() < 1e-6) {
        corners[i] = [a.at(a.length, da), b.at(0, db)];
        continue;
      }
      // Along edge b, the point da in from a and db in from b.
      final cos = a.ux * b.ux + a.uy * b.uy;
      from[i] = (da - db * cos) / turn;
      final c = b.at(from[i], db);
      to[p] = (c.x - a.a.x) * a.ux + (c.y - a.a.y) * a.uy;
      corners[i] = [c];
    }

    // Flanges that meet at the corner after edge i.
    final meeting = <(_Bend, _Bend)>[];
    for (var i = attached ? 1 : 0; i < n; i++) {
      final j = (i + 1) % n;
      final a = byEdge[i]?.last, b = byEdge[j]?.first;
      if (a == null || b == null) continue;
      if (a.flange.endInset > 1e-9 || b.flange.startInset > 1e-9) continue;
      final p = edges[i], q = edges[j];
      if (_closeCorner(
        a,
        b,
        sin: p.ux * q.uy - p.uy * q.ux,
        cos: p.ux * q.ux + p.uy * q.uy,
      )) {
        meeting.add((a, b));
      }
    }

    // How deep a relief can cut into edge i from the corner at its start or
    // its end, for one that takes the corner with it. It needs a square
    // corner, and a flange beyond it that comes all the way or stays clear.
    double cornerRoom(int i, {required bool start}) {
      final j = start ? (i + n - 1) % n : (i + 1) % n;
      if (attached && (i == 0 || j == 0)) return 0;
      if (loop[i].bulge != 0 || loop[j].bulge != 0) return 0;
      final (p, q) = start ? (edges[j], edges[i]) : (edges[i], edges[j]);
      if (p.ux * q.uy - p.uy * q.ux < 1 - 1e-9) return 0;
      final beyond = byEdge[j];
      if (beyond == null) return edges[j].length;
      final f = start ? beyond.last.flange : beyond.first.flange;
      final bare = start ? f.endInset : f.startInset;
      if (bare < 1e-9) return edges[j].length;
      return bare - (start ? beyond.last : beyond.first).reliefWidth(thickness);
    }

    final path = <_Step>[];
    for (var i = 0; i < n; i++) {
      final e = edges[i];
      if (attached && i == 0) {
        // The piece can be wider than its bend, which comes first.
        path
          ..add(_Step(ownStart, 0))
          ..add(_Step(ownEnd, 0));
        continue;
      }
      for (final c in corners[i]) {
        path.add(_Step(c.x, c.y));
      }
      final bends = byEdge[i];
      if (bends == null) {
        path.last.bulge = loop[i].bulge;
        continue;
      }
      _edgePath(
        path,
        e,
        bends,
        from[i],
        to[i],
        startAttached: attached && i == 1,
        endAttached: attached && i == n - 1,
        startShift: startShift[i],
        startRoom: cornerRoom(i, start: true),
        endRoom: cornerRoom(i, start: false),
        name: 'edge $i of $name',
      );
    }
    if (attached) path.add(_Step(corners[0].last.x, corners[0].last.y));
    _dropRepeats(path);
    _dropCutCorners(path, attached: attached);
    if (cornerRadius != 0) {
      final sources = region.sources;
      for (var i = 0; i < n; i++) {
        final edge = sources[i].edge;
        if ((edge == 2 || edge == 3) &&
            sources[(i + n - 1) % n].edge == edge - 1) {
          _roundCorner(path, corners[i].last, cornerRadius, name);
        }
      }
      _dropRepeats(path);
    }
    final outline = [for (final s in path) s.vertex];
    if (loopArea(outline) <= 0 || loopsCross(flattenLoop(outline))) {
      throw SheetMetalException('The bends leave no material on $name');
    }
    return _Piece(
      path,
      [
        for (final h in region.holes)
          if (cleanLoop(h) case final c when c.length > 1)
            loopArea(c) < 0 ? c : reverseLoop(c),
      ],
      region.forms,
      region: region,
      attached: attached,
      ownRadius: ownRadius,
      corners: meeting,
    );
  }

  /// Widens or narrows [a] and [b], which meet at a corner that turns by an
  /// angle of [sin] and [cos], as the joint between them asks. Returns
  /// whether they are flanges that can be closed.
  bool _closeCorner(
    _Bend a,
    _Bend b, {
    required double sin,
    required double cos,
  }) {
    final t = thickness;
    final (sa, sb) = (math.sin(a.flange.angle), math.sin(b.flange.angle));
    final (ca, cb) = (math.cos(a.flange.angle), math.cos(b.flange.angle));
    bool fixed(SheetFlange f) => f.jog != null || f.outline != null;
    if (fixed(a.flange) || fixed(b.flange)) return false;
    if (a.flange.bendEnd != null || b.flange.bendStart != null) return false;
    if (sin < 1e-3 ||
        sa < 1e-3 ||
        sb < 1e-3 ||
        a.flange.down != b.flange.down) {
      return false;
    }
    final joint = a.flange.endCorner;
    if (joint.style == CornerStyle.open) return true;
    if (!(joint.gap >= 0) || !joint.gap.isFinite) {
      throw SheetMetalException('The gap at a corner can\'t be negative');
    }

    // A face of a flange, inside or outside, at the end of its bend: how
    // far out from the bend's start it is, and how high above the inside
    // face of the parent. Beyond it the face climbs at the flange's angle.
    (double, double) face(_Bend f, double s, double c, bool outside) {
      final r = f.radius + (outside ? t : 0);
      return (r * s, f.radius - r * c);
    }

    // How far past the corner a flange can go before the given one of its
    // faces meets a face of the other: at the end of its bend, and the
    // increase for each unit up the flange. Out and up from the parent's
    // edges, both faces are straight lines, and the distances from two
    // edges at an angle give the position along either.
    (double, double) reach(
      (double, double) own,
      double s,
      double c,
      (double, double) other,
      double so,
      double co,
    ) {
      final out = other.$1 + (own.$2 - other.$2) * co / so;
      return ((out - own.$1 * cos) / sin, (s * co / so - c * cos) / sin);
    }

    // Where a flange stops to stay the gap clear of the other's inside
    // face: the nearer of what its own two faces allow.
    _Side clear(
      (double, double) Function(bool outside) own,
      double s,
      double c,
      (double, double) other,
      double so,
      double co,
    ) {
      final (x, slope) = reach(own(false), s, c, other, so, co);
      final (y, _) = reach(own(true), s, c, other, so, co);
      return _Side(math.min(x, y) - joint.gap / sin, slope);
    }

    // Where a flange's inside face meets the other's outside face.
    _Side cover(
      (double, double) own,
      double s,
      double c,
      (double, double) other,
      double so,
      double co,
    ) {
      final (x, slope) = reach(own, s, c, other, so, co);
      return _Side(x, slope);
    }

    (double, double) faceA(bool outside) => face(a, sa, ca, outside);
    (double, double) faceB(bool outside) => face(b, sb, cb, outside);
    switch (joint.style) {
      case CornerStyle.open:
        break;
      case CornerStyle.meet:
        // Half the gap each, across the corner.
        final back = joint.gap / math.sqrt(2 * (1 + cos));
        final (x, sx) = reach(faceA(false), sa, ca, faceB(false), sb, cb);
        final (y, sy) = reach(faceB(false), sb, cb, faceA(false), sa, ca);
        a.endSide = _Side(x - back, sx);
        b.startSide = _Side(y - back, sy);
      case CornerStyle.firstOver:
        a.endSide = cover(faceA(false), sa, ca, faceB(true), sb, cb);
        b.startSide = clear(faceB, sb, cb, faceA(false), sa, ca);
      case CornerStyle.secondOver:
        a.endSide = clear(faceA, sa, ca, faceB(false), sb, cb);
        b.startSide = cover(faceB(false), sb, cb, faceA(true), sa, ca);
    }
    return true;
  }

  /// Adds edge [e]'s flanges and reliefs to [path], after its start corner.
  /// A strip at a corner that is no wider than its relief goes with it, if
  /// the relief is less deep than [startRoom] or [endRoom].
  void _edgePath(
    List<_Step> path,
    _Edge e,
    List<_Bend> bends,
    double from,
    double to, {
    required bool startAttached,
    required bool endAttached,
    required double startShift,
    required double startRoom,
    required double endRoom,
    required String name,
  }) {
    void add(double u, double v) {
      final p = e.at(u, v);
      path.add(_Step(p.x, p.y));
    }

    // One notch from u0 to u1 between depths, rounded at the bottom if
    // asked and if it is deep enough.
    void notch(double u0, double u1, double depth, bool round) {
      final r = (u1 - u0) / 2;
      if (round && depth > r) {
        add(u0, depth - r);
        path.last.bulge = -1;
        add(u1, depth - r);
      } else {
        add(u0, depth);
        add(u1, depth);
      }
    }

    var u = from;
    var v = startShift; // depth the path is at
    _Bend? previous;
    for (final b in bends) {
      final f = b.flange;
      final r = f.relief;
      final reliefWidth = b.reliefWidth(thickness);
      final depth = b.reliefDepth(thickness);
      if (r.shape != ReliefShape.none &&
          ((r.width ?? thickness) <= 0 || depth + math.max(0, -b.shift) <= 0)) {
        throw SheetMetalException('A bend relief needs a width and a depth');
      }
      final margin = thickness + reliefWidth;
      // Beside the parent's bend a flange that cuts in has to start clear.
      final clear = b.shift > 0 ? margin : 0.0;
      var start = math.max(f.startInset, startAttached ? clear : from);
      var end = math.min(
        e.length - f.endInset,
        endAttached ? e.length - clear : to,
      );
      if (f.startInset < 1e-9 && !startAttached) start = from;
      if (f.endInset < 1e-9 && !endAttached) end = to;
      if (end - start < 1e-6) {
        throw SheetMetalException('No room for the flange on $name');
      }
      if (start < u - 1e-6) {
        throw SheetMetalException('Two flanges overlap on $name');
      }
      final round = r.shape == ReliefShape.obround;
      final gap = start - u;
      if (gap > 1e-6) {
        // Bare edge before this flange, with a relief for it and for the
        // flange before.
        final p = previous?.flange.relief;
        final before = previous?.reliefWidth(thickness) ?? 0.0;
        if (gap < before + reliefWidth + 1e-6 && before + reliefWidth > 0) {
          if (previous == null) {
            if (depth > startRoom - 1e-6) {
              throw SheetMetalException(
                'The strip beside the flange on $name is no wider than its '
                'bend relief',
              );
            }
            notch(u, start, depth, false);
          } else {
            final deep = math.max(depth, previous.reliefDepth(thickness));
            notch(u, start, deep, round);
          }
        } else {
          if (before > 0) {
            notch(
              u,
              u + before,
              previous!.reliefDepth(thickness),
              p!.shape == ReliefShape.obround,
            );
            add(u + before, 0);
          } else if (v != 0) {
            add(u, 0);
          }
          if (reliefWidth > 0) {
            add(start - reliefWidth, 0);
            notch(start - reliefWidth, start, depth, round);
          } else {
            add(start, 0);
          }
        }
      }
      // A bend that would run into its neighbour stops short of the corner,
      // leaving a strip too small to need a relief.
      final first = start + (b.startSide?.short ?? 0);
      final last = end - (b.endSide?.short ?? 0);
      if (last - first < 1e-6) {
        throw SheetMetalException('No room for the flange on $name');
      }
      add(first, b.shift);
      path.last.bend = b;
      b.width = last - first;
      add(last, b.shift);
      u = end;
      v = b.shift;
      previous = b;
      b.child = _child(b, name);
    }
    final gap = to - u;
    if (gap > 1e-6) {
      final r = previous!.flange.relief;
      final width = previous.reliefWidth(thickness);
      if (width > 0 && gap < width + 1e-6) {
        final depth = previous.reliefDepth(thickness);
        if (depth > endRoom - 1e-6) {
          throw SheetMetalException(
            'The strip beside the flange on $name is no wider than its '
            'bend relief',
          );
        }
        notch(u, to, depth, false);
      } else if (width > 0) {
        notch(
          u,
          u + width,
          previous.reliefDepth(thickness),
          r.shape == ReliefShape.obround,
        );
        add(u + width, 0);
      } else {
        add(u, 0);
      }
    }
  }

  _Bend _bend(SheetFlange f, int? index) {
    if (f.jog == null && (f.startInset < 0 || f.endInset < 0)) {
      // Past the end of its edge a bend sticks out of it.
      BendEnd? past(BendEnd? end, double inset) => inset >= 0
          ? end
          : BendEnd(
              overhang: (end?.overhang ?? 0) - inset,
              flare: end?.flare ?? 0,
              miter: end?.miter ?? 0,
            );
      f = f.copyWith(
        startInset: math.max(0, f.startInset),
        endInset: math.max(0, f.endInset),
        bendStart: past(f.bendStart, f.startInset),
        bendEnd: past(f.bendEnd, f.endInset),
      );
    }
    final r = f.insideRadius(thickness) ?? radius;
    _checkRadius(r);
    if (!(f.angle > 0) || f.angle > math.pi + 1e-9) {
      throw SheetMetalException(
        'A bend turns more than 0 and at most 180 degrees',
      );
    }
    final k = f.kFactor;
    if (k != null && !(k >= 0 && k <= 1)) {
      throw SheetMetalException('A K-factor is between 0 and 1');
    }
    final allowance =
        (k == null ? f.allowance : null) ??
        (k == null ? rule : KFactorRule(k)).allowance(
          angle: f.angle,
          radius: r,
          thickness: thickness,
        );
    if (!(allowance > 0) || !allowance.isFinite) {
      throw SheetMetalException('A bend has no flat length');
    }
    final outline = f.outline;
    final length = outline == null ? f.length : SheetFlange._height(outline);
    if (f.jog case final height?) {
      if (!(length > 1e-6) || !length.isFinite) {
        throw SheetMetalException('A jog needs a flat piece beyond it');
      }
      final o = OffsetBend(
        height: height,
        angle: f.angle,
        radius: r,
        thickness: thickness,
      );
      final shift = f.position == FlangePosition.bendOutside
          ? 0.0
          : o.run + length;
      if (!(shift >= 0)) {
        throw SheetMetalException('The jog folds back past its edge');
      }
      return _Bend(f, index, r, allowance, shift, o.wall);
    }
    // Past 90 degrees the bend's outermost point, not the flange, is what
    // lines up with the edge.
    final reach = f.angle < math.pi / 2 ? math.tan(f.angle / 2) : 1.0;
    if (!f.offset.isFinite) {
      throw SheetMetalException('The offset of a bend has to be a number');
    }
    final shift =
        switch (f.position) {
          FlangePosition.bendOutside => 0.0,
          FlangePosition.materialOutside => r * reach,
          FlangePosition.materialInside => (r + thickness) * reach,
          FlangePosition.tangent =>
            (r + thickness) * (f.angle < math.pi / 2 ? math.sin(f.angle) : 1),
        } -
        f.offset;
    final flat = switch (f.measure) {
      _ when outline != null => length,
      FlangeLength.tangent => f.length,
      FlangeLength.outside => f.length - (r + thickness) * reach,
      FlangeLength.inside => f.length - r * reach,
    };
    if (!(flat > 1e-6)) {
      throw SheetMetalException(
        'The flange is too short for its bend: it needs more than '
        '${(f.length - flat).toStringAsFixed(2)}',
      );
    }
    return _Bend(f, index, r, allowance, shift, flat);
  }

  _Piece _child(_Bend b, String on) {
    final f = b.flange;
    final w = b.width, h = b.flat;
    if (b.past case final region?) {
      b.outline = region.loop;
      return _piece(
        region,
        attached: true,
        ownRadius: b.radius,
        ownStart: -b.pastEnd(1),
        ownEnd: w + b.pastStart(1),
        // A shell has too many of them to say which.
        name: shell != null && (on == 'the base' || on == 'the shell')
            ? 'the shell'
            : 'the part of $on past the bend',
      );
    }
    // X runs against the parent's edge, so the flange's start is at x = w.
    final right = w + b.pastStart(1), left = -b.pastEnd(1);
    if (b.pastStart(0) < 0 || b.pastEnd(0) < 0) {
      throw SheetMetalException('A bend can\'t start inside its own edge');
    }
    if (right - left < 1e-6) {
      throw SheetMetalException('The bend on $on narrows to nothing');
    }
    if (!(f.startExtension >= 0 && f.endExtension >= 0)) {
      throw SheetMetalException(
        'A side can\'t be extended by less than nothing; inset the flange',
      );
    }
    final jog = f.jog != null;
    final near0 = jog ? left : left - f.endExtension;
    final near1 = jog ? right : right + f.startExtension;
    double end(double y) =>
        -(b.endSide?.at(y) ?? -near0 - math.tan(f.endMiter) * y);
    double start(double y) => b.startSide == null
        ? near1 - math.tan(f.startMiter) * y
        : w + b.startSide!.at(y);
    final x1 = start(h), x0 = end(h);
    // Beyond a jog's wall is its second bend, then the user's piece.
    final own = jog ? null : f.outline;
    if (own == null && x1 - x0 < 1e-6) {
      throw SheetMetalException('The miters leave no far edge on the flange');
    }
    b.outline = own == null
        ? [
            CadPolylineVertex(end(0), 0),
            CadPolylineVertex(start(0), 0),
            CadPolylineVertex(x1, h),
            CadPolylineVertex(x0, h),
          ]
        : _flangeOutline(own, left, right);
    const what = 'the flange on';
    return _piece(
      jog
          ? SheetRegion.of(
              b.outline,
              holes: const [],
              forms: const [],
              flanges: [
                (
                  null,
                  SheetFlange(
                    edge: 2,
                    length: f.length,
                    measure: FlangeLength.tangent,
                    angle: f.angle,
                    radius: f.radius,
                    radiusOutside: f.radiusOutside,
                    kFactor: f.kFactor,
                    down: !f.down,
                    allowance: f.allowance,
                    unbent: f.unbent,
                    outline: f.outline,
                    cornerRadius: f.cornerRadius,
                    holes: f.cutouts,
                    forms: f.forms,
                    folds: f.folds,
                    flanges: f.flanges,
                  ),
                ),
              ],
              folds: const [],
              name: '$what $on',
            )
          : SheetRegion.of(
              b.outline,
              holes: f.cutouts,
              forms: f.forms,
              flanges: [...f.flanges.indexed],
              folds: f.folds,
              name: '$what $on',
            ),
      attached: true,
      ownRadius: b.radius,
      ownStart: left,
      ownEnd: right,
      cornerRadius: own == null && !jog ? f.cornerRadius : 0,
      name: '$what $on',
    );
  }

  /// Checks that a flange's own outline starts along its bend, which ends up
  /// going from [left] to [right].
  static Loop _flangeOutline(Loop outline, double left, double right) {
    final loop = cleanLoop(outline);
    if (loop.length < 3 ||
        loop[0].bulge != 0 ||
        loop[0].y.abs() > 1e-6 ||
        loop[1].y.abs() > 1e-6 ||
        loop[0].x > left + 1e-3 ||
        loop[1].x < right - 1e-3) {
      throw SheetMetalException(
        'The flange\'s outline has to start along the whole of its bend, '
        '${(right - left).toStringAsFixed(2)} wide',
      );
    }
    return loop;
  }

  static void _dropRepeats(List<_Step> path) {
    for (var i = 0; i < path.length && path.length > 1;) {
      final a = path[i], b = path[(i + 1) % path.length];
      final same = (a.x - b.x).abs() < 1e-7 && (a.y - b.y).abs() < 1e-7;
      if (same && a.bend == null) {
        path.removeAt(i);
      } else {
        i++;
      }
    }
  }

  /// Drops corners that a relief cut off, where the outline runs out to one
  /// and back again. Along a bend it stays: the flange goes on past the
  /// piece, or the piece past the bend that it is [attached] by.
  static void _dropCutCorners(List<_Step> path, {required bool attached}) {
    for (var i = 0; i < path.length && path.length > 3;) {
      final a = path[(i + path.length - 1) % path.length];
      final b = path[i], c = path[(i + 1) % path.length];
      final (px, py) = (b.x - a.x, b.y - a.y);
      final (qx, qy) = (c.x - b.x, c.y - b.y);
      final back =
          !(attached && i < 2) &&
          a.bend == null &&
          b.bend == null &&
          a.bulge == 0 &&
          b.bulge == 0 &&
          px * qx + py * qy < 0 &&
          (px * qy - py * qx).abs() < 1e-9 * (px * px + py * py);
      back ? path.removeAt(i) : i++;
    }
  }

  /// Rounds the corner of [path] at [at], if it is there and no flange
  /// reaches it.
  static void _roundCorner(
    List<_Step> path,
    CadPolylineVertex at,
    double radius,
    String name,
  ) {
    if (!(radius > 0) || !radius.isFinite) {
      throw SheetMetalException('A corner radius can\'t be negative');
    }
    final i = path.indexWhere(
      (s) => (s.x - at.x).abs() < 1e-7 && (s.y - at.y).abs() < 1e-7,
    );
    if (i < 0) return;
    final a = path[(i + path.length - 1) % path.length];
    final b = path[i], c = path[(i + 1) % path.length];
    if (a.bend != null || b.bend != null) return;
    final before = _Edge(a.vertex, b.vertex), after = _Edge(b.vertex, c.vertex);
    final turn = math.atan2(
      before.ux * after.uy - before.uy * after.ux,
      before.ux * after.ux + before.uy * after.uy,
    );
    final back = radius * math.tan(turn / 2);
    if (back > math.min(before.length, after.length) + 1e-7) {
      throw SheetMetalException(
        'A corner radius of ${radius.toStringAsFixed(2)} doesn\'t fit on $name',
      );
    }
    final p = before.at(before.length - back, 0), q = after.at(back, 0);
    path.replaceRange(i, i + 1, [
      _Step(p.x, p.y)..bulge = math.tan(turn / 4),
      _Step(q.x, q.y),
    ]);
  }

  // --- folded ---

  /// The folded part as flat pieces and the bends between them, starting
  /// with the base. The [cuts] aren't in it.
  FoldedPiece folded() {
    FoldedPiece visit(_Piece piece, Frame3 f) => FoldedPiece(
      frame: f,
      outline: [for (final s in piece.path) s.vertex],
      holes: piece.holes,
      forms: piece.forms,
      attached: piece.attached,
      bends: {
        for (final (i, s) in piece.path.indexed)
          if (s.bend case final b?)
            i: () {
              final next = piece.path[(i + 1) % piece.path.length];
              final curve = _curve(b, f, s.vertex, next.vertex, 1);
              return FoldedBend(
                flange: b.index,
                fold: b.past?.fold,
                from: curve.from,
                width: b.width,
                angle: b.flange.angle,
                flat: curve.flat,
                radius: b.radius,
                allowance: b.allowance,
                down: b.flange.down,
                stiffeners: b.flange.stiffeners,
                start: b.start,
                end: b.end,
                beyond: visit(b.child, curve.end),
              );
            }(),
      },
    );

    return visit(_solved, Frame3.world);
  }

  void _meshPiece(
    MeshBuilder b,
    _Piece piece,
    Frame3 f,
    double tolerance,
    double fold,
  ) {
    b.nextPlace();
    // Flattened outline, remembering which segments continue into a bend.
    final outer = <CadPolylineVertex>[];
    final bends = <int, _Bend>{};
    for (final (i, s) in piece.path.indexed) {
      final next = piece.path[(i + 1) % piece.path.length];
      if (s.bend case final bend?) bends[outer.length] = bend;
      outer.addAll(
        s.bulge == 0
            ? [CadPolylineVertex(s.x, s.y)]
            // The last point starts the segment that closes this pair.
            : (flattenLoop([
                s.vertex,
                CadPolylineVertex(next.x, next.y),
              ], tolerance: tolerance)..removeLast()),
      );
    }
    final holes = [
      for (final h in piece.holes) flattenLoop(h, tolerance: tolerance),
    ];
    final rims = [for (final g in piece.forms) g.rim(tolerance: tolerance)];
    final cut = [...holes, for (final r in rims) reverseLoop(r)];
    final points = [...outer, for (final h in cut) ...h];
    final tris = triangulate(outer, cut);
    CadVec3 at(int i, double z) => f.at(points[i].x, points[i].y, z);
    b.nextFace();
    for (var i = 0; i < tris.length; i += 3) {
      b.triangle(
        at(tris[i], thickness),
        at(tris[i + 1], thickness),
        at(tris[i + 2], thickness),
      );
    }
    b.nextFace();
    for (var i = 0; i < tris.length; i += 3) {
      b.triangle(at(tris[i + 2], 0), at(tris[i + 1], 0), at(tris[i], 0));
    }
    var base = 0;
    for (final loop in [outer, ...holes]) {
      b.nextFace();
      for (var i = 0; i < loop.length; i++) {
        // A piece's edge 0 joins its own bend when it has a parent.
        final open =
            base == 0 && (bends.containsKey(i) || (piece.attached && i == 0));
        if (open) continue;
        final p = base + i, q = base + (i + 1) % loop.length;
        b.quad(at(p, 0), at(q, 0), at(q, thickness), at(p, thickness));
      }
      base += loop.length;
    }
    for (final (i, g) in piece.forms.indexed) {
      meshForm(
        b,
        g,
        f,
        rim: rims[i],
        thickness: thickness,
        radius: g.radius ?? radius,
        tolerance: tolerance,
      );
    }
    for (final MapEntry(key: i, value: bend) in bends.entries) {
      final curve = _curve(
        bend,
        f,
        outer[i],
        outer[(i + 1) % outer.length],
        fold,
      );
      _meshBend(b, bend, curve, tolerance);
      _meshPiece(b, bend.child, curve.end, tolerance, fold);
    }
  }

  /// The shape of [bend], which runs from [start] to [end] on the piece at
  /// [f].
  _BendCurve _curve(
    _Bend bend,
    Frame3 f,
    CadPolylineVertex start,
    CadPolylineVertex end,
    double fold, {
    bool unbent = true,
  }) {
    final ux = (end.x - start.x) / bend.width;
    final uy = (end.y - start.y) / bend.width;
    return _BendCurve(
      bend,
      Frame3(
        f.at(end.x, end.y),
        f.x * -ux + f.y * -uy,
        f.x * uy + f.y * -ux,
        f.z,
      ),
      thickness,
      bend.flange.unbent && unbent ? 0 : bend.flange.angle * fold,
    );
  }

  void _meshBend(
    MeshBuilder b,
    _Bend bend,
    _BendCurve curve,
    double tolerance,
  ) {
    b.nextPlace();
    final t = thickness;
    // The same number at every stage of folding.
    final steps = curve.flat
        ? 1
        : arcSteps(bend.radius + t, bend.flange.angle, tolerance);
    // Points at the end and at the start of the parent's edge.
    CadVec3 p(int i, double h) =>
        curve.at(-bend.pastEnd(i / steps), i / steps, h);
    CadVec3 q(int i, double h) =>
        curve.at(bend.width + bend.pastStart(i / steps), i / steps, h);

    // The parent's edge, which the bend can start wider than.
    CadVec3 a(double h) => curve.at(0, 0, h);
    CadVec3 c(double h) => curve.at(bend.width, 0, h);
    b.nextFace();
    b.triangle(p(1, t), p(0, t), a(t));
    b.triangle(p(1, t), a(t), c(t));
    b.triangle(p(1, t), c(t), q(1, t));
    b.triangle(q(1, t), c(t), q(0, t));
    for (var i = 1; i < steps; i++) {
      b.quad(p(i, t), q(i, t), q(i + 1, t), p(i + 1, t));
    }
    b.nextFace();
    b.triangle(p(1, 0), a(0), p(0, 0));
    b.triangle(p(1, 0), c(0), a(0));
    b.triangle(p(1, 0), q(1, 0), c(0));
    b.triangle(q(1, 0), q(0, 0), c(0));
    for (var i = 1; i < steps; i++) {
      b.quad(p(i, 0), p(i + 1, 0), q(i + 1, 0), q(i, 0));
    }
    if (bend.pastEnd(0) > 0) {
      b.nextFace();
      b.quad(p(0, 0), a(0), a(t), p(0, t));
    }
    if (bend.pastStart(0) > 0) {
      b.nextFace();
      b.quad(c(0), q(0, 0), q(0, t), c(t));
    }
    b.nextFace();
    for (var i = 0; i < steps; i++) {
      b.quad(p(i, 0), p(i, t), p(i + 1, t), p(i + 1, 0));
    }
    b.nextFace();
    for (var i = 0; i < steps; i++) {
      b.quad(q(i, 0), q(i + 1, 0), q(i + 1, t), q(i, t));
    }
  }

  /// Lines around what the cut [index] of [cuts] took, on both faces of the
  /// sheet, with the part at [fold] (see [mesh]).
  List<List<CadVec3>> cutOutlines(
    int index, {
    double fold = 1,
    double tolerance = 0.05,
  }) {
    final (cells, places, _) = _cells(fold.clamp(0, 1), tolerance: tolerance);
    return [
      for (final (i, regions) in _cut!.tools[index].indexed)
        for (final r in regions)
          for (final l in [r.outer, ...r.holes])
            for (final h in [0.0, thickness])
              () {
                final flat = flattenLoop(l, tolerance: tolerance);
                return [
                  for (final v in [...flat, flat.first])
                    if (cells[i].at.local(v) case final p)
                      places[i](p.x, p.y, h),
                ];
              }(),
    ];
  }

  /// The straight edges a flange can grow from, where they are in space at
  /// [fold] (see [mesh]). Positions are of the original edge, before any
  /// flange on it moved it in, halfway through the sheet.
  List<SheetEdge> edges({double fold = 1}) {
    final out = <SheetEdge>[];
    _visit(fold, (piece, f, path, flanges) {
      final region = piece.region, loop = region.loop;
      for (var i = piece.attached ? 1 : 0; i < loop.length; i++) {
        final a = loop[i], b = loop[(i + 1) % loop.length];
        final (:edge, :from) = region.sources[i];
        if (a.bulge != 0 || edge < 0) continue;
        out.add(
          SheetEdge(
            path: path,
            edge: edge,
            from: from,
            start: f.at(a.x, a.y, thickness / 2),
            end: f.at(b.x, b.y, thickness / 2),
            used: flanges.any((g) => g.edge == edge),
          ),
        );
      }
    });
    return out;
  }

  /// Where the coordinates of the piece at [path] are in space at [fold],
  /// with Z 0 on its underside. Where the piece has folds, they are those of
  /// the part that [near] is on, or else of the part that stays.
  Frame3 frameAt(List<int> path, {double fold = 1, CadPolylineVertex? near}) {
    Frame3? out;
    _visit(fold, (piece, f, at, _) {
      if (at.join('.') != path.join('.')) return;
      final region = piece.region;
      if (out != null) {
        if (near == null) return;
        final p = region.place(near);
        if (!loopContains(flattenLoop(region.loop), p.x, p.y)) return;
      }
      out = region.frame(f);
    });
    return out!;
  }

  /// Corners of what fold [index] of the piece at [path] turned up, on its
  /// underside.
  List<CadVec3> foldedAt(List<int> path, int index, {double fold = 1}) {
    var out = const <CadVec3>[];
    _visit(fold, (piece, f, at, _) {
      if (piece.region.fold != index || at.join('.') != path.join('.')) return;
      out = [for (final v in flattenLoop(piece.region.loop)) f.at(v.x, v.y)];
    });
    return out;
  }

  /// The faces of the [shell], on both sides of the sheet.
  List<List<CadVec3>> shellOutlines({double fold = 1}) {
    final out = <List<CadVec3>>[];
    _visit(fold, (piece, f, at, _) {
      if (at.isNotEmpty) return;
      final loop = piece.region.loop;
      for (final z in [0.0, thickness]) {
        out.add([
          for (final v in [...loop, loop.first]) f.at(v.x, v.y, z),
        ]);
      }
    });
    return out;
  }

  /// The edge, on the inside of the bend, of stiffener [index] on the flange
  /// at [path], or on number [across] of the bends across the piece there.
  List<List<CadVec3>> stiffenerOutline(
    List<int> path,
    int index, {
    int? across,
    double fold = 1,
    double tolerance = 0.05,
  }) {
    final at = path.join('.');
    final rib = _ribs.firstWhere(
      (r) =>
          r.index == index &&
          r.bend.past?.fold == across &&
          r.path.join('.') == at,
    );
    final bend = rib.bend, side = rib.shape.edge(tolerance);
    final z = bend.flange.down ? 0.0 : thickness;
    final near = <CadVec3>[], far = <CadVec3>[];
    _visit(fold, (piece, f, _, _) {
      if (identical(piece, bend.child)) {
        far.addAll([for (final (x, y) in side) f.at(rib.at + x, y, z)]);
      }
      final i = piece.path.indexWhere((s) => identical(s.bend, bend));
      if (i < 0) return;
      final from = bend.on(
        piece.path[i],
        piece.path[(i + 1) % piece.path.length],
      );
      for (final (x, y) in side) {
        final v = from.vertex(CadPolylineVertex(rib.at + x, -y));
        near.add(f.at(v.x, v.y, z));
      }
    });
    return [
      [...near, ...far.reversed, near.first],
    ];
  }

  /// Goes through the pieces, each with its frame at [fold], its path and
  /// the flanges on it. A piece with folds comes once for each region.
  void _visit(
    double fold,
    void Function(_Piece, Frame3, List<int>, List<SheetFlange>) each,
  ) {
    void visit(
      _Piece piece,
      Frame3 f,
      List<int> path,
      List<SheetFlange> flanges,
    ) {
      each(piece, f, path, flanges);
      for (final (i, s) in piece.path.indexed) {
        final bend = s.bend;
        if (bend == null) continue;
        final next = piece.path[(i + 1) % piece.path.length];
        var end = _curve(bend, f, s.vertex, next.vertex, fold.clamp(0, 1)).end;
        if (bend.flange.jog != null) {
          // On past the wall.
          final wall = bend.child.path;
          final k = wall.indexWhere((s) => s.bend != null);
          end = _curve(
            wall[k].bend!,
            end,
            wall[k].vertex,
            wall[(k + 1) % wall.length].vertex,
            fold.clamp(0, 1),
          ).end;
        }
        visit(bend.beyond, end, [
          ...path,
          ?bend.index,
        ], bend.past == null ? bend.flange.flanges : flanges);
      }
    }

    visit(_solved, Frame3.world, const [], flanges);
  }

  // --- flat ---

  void _unfold(
    _Piece piece,
    _Flat at,
    List<int> path,
    List<CadPolylineVertex> outline,
    List<Loop> holes,
    List<FlatBend> bends,
    List<FlatForm> forms,
    double tolerance, {
    void Function(_Piece, _Flat, List<int> path)? each,
  }) {
    each?.call(piece, at, path);
    for (final h in piece.holes) {
      holes.add([for (final v in h) at.vertex(v)]);
    }
    for (final g in piece.forms) {
      forms.add(
        FlatForm(
          outline: [for (final v in g.footprint) at.vertex(v)],
          depth: g.depth,
          down: g.down,
        ),
      );
    }
    final steps = piece.path;
    // A flange's outline starts at the far end of its bend and goes round
    // to the near end.
    for (var k = piece.attached ? 1 : 0; k < steps.length; k++) {
      final s = steps[k];
      outline.add(at.vertex(s.vertex));
      final bend = s.bend;
      if (bend == null) continue;
      final e = steps[(k + 1) % steps.length];
      final ux = (e.x - s.x) / bend.width, uy = (e.y - s.y) / bend.width;
      final start = at.vertex(e.vertex);
      final (dx, dy) = at.direction(-ux, -uy);
      // Outwards from the edge is X turned a quarter left.
      final ba = bend.allowance;
      final child = _Flat(start.x - dy * ba, start.y + dx * ba, dx, dy);
      // Both bends of a jog are the same flange's.
      final id = [...path, ?bend.index];
      final middle = _Flat(
        start.x - dy * ba / 2,
        start.y + dx * ba / 2,
        dx,
        dy,
      );
      for (final r in _ribs) {
        if (!identical(r.bend, bend)) continue;
        final strip = _Flat(start.x, start.y, dx, dy);
        forms.add(
          FlatForm(
            outline: [for (final v in r.edge(tolerance)) strip.vertex(v)],
            depth: r.shape.height,
            down: bend.flange.down,
          ),
        );
      }
      final f = bend.flange;
      final a = middle.vertex(CadPolylineVertex(0, 0));
      final b = middle.vertex(CadPolylineVertex(bend.width, 0));
      bends.add(
        FlatBend(
          path: id,
          fold: bend.past?.fold,
          start: CadVec3(b.x, b.y),
          end: CadVec3(a.x, a.y),
          angle: f.angle,
          radius: bend.radius,
          down: f.down,
          allowance: ba,
          deduction: f.angle >= math.pi - 1e-9
              ? null
              : 2 * outsideSetback(f.angle, bend.radius, thickness) - ba,
        ),
      );
      // The ends of the bend, where they aren't square. Straight ones need
      // no points on the way.
      void beside(double x, double turn) =>
          outline.add(child.vertex(CadPolylineVertex(x, (turn - 1) * ba)));
      final round = arcSteps(bend.radius + thickness, f.angle, tolerance);
      if (bend.pastStart(0) > 0) beside(bend.width + bend.pastStart(0), 0);
      if ((f.bendStart?.miter ?? 0) != 0) {
        for (var i = 1; i < round; i++) {
          beside(bend.width + bend.pastStart(i / round), i / round);
        }
      }
      _unfold(
        bend.child,
        child,
        id,
        outline,
        holes,
        bends,
        forms,
        tolerance,
        each: each,
      );
      final near = child.vertex(bend.child.path.first.vertex);
      outline.add(near);
      if ((f.bendEnd?.miter ?? 0) != 0) {
        for (var i = round - 1; i > 0; i--) {
          beside(-bend.pastEnd(i / round), i / round);
        }
      }
      if (bend.pastEnd(0) > 0) beside(-bend.pastEnd(0), 0);
    }
  }

  /// Whether [test] is true of [piece] or of any piece beyond it.
  static bool _any(_Piece piece, bool Function(_Piece) test) =>
      test(piece) || piece.bends.any((b) => _any(b.child, test));

  bool _holeOutside(_Piece piece, double tolerance) {
    final outline = flattenLoop([
      for (final s in piece.path) s.vertex,
    ], tolerance: tolerance);
    return piece.holes.any(
      (h) => loopReachesOutside(flattenLoop(h, tolerance: tolerance), outline),
    );
  }

  /// Holes closer to a bend than twice the thickness distort in a press
  /// brake.
  bool _holeNearBend(_Piece piece, double tolerance) => piece.holes.any(
    (h) => _nearBend(piece, flattenLoop(h, tolerance: tolerance)),
  );

  /// Whether a stamp, louvre or bead runs into anything: its own bends start at
  /// its outline, so the sheet round it has to be flat and whole.
  bool _formNoRoom(_Piece piece, double tolerance) {
    if (piece.forms.isEmpty) return false;
    final outline = flattenLoop([
      for (final s in piece.path) s.vertex,
    ], tolerance: tolerance);
    final others = [
      for (final h in piece.holes) flattenLoop(h, tolerance: tolerance),
    ];
    for (final g in piece.forms) {
      final rim = g.rim(tolerance: tolerance);
      bool holds(Loop a, Loop b) => loopContains(a, b.first.x, b.first.y);
      if (loopReachesOutside(rim, outline) ||
          _nearBend(piece, rim) ||
          others.any(
            (o) => loopsCross(rim, o) || holds(rim, o) || holds(o, rim),
          )) {
        return true;
      }
      others.add(rim);
    }
    return false;
  }

  bool _nearBend(_Piece piece, Loop loop) {
    final lines = [
      if (piece.attached)
        (piece.path[0], piece.path[1], thickness * 2 + piece.ownRadius),
      for (final (i, s) in piece.path.indexed)
        if (s.bend case final b?)
          (
            s,
            piece.path[(i + 1) % piece.path.length],
            thickness * 2 + b.radius,
          ),
    ];
    for (final v in loop) {
      for (final (a, b, limit) in lines) {
        final dx = b.x - a.x, dy = b.y - a.y;
        final t = ((v.x - a.x) * dx + (v.y - a.y) * dy) / (dx * dx + dy * dy);
        final u = t.clamp(0.0, 1.0);
        final ex = v.x - a.x - dx * u, ey = v.y - a.y - dy * u;
        if (ex * ex + ey * ey < limit * limit - 1e-9) return true;
      }
    }
    return false;
  }
}

/// A sketch that is part of a sheet metal part, which has to close.
Sketch? _sketch(Object? json) {
  if (json == null) return null;
  final s = Sketch.fromJson(json);
  try {
    s.loops();
  } on SketchException {
    throw const FormatException('The sketch is damaged');
  }
  return s;
}

List<SheetFold> _folds(Object? json) => [
  for (final f in json as List? ?? const []) SheetFold.fromJson(f),
];

List<SheetForm> _forms(Object? json) => [
  for (final f in json as List? ?? const []) SheetForm.fromJson(f),
];

double _number(Object? v) => (v as num).toDouble();

/// A flat piece of a folded part, with its edges trimmed and its reliefs
/// cut.
class FoldedPiece {
  const FoldedPiece({
    required this.frame,
    required this.outline,
    required this.holes,
    required this.forms,
    required this.attached,
    required this.bends,
  });

  /// Where its underside is.
  final Frame3 frame;

  /// Counter-clockwise, and the holes clockwise.
  final Loop outline;
  final List<Loop> holes;
  final List<SheetForm> forms;

  /// Whether the first side of the outline is the end of a bend.
  final bool attached;

  /// The bends that start at sides of the outline, by number.
  final Map<int, FoldedBend> bends;
}

/// A bend of a folded part.
class FoldedBend {
  const FoldedBend({
    required this.flange,
    this.fold,
    required this.from,
    required this.width,
    required this.angle,
    required this.flat,
    required this.radius,
    required this.allowance,
    required this.down,
    required this.start,
    required this.end,
    required this.beyond,
    this.stiffeners = const [],
  });

  /// The number of its flange among those of the piece it is on. Null for the
  /// second bend of a jog, which has the same flange as the first, and for a
  /// [fold].
  final int? flange;

  /// Which bend across the piece it is, if it is one.
  final int? fold;

  /// Starts at the end of the side it is on, with X back along it and Y
  /// outwards.
  final Frame3 from;
  final double width;

  /// Radians.
  final double angle;

  /// Whether it is shown unbent, and is [allowance] long.
  final bool flat;

  /// Inside radius.
  final double radius;
  final double allowance;
  final bool down;

  /// How far past the side it is on the bend is at both ends. As the
  /// flange's own names go: [end] is at X 0 and [start] at the [width].
  final BendEnd start, end;
  final FoldedPiece beyond;
  final List<SheetStiffener> stiffeners;
}

/// A flat piece with its edges trimmed and its reliefs cut.
class _Piece {
  _Piece(
    this.path,
    this.holes,
    this.forms, {
    required this.attached,
    required this.ownRadius,
    required this.corners,
    required this.region,
  });

  final List<_Step> path;

  /// Clockwise.
  final List<Loop> holes;
  final List<SheetForm> forms;

  Iterable<_Bend> get bends => path.map((s) => s.bend).nonNulls;

  _Bend bend(int index) =>
      withBend(index)!.bends.firstWhere((b) => b.index == index);

  /// This, or the part of it past a fold that flange [index] grows from.
  _Piece? withBend(int index) {
    if (bends.any((b) => b.index == index)) return this;
    for (final b in bends) {
      if (b.past == null) continue;
      if (b.child.withBend(index) case final p?) return p;
    }
    return null;
  }

  /// Where it is on the whole piece.
  final SheetRegion region;

  /// True for a flange: its first segment joins its own bend, of inside
  /// radius [ownRadius].
  final bool attached;
  final double ownRadius;

  /// Flanges on it that meet and can be closed.
  final List<(_Bend, _Bend)> corners;
}

/// The side of a flange at a closed corner: how far past its bend it goes,
/// at the bend and for each unit further up.
class _Side {
  _Side(this.near, this.slope);
  final double near, slope;

  /// How much sooner the bend itself has to stop.
  double get short => math.max(0.0, -near);

  /// How far past the bend, wherever that stops, it is at [y] up the flange.
  double at(double y) => near + short + slope * y;
}

/// A vertex of a piece's outline and the segment that leaves it.
class _Step {
  _Step(this.x, this.y);

  final double x, y;
  double bulge = 0;

  /// The bend this segment runs along, if any.
  _Bend? bend;

  CadPolylineVertex get vertex => CadPolylineVertex(x, y, bulge: bulge);
}

class _Bend {
  _Bend(
    this.flange,
    this.index,
    this.radius,
    this.allowance,
    this.shift,
    this.flat,
  );

  final SheetFlange flange;

  /// Among its parent's flanges. Null for the second bend of a jog and for a
  /// fold.
  final int? index;
  final double radius, allowance;

  /// How far the bend starts inside the original edge.
  final double shift;

  /// Length of the flat piece beyond the bend.
  final double flat;
  double width = 0;

  /// What is beyond it, for a fold.
  SheetRegion? past;

  /// Set at closed corners; the flange's miter decides elsewhere.
  _Side? startSide, endSide;

  /// The flat piece beyond, before and after its own flanges trim it.
  late Loop outline;
  late _Piece child;

  /// The piece that belongs to [flange]: past the wall of a jog.
  _Piece get beyond => flange.jog == null ? child : child.bends.single.child;
  Loop get beyondOutline =>
      flange.jog == null ? outline : child.bends.single.outline;

  /// Its own coordinates on the piece where it goes from [s] to [e].
  _Flat on(_Step s, _Step e) =>
      _Flat(e.x, e.y, (s.x - e.x) / width, (s.y - e.y) / width);

  /// How far past where it starts the bend is at each end, [turn] (0 to 1)
  /// of the way round.
  double pastStart(double turn) => start.at(turn, flange.angle, radius);
  double pastEnd(double turn) => end.at(turn, flange.angle, radius);

  BendEnd get start => _end(flange.bendStart);
  BendEnd get end => _end(flange.bendEnd);

  BendEnd _end(BendEnd? e) =>
      e == null || flange.jog != null ? const BendEnd() : e;

  /// None where the bend is so far outside the edge that a relief wouldn't
  /// reach the piece.
  double reliefWidth(double thickness) => switch (flange.relief) {
    BendRelief(shape: ReliefShape.none) => 0,
    _ when reliefDepth(thickness) <= 0 => 0,
    final r => r.width ?? thickness,
  };

  double reliefDepth(double thickness) =>
      shift + (flange.relief.depth ?? thickness + radius);
}

/// A bend at some stage of folding: a curved strip that starts at the
/// origin of [from] and heads along its Y.
class _BendCurve {
  _BendCurve(this.bend, this.from, this.thickness, this.angle);

  final _Bend bend;
  final Frame3 from;
  final double thickness;

  /// Radians turned so far.
  final double angle;

  bool get flat => angle < 1e-6;

  /// Inside radius. The neutral line keeps its length whatever the angle,
  /// so a part-way bend has a larger radius than the finished one.
  late final double radius =
      bend.allowance / angle -
      (bend.allowance / bend.flange.angle - bend.radius);

  /// The point [x] along the bend, [turn] (0 to 1) of the way round and
  /// [h] above the underside.
  CadVec3 at(double x, double turn, double h) {
    if (flat) return from.at(x, bend.allowance * turn, h);
    final a = angle * turn;
    final down = bend.flange.down;
    final r = down ? radius + h : radius + thickness - h;
    final z = down
        ? r * math.cos(a) - radius
        : radius + thickness - r * math.cos(a);
    return from.at(x, r * math.sin(a), z);
  }

  /// The frame of the flat piece beyond.
  Frame3 get end {
    final c = math.cos(angle);
    final s = bend.flange.down ? -math.sin(angle) : math.sin(angle);
    return Frame3(
      at(0, 1, 0),
      from.x,
      from.y * c + from.z * s,
      from.y * -s + from.z * c,
    );
  }
}

/// A straight edge with a coordinate along it and one into the material.
class _Edge {
  _Edge(this.a, CadPolylineVertex b)
    : length = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2)),
      _dx = b.x - a.x,
      _dy = b.y - a.y;

  final CadPolylineVertex a;
  final double length;
  final double _dx, _dy;
  double get ux => _dx / length;
  double get uy => _dy / length;

  CadPolylineVertex at(double u, double v) =>
      CadPolylineVertex(a.x + ux * u - uy * v, a.y + uy * u + ux * v);
}

/// A placement in the flat pattern: an origin and the direction of X.
class _Flat {
  const _Flat(this.x, this.y, this.dx, this.dy);

  static const identity = _Flat(0, 0, 1, 0);

  final double x, y, dx, dy;

  (double, double) direction(double a, double b) =>
      (dx * a - dy * b, dy * a + dx * b);

  CadPolylineVertex vertex(CadPolylineVertex v) {
    final (a, b) = direction(v.x, v.y);
    return CadPolylineVertex(x + a, y + b, bulge: v.bulge);
  }

  /// The opposite of [vertex].
  CadPolylineVertex local(CadPolylineVertex v) => CadPolylineVertex(
    (v.x - x) * dx + (v.y - y) * dy,
    (v.y - y) * dx - (v.x - x) * dy,
    bulge: v.bulge,
  );
}
