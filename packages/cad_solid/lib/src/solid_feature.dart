import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'blend.dart';
import 'boolean.dart';
import 'frame.dart';
import 'profile.dart';
import 'solid.dart';
import 'solid_build.dart';
import 'solid_loft.dart';
import 'solid_mesh.dart';
import 'solid_sweep.dart';

/// A number that sets the size of a [SolidFeature].
enum SolidSize {
  length,
  width,
  height,
  radius,
  topRadius,
  tube,
  angle,

  /// How far back a chamfer cuts.
  distance,

  /// How far the sides of an extrusion lean in, as an angle.
  taper;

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

  /// Another solid with some of its edges rounded, or cut off flat.
  fillet({SolidSize.radius}),
  chamfer({SolidSize.distance});

  const SolidKind(this.sizes, [this.operation]);
  final Set<SolidSize> sizes;

  /// How [SolidFeature.parts] are combined, for a kind made from them.
  final SolidOperation? operation;

  /// Whether it changes the edges of a single one of [SolidFeature.parts].
  bool get isBlend => this == fillet || this == chamfer;

  /// Whether it is made from other solids.
  bool get hasParts => operation != null || isBlend;

  /// Whether it is made from an outline, or several for a loft.
  bool get hasOutline =>
      this == extrusion || this == revolution || this == sweep || this == loft;
}

/// An edge to round or cut off, in a way that finds it again after the solid
/// it is on has changed.
class EdgeMark {
  const EdgeMark(this.middle, this.index, this.count);

  factory EdgeMark.of(Solid solid, SolidEdge edge) => EdgeMark(
    edge.middle,
    solid.edges.toList().indexOf(edge),
    solid.edges.length,
  );

  /// Halfway along it.
  final CadVec3 middle;

  /// Its number among the solid's edges, and how many there were.
  final int index, count;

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
}

/// A solid described by its sizes and place, so that either can be changed
/// later. Immutable; [build] makes the solid.
class SolidFeature {
  const SolidFeature({
    required this.kind,
    required this.sizes,
    this.outline = const [],
    this.holes = const [],
    this.axis = (CadVec3.zero, const CadVec3(0, 1)),
    this.path = const [],
    this.pathClosed = false,
    this.sections = const [],
    this.position = CadVec3.zero,
    this.rotation = CadVec3.zero,
    this.parts = const [],
    this.edges = const [],
  });

  final SolidKind kind;

  /// One for each of [SolidKind.sizes]. Angles are in radians.
  final Map<SolidSize, double> sizes;

  /// For an extrusion or a revolution, in its own XY plane. For a sweep,
  /// what is seen looking back from the end of the path, its own Z axis up
  /// and the path through zero.
  final Loop outline;
  final List<Loop> holes;

  /// Two points on the line a revolution turns about.
  final (CadVec3, CadVec3) axis;

  /// What a sweep follows, in its own XY plane.
  final Loop path;
  final bool pathClosed;

  /// The outlines of a loft, from the lowest up. A single point makes a tip.
  final List<LoftSection> sections;

  /// Where its own origin goes.
  final CadVec3 position;

  /// Turns about X, then Y, then Z, in radians, before it is moved.
  final CadVec3 rotation;

  /// What it is made from, for a combination or a blend, placed in its own
  /// coordinates.
  final List<SolidFeature> parts;

  /// The edges of its part that a blend changes.
  final List<EdgeMark> edges;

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

  Solid _combined(SolidOperation operation) {
    if (parts.length < 2) {
      throw SolidException('Combining takes two solids or more');
    }
    final whole = parts
        .map((p) => p.build())
        .reduce((a, b) => combineSolids(a, b, operation));
    if (whole.isEmpty) {
      throw SolidException('Nothing would be left of the solids');
    }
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
      SolidKind.extrusion => extrude(
        outline,
        size(SolidSize.height),
        holes: holes,
        taper: size(SolidSize.taper),
        frame: frame,
      ),
      SolidKind.sweep => _sweep(),
      SolidKind.loft => loft(sections, frame: frame),
      SolidKind.revolution => revolve(
        outline,
        holes: holes,
        axisFrom: axis.$1,
        axisTo: axis.$2,
        angle: size(SolidSize.angle),
        frame: frame,
      ),
      SolidKind.union ||
      SolidKind.subtraction ||
      SolidKind.intersection => _combined(kind.operation!),
      SolidKind.fillet || SolidKind.chamfer => () {
        final part = parts.single.build();
        final found = {for (final e in edges) e.find(part)};
        return _placed(
          kind == SolidKind.fillet
              ? filletEdges(part, found, size(SolidSize.radius))
              : chamferEdges(part, found, size(SolidSize.distance)),
        );
      }(),
    };
  }

  Solid _sweep() {
    final own = frame;
    final way = outlinePath(path, closed: pathClosed, frame: own);
    // Throws when there is no path.
    final z = sweepFrame(way).z;
    return sweep(outline, way, holes: holes, side: own.z.cross(z));
  }

  /// [parts] with this combination's own place added to theirs, as they are
  /// without it.
  List<SolidFeature> separate() {
    final own = frame;
    return [for (final p in parts) p.moved(own)];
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
    Loop loop(Loop l) => [
      for (final v in l) CadPolylineVertex(v.x * by, v.y * by, bulge: v.bulge),
    ];
    return SolidFeature(
      kind: kind,
      sizes: {
        for (final MapEntry(:key, :value) in sizes.entries)
          key: key.isAngle ? value : value * by,
      },
      outline: loop(outline),
      holes: [for (final h in holes) loop(h)],
      axis: (axis.$1 * by, axis.$2 * by),
      path: loop(path),
      pathClosed: pathClosed,
      sections: [
        for (final s in sections)
          (outline: loop(s.outline), height: s.height * by),
      ],
      position: position * by,
      rotation: rotation,
      parts: [for (final p in parts) p.scaled(by)],
      edges: [for (final e in edges) EdgeMark(e.middle * by, e.index, e.count)],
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

  /// Whether [volume] is calculated exactly, or measured on a fine mesh, a
  /// few parts in 100,000 off, as it is for one made from others.
  bool get isVolumeExact =>
      !kind.hasParts &&
      kind != SolidKind.sweep &&
      kind != SolidKind.loft &&
      (sizes[SolidSize.taper] ?? 0) == 0;

  static final _measured = Expando<Object>();

  /// Its volume. Only right for one that [build] accepts.
  double get volume {
    double size(SolidSize s) => sizes[s] ?? 0;
    final l = size(SolidSize.length), w = size(SolidSize.width);
    final h = size(SolidSize.height), r = size(SolidSize.radius);

    /// [of] the outline less the holes, whichever way round they are drawn.
    double net(double Function(Loop) of) =>
        holes.fold(of(outline).abs(), (sum, h) => sum - of(h).abs());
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
      case SolidKind.sweep ||
          SolidKind.loft ||
          SolidKind.union ||
          SolidKind.subtraction ||
          SolidKind.intersection ||
          SolidKind.fillet ||
          SolidKind.chamfer:
        throw StateError('$kind is measured');
    }
  }

  SolidFeature copyWith({
    Map<SolidSize, double>? sizes,
    CadVec3? position,
    CadVec3? rotation,
    List<SolidFeature>? parts,
    List<LoftSection>? sections,
  }) => SolidFeature(
    kind: kind,
    sizes: sizes ?? this.sizes,
    outline: outline,
    holes: holes,
    axis: axis,
    path: path,
    pathClosed: pathClosed,
    sections: sections ?? this.sections,
    position: position ?? this.position,
    rotation: rotation ?? this.rotation,
    parts: parts ?? this.parts,
    edges: edges,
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
    },
    if (kind == SolidKind.revolution)
      'axis': [axis.$1.x, axis.$1.y, axis.$2.x, axis.$2.y],
    if (kind == SolidKind.sweep) ...{
      'path': loopToJson(path),
      'pathClosed': pathClosed,
    },
    'position': _toList(position),
    'rotation': _toList(rotation),
    if (kind.hasParts) 'parts': [for (final p in parts) p.toJson()],
    if (kind.isBlend)
      'edges': [
        for (final e in edges) [..._toList(e.middle), e.index, e.count],
      ],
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
        },
        outline: hasOne ? loopFromJson(m['outline']) : const [],
        holes: [
          if (hasOne)
            for (final h in m['holes'] as List) loopFromJson(h),
        ],
        path: kind == SolidKind.sweep ? loopFromJson(m['path']) : const [],
        pathClosed: kind == SolidKind.sweep && m['pathClosed'] as bool,
        sections: [
          if (kind == SolidKind.loft)
            for (final s
                in (m['sections'] as List).cast<Map<String, Object?>>())
              (
                outline: loopFromJson(s['outline']),
                height: (s['height'] as num).toDouble(),
              ),
        ],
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
              ),
        ],
      );
    } on TypeError {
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
