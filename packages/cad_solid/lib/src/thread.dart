import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'frame.dart';
import 'solid.dart';
import 'surface.dart';

/// A metric thread, sizes in millimetres.
class ThreadSize {
  const ThreadSize(this.diameter, this.pitch, {this.coarse = false});

  /// Over the crests of a bolt that fits it.
  final double diameter;
  final double pitch;

  /// Whether it is the usual one for its [diameter], named without a pitch.
  final bool coarse;

  /// What it is called, such as M6 or M10x1.
  String get name =>
      coarse ? 'M${_short(diameter)}' : 'M${_short(diameter)}x${_short(pitch)}';

  /// The hole to drill before cutting it.
  double get drill => diameter - pitch;

  /// The usual ones of ISO 261, first those with a coarse pitch.
  static const metric = [
    ThreadSize(1.6, 0.35, coarse: true),
    ThreadSize(2, 0.4, coarse: true),
    ThreadSize(2.5, 0.45, coarse: true),
    ThreadSize(3, 0.5, coarse: true),
    ThreadSize(3.5, 0.6, coarse: true),
    ThreadSize(4, 0.7, coarse: true),
    ThreadSize(5, 0.8, coarse: true),
    ThreadSize(6, 1, coarse: true),
    ThreadSize(8, 1.25, coarse: true),
    ThreadSize(10, 1.5, coarse: true),
    ThreadSize(12, 1.75, coarse: true),
    ThreadSize(14, 2, coarse: true),
    ThreadSize(16, 2, coarse: true),
    ThreadSize(18, 2.5, coarse: true),
    ThreadSize(20, 2.5, coarse: true),
    ThreadSize(22, 2.5, coarse: true),
    ThreadSize(24, 3, coarse: true),
    ThreadSize(27, 3, coarse: true),
    ThreadSize(30, 3.5, coarse: true),
    ThreadSize(33, 3.5, coarse: true),
    ThreadSize(36, 4, coarse: true),
    ThreadSize(39, 4, coarse: true),
    ThreadSize(42, 4.5, coarse: true),
    ThreadSize(45, 4.5, coarse: true),
    ThreadSize(48, 5, coarse: true),
    ThreadSize(52, 5, coarse: true),
    ThreadSize(56, 5.5, coarse: true),
    ThreadSize(60, 5.5, coarse: true),
    ThreadSize(64, 6, coarse: true),
    ThreadSize(8, 1),
    ThreadSize(10, 1),
    ThreadSize(10, 1.25),
    ThreadSize(12, 1.25),
    ThreadSize(12, 1.5),
    ThreadSize(14, 1.5),
    ThreadSize(16, 1.5),
    ThreadSize(18, 1.5),
    ThreadSize(20, 1.5),
    ThreadSize(20, 2),
    ThreadSize(22, 1.5),
    ThreadSize(24, 2),
    ThreadSize(27, 2),
    ThreadSize(30, 2),
    ThreadSize(33, 2),
    ThreadSize(36, 3),
    ThreadSize(39, 3),
    ThreadSize(42, 3),
    ThreadSize(45, 3),
    ThreadSize(48, 3),
  ];

  /// The one with a coarse pitch that is [diameter] wide, and what a
  /// millimetre is there: a drawing can be in millimetres, inches, metres or
  /// centimetres. Null when there is none.
  static (ThreadSize, double)? coarseOf(double diameter) {
    for (final mm in const [1, 1 / 25.4, 0.001, 0.1]) {
      for (final t in metric) {
        if (t.coarse && (t.diameter * mm - diameter).abs() < 1e-3 * diameter) {
          return (t, mm.toDouble());
        }
      }
    }
    return null;
  }

  /// The one with these sizes in millimetres, or null.
  static ThreadSize? of(double diameter, double pitch) => metric
      .where(
        (t) =>
            (t.diameter - diameter).abs() < 1e-6 &&
            (t.pitch - pitch).abs() < 1e-6,
      )
      .firstOrNull;
}

String _short(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : '${double.parse('$v')}';

/// A round face that a thread can go on, from one of its ends.
class ThreadSeat {
  const ThreadSeat._(this.frame, this.radius, this.length, this.inside);

  /// A round hole through a sheet, [length] deep along the Z axis of [frame]
  /// from its origin.
  const ThreadSeat.hole(this.frame, {required this.radius, this.length = 0})
    : inside = true;

  /// The round face next to [rim] on [solid], from there on. Throws a
  /// [SolidException] when there is none.
  factory ThreadSeat.at(Solid solid, SolidEdge rim) {
    if (rim.curve case EllipseCurve(isCircle: true, :final center)) {
      for (final f in solid.faces) {
        final s = f.surface;
        if (s is! CylinderSurface || !f.uses.any((u) => u.edge == rim)) {
          continue;
        }
        final z = s.frame.z;
        // The other end, also where that is not square to the axis.
        var far = 0.0;
        for (final u in f.uses) {
          for (var i = 0; i <= 8; i++) {
            final h = (u.at(i / 8) - center).dot(z);
            if (h.abs() > far.abs()) far = h;
          }
        }
        final p = rim.middle;
        final x = (p - center).normalized(), up = far < 0 ? z * -1 : z;
        return ThreadSeat._(
          Frame3(center, x, up.cross(x), up),
          s.radius,
          far.abs(),
          f.normal(p).dot(x) < 0,
        );
      }
    }
    throw const SolidException(
      'A thread starts at a round edge of a hole or a bar.',
    );
  }

  /// Its Z axis goes along the axis, from the middle of the edge.
  final Frame3 frame;
  final double radius;
  final double length;

  /// Whether it is that of a hole.
  final bool inside;

  /// Whether a thread of this [diameter] and [pitch] can be cut here: in a
  /// hole drilled for it, or one drawn at the size of the thread itself, or
  /// on a bar of its size, a little less as those are turned.
  bool takes(double diameter, double pitch) {
    final d = 2 * radius, near = 1e-6 * d;
    return d >= diameter - (inside ? 1.3 : 0.25) * pitch - near &&
        d <= diameter + near;
  }

  /// The metric sizes it [takes] where [mm] is a millimetre, the likeliest
  /// first.
  List<ThreadSize> sizes(double mm) {
    final d = 2 * radius / mm;
    double off(ThreadSize t) =>
        (inside
            ? math.min((t.drill - d).abs(), (t.diameter - d).abs() + 1e-3)
            : (t.diameter - d).abs()) +
        (t.coarse ? 0 : 1e-2);
    return [
      for (final t in ThreadSize.metric)
        if (takes(t.diameter * mm, t.pitch * mm)) t,
    ]..sort((a, b) => off(a).compareTo(off(b)));
  }

  /// Where the thread winds over the face, for [length] from its start or
  /// all the way.
  List<CadVec3> line(double pitch, {double? length}) {
    final all = math.min(length ?? this.length, this.length);
    // Very many turns are drawn further apart.
    final turns = math.min(all / pitch, 100.0), n = (turns * 24).ceil();
    return [
      for (var i = 0; i <= n; i++)
        () {
          final a = 2 * math.pi * turns * i / n;
          return frame.at(
            radius * math.cos(a),
            radius * math.sin(a),
            all * i / n,
          );
        }(),
    ];
  }
}
