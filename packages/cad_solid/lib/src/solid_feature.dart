import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'profile.dart';
import 'solid.dart';
import 'solid_build.dart';

/// A number that sets the size of a [SolidFeature].
enum SolidSize { length, width, height, radius, topRadius, tube, angle }

/// The ways to make a solid, with the sizes each one takes.
enum SolidKind {
  box({SolidSize.length, SolidSize.width, SolidSize.height}),
  wedge({SolidSize.length, SolidSize.width, SolidSize.height}),
  cylinder({SolidSize.radius, SolidSize.height}),
  cone({SolidSize.radius, SolidSize.topRadius, SolidSize.height}),
  sphere({SolidSize.radius}),
  torus({SolidSize.radius, SolidSize.tube}),

  /// An outline moved up.
  extrusion({SolidSize.height}),

  /// An outline turned about a line in its plane.
  revolution({SolidSize.angle});

  const SolidKind(this.sizes);
  final Set<SolidSize> sizes;

  /// Whether it is made from an outline.
  bool get hasOutline => this == extrusion || this == revolution;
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
    this.position = CadVec3.zero,
    this.rotation = CadVec3.zero,
  });

  final SolidKind kind;

  /// One for each of [SolidKind.sizes]. Angles are in radians.
  final Map<SolidSize, double> sizes;

  /// For an extrusion or a revolution, in its own XY plane.
  final Loop outline;
  final List<Loop> holes;

  /// Two points on the line a revolution turns about.
  final (CadVec3, CadVec3) axis;

  /// Where its own origin goes.
  final CadVec3 position;

  /// Turns about X, then Y, then Z, in radians, before it is moved.
  final CadVec3 rotation;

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

  /// Throws a [SolidException] when it can't be made.
  Solid build() {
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
        frame: frame,
      ),
      SolidKind.revolution => revolve(
        outline,
        holes: holes,
        axisFrom: axis.$1,
        axisTo: axis.$2,
        angle: size(SolidSize.angle),
        frame: frame,
      ),
    };
  }

  /// Its volume, calculated exactly rather than from a mesh. Only right for
  /// one that [build] accepts.
  double get volume {
    double size(SolidSize s) => sizes[s] ?? 0;
    final l = size(SolidSize.length), w = size(SolidSize.width);
    final h = size(SolidSize.height), r = size(SolidSize.radius);

    /// [of] the outline less the holes, whichever way round they are drawn.
    double net(double Function(Loop) of) =>
        holes.fold(of(outline).abs(), (sum, h) => sum - of(h).abs());
    switch (kind) {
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
    }
  }

  SolidFeature copyWith({
    Map<SolidSize, double>? sizes,
    CadVec3? position,
    CadVec3? rotation,
  }) => SolidFeature(
    kind: kind,
    sizes: sizes ?? this.sizes,
    outline: outline,
    holes: holes,
    axis: axis,
    position: position ?? this.position,
    rotation: rotation ?? this.rotation,
  );

  /// Everything needed to rebuild it, for `jsonEncode`.
  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'sizes': {for (final e in sizes.entries) e.key.name: e.value},
    if (kind.hasOutline) ...{
      'outline': loopToJson(outline),
      'holes': [for (final h in holes) loopToJson(h)],
    },
    if (kind == SolidKind.revolution)
      'axis': [axis.$1.x, axis.$1.y, axis.$2.x, axis.$2.y],
    'position': _toList(position),
    'rotation': _toList(rotation),
  };

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything
  /// else.
  factory SolidFeature.fromJson(Object? json) {
    try {
      final m = json as Map<String, Object?>;
      final kind = SolidKind.values.byName(m['kind'] as String);
      final sizes = m['sizes'] as Map<String, Object?>;
      final axis = switch (m['axis']) {
        final List<Object?> a => [for (final v in a) (v as num).toDouble()],
        _ => const [0.0, 0.0, 0.0, 1.0],
      };
      return SolidFeature(
        kind: kind,
        sizes: {
          for (final s in kind.sizes) s: (sizes[s.name] as num).toDouble(),
        },
        outline: kind.hasOutline ? loopFromJson(m['outline']) : const [],
        holes: [
          if (kind.hasOutline)
            for (final h in m['holes'] as List) loopFromJson(h),
        ],
        axis: (CadVec3(axis[0], axis[1]), CadVec3(axis[2], axis[3])),
        position: _fromList(m['position']),
        rotation: _fromList(m['rotation']),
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
