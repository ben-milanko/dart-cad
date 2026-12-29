import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'blend.dart';
import 'boolean.dart';
import 'curve.dart';
import 'face_graph.dart';
import 'formula.dart';
import 'frame.dart';
import 'profile.dart';
import 'sketch.dart';
import 'solid.dart';
import 'solid_build.dart';
import 'solid_loft.dart';
import 'solid_mesh.dart';
import 'solid_shell.dart';
import 'solid_sweep.dart';
import 'surface.dart';
import 'thread.dart';

/// A number that sets the size of a [SolidFeature].
enum SolidSize {
  /// Over the crests of a thread, as it is called: 6 for M6.
  diameter,

  /// From one turn of a thread to the next.
  pitch,
  length,
  width,
  height,
  radius,
  topRadius,
  tube,

  /// How far back a chamfer cuts.
  distance,

  /// How far back it cuts along the other face, where that differs.
  secondDistance,

  /// How far a revolution turns, or what a chamfer cuts off the first face at.
  angle,

  /// How far the sides of an extrusion lean in, as an angle.
  taper,

  /// Of the walls of a solid that is hollowed out: inside of it, or outside
  /// for one below zero.
  thickness;

  /// Whether it is an angle, not a length.
  bool get isAngle => this == angle || this == taper;
}

/// The ways to make a solid, with the sizes each one takes.
enum SolidKind {
  box({SolidSize.length, SolidSize.width, SolidSize.height}),
  wedge({SolidSize.length, SolidSize.width, SolidSize.height}),
  cylinder({SolidSize.radius, SolidSize.height}),
  cone({SolidSize.radius, SolidSize.topRadius, SolidSize.height}),
  sphere({SolidSize.radius}),
  torus({SolidSize.radius, SolidSize.tube}),

  /// An outline moved up, or down for a height below zero.
  extrusion({SolidSize.height, SolidSize.taper}),

  /// An outline turned about a line in its plane.
  revolution({SolidSize.angle}),

  /// An outline taken along a path, square to it.
  sweep({}),

  /// From one outline to the next above it.
  loft({}),

  /// Other solids joined, the first one less the rest, and what all of them
  /// have in common.
  union({}, SolidOperation.union),
  subtraction({}, SolidOperation.subtract),
  intersection({}, SolidOperation.intersect),

  /// Another solid with some of its edges rounded, or cut off flat. A
  /// chamfer can also have one of [chamferExtras].
  fillet({SolidSize.radius}),
  chamfer({SolidSize.distance}),

  /// Another solid with threads that start at some of its round edges. They
  /// are only marked: the shape stays as it is, and [SolidFeature.threads]
  /// has their lines. Without a length, one of the [extras], they go on to
  /// the end.
  thread({SolidSize.diameter, SolidSize.pitch}),

  /// Another solid hollowed out, with some of its faces left open.
  shell({SolidSize.thickness});

  const SolidKind(this.sizes, [this.operation]);
  final Set<SolidSize> sizes;

  /// How [SolidFeature.parts] are combined, for a kind made from them.
  final SolidOperation? operation;

  /// The sizes that say how a chamfer cuts the second face when that isn't
  /// as far back as the first. It has one of these at most.
  static const chamferExtras = {SolidSize.secondDistance, SolidSize.angle};

  /// The sizes it can have besides [sizes].
  Set<SolidSize> get extras => switch (this) {
    chamfer => chamferExtras,
    thread => const {SolidSize.length},
    _ => const {},
  };

  /// Whether it does something at the edges, or the faces, of a single one of
  /// [SolidFeature.parts].
  bool get isBlend =>
      this == fillet || this == chamfer || this == thread || this == shell;

  /// Whether it is made from other solids.
  bool get hasParts => operation != null || isBlend;

  /// Whether it is made from an outline, or several for a loft.
  bool get hasOutline =>
      this == extrusion || this == revolution || this == sweep || this == loft;
}

/// An edge to round or cut off, or a face to leave open, in a way that finds
/// it again after the solid it is on has changed.
class EdgeMark {
  const EdgeMark(this.middle, this.index, this.count, [this.side]);

  /// The mark of face number [index] of [solid].
  factory EdgeMark.ofFace(Solid solid, int index) {
    final f = solid.faces[index];
    final inside = pointsInside(f, 1, 1e-7 * solid.bounds.diagonal);
    final p = inside.firstOrNull ?? f.uses.first.at(0.5);
    return EdgeMark(p, index, solid.faces.length, f.normal(p));
  }

  factory EdgeMark.of(Solid solid, SolidEdge edge) => EdgeMark(
    edge.middle,
    solid.edges.toList().indexOf(edge),
    solid.edges.length,
  );

  /// Halfway along it, or a place within a face.
  final CadVec3 middle;

  /// Its number among the solid's edges or faces, and how many there were:
  /// below zero when only [middle] tells which it is.
  final int index, count;

  /// The direction out of the face, halfway along the edge, that the first
  /// distance of a chamfer is measured along. Only needed where it matters.
  /// Out of the face itself for the mark of one.
  final CadVec3? side;

  EdgeMark _along(CadVec3? side) => EdgeMark(middle, index, count, side);

  /// This in the numbers and the place that [edge] has on [solid] now, with
  /// [face] as its [side].
  EdgeMark _on(Solid solid, SolidEdge edge, SolidFace? face) {
    return _or(EdgeMark.of(solid, edge)._along(face?.normal(edge.middle)));
  }

  /// This, unless [now] says something else.
  EdgeMark _or(EdgeMark now) {
    final (a, b) = (side, now.side);
    return now.index == index &&
            now.count == count &&
            (now.middle - middle).length < 1e-9 &&
            (a == null ? b == null : b != null && (a - b).length < 1e-9)
        ? this
        : now;
  }

  /// Which of the faces of [solid] next to [edge] is on this [side].
  SolidFace? _face(Solid solid, SolidEdge edge) {
    final way = side;
    if (way == null) return null;
    double off(SolidFace f) => (f.normal(edge.middle) - way).length;
    return _beside(solid, edge).reduce((a, b) => off(b) < off(a) ? b : a);
  }

  /// The two faces next to [edge], first the one that goes round along it.
  static List<SolidFace> _beside(Solid solid, SolidEdge edge) {
    final out = <SolidFace>[];
    for (final f in solid.faces) {
      for (final u in f.uses) {
        if (u.edge == edge) out.insert(u.reversed ? out.length : 0, f);
      }
    }
    return out;
  }

  /// The edge with this number on a solid that was only moved or stretched,
  /// where another may be in its old place; else the one with this middle.
  SolidEdge find(Solid solid) {
    if (solid.edges.length == count) return solid.edges.elementAt(index);
    final near = 1e-6 * solid.bounds.diagonal;
    for (final e in solid.edges) {
      if ((e.middle - middle).length <= near) return e;
    }
    throw const SolidException(
      'An edge that was rounded or cut off is no longer there',
    );
  }

  /// The number of the face with this mark, as [find] does for an edge. A flat
  /// one may have moved up or down.
  int findFace(Solid solid) {
    final faces = solid.faces;
    if (faces.length == count) return index;
    final way = side ?? CadVec3.zero, near = 1e-6 * solid.bounds.diagonal;
    int? best;
    var least = double.infinity;
    for (final (i, f) in faces.indexed) {
      final off = f.surface.distance(middle).abs();
      if (off >= least || off > near && f.surface is! PlaneSurface) continue;
      if (f.normal(middle).dot(way) < 1 - 1e-6) continue;
      final p = f.surface.project(middle);
      if (f.locate(p, near) == Containment.outside) continue;
      (best, least) = (i, off);
    }
    return best ??
        (throw const SolidException(
          'A face that was left open is no longer there',
        ));
  }

  /// The mark of the edge of [after] that this one of [before] is once it is
  /// mirrored in [plane].
  EdgeMark _mirrored(Solid before, Solid after, MirrorPlane plane) {
    final p = plane.point(find(before).middle);
    double off(SolidEdge e) => (e.middle - p).length;
    return EdgeMark.of(
      after,
      after.edges.reduce((a, b) => off(b) < off(a) ? b : a),
    )._along(_sideIn(plane));
  }

  /// The [side] mirrored in [plane].
  CadVec3? _sideIn(MirrorPlane plane) => switch (side) {
    final d? => plane.vector(d),
    null => null,
  };
}

extension on Sketch {
  /// The line that a revolution turns about: the first construction line.
  SketchLine? get _axis => curves
      .whereType<SketchLine>()
      .where((l) => l.construction && !frameLines.contains(l.id))
      .firstOrNull;
}

/// The flat face a sketch is on, in a way that finds it again after the solid
/// it belongs to has changed.
class FaceMark {
  const FaceMark(
    this.part,
    this.index,
    this.count,
    this.place, {
    this.lost = false,
  });

  /// Which of [SolidFeature.parts] the face belongs to, one before the part
  /// that is sketched on it.
  final int part;

  /// Its number among the part's faces, and how many there were: below zero
  /// when only the place of the sketch tells which it is, and of which part.
  final int index, count;

  /// The sketch's axes in those of the face.
  final Frame3 place;

  /// Whether the face is gone. The sketch then stays where it was.
  final bool lost;

  FaceMark _as({int? part, bool? lost}) =>
      FaceMark(part ?? this.part, index, count, place, lost: lost ?? this.lost);

  FaceMark _scaled(double by) => FaceMark(
    part,
    index,
    count,
    Frame3(place.origin * by, place.x, place.y, place.z),
    lost: lost,
  );

  Map<String, Object?> _toJson() => {
    'part': part,
    'index': index,
    'count': count,
    'place': [
      for (final v in [place.origin, place.x, place.z]) ...[v.x, v.y, v.z],
    ],
    if (lost) 'lost': true,
  };

  factory FaceMark._fromJson(Map<String, Object?> m) {
    final n = [for (final v in m['place'] as List) (v as num).toDouble()];
    CadVec3 at(int i) => CadVec3(n[i], n[i + 1], n[i + 2]);
    return FaceMark(
      (m['part'] as num).toInt(),
      (m['index'] as num).toInt(),
      (m['count'] as num).toInt(),
      frameAt(at(0), at(6), at(3)),
      lost: m['lost'] == true,
    );
  }
}

/// The sizes of a helix, which starts on the X axis and goes up along Z.
class Coil {
  const Coil({
    required this.radius,
    double? topRadius,
    required this.height,
    required this.turns,
    this.leftHand = false,
  }) : topRadius = topRadius ?? radius;

  /// How far it is from the axis at the start and at the end.
  final double radius, topRadius;

  final double height;
  final double turns;

  /// Whether it goes round clockwise on its way up, seen from above.
  final bool leftHand;

  /// The helix that [curve] is, however it was moved, turned or evenly scaled
  /// since [Coil.curve] made it, and where: about the Z axis of the frame.
  /// Null when it isn't one.
  static (Coil, Frame3)? of(BSpline curve) {
    final all = curve.to - curve.from;
    final (p, v, a) = curve.at(curve.from);
    // It goes round evenly, so the second derivatives lie square to the axis.
    final (_, _, later) = curve.at(curve.from + math.min(1.5, all));
    var spin = a.cross(later);
    if (!(spin.length > 0) || !spin.length.isFinite) return null;
    spin = spin.normalized();
    if ((spin.z.abs() - 1).abs() < 1e-9) spin = CadVec3(0, 0, spin.z.sign);
    // The way up in the drawing is up, when there is one.
    final leftHand = (spin.z.abs() > 1e-9 ? spin.z : v.dot(spin)) < 0;
    final up = leftHand ? spin * -1 : spin;
    final round = spin.cross(v - up * v.dot(up));
    // From the axis to the start.
    final out = a - round * 2;
    final x = (out - up * out.dot(up)).normalized();
    final frame = Frame3(p - out, x, up.cross(x), up);
    final end = curve.end - frame.origin, height = end.dot(up);
    final coil = Coil(
      radius: out.length,
      topRadius: (end - up * height).length,
      height: height,
      turns: all / (2 * math.pi),
      leftHand: leftHand,
    );
    final HelixCurve same;
    try {
      same = coil.curve(frame);
    } on SolidException {
      return null;
    }
    final near = 1e-6 * (coil.radius + coil.topRadius + height.abs());
    final n = 16 + (8 * coil.turns).ceil();
    for (var i = 0; i <= n; i++) {
      final d = curve.at(curve.from + all * i / n).$1 - same.at(all * i / n);
      if (!(d.length <= near)) return null;
    }
    return (coil, frame);
  }

  /// Its sizes by the names they have in [SolidFeature.numbers].
  Map<String, double> get _numbers => {
    'coilRadius': radius,
    'coilTopRadius': topRadius,
    'coilHeight': height,
    'coilTurns': turns,
  };

  /// This with another one of its [_numbers].
  Coil _withNumber(String name, double value) => Coil(
    radius: name == 'coilRadius' ? value : radius,
    topRadius: name == 'coilTopRadius' ? value : topRadius,
    height: name == 'coilHeight' ? value : height,
    turns: name == 'coilTurns' ? value : turns,
    leftHand: leftHand,
  );

  /// The helix about the Z axis of [frame]. Throws a [SolidException] when
  /// there isn't one.
  HelixCurve curve(Frame3 frame) {
    if (!(radius > 0) ||
        !(topRadius > 0) ||
        !(turns > 0) ||
        turns > 1000 ||
        !radius.isFinite ||
        !topRadius.isFinite ||
        !height.isFinite) {
      throw const SolidException(
        'A helix needs a radius at both ends and up to 1000 turns.',
      );
    }
    return HelixCurve.of(
      radius: radius,
      topRadius: topRadius,
      height: height,
      turns: turns,
      leftHand: leftHand,
      frame: frame,
    );
  }

  Coil scaled(double by) => Coil(
    radius: radius * by,
    topRadius: topRadius * by,
    height: height * by,
    turns: turns,
    leftHand: leftHand,
  );

  /// The one that goes round the other way.
  Coil get mirrored => Coil(
    radius: radius,
    topRadius: topRadius,
    height: height,
    turns: turns,
    leftHand: !leftHand,
  );

  Map<String, Object?> _toJson() => {
    'radius': radius,
    'topRadius': topRadius,
    'height': height,
    'turns': turns,
    'leftHand': leftHand,
  };

  static Coil _fromJson(Map<String, Object?> m) {
    double size(String name) => (m[name] as num).toDouble();
    return Coil(
      radius: size('radius'),
      topRadius: size('topRadius'),
      height: size('height'),
      turns: size('turns'),
      leftHand: m['leftHand'] == true,
    );
  }
}

/// A solid described by its sizes and place, so that either can be changed
/// later. Immutable; [build] makes the solid.
class SolidFeature {
  const SolidFeature({
    required this.kind,
    required this.sizes,
    this.outline = const [],
    this.holes = const [],
    this.others = const [],
    this.sketch,
    this.face,
    this.pulled = false,
    this.through = false,
    this.lean = CadVec3.zero,
    this.axis = (CadVec3.zero, const CadVec3(0, 1)),
    this.path = const [],
    this.pathClosed = false,
    this.rail,
    this.coil,
    this.sections = const [],
    this.smooth = false,
    this.upright = (false, false),
    this.position = CadVec3.zero,
    this.rotation = CadVec3.zero,
    this.parts = const [],
    this.edges = const [],
    this.name = '',
    this.suppressed = false,
    this.problem,
    this.formulas = const {},
  });

  final SolidKind kind;

  /// One for each of [SolidKind.sizes], and maybe one of [SolidKind.extras].
  /// Angles are in radians.
  final Map<SolidSize, double> sizes;

  /// For an extrusion or a revolution, in its own XY plane. For a sweep,
  /// what is seen looking back from the end of the path, its own Z axis up
  /// and the path through zero.
  final Loop outline;
  final List<Loop> holes;

  /// More outlines, apart from the first, of an extrusion or a revolution.
  final List<Outline> others;

  /// What the outlines of an extrusion or a revolution were drawn as, solved,
  /// if they were. Change it with [withSketch].
  final Sketch? sketch;

  /// The face it is sketched on, in a combination. [followFaces] keeps
  /// [position] and [rotation] on it.
  final FaceMark? face;

  /// Whether an extrusion is all of the [face] it is on, pulled out or pushed
  /// in. [followFaces] keeps its outlines at those of the face.
  final bool pulled;

  /// Whether [followFaces] keeps its height at what it takes to go down
  /// through all that comes before it in a combination.
  final bool through;

  /// How far an extrusion goes along its own X and Y for each step up.
  final CadVec3 lean;

  /// Two points on the line a revolution turns about.
  final (CadVec3, CadVec3) axis;

  /// What a sweep follows, in its own XY plane.
  final Loop path;
  final bool pathClosed;

  /// What a sweep follows instead of [path]: a free curve in space, in its
  /// own coordinates.
  final BSpline? rail;

  /// What a sweep follows instead of [path] or [rail]: a helix up its own Z
  /// axis.
  final Coil? coil;

  /// The outlines of a loft, from the lowest up. A single point makes a tip.
  final List<LoftSection> sections;

  /// Whether a loft runs smoothly through its outlines, and whether it starts
  /// and ends square to the first and the last.
  final bool smooth;
  final (bool, bool) upright;

  /// Where its own origin goes.
  final CadVec3 position;

  /// Turns about X, then Y, then Z, in radians, before it is moved.
  final CadVec3 rotation;

  /// What it is made from, for a combination or a blend, placed in its own
  /// coordinates.
  final List<SolidFeature> parts;

  /// The edges of its part that a blend changes, or for a shell the faces that
  /// it leaves open.
  final List<EdgeMark> edges;

  /// As the user called it, or empty.
  final String name;

  /// Left out of what it is part of, with everything sketched on it. Without
  /// a blend its part keeps its edges.
  final bool suppressed;

  /// Why it no longer fits, in English, and is left out like a [suppressed]
  /// one. [fitted] sets it.
  final String? problem;

  /// What some of its [numbers] are calculated from, by the names those have.
  /// One goes when its number is changed by itself.
  final Map<String, String> formulas;

  bool get _skipped => suppressed || problem != null;

  /// Whether nothing is left of it, so that [build] throws.
  bool get isOut {
    if (kind.isBlend) return parts.single.isOut;
    if (_skipped) return true;
    if (parts.isEmpty) return false;
    final out = _partsOut;
    return out.every((o) => o) || kind == SolidKind.subtraction && out.first;
  }

  /// Which of [parts] are left out, or are on one that is.
  List<bool> get _partsOut {
    final out = <bool>[];
    for (final p in parts) {
      out.add(p.isOut || _isOn(p, out));
    }
    return out;
  }

  /// Whether [part] is sketched on one that is [out].
  static bool _isOn(SolidFeature part, List<bool> out) => switch (part.face) {
    final m? => m.part >= 0 && m.part < out.length && out[m.part],
    null => false,
  };

  static final _built = Expando<Solid>();

  Frame3 get frame {
    CadVec3 turn(CadVec3 v) {
      var CadVec3(:x, :y, :z) = v;
      (double, double) by(double a, double p, double q) {
        final c = math.cos(a), s = math.sin(a);
        return (p * c - q * s, p * s + q * c);
      }

      (y, z) = by(rotation.x, y, z);
      (z, x) = by(rotation.y, z, x);
      (x, y) = by(rotation.z, x, y);
      return CadVec3(x, y, z);
    }

    if (rotation == CadVec3.zero) {
      return Frame3(position, Frame3.world.x, Frame3.world.y, Frame3.world.z);
    }
    final x = turn(Frame3.world.x).normalized();
    final z = turn(Frame3.world.z).normalized();
    return Frame3(position, x, z.cross(x), z);
  }

  /// The solid, which is kept: changing one part of a combination doesn't
  /// make the others again. Throws a [SolidException] when it can't be made.
  Solid build() => _built[this] ??= _build();

  static const _nothing = 'Nothing would be left of the solids';

  Solid _combined(SolidOperation operation) {
    if (parts.length < 2) {
      throw SolidException('Combining takes two solids or more');
    }
    if (isOut) throw const SolidException(_nothing);
    final out = _partsOut;
    final whole = [
      for (final (i, p) in parts.indexed)
        if (!out[i]) p.build(),
    ].reduce((a, b) => combineSolids(a, b, operation));
    if (whole.isEmpty) throw const SolidException(_nothing);
    return _placed(whole);
  }

  Solid _placed(Solid s) =>
      position == CadVec3.zero && rotation == CadVec3.zero ? s : s.moved(frame);

  Solid _build() {
    double size(SolidSize s) => sizes[s] ?? 0;
    return switch (kind) {
      SolidKind.box => boxSolid(
        size(SolidSize.length),
        size(SolidSize.width),
        size(SolidSize.height),
        frame: frame,
      ),
      SolidKind.wedge => wedgeSolid(
        size(SolidSize.length),
        size(SolidSize.width),
        size(SolidSize.height),
        frame: frame,
      ),
      SolidKind.cylinder => cylinderSolid(
        size(SolidSize.radius),
        size(SolidSize.height),
        frame: frame,
      ),
      SolidKind.cone => coneSolid(
        size(SolidSize.radius),
        size(SolidSize.height),
        topRadius: size(SolidSize.topRadius),
        frame: frame,
      ),
      SolidKind.sphere => sphereSolid(size(SolidSize.radius), frame: frame),
      SolidKind.torus => torusSolid(
        size(SolidSize.radius),
        size(SolidSize.tube),
        frame: frame,
      ),
      SolidKind.extrusion => _each(
        (o) => extrude(
          o.outline,
          size(SolidSize.height),
          holes: o.holes,
          taper: size(SolidSize.taper),
          lean: lean,
          frame: frame,
        ),
      ),
      SolidKind.sweep => _sweep(),
      SolidKind.loft => loft(
        sections,
        smooth: smooth,
        upright: upright,
        frame: frame,
      ),
      SolidKind.revolution => _each(
        (o) => revolve(
          o.outline,
          holes: o.holes,
          axisFrom: axis.$1,
          axisTo: axis.$2,
          angle: size(SolidSize.angle),
          frame: frame,
        ),
      ),
      SolidKind.union ||
      SolidKind.subtraction ||
      SolidKind.intersection => _combined(kind.operation!),
      SolidKind.thread => () {
        final part = parts.single.build();
        if (!_skipped) _seats(part);
        return _placed(part);
      }(),
      SolidKind.shell => () {
        final part = parts.single.build();
        if (_skipped) return _placed(part);
        return _placed(
          shellSolid(
            part,
            size(SolidSize.thickness),
            open: [for (final m in edges) part.faces[m.findFace(part)]],
          ),
        );
      }(),
      SolidKind.fillet || SolidKind.chamfer => () {
        final part = parts.single.build();
        if (_skipped) return _placed(part);
        final found = {for (final e in edges) e.find(part)};
        return _placed(
          kind == SolidKind.fillet
              ? filletEdges(part, found, size(SolidSize.radius))
              : chamferEdges(
                  part,
                  found,
                  size(SolidSize.distance),
                  other: sizes[SolidSize.secondDistance],
                  angle: sizes[SolidSize.angle],
                  along: _firstFaces(part),
                ),
        );
      }(),
    };
  }

  /// The faces on [part] that a thread goes on, each once. Throws a
  /// [SolidException] where it doesn't fit.
  List<ThreadSeat> _seats(Solid part) {
    final diameter = sizes[SolidSize.diameter]!;
    final pitch = sizes[SolidSize.pitch]!, length = sizes[SolidSize.length];
    if (!(pitch > 0) ||
        !(diameter > pitch) ||
        !(length == null || length > 0)) {
      throw const SolidException(
        'A thread needs a pitch, a larger diameter and a length above zero.',
      );
    }
    final out = <ThreadSeat>[];
    for (final m in edges) {
      final s = ThreadSeat.at(part, m.find(part));
      // A round edge is made of two halves.
      if (out.any(
        (o) =>
            (o.frame.origin - s.frame.origin).length < 1e-9 * s.radius &&
            o.frame.z.dot(s.frame.z) > 0 &&
            (o.radius - s.radius).abs() < 1e-9 * s.radius,
      )) {
        continue;
      }
      if (!s.takes(diameter, pitch)) {
        throw SolidException(
          s.inside
              ? 'That thread does not fit a hole of this diameter.'
              : 'That thread does not fit a bar of this diameter.',
        );
      }
      out.add(s);
    }
    return out;
  }

  /// The metric sizes that fit where this thread goes, where [mm] is a
  /// millimetre, the likeliest first. Whether it has one of them now doesn't
  /// matter.
  List<ThreadSize> threadSizes(double mm) {
    final part = parts.single.build();
    final seats = [for (final m in edges) ThreadSeat.at(part, m.find(part))];
    return [
      for (final t in seats.first.sizes(mm))
        if (seats.every((s) => s.takes(t.diameter * mm, t.pitch * mm))) t,
    ];
  }

  /// The metric size of this thread, or null when it is none of those.
  ThreadSize? threadSize(double mm) => ThreadSize.of(
    sizes[SolidSize.diameter]! / mm,
    sizes[SolidSize.pitch]! / mm,
  );

  /// This thread with [size] instead.
  SolidFeature withThreadSize(ThreadSize size, double mm) => copyWith(
    sizes: {
      ...sizes,
      SolidSize.diameter: size.diameter * mm,
      SolidSize.pitch: size.pitch * mm,
    },
  );

  /// This thread all the way along, or [length] from its start.
  SolidFeature withThreadLength(double? length) => copyWith(
    sizes: {
      for (final s in kind.sizes) s: sizes[s]!,
      SolidSize.length: ?length,
    },
  );

  /// The threads on it, placed as [build] is, without what something later
  /// took away.
  List<PartThread> get threads {
    if (isOut) return const [];
    final inside = <PartThread>[];
    final out = _partsOut;
    for (final (i, p) in parts.indexed) {
      if (!out[i]) inside.addAll(p.threads);
    }
    if (inside.isNotEmpty && (!kind.isBlend || !_skipped)) {
      // Only what is still on the solid, in one or more pieces.
      final whole = kind == SolidKind.thread
          ? null
          : build().moved(frame.inverse);
      if (whole != null) {
        final near = 1e-7 * whole.bounds.diagonal;
        final left = <PartThread>[];
        for (final t in inside) {
          final runs = <List<CadVec3>>[];
          for (final line in t.lines) {
            var run = <CadVec3>[];
            for (final p in line) {
              if (whole.locate(p, tolerance: near) == Containment.boundary) {
                run.add(p);
                continue;
              }
              if (run.length > 1) runs.add(run);
              run = [];
            }
            if (run.length > 1) runs.add(run);
          }
          if (runs.isNotEmpty) left.add(t.withLines(runs));
        }
        inside
          ..clear()
          ..addAll(left);
      }
    }
    if (kind == SolidKind.thread && !_skipped) {
      for (final s in _seats(parts.single.build())) {
        inside.add(
          PartThread.on(
            s,
            diameter: sizes[SolidSize.diameter]!,
            pitch: sizes[SolidSize.pitch]!,
            length: sizes[SolidSize.length],
          ),
        );
      }
    }
    return [for (final t in inside) t.moved(frame)];
  }

  /// Which of [SolidKind.extras] it has.
  SolidSize? get extra => kind.extras.where(sizes.containsKey).firstOrNull;

  /// This chamfer with another [extra], or with none to go as far back along
  /// both faces. It starts out as it was, where the faces are square.
  SolidFeature withExtra(SolidSize? next) {
    final first = sizes[SolidSize.distance]!, angle = sizes[SolidSize.angle];
    final second =
        sizes[SolidSize.secondDistance] ??
        (angle == null || angle >= math.pi / 2
            ? first
            : first * math.tan(angle));
    return copyWith(
      sizes: {
        SolidSize.distance: first,
        if (next == SolidSize.secondDistance)
          SolidSize.secondDistance: second
        else if (next == SolidSize.angle)
          SolidSize.angle: math.atan2(second, first),
      },
    );
  }

  /// This chamfer with its first distance along the other face at each edge.
  SolidFeature withOtherSide() {
    final solid = parts.single.build();
    final faces = _firstFaces(solid);
    return copyWith(
      edges: [
        for (final m in edges)
          () {
            final e = m.find(solid);
            final [a, b] = EdgeMark._beside(solid, e);
            return m._on(solid, e, identical(a, faces[e]) ? b : a);
          }(),
      ],
    );
  }

  /// The face that the first distance goes along, for each of the [edges] on
  /// [solid]. Where that was never said it is one that all of them share, or
  /// else the one that goes round along the edge, so that upright edges all
  /// have theirs on the same hand.
  Map<SolidEdge, SolidFace> _firstFaces(Solid solid) {
    final found = {for (final m in edges) m.find(solid): m};
    final beside = [for (final e in found.keys) EdgeMark._beside(solid, e)];
    final shared = beside.isEmpty
        ? null
        : beside.first
              .where((f) => beside.every((b) => b.contains(f)))
              .firstOrNull;
    return {
      for (final (i, MapEntry(key: e, value: m)) in found.entries.indexed)
        e: m._face(solid, e) ?? shared ?? beside[i].first,
    };
  }

  /// All of the outlines.
  List<Outline> get outlines => [(outline: outline, holes: holes), ...others];

  /// What [make] makes of each outline, as one.
  Solid _each(Solid Function(Outline) make) => outlines
      .map(make)
      .reduce((a, b) => combineSolids(a, b, SolidOperation.union));

  Solid _sweep() {
    final (way, side) = _way;
    return sweep(outline, way, holes: holes, side: side);
  }

  /// The path of a sweep, and which way the outline's X axis points at its
  /// start.
  (List<PathPiece>, CadVec3) get _way {
    final own = frame;
    final way = switch ((coil, rail)) {
      (final coil?, _) => helixPath(coil.curve(own)),
      (_, final rail?) => splinePath(rail.map(own.movePoint)),
      _ => outlinePath(path, closed: pathClosed, frame: own),
    };
    // Throws when there is no path.
    final side = own.z.cross(sweepFrame(way).z);
    // On a path that starts straight up it lies as it was drawn.
    return (way, side.length < 1e-6 ? own.x : side);
  }

  /// [parts] with this combination's own place added to theirs, as they are
  /// without it.
  List<SolidFeature> separate() {
    final own = frame;
    return [
      for (final p in parts)
        p
            .moved(own)
            ._with(sketch: p.sketch, face: null, through: false)
            .withProblem(null),
    ];
  }

  /// This, taken along by [motion].
  SolidFeature moved(Frame3 motion) {
    final f = motion.moveFrame(frame);
    const w = Frame3.world;
    final turned = motion.x != w.x || motion.y != w.y || motion.z != w.z;
    return copyWith(
      position: f.origin,
      rotation: turned ? _turns(f) : rotation,
    );
  }

  /// This, [by] times as large about the origin it is placed from.
  SolidFeature scaled(double by) {
    if (by == 1) return this;
    Loop loop(Loop l) => mapLoop(l, (p) => p * by);
    return SolidFeature(
      kind: kind,
      sizes: {
        for (final MapEntry(:key, :value) in sizes.entries)
          key: key.isAngle ? value : value * by,
      },
      outline: loop(outline),
      holes: [for (final h in holes) loop(h)],
      others: [
        for (final o in others)
          (outline: loop(o.outline), holes: [for (final h in o.holes) loop(h)]),
      ],
      sketch: sketch?.scaled(by),
      face: face?._scaled(by),
      pulled: pulled,
      through: through,
      lean: lean,
      axis: (axis.$1 * by, axis.$2 * by),
      path: loop(path),
      pathClosed: pathClosed,
      rail: rail?.map((p) => p * by),
      coil: coil?.scaled(by),
      sections: [
        for (final s in sections)
          (outline: loop(s.outline), height: s.height * by),
      ],
      smooth: smooth,
      upright: upright,
      position: position * by,
      rotation: rotation,
      parts: [for (final p in parts) p.scaled(by)],
      edges: [
        for (final e in edges)
          EdgeMark(e.middle * by, e.index, e.count, e.side),
      ],
      name: name,
      suppressed: suppressed,
      problem: problem,
    );
  }

  /// The opposite hand of this: what it makes is what this makes, mirrored
  /// in [plane]. Sizes stay, and sketches are mirrored with their
  /// constraints. Throws a [SolidException] when it can't be made.
  SolidFeature mirrored(MirrorPlane plane) {
    final f = _mirrored(plane);
    return f
        .copyWith(
          name: name,
          suppressed: suppressed,
          through: through,
          formulas: _still(
            f.sizes,
            f.position,
            f.rotation,
            f.sections,
            f.coil,
            f.lean,
          ),
        )
        .withProblem(problem);
  }

  SolidFeature _mirrored(MirrorPlane plane) {
    final own = frame;
    if (kind.hasParts) {
      final inside = plane.within(own);
      final next = <SolidFeature>[];
      for (final p in parts) {
        final f = p.mirrored(inside);
        next.add(switch (p.face) {
          final m? when !m.lost && m.part >= 0 && m.part < next.length =>
            f._onMirrored(m, parts[m.part], next[m.part], inside),
          _ => f,
        });
      }
      return SolidFeature(
        kind: kind,
        sizes: sizes,
        position: position,
        rotation: rotation,
        parts: next,
        edges: [
          for (final e in edges)
            if (EdgeMark(inside.point(e.middle), e.index, -1, e._sideIn(inside))
                case final there)
              if (parts.single.isOut)
                there
              else if (kind == SolidKind.shell)
                EdgeMark.ofFace(
                  next.single.build(),
                  there.findFace(next.single.build()),
                )
              else
                e._mirrored(parts.single.build(), next.single.build(), inside),
        ],
        name: name,
        suppressed: suppressed,
        problem: problem,
      );
    }
    var place = plane.alongX(own);
    if (kind == SolidKind.box) {
      // Its corner stays the lowest one.
      place = Frame3(
        place.at(-(sizes[SolidSize.length] ?? 0), 0),
        place.x,
        place.y,
        place.z,
      );
    } else if (kind == SolidKind.wedge) {
      place = plane.alongY(own);
      place = Frame3(
        place.at(0, -(sizes[SolidSize.width] ?? 0)),
        place.x,
        place.y,
        place.z,
      );
    }
    // A coil still starts on the X axis.
    if (coil != null) place = plane.alongY(own);
    var drawn = sketch?.mirrored();
    CadVec3 across(CadVec3 p) => CadVec3(0 - p.x, p.y);
    if (kind == SolidKind.revolution) {
      // Turning the other way about a line is turning about it backwards.
      if (drawn?._axis case final line?) drawn = drawn!.turnLine(line.id);
    }
    return SolidFeature(
      kind: kind,
      sizes: sizes,
      outline: mirrorLoop(outline),
      holes: [for (final h in holes) mirrorLoop(h)],
      others: [
        for (final o in others)
          (
            outline: mirrorLoop(o.outline),
            holes: [for (final h in o.holes) mirrorLoop(h)],
          ),
      ],
      sketch: drawn,
      face: face,
      pulled: pulled,
      through: through,
      lean: CadVec3(0.0 - lean.x, lean.y),
      axis: kind == SolidKind.revolution
          ? (across(axis.$2), across(axis.$1))
          : axis,
      path: mapLoop(path, (p) => CadVec3(0.0 - p.x, p.y), flip: true),
      pathClosed: pathClosed,
      rail: rail?.map((p) => CadVec3(0.0 - p.x, p.y, p.z)),
      coil: coil?.mirrored,
      sections: [
        for (final s in sections)
          (outline: mirrorLoop(s.outline), height: s.height),
      ],
      smooth: smooth,
      upright: upright,
      position: place.origin,
      rotation: _turns(place),
      name: name,
      suppressed: suppressed,
      problem: problem,
    );
  }

  /// This, made by [mirrored], on the face of [after] that was the one with
  /// [mark] on [before]. A face that isn't there leaves it lost.
  SolidFeature _onMirrored(
    FaceMark mark,
    SolidFeature before,
    SolidFeature after,
    MirrorPlane plane,
  ) {
    // Left out, it has no faces: the place will tell which it is.
    if (before.isOut) {
      return _on(FaceMark(mark.part, mark.index, -1, mark.place));
    }
    final old = before.build().faces, faces = after.build().faces;
    if (mark.index >= old.length) return _on(mark._as(lost: true));
    final was = old[mark.index];
    final up = plane.vector(was.normal(CadVec3.zero));
    final near = 1e-7 * after.build().bounds.diagonal;
    final rim = [
      for (final u in was.uses) ...[
        plane.point(u.at(0)),
        plane.point(u.at(0.5)),
      ],
    ];
    final i = faces.indexWhere(
      (f) =>
          f.surface is PlaneSurface &&
          f.normal(CadVec3.zero).dot(up) > 1 - 1e-9 &&
          rim.every((p) => f.locate(p, near) != Containment.outside),
    );
    if (i < 0) return _on(mark._as(lost: true));
    final now = frame;
    return _with(
      // The corners of the face come in another order.
      sketch: sketch?.withFrameOrder(_outlineOf(faces[i], now)) ?? sketch,
      face: FaceMark(
        mark.part,
        i,
        faces.length,
        faces[i].surface.frame.inverse.moveFrame(now),
      ),
    );
  }

  /// The turns about X, Y and Z that give the axes of [f].
  static CadVec3 _turns(Frame3 f) {
    final y = math.asin((-f.x.z).clamp(-1.0, 1.0));
    if (f.x.z.abs() > 1 - 1e-12) {
      // X points straight up or down: X and Z turn about the same line.
      return CadVec3(0, y, math.atan2(-f.y.x, f.y.y));
    }
    return CadVec3(math.atan2(f.y.z, f.z.z), y, math.atan2(f.x.y, f.x.x));
  }

  SolidFeature _on(FaceMark? face) => _with(sketch: sketch, face: face);

  SolidFeature _with({
    List<Outline>? outlines,
    (CadVec3, CadVec3)? axis,
    required Sketch? sketch,
    required FaceMark? face,
    bool? through,
    CadVec3? position,
    CadVec3? rotation,
  }) => SolidFeature(
    kind: kind,
    sizes: sizes,
    outline: outlines == null ? outline : outlines.first.outline,
    holes: outlines == null ? holes : outlines.first.holes,
    others: outlines == null ? others : outlines.sublist(1),
    sketch: sketch,
    face: face,
    // Drawn over, it goes its own way.
    pulled: pulled && sketch == null,
    through: through ?? this.through,
    lean: lean,
    axis: axis ?? this.axis,
    path: path,
    pathClosed: pathClosed,
    rail: rail,
    coil: coil,
    sections: sections,
    smooth: smooth,
    upright: upright,
    position: position ?? this.position,
    rotation: rotation ?? this.rotation,
    parts: parts,
    edges: edges,
    name: name,
    suppressed: suppressed,
    problem: problem,
    formulas: formulas,
  );

  /// Whether it is made from outlines that can be edited as a sketch.
  ///
  /// Sketches have no free curves.
  bool get canSketch =>
      (kind == SolidKind.extrusion || kind == SolidKind.revolution) &&
      !outlines.any((o) => hasSplines(o.outline) || o.holes.any(hasSplines));

  /// Its sketch, made from the outlines if there was none. The line that a
  /// revolution turns about is construction.
  Sketch get drawing {
    if (sketch case final s?) return s;
    var s = Sketch.fromLoops([
      for (final o in outlines) ...[o.outline, ...o.holes],
    ]);
    if (kind != SolidKind.revolution) return s;
    final (from, to) = axis;
    final along = CadVec3(to.x - from.x, to.y - from.y).normalized();
    // Past the outlines at both ends.
    var lo = double.infinity, hi = double.negativeInfinity;
    for (final o in outlines) {
      for (final v in flattenLoop(o.outline)) {
        final t = (v.x - from.x) * along.x + (v.y - from.y) * along.y;
        lo = math.min(lo, t);
        hi = math.max(hi, t);
      }
    }
    final past = (hi - lo) / 10;
    final int a, b, line;
    (s, a) = s.addPoint(
      from.x + along.x * (lo - past),
      from.y + along.y * (lo - past),
    );
    (s, b) = s.addPoint(
      from.x + along.x * (hi + past),
      from.y + along.y * (hi + past),
    );
    (s, line) = s.addLine(a, b, construction: true);
    if (along.x.abs() < 1e-9) {
      (s, _) = s.constrain(SketchRule.vertical, [line])!;
    } else if (along.y.abs() < 1e-9) {
      (s, _) = s.constrain(SketchRule.horizontal, [line])!;
    }
    if ((from.x * along.y - from.y * along.x).abs() < 1e-9) {
      (s, _) = s.constrain(SketchRule.coincident, [Sketch.origin, line])!;
    }
    return s;
  }

  /// This made from the outlines of [drawn], and turned about its first
  /// construction line if it is a revolution. Throws a [SolidException] when
  /// there are none.
  SolidFeature withSketch(Sketch drawn) {
    final List<Outline> outlines;
    try {
      outlines = nestLoops([for (final l in drawn.loops()) l.loop]);
    } on SketchException catch (e) {
      throw SolidException(e.message);
    }
    if (outlines.isEmpty) {
      throw const SolidException('The sketch has no closed outline');
    }
    final flat = [for (final o in outlines) flattenLoop(o.outline)];
    for (var i = 0; i < flat.length; i++) {
      for (var j = i + 1; j < flat.length; j++) {
        if (loopsCross(flat[i], flat[j])) {
          throw const SolidException('Two outlines cross.');
        }
      }
    }
    (CadVec3, CadVec3)? about;
    if (kind == SolidKind.revolution) {
      final line = drawn._axis;
      if (line == null) {
        throw const SolidException(
          'The sketch needs a construction line to turn about',
        );
      }
      final a = drawn.point(line.start), b = drawn.point(line.end);
      about = (CadVec3(a.x, a.y), CadVec3(b.x, b.y));
    }
    return _with(outlines: outlines, axis: about, sketch: drawn, face: face);
  }

  /// Where a sketch on flat face number [face] of [build] goes, its X axis
  /// level, and an empty one to start from with the face as its frame. Null
  /// for a face that isn't flat.
  ///
  /// The sketch's origin is in the lower left corner, or the middle of a
  /// round face, which gives no frame.
  ({Frame3 frame, Sketch sketch})? sketchOn(int face) {
    final f = build().faces[face];
    if (f.surface is! PlaneSurface) return null;
    final z = f.normal(CadVec3.zero);
    var frame = frameAt(
      f.uses.first.at(0),
      z,
      z.x.abs() + z.y.abs() < 1e-9 ? Frame3.world.x : Frame3.world.z.cross(z),
    );
    final curves = [for (final u in f.loops.first) u.edge.curve];
    if (curves.first case EllipseCurve(isCircle: true, :final center)
        when curves.every(
          (c) => c is EllipseCurve && (c.center - center).length < 1e-9,
        )) {
      frame = Frame3(center, frame.x, frame.y, frame.z);
    } else {
      final low = [for (final l in f.loops.first) frame.local(l.at(0))];
      frame = Frame3(
        frame.at(
          low.map((p) => p.x).reduce(math.min),
          low.map((p) => p.y).reduce(math.min),
        ),
        frame.x,
        frame.y,
        frame.z,
      );
    }
    return (frame: frame, sketch: Sketch.empty.withFrame(_outlineOf(f, frame)));
  }

  /// The outline of [f] in [frame], or nothing where that is round all the
  /// way, or curved in a way that a sketch can't draw.
  static Loop _outlineOf(SolidFace f, Frame3 frame) {
    final out = <CadPolylineVertex>[];
    for (final u in f.loops.first) {
      final p = frame.local(u.at(0));
      var bulge = 0.0;
      switch (u.edge.curve) {
        case LineCurve():
          break;
        case EllipseCurve(isCircle: true, :final x, :final y):
          final turn = (u.edge.to - u.edge.from) * (u.reversed ? -1 : 1);
          bulge = math.tan(turn / 4) * x.cross(y).dot(frame.z).sign;
        default:
          return const [];
      }
      out.add(CadPolylineVertex(p.x, p.y, bulge: bulge));
    }
    return out.every((v) => v.bulge != 0) ? const [] : out;
  }

  /// This with what [drawn] on its face number [face] adds to it, or with
  /// [cut] takes from it, [height] up or down. A cut goes [through] all of it
  /// once [followFaces] has been called. Both are as [sketchOn] gave
  /// them, with outlines added.
  SolidFeature withSketchOn(
    int face,
    Frame3 frame,
    Sketch drawn, {
    required double height,
    bool cut = false,
    bool through = false,
  }) {
    return _onFace(
      face,
      frame,
      cut: cut,
      (mark) => SolidFeature(
        kind: SolidKind.extrusion,
        sizes: {SolidSize.height: cut ? -height : height, SolidSize.taper: 0},
        position: frame.origin,
        rotation: _turns(frame),
        through: through,
        face: mark,
      ).withSketch(drawn),
    );
  }

  /// This with what [make] makes of the mark for its face number [face],
  /// where it is in [frame], added or with [cut] taken away. It is on the
  /// face as it is on the [whole], or else on that of the part it comes from.
  SolidFeature _onFace(
    int face,
    Frame3 frame,
    SolidFeature Function(FaceMark) make, {
    required bool cut,
    bool whole = false,
  }) {
    final how = cut ? SolidKind.subtraction : SolidKind.union;
    // Several of them make one list, not a nest.
    final into =
        !whole &&
            kind == how &&
            position == CadVec3.zero &&
            rotation == CadVec3.zero
        ? _ownerOf(face)
        : null;
    final (part, own) = into ?? (0, face);
    final before = into == null ? [this] : parts;
    final faces = before[part].build().faces;
    return SolidFeature(
      kind: how,
      sizes: const {},
      parts: [
        ...before,
        make(
          FaceMark(
            part,
            own,
            faces.length,
            faces[own].surface.frame.inverse.moveFrame(frame),
          ),
        ),
      ],
    );
  }

  /// This with its flat face number [face] pulled out by [distance], or
  /// pushed in when that is below zero. A face that was pulled in the last
  /// step goes on from there, or back. Throws a [SolidException] when it
  /// can't be done.
  SolidFeature withFacePulled(int face, double distance) {
    if (distance == 0 || !distance.isFinite) {
      throw const SolidException('A face has to be pulled some way.');
    }
    final again = _pulledAgain(face, distance);
    if (again != null) return again.._checkPulled();
    final on = sketchOn(face);
    if (on == null) {
      throw const SolidException('Only a flat face can be pulled or pushed.');
    }
    final (:frame, sketch: _) = on;
    final outlines = _outlinesOf(build().faces[face], frame);
    return _onFace(
      face,
      frame,
      cut: distance < 0,
      whole: true,
      (mark) => SolidFeature(
        kind: SolidKind.extrusion,
        sizes: {SolidSize.height: distance, SolidSize.taper: 0},
        outline: outlines.first,
        holes: outlines.sublist(1),
        position: frame.origin,
        rotation: _turns(frame),
        face: mark,
        pulled: true,
      ),
    ).._checkPulled();
  }

  /// This hollowed out, with walls as thick as [thickness] says and none at
  /// its faces with the numbers in [open]. Throws a [SolidException] when they
  /// don't fit.
  SolidFeature hollowed(Iterable<int> open, double thickness) {
    final solid = build();
    final whole = wholeFaces(solid, open.map((i) => solid.faces[i]));
    return SolidFeature(
      kind: SolidKind.shell,
      sizes: {SolidSize.thickness: thickness},
      parts: [this],
      edges: [
        for (final (i, f) in solid.faces.indexed)
          if (whole.contains(f)) EdgeMark.ofFace(solid, i),
      ],
    )..build();
  }

  void _checkPulled() {
    if (build().isEmpty) throw const SolidException(_nothing);
  }

  /// [withFacePulled] when the last step made that face by pulling it, and
  /// can just go further or less far. Null when it can't.
  SolidFeature? _pulledAgain(int face, double distance) {
    if (kind != SolidKind.union && kind != SolidKind.subtraction) return null;
    final last = parts.last;
    if (!last.pulled || last._skipped) return null;
    final to = frame.moveFrame(last.frame);
    final height = last.sizes[SolidSize.height]!;
    final f = build().faces[face], near = 1e-7 * build().bounds.diagonal;
    if (f.surface is! PlaneSurface ||
        f.normal(CadVec3.zero).dot(to.z) < 1 - 1e-9 ||
        (to.local(f.uses.first.at(0)).z - height).abs() > near) {
      return null;
    }
    // Another face can be level with it.
    final flat = flattenLoop(last.outline);
    final own = [for (final u in f.loops.first) to.local(u.at(0))];
    if (own.any(
      (p) =>
          !loopContains(flat, p.x, p.y) &&
          flat.every((v) => CadVec3(v.x - p.x, v.y - p.y).length > near) &&
          !_isAlong(flat, p, near),
    )) {
      return null;
    }
    final next = height + distance;
    if (next.abs() < near) {
      // Back to where it was.
      return parts.length > 2
          ? copyWith(parts: parts.sublist(0, parts.length - 1))
          : parts.first.moved(frame);
    }
    if (next.sign != height.sign) return null;
    return copyWith(
      parts: [
        ...parts.take(parts.length - 1),
        last.withNumber(SolidSize.height.name, next),
      ],
    );
  }

  static bool _isAlong(Loop loop, CadVec3 p, double near) {
    for (final (i, a) in loop.indexed) {
      final b = loop[(i + 1) % loop.length];
      final d = CadVec3(b.x - a.x, b.y - a.y),
          q = CadVec3(p.x - a.x, p.y - a.y);
      final l = d.length;
      if (l == 0) continue;
      final t = (q.dot(d) / (l * l)).clamp(0.0, 1.0);
      if ((q - d * t).length <= near) return true;
    }
    return false;
  }

  /// The outline of the flat face [f] in [frame], then its holes.
  static List<Loop> _outlinesOf(SolidFace f, Frame3 frame) => [
    for (final l in f.loops)
      [
        for (final u in l)
          ...switch (u.edge.curve) {
            LineCurve() => [_corner(frame.local(u.at(0)))],
            EllipseCurve(isCircle: true, :final x, :final y) => () {
              final turn = u.edge.to - u.edge.from;
              // A bulge is for less than a whole turn.
              final n = turn > 1.5 * math.pi ? 2 : 1;
              final bulge =
                  math.tan(turn * (u.reversed ? -1 : 1) / n / 4) *
                  x.cross(y).dot(frame.z).sign;
              return [
                for (var i = 0; i < n; i++)
                  _corner(frame.local(u.at(i / n)), bulge),
              ];
            }(),
            final EllipseCurve c => _curved(
              u,
              c.arcs(u.edge.from, u.edge.to),
              frame,
            ),
            SplineCurve(:final spline) => _curved(u, [
              spline.part(u.edge.from, u.edge.to),
            ], frame),
            _ => throw const SolidException(
              'A face with an edge like this can\'t be pulled.',
            ),
          },
      ],
  ];

  static CadPolylineVertex _corner(CadVec3 p, [double bulge = 0]) =>
      CadPolylineVertex(p.x, p.y, bulge: bulge);

  static Loop _curved(EdgeUse u, List<BSpline> curves, Frame3 frame) => [
    for (final c in u.reversed ? curves.reversed : curves)
      ...splineSides(
        (u.reversed ? c.reversed : c).map((p) {
          final q = frame.local(p);
          return CadVec3(q.x, q.y);
        }),
      ),
  ];

  /// The part that face number [face] of this combination comes from, and
  /// its number there.
  (int, int)? _ownerOf(int face) {
    final f = build().faces[face];
    final near = 1e-7 * build().bounds.diagonal;
    final spots = [
      for (final u in f.uses) ...[u.at(0), u.at(0.5)],
    ];
    (int, int)? best;
    var most = 0;
    final out = _partsOut;
    for (final (i, p) in parts.indexed) {
      if (out[i]) continue;
      for (final (j, own) in p.build().faces.indexed) {
        if (own.surface is! PlaneSurface ||
            own.normal(CadVec3.zero).dot(f.normal(CadVec3.zero)).abs() <
                1 - 1e-9) {
          continue;
        }
        final on = spots
            .where((s) => own.locate(s, near) != Containment.outside)
            .length;
        if (on > most) (best, most) = ((i, j), on);
      }
    }
    return best;
  }

  /// This with every sketch in it moved to where the face it is on is now,
  /// and solved again for the face's new outline. Call it, or [fitted], after
  /// any change to what the faces belong to. A face that is gone is marked as
  /// [FaceMark.lost]. Throws a [SolidException] when a sketch's sizes can't
  /// be met any more, or a part can't be made.
  SolidFeature followFaces() => _follow(false);

  /// The same, but parts and blends that no longer fit are left out, with the
  /// reason in their [problem]. They are put back when they fit again. Throws
  /// a [SolidException] when what comes first can't be made.
  SolidFeature fitted() => _follow(true);

  /// Those that [fitted] or [followFaces] would leave as they are.
  static final _fits = Expando<bool>();

  SolidFeature _follow(bool lenient) {
    if (_fits[this] ?? false) return this;
    final f = parts.isEmpty
        ? withProblem(null)
        : kind.isBlend
        ? _followBlend(lenient)
        : _followParts(lenient);
    _fits[f] = true;
    return f;
  }

  SolidFeature _followBlend(bool lenient) {
    final part = parts.single._follow(lenient);
    final whole = identical(part, parts.single)
        ? this
        : copyWith(parts: [part]);
    final f = whole.withProblem(null);
    if (suppressed || part.isOut) return f;
    try {
      final solid = part.build();
      final first = kind == SolidKind.chamfer && extra != null
          ? _firstFaces(solid)
          : null;
      final now = [
        for (final m in edges)
          () {
            if (kind == SolidKind.shell) {
              return m._or(EdgeMark.ofFace(solid, m.findFace(solid)));
            }
            final e = m.find(solid);
            return m._on(solid, e, first?[e] ?? m._face(solid, e));
          }(),
      ];
      final same = now.indexed.every((e) => identical(e.$2, edges[e.$1]));
      return (same ? f : f.copyWith(edges: now))..build();
    } on SolidException catch (e) {
      if (!lenient) rethrow;
      return whole.withProblem(e.message);
    }
  }

  SolidFeature _followParts(bool lenient) {
    final cut = kind == SolidKind.subtraction;
    final next = <SolidFeature>[], out = <bool>[];
    Solid? whole;
    for (final p in parts) {
      var f = p._owned((o) => o.withProblem(null));
      var gone = cut && next.isNotEmpty && out.first;
      try {
        f = f._follow(lenient);
        gone = gone || f.isOut || _isOn(f, out);
        if (!gone) {
          if (f.face case final mark?) f = f._followed(next, out, mark);
          if (f.through && next.isNotEmpty) {
            // What was cut away before needs no cutting through.
            f = f._deepened([
              for (final (i, b) in next.indexed)
                if (!out[i] && (i == 0 || !cut)) b,
            ]);
          }
          final own = f.build();
          final all = whole == null
              ? own
              : combineSolids(whole, own, kind.operation!);
          if (all.isEmpty) throw const SolidException(_nothing);
          whole = all;
        }
      } on SolidException catch (e) {
        if (!lenient || whole == null) rethrow;
        f = p._owned((o) => o.withProblem(e.message));
        gone = true;
      }
      next.add(f);
      out.add(gone);
    }
    final same = next.indexed.every((e) => identical(e.$2, parts[e.$1]));
    final f = same ? this : copyWith(parts: next);
    if (whole != null && parts.length > 1 && !_skipped) {
      _built[f] ??= f._placed(whole);
    }
    return f;
  }

  /// This with [change] made to what [name], [suppressed] and [problem] count
  /// for when it is part of a combination: under a blend, which has its own,
  /// the solid it is a blend of.
  SolidFeature _owned(SolidFeature Function(SolidFeature) change) {
    if (!kind.isBlend) return change(this);
    final part = parts.single._owned(change);
    return identical(part, parts.single) ? this : copyWith(parts: [part]);
  }

  /// Whether [f] is flat and in the plane of the sketch.
  bool _liesIn(SolidFace f) =>
      f.surface is PlaneSurface &&
      f.surface.frame.z.dot(frame.z).abs() > 1 - 1e-9 &&
      f.surface.distance(position).abs() < 1e-7;

  /// This on the face in its plane, of any part [before] it, that has most of
  /// its first outline on it.
  SolidFeature? _onAny(
    List<SolidFeature> before,
    List<bool> out,
    FaceMark mark,
  ) {
    final own = frame;
    final spots = [for (final v in flattenLoop(outline)) own.at(v.x, v.y)];
    FaceMark? best;
    var most = -1;
    for (final (i, p) in before.indexed) {
      if (out[i]) continue;
      final faces = p.build().faces;
      for (final (j, f) in faces.indexed) {
        if (!_liesIn(f)) continue;
        final on = spots
            .where((s) => f.locate(s, 1e-7) != Containment.outside)
            .length;
        if (on <= most) continue;
        most = on;
        best = FaceMark(
          i,
          j,
          faces.length,
          f.surface.frame.inverse.moveFrame(own),
        );
      }
    }
    return best == null ? null : _on(best)._followed(before, out, best);
  }

  /// This, when it is a pulled face, on the nearest one that looks the same
  /// way and is over or under it: a step that came before moved it there.
  SolidFeature? _onMoved(
    List<SolidFeature> before,
    List<bool> out,
    FaceMark mark,
  ) {
    if (!pulled) return null;
    final own = frame;
    final spots = [for (final v in flattenLoop(outline)) own.at(v.x, v.y)];
    FaceMark? best;
    var least = double.infinity;
    for (final (i, p) in before.indexed) {
      if (out[i]) continue;
      final faces = p.build().faces;
      for (final (j, f) in faces.indexed) {
        if (f.surface is! PlaneSurface ||
            f.normal(CadVec3.zero).dot(own.z) < 1 - 1e-9) {
          continue;
        }
        final by = own.local(f.uses.first.at(0)).z;
        if (by.abs() >= least ||
            spots.every(
              (s) => f.locate(s + own.z * by, 1e-7) == Containment.outside,
            )) {
          continue;
        }
        least = by.abs();
        best = FaceMark(
          i,
          j,
          faces.length,
          f.surface.frame.inverse.moveFrame(
            Frame3(own.origin + own.z * by, own.x, own.y, own.z),
          ),
        );
      }
    }
    return best == null ? null : _on(best)._followed(before, out, best);
  }

  SolidFeature _followed(
    List<SolidFeature> before,
    List<bool> out,
    FaceMark mark,
  ) {
    final last = frame;
    SolidFeature lost() => mark.lost ? this : _on(mark._as(lost: true));
    if (mark.part < 0 || mark.part >= before.length) return lost();
    if (mark.count < 0) {
      return _onAny(before, out, mark) ?? _onMoved(before, out, mark) ?? lost();
    }
    final faces = before[mark.part].build().faces;
    bool flat(int i) => i < faces.length && faces[i].surface is PlaneSurface;
    // The ends of an extrusion come first, however many sides it has.
    final known =
        faces.length == mark.count ||
        before[mark.part].kind == SolidKind.extrusion && mark.index < 2;
    var at = mark;
    if (!known || !flat(mark.index)) {
      // With another number of faces it is the one in the old place.
      final i = faces.indexWhere(_liesIn);
      if (i < 0) return _onMoved(before, out, mark) ?? lost();
      at = FaceMark(
        mark.part,
        i,
        faces.length,
        faces[i].surface.frame.inverse.moveFrame(last),
      );
    } else if (faces.length != mark.count) {
      at = FaceMark(mark.part, mark.index, faces.length, mark.place);
    }
    final face = faces[at.index];
    var now = face.surface.frame.moveFrame(at.place);
    double off(CadVec3 a, CadVec3 b) => (a - b).length;
    final moved =
        off(now.origin, last.origin) > 1e-9 ||
        off(now.x, last.x) > 1e-12 ||
        off(now.z, last.z) > 1e-12;
    if (!moved) now = last;
    var f = this;
    if (moved || mark.lost || !identical(at, mark)) {
      f = f._with(
        sketch: sketch,
        face: at._as(lost: false),
        position: now.origin,
        rotation: moved ? _turns(now) : null,
      );
    }
    if (pulled) {
      final [outline, ...holes] = _outlinesOf(face, now);
      final same =
          _alike(outline, this.outline) &&
          holes.length == this.holes.length &&
          holes.indexed.every((e) => _alike(e.$2, this.holes[e.$1]));
      return same
          ? f
          : f._with(
              outlines: [(outline: outline, holes: holes)],
              sketch: null,
              face: f.face,
            );
    }
    final drawn = sketch!, outline = _outlineOf(face, now);
    final frameStays =
        outline.length == drawn.frame.length &&
        outline.indexed.every((e) {
          final p = drawn.point(drawn.frame[e.$1]);
          return (p.x - e.$2.x).abs() < 1e-9 && (p.y - e.$2.y).abs() < 1e-9;
        });
    if (frameStays) return f;
    final solved = drawn.withFrame(outline).solve();
    if (!solved.solved) {
      throw const SolidException(
        'The sizes in the sketch on a face can\'t all be met',
      );
    }
    return f.withSketch(solved.sketch);
  }

  static bool _alike(Loop a, Loop b) =>
      a.length == b.length &&
      !hasSplines(a) &&
      a.indexed.every((e) {
        final v = b[e.$1];
        return (e.$2.x - v.x).abs() < 1e-9 &&
            (e.$2.y - v.y).abs() < 1e-9 &&
            (e.$2.bulge - v.bulge).abs() < 1e-9;
      });

  /// This as deep as it takes to go through [before].
  SolidFeature _deepened(List<SolidFeature> before) {
    final own = frame;
    var depth = 0.0;
    for (final p in before) {
      final Box3(:lo, :hi) = p.build().bounds;
      for (final x in [lo.x, hi.x]) {
        for (final y in [lo.y, hi.y]) {
          for (final z in [lo.z, hi.z]) {
            depth = math.max(depth, -own.local(CadVec3(x, y, z)).z);
          }
        }
      }
    }
    final now = -(sizes[SolidSize.height] ?? 0);
    return depth < 1e-9 || (depth - now).abs() < 1e-9
        ? this
        : copyWith(sizes: {...sizes, SolidSize.height: -depth});
  }

  /// This combination without part number [part]. What was sketched on that
  /// loses its face.
  SolidFeature withoutPart(int part) => copyWith(
    parts: [
      for (final (i, p) in parts.indexed)
        if (i != part)
          switch (p.face) {
            final m? when m.part == part => p._on(m._as(part: -1, lost: true)),
            final m? when m.part > part => p._on(m._as(part: m.part - 1)),
            _ => p,
          },
    ],
  );

  /// Whether [volume] is calculated exactly, or measured on a fine mesh, a
  /// few parts in 100,000 off, as it is for one made from others.
  bool get isVolumeExact =>
      !kind.hasParts &&
      kind != SolidKind.loft &&
      (sizes[SolidSize.taper] ?? 0) == 0;

  static final _measured = Expando<Object>();

  /// Its volume. Only right for one that [build] accepts.
  double get volume {
    double size(SolidSize s) => sizes[s] ?? 0;
    final l = size(SolidSize.length), w = size(SolidSize.width);
    final h = size(SolidSize.height), r = size(SolidSize.radius);

    /// [of] the outlines less the holes, whichever way round they are drawn.
    double net(double Function(Loop) of) => [
      for (final o in outlines)
        o.holes.fold(of(o.outline).abs(), (sum, h) => sum - of(h).abs()),
    ].reduce((a, b) => a + b);
    switch (kind) {
      case _ when !isVolumeExact:
        return (_measured[this] ??= () {
              final solid = build();
              return meshSolid(
                solid,
                tolerance: solid.bounds.diagonal / 10000,
                angle: math.pi / 90,
              ).volume;
            }())
            as double;
      case SolidKind.box:
        return l * w * h;
      case SolidKind.wedge:
        return l * w * h / 2;
      case SolidKind.cylinder:
        return math.pi * r * r * h;
      case SolidKind.cone:
        final t = size(SolidSize.topRadius);
        return math.pi * h * (r * r + r * t + t * t) / 3;
      case SolidKind.sphere:
        return 4 / 3 * math.pi * r * r * r;
      case SolidKind.torus:
        final t = size(SolidSize.tube);
        return 2 * math.pi * math.pi * r * t * t;
      case SolidKind.extrusion:
        return net(loopArea) * h.abs();
      case SolidKind.revolution:
        // Pappus: the area times the way its centre goes.
        final (from, to) = axis;
        final along = (to - from).normalized();
        return net((loop) {
              final (mx, my) = loopMoments(loop);
              final a = loopArea(loop);
              return along.x * (my - from.y * a) - along.y * (mx - from.x * a);
            }) *
            size(SolidSize.angle).abs();
      case SolidKind.sweep:
        final (way, side) = _way;
        return sweepVolume(outline, way, holes: holes, side: side);
      case SolidKind.loft ||
          SolidKind.union ||
          SolidKind.subtraction ||
          SolidKind.intersection ||
          SolidKind.fillet ||
          SolidKind.chamfer ||
          SolidKind.thread ||
          SolidKind.shell:
        throw StateError('$kind is measured');
    }
  }

  SolidFeature copyWith({
    Map<SolidSize, double>? sizes,
    CadVec3? position,
    CadVec3? rotation,
    List<SolidFeature>? parts,
    List<LoftSection>? sections,
    bool? through,
    FaceMark? face,
    List<EdgeMark>? edges,
    String? name,
    bool? suppressed,
    Map<String, String>? formulas,
    CadVec3? lean,
    BSpline? rail,
    Coil? coil,
    bool? smooth,
    (bool, bool)? upright,
  }) => SolidFeature(
    kind: kind,
    sizes: sizes ?? this.sizes,
    outline: outline,
    holes: holes,
    others: others,
    sketch: sketch,
    face: face ?? this.face,
    pulled: pulled,
    through: through ?? this.through,
    lean: lean ?? this.lean,
    axis: axis,
    path: path,
    pathClosed: pathClosed,
    rail: rail ?? this.rail,
    coil: coil ?? this.coil,
    sections: sections ?? this.sections,
    smooth: smooth ?? this.smooth,
    upright: upright ?? this.upright,
    position: position ?? this.position,
    rotation: rotation ?? this.rotation,
    parts: parts ?? this.parts,
    edges: edges ?? this.edges,
    name: name ?? this.name,
    suppressed: suppressed ?? this.suppressed,
    problem: problem,
    formulas:
        formulas ??
        _still(
          sizes ?? this.sizes,
          position ?? this.position,
          rotation ?? this.rotation,
          sections ?? this.sections,
          coil ?? this.coil,
          lean ?? this.lean,
        ),
  );

  /// The [formulas] of numbers that stay as they are.
  Map<String, String> _still(
    Map<SolidSize, double> sizes,
    CadVec3 position,
    CadVec3 rotation,
    List<LoftSection> sections,
    Coil? coil,
    CadVec3 lean,
  ) {
    if (formulas.isEmpty) return formulas;
    final now = _numbersOf(
      sizes,
      position,
      rotation,
      sections,
      coil,
      kind == SolidKind.extrusion ? lean : null,
    );
    return {
      for (final MapEntry(:key, :value) in formulas.entries)
        if ((numbers[key], now[key]) case (final double a, final double b)
            when (a - b).abs() < 1e-9)
          key: value,
    };
  }

  static const _degree = math.pi / 180;

  static const _placeNames = {
    'x',
    'y',
    'z',
    'rotationX',
    'rotationY',
    'rotationZ',
  };

  /// With [lean] for an extrusion only.
  static Map<String, double> _numbersOf(
    Map<SolidSize, double> sizes,
    CadVec3 position,
    CadVec3 rotation,
    List<LoftSection> sections,
    Coil? coil,
    CadVec3? lean,
  ) => {
    for (final MapEntry(key: size, :value) in sizes.entries)
      size.name: size.isAngle ? value / _degree : value,
    for (final (i, s) in sections.indexed) 'section$i': s.height,
    ...?coil?._numbers,
    if (lean != null) ...{
      'slant': math.atan(CadVec3(lean.x, lean.y).length) / _degree,
      if (lean.x != 0 || lean.y != 0)
        'slantDirection': math.atan2(lean.y, lean.x) / _degree,
    },
    'x': position.x,
    'y': position.y,
    'z': position.z,
    'rotationX': rotation.x / _degree,
    'rotationY': rotation.y / _degree,
    'rotationZ': rotation.z / _degree,
  };

  /// All that sets its size and place, as the user sees it: angles are in
  /// degrees.
  Map<String, double> get numbers => _numbersOf(
    sizes,
    position,
    rotation,
    sections,
    coil,
    kind == SolidKind.extrusion ? lean : null,
  );

  /// This with another one of its [numbers].
  SolidFeature withNumber(String name, double value) {
    final p = position, r = rotation, angle = value * _degree;
    return switch (name) {
      'x' => copyWith(position: CadVec3(value, p.y, p.z)),
      'y' => copyWith(position: CadVec3(p.x, value, p.z)),
      'z' => copyWith(position: CadVec3(p.x, p.y, value)),
      'rotationX' => copyWith(rotation: CadVec3(angle, r.y, r.z)),
      'rotationY' => copyWith(rotation: CadVec3(r.x, angle, r.z)),
      'rotationZ' => copyWith(rotation: CadVec3(r.x, r.y, angle)),
      'slant' => () {
        if (!(value >= 0 && value < 90)) {
          throw const SolidException(
            'The slant must be from 0 to less than 90 degrees.',
          );
        }
        final d = math.atan2(lean.y, lean.x), far = math.tan(angle);
        return copyWith(lean: CadVec3(far * math.cos(d), far * math.sin(d)));
      }(),
      'slantDirection' => copyWith(
        lean:
            CadVec3(math.cos(angle), math.sin(angle)) *
            CadVec3(lean.x, lean.y).length,
      ),
      _ when name.startsWith('coil') => copyWith(
        coil: coil!._withNumber(name, value),
      ),
      _ when name.startsWith('section') => copyWith(
        sections: [
          for (final (i, s) in sections.indexed)
            if (name == 'section$i') (outline: s.outline, height: value) else s,
        ],
      ),
      _ => () {
        final size = SolidSize.values.byName(name);
        // One of the extras takes the place of another.
        final extras = kind.extras.contains(size)
            ? kind.extras
            : const <SolidSize>{};
        return copyWith(
          sizes: {
            for (final MapEntry(:key, :value) in sizes.entries)
              if (!extras.contains(key)) key: value,
            size: size.isAngle ? angle : value,
          },
        );
      }(),
    };
  }

  /// This with one of its [numbers] calculated from [formula] from now on. A
  /// plain number takes its formula away. Throws a [FormulaException] when
  /// that can't be.
  SolidFeature withFormula(String name, String formula, Parameters names) {
    final next = withNumber(name, names.evaluate(formula));
    return next.copyWith(
      formulas: Formula.isNumber(formula)
          ? ({...next.formulas}..remove(name))
          : {...next.formulas, name: formula},
    );
  }

  /// All formulas in it, also those of its sketch and its parts.
  Iterable<String> get allFormulas => [
    ...formulas.values,
    ...?sketch?.formulas,
    for (final p in parts) ...p.allFormulas,
  ];

  /// This with every number that has a formula calculated again. Those that
  /// can't be calculated stay as they are. Throws a [SolidException] when a
  /// sketch can't be solved. Call [fitted] on it, as after any change.
  SolidFeature recalculated(Parameters names) {
    var f = this;
    for (final MapEntry(key: name, value: formula) in formulas.entries) {
      final double value;
      try {
        value = names.evaluate(formula);
      } on FormulaException {
        continue;
      }
      // The face it is on says where it is.
      final placed = face != null && !face!.lost && _placeNames.contains(name);
      if (!placed && !sameSize(numbers[name], value)) {
        f = f.withFormula(name, formula, names);
      }
    }
    if (sketch case final old?) {
      final Sketch now;
      try {
        now = old.recalculated(names);
      } on SketchException catch (e) {
        throw SolidException(e.message);
      }
      if (!identical(now, old)) f = f.withSketch(now);
    }
    final next = [for (final p in parts) p.recalculated(names)];
    return next.indexed.every((e) => identical(e.$2, parts[e.$1]))
        ? f
        : f.copyWith(parts: next);
  }

  /// This with [change] made to every formula in it.
  SolidFeature withFormulas(String Function(String) change) =>
      allFormulas.isEmpty
      ? this
      : _with(sketch: sketch?.withFormulas(change), face: face).copyWith(
          parts: [for (final p in parts) p.withFormulas(change)],
          formulas: {
            for (final MapEntry(:key, :value) in formulas.entries)
              key: change(value),
          },
        );

  /// This without any formula.
  SolidFeature withoutFormulas() => allFormulas.isEmpty
      ? this
      : _with(sketch: sketch?.scaled(1, formulas: false), face: face).copyWith(
          parts: [for (final p in parts) p.withoutFormulas()],
          formulas: const {},
        );

  /// This with another [problem], or none.
  SolidFeature withProblem(String? problem) => problem == this.problem
      ? this
      : SolidFeature(
          kind: kind,
          sizes: sizes,
          outline: outline,
          holes: holes,
          others: others,
          sketch: sketch,
          face: face,
          pulled: pulled,
          through: through,
          lean: lean,
          axis: axis,
          path: path,
          pathClosed: pathClosed,
          rail: rail,
          coil: coil,
          sections: sections,
          smooth: smooth,
          upright: upright,
          position: position,
          rotation: rotation,
          parts: parts,
          edges: edges,
          name: name,
          suppressed: suppressed,
          problem: problem,
          formulas: formulas,
        );

  /// Everything needed to rebuild it, for `jsonEncode`.
  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'sizes': {for (final e in sizes.entries) e.key.name: e.value},
    if (kind == SolidKind.loft)
      'sections': [
        for (final s in sections)
          {'outline': loopToJson(s.outline), 'height': s.height},
      ]
    else if (kind.hasOutline) ...{
      'outline': loopToJson(outline),
      'holes': [for (final h in holes) loopToJson(h)],
      if (others.isNotEmpty)
        'others': [
          for (final o in others)
            [
              for (final l in [o.outline, ...o.holes]) loopToJson(l),
            ],
        ],
      if (sketch case final s?) 'sketch': s.toJson(),
    },
    if (smooth) 'smooth': true,
    if (upright.$1 || upright.$2) 'upright': [upright.$1, upright.$2],
    if (face case final f?) 'face': f._toJson(),
    if (pulled) 'pulled': true,
    if (through) 'through': true,
    if (lean.x != 0 || lean.y != 0) 'lean': [lean.x, lean.y],
    if (kind == SolidKind.revolution)
      'axis': [axis.$1.x, axis.$1.y, axis.$2.x, axis.$2.y],
    if (kind == SolidKind.sweep) ...{
      'path': loopToJson(path),
      'pathClosed': pathClosed,
      'rail': ?rail?.toJson(),
      'coil': ?coil?._toJson(),
    },
    'position': _toList(position),
    'rotation': _toList(rotation),
    if (kind.hasParts) 'parts': [for (final p in parts) p.toJson()],
    if (kind.isBlend)
      'edges': [
        for (final e in edges)
          [
            ..._toList(e.middle),
            e.index,
            e.count,
            if (e.side case final s?) ..._toList(s),
          ],
      ],
    if (name.isNotEmpty) 'name': name,
    if (suppressed) 'suppressed': true,
    'problem': ?problem,
    if (formulas.isNotEmpty) 'formulas': formulas,
  };

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything
  /// else.
  factory SolidFeature.fromJson(Object? json) {
    try {
      final m = json as Map<String, Object?>;
      final kind = SolidKind.values.byName(m['kind'] as String);
      final sizes = m['sizes'] as Map<String, Object?>;
      final hasOne = kind.hasOutline && kind != SolidKind.loft;
      final axis = switch (m['axis']) {
        final List<Object?> a => [for (final v in a) (v as num).toDouble()],
        _ => const [0.0, 0.0, 0.0, 1.0],
      };
      return SolidFeature(
        kind: kind,
        sizes: {
          for (final s in kind.sizes)
            // Extrusions were saved without a taper at first.
            s: ((sizes[s.name] ?? (s == SolidSize.taper ? 0 : null)) as num)
                .toDouble(),
          for (final s in kind.extras)
            if (sizes[s.name] case final num v) s: v.toDouble(),
        },
        outline: hasOne ? loopFromJson(m['outline']) : const [],
        holes: [
          if (hasOne)
            for (final h in m['holes'] as List) loopFromJson(h),
        ],
        others: [
          if (hasOne)
            for (final o in (m['others'] as List? ?? const []).cast<List>())
              (
                outline: loopFromJson(o.first),
                holes: [for (final h in o.skip(1)) loopFromJson(h)],
              ),
        ],
        sketch: hasOne && m['sketch'] != null
            ? Sketch.fromJson(m['sketch'])
            : null,
        face: m['face'] == null || m['sketch'] == null && m['pulled'] != true
            ? null
            : FaceMark._fromJson(m['face']! as Map<String, Object?>),
        pulled: m['pulled'] == true,
        through: m['through'] == true,
        path: kind == SolidKind.sweep ? loopFromJson(m['path']) : const [],
        pathClosed: kind == SolidKind.sweep && m['pathClosed'] as bool,
        rail: m['rail'] == null ? null : BSpline.fromJson(m['rail']),
        coil: m['coil'] == null
            ? null
            : Coil._fromJson(m['coil']! as Map<String, Object?>),
        sections: [
          if (kind == SolidKind.loft)
            for (final s
                in (m['sections'] as List).cast<Map<String, Object?>>())
              (
                outline: loopFromJson(s['outline']),
                height: (s['height'] as num).toDouble(),
              ),
        ],
        smooth: m['smooth'] == true,
        upright: switch (m['upright']) {
          [final bool a, final bool b] => (a, b),
          _ => (false, false),
        },
        lean: switch (m['lean']) {
          [final num x, final num y] => CadVec3(x.toDouble(), y.toDouble()),
          _ => CadVec3.zero,
        },
        axis: (CadVec3(axis[0], axis[1]), CadVec3(axis[2], axis[3])),
        position: _fromList(m['position']),
        rotation: _fromList(m['rotation']),
        parts: [
          if (kind.hasParts)
            for (final p in m['parts'] as List) SolidFeature.fromJson(p),
        ],
        edges: [
          if (kind.isBlend)
            for (final e in m['edges'] as List)
              EdgeMark(
                _fromList(e),
                ((e as List)[3] as num).toInt(),
                (e[4] as num).toInt(),
                e.length > 5 ? _fromList(e.sublist(5)) : null,
              ),
        ],
        name: m['name'] as String? ?? '',
        suppressed: m['suppressed'] == true,
        problem: m['problem'] as String?,
        formulas: {...?(m['formulas'] as Map?)?.cast<String, String>()},
      );
    } on TypeError {
      throw const FormatException('The solid is damaged');
    } on StateError {
      throw const FormatException('The solid is damaged');
    } on ArgumentError {
      // An unknown name, or a list that is too short.
      throw const FormatException('The solid is damaged');
    }
  }

  static List<double> _toList(CadVec3 v) => [v.x, v.y, v.z];

  static CadVec3 _fromList(Object? json) {
    final l = [for (final v in json as List) (v as num).toDouble()];
    return CadVec3(l[0], l[1], l[2]);
  }
}
