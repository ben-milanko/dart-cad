import 'dart:math' as math;
import 'dart:ui';

import 'package:cad_model/cad_model.dart';

import 'cad_hold.dart';
import 'cad_lens.dart';
import 'view_compass.dart' show axisColors, sceneHighlight;

/// What dragging a [CadHandle] does.
enum CadHandleKind { move, slide, turn, size }

/// One of the handles on the selection while the drawing is turned in space.
class CadHandle {
  const CadHandle(this.kind, [this.axis = 0]);

  final CadHandleKind kind;

  /// 0, 1 or 2 for X, Y or Z: along it for [CadHandleKind.move], round it for
  /// [CadHandleKind.turn] and square to it for [CadHandleKind.slide].
  final int axis;

  static const axes = [CadVec3(1, 0), CadVec3(0, 1), CadVec3.unitZ];

  CadVec3 get direction => axes[axis];

  @override
  bool operator ==(Object other) =>
      other is CadHandle && other.kind == kind && other.axis == axis;

  @override
  int get hashCode => Object.hash(kind, axis);
}

/// The handles round [at]: an arrow along each axis, a square between each
/// two, an arc round each and a square on its own that scales. They are as
/// large on the screen however far away the drawing is.
class CadHandles {
  CadHandles(this.lens, this.at, {this.kinds = all, this.arm = 84}) {
    final view = toViewer;
    // Across the view, where nothing looks shorter than it is.
    final across = view
        .cross(view.z.abs() < 0.9 ? CadVec3.unitZ : const CadVec3(1, 0))
        .normalized();
    final step = 1 / math.max(lens.scale, 1e-12);
    final px = (lens.project(at + across * step) - center).distance;
    _unit = arm * step / math.max(px, 1e-6);
  }

  static const all = {...CadHandleKind.values};

  final CadLens lens;
  final CadVec3 at;
  final Set<CadHandleKind> kinds;

  /// Pixels from the middle to the tip of an arrow.
  final double arm;

  /// [arm] in the drawing.
  late final double _unit;

  late final Offset center = lens.project(at);
  late final CadVec3 toViewer = lens.ray(center).$2;

  CadVec3 _along(int axis, double by) => CadHandle.axes[axis] * (by * _unit);

  /// Every handle that can be used from where the drawing is seen: not an
  /// arrow seen from its tip, nor what lies in a plane seen from its edge.
  late final List<CadHandle> shown = [
    for (final kind in CadHandleKind.values)
      if (kinds.contains(kind))
        if (kind == CadHandleKind.size)
          const CadHandle(CadHandleKind.size)
        else
          for (var i = 0; i < 3; i++)
            if (_usable(kind, CadHandle.axes[i].dot(toViewer).abs()))
              CadHandle(kind, i),
  ];

  static bool _usable(CadHandleKind kind, double towards) =>
      kind == CadHandleKind.move ? towards < 0.98 : towards > 0.12;

  /// The outline of [h] on the screen: the line of an arrow or an arc, or
  /// the corners of a square.
  List<Offset> shape(CadHandle h) {
    final j = (h.axis + 1) % 3, k = (h.axis + 2) % 3;
    Offset on(double u, double v) =>
        lens.project(at + _along(j, u) + _along(k, v));
    switch (h.kind) {
      case CadHandleKind.move:
        return [
          lens.project(at + _along(h.axis, 0.18)),
          lens.project(at + _along(h.axis, 1)),
        ];
      case CadHandleKind.slide:
        return [on(0.3, 0.3), on(0.5, 0.3), on(0.5, 0.5), on(0.3, 0.5)];
      case CadHandleKind.turn:
        // All the way round when there is nothing else.
        final whole = kinds.length == 1;
        final from = whole ? 0.0 : 15.0, to = whole ? 360.0 : 75.0;
        return [
          for (var n = 0; n <= 24; n++)
            () {
              final a = (from + (to - from) * n / 24) * math.pi / 180;
              return on(0.85 * math.cos(a), 0.85 * math.sin(a));
            }(),
        ];
      case CadHandleKind.size:
        final c = sizeAt;
        const r = 4.5;
        return [
          c + const Offset(-r, -r),
          c + const Offset(r, -r),
          c + const Offset(r, r),
          c + const Offset(-r, r),
        ];
    }
  }

  /// Where the handle that scales is: away from the arrows.
  late final Offset sizeAt = () {
    var sum = Offset.zero;
    for (var i = 0; i < 3; i++) {
      sum += lens.project(at + _along(i, 1)) - center;
    }
    final d = sum.distance;
    final away = d < arm * 0.2 ? const Offset(-0.7, 0.7) : -sum / d;
    return center + away * (arm * 0.65);
  }();

  /// The handle within [reach] pixels of [p].
  CadHandle? hit(Offset p, double reach) {
    CadHandle? best;
    var near = reach;
    for (final h in shown) {
      final s = shape(h);
      final double d;
      switch (h.kind) {
        case CadHandleKind.move || CadHandleKind.turn:
          d = [
            for (var i = 0; i + 1 < s.length; i++) _toLine(p, s[i], s[i + 1]),
          ].reduce(math.min);
        case CadHandleKind.slide || CadHandleKind.size:
          d = (Path()..addPolygon(s, true)).contains(p)
              ? 0
              : [for (var i = 0; i < 4; i++) _toLine(p, s[i], s[(i + 1) % 4])]
                    .reduce(math.min);
      }
      if (d <= near) {
        near = d;
        best = h;
      }
    }
    return best;
  }

  static double _toLine(Offset p, Offset a, Offset b) {
    final d = b - a, l = d.distanceSquared;
    final t = l == 0
        ? 0.0
        : (((p - a).dx * d.dx + (p - a).dy * d.dy) / l).clamp(0.0, 1.0);
    return (p - a - d * t).distance;
  }

  /// What the pointer is kept to while [h] is dragged.
  CadHold hold(CadHandle h) => switch (h.kind) {
    CadHandleKind.move => CadLineHold(at, h.direction),
    CadHandleKind.slide || CadHandleKind.turn => CadPlaneHold(at, h.direction),
    CadHandleKind.size => CadPlaneHold(at, toViewer),
  };

  void paint(Canvas canvas, {CadHandle? over, required bool dark}) {
    final plain = dark ? const Color(0xFFE6E6E6) : const Color(0xFF303030);
    for (final h in shown) {
      final s = shape(h);
      final isOver = h == over;
      final color = isOver
          ? sceneHighlight
          : h.kind == CadHandleKind.size
          ? plain
          : axisColors[h.axis];
      final line = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = isOver ? 3 : 2;
      // Sets it off from a selection of much the same colour.
      final behind = Paint()
        ..color = (dark ? const Color(0xFF14171C) : const Color(0xFFFFFFFF))
            .withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 5;
      switch (h.kind) {
        case CadHandleKind.move:
          final d = s[1] - s[0];
          if (d.distance < 1) continue;
          final u = d / d.distance, v = Offset(-u.dy, u.dx);
          final tip = Path()
            ..addPolygon([
              s[1] + u * 2,
              s[1] - u * 10 + v * 5,
              s[1] - u * 10 - v * 5,
            ], true);
          canvas
            ..drawLine(s[0], s[1] - u * 9, behind)
            ..drawPath(tip, behind)
            ..drawLine(s[0], s[1] - u * 9, line)
            ..drawPath(tip, Paint()..color = color);
        case CadHandleKind.turn:
          final arc = Path()..addPolygon(s, false);
          canvas
            ..drawPath(arc, behind)
            ..drawPath(arc, line);
        case CadHandleKind.slide:
          final p = Path()..addPolygon(s, true);
          canvas
            ..drawPath(
              p,
              Paint()..color = color.withValues(alpha: isOver ? 0.7 : 0.35),
            )
            ..drawPath(p, line..strokeWidth = 1);
        case CadHandleKind.size:
          canvas
            ..drawLine(
              center,
              sizeAt,
              Paint()
                ..color = color.withValues(alpha: 0.6)
                ..strokeWidth = 1,
            )
            ..drawPath(Path()..addPolygon(s, true), behind)
            ..drawPath(Path()..addPolygon(s, true), Paint()..color = color);
      }
    }
  }
}
