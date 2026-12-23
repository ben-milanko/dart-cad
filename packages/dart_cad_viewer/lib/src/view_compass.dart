import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera;
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'cad_density.dart';
import 'cad_scene_view.dart';

/// The colours of the X, Y and Z axes, wherever they are shown.
const axisColors = [Color(0xFFE5534B), Color(0xFF46A758), Color(0xFF3E8BFF)];

/// Marks what the pointer is on, and what the view turns about, against any
/// background.
const sceneHighlight = Color(0xFFFFB020);

/// Which way the drawing's axes point, with buttons to look along them: the
/// ends of the axes for the six sides, the ring on the ground around them for
/// the four corner views, and one beside it to go back to the plan.
class ViewCompass extends StatefulWidget {
  const ViewCompass({
    super.key,
    required this.scene,
    required this.onLook,
    required this.onReset,
    required this.nameOf,
    required this.resetName,
    this.darkBackground = true,
  });

  /// The turned view, or null while the plan shows.
  final CadSceneController? scene;

  /// To look from there.
  final ValueChanged<OrbitCamera> onLook;
  final VoidCallback onReset;

  /// What a view is called, for a tooltip.
  final String Function(OrbitCamera view) nameOf;
  final String resetName;

  /// Whether what is behind this is dark.
  final bool darkBackground;

  @override
  State<ViewCompass> createState() => _ViewCompassState();
}

class _ViewCompassState extends State<ViewCompass> {
  /// What the pointer is over.
  _Part? _over;

  void _hover(_Part? part) {
    if (part != _over) setState(() => _over = part);
  }

  void _press(_Part part) => switch (part.view) {
    null => widget.onReset(),
    final view => widget.onLook(view),
  };

  String _name(_Part part) => switch (part.view) {
    null => widget.resetName,
    final view => widget.nameOf(view),
  };

  @override
  Widget build(BuildContext context) {
    final scale = CadDensity.of(context).dense ? 1.0 : 1.5;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.scene]),
      builder: (context, _) {
        final scene = widget.scene;
        final layout = _Layout(scene?.camera ?? OrbitCamera.top, scale);
        final over = _over;
        // The corners are for the drawing behind.
        return ClipPath(
          clipper: _CompassShape(layout),
          child: Tooltip(
            message: over == null ? '' : _name(over),
            excludeFromSemantics: true,
            // Clear of what it is about.
            preferBelow: false,
            verticalOffset: layout.size / 2 + 2,
            child: MouseRegion(
              cursor: over == null
                  ? MouseCursor.defer
                  : SystemMouseCursors.click,
              onHover: (e) => _hover(layout.partAt(e.localPosition)),
              onExit: (_) => _hover(null),
              child: GestureDetector(
                onTapUp: (d) {
                  final part = layout.partAt(d.localPosition);
                  if (part != null) _press(part);
                },
                child: CustomPaint(
                  size: Size.square(layout.size),
                  painter: _CompassPainter(
                    layout: layout,
                    over: over,
                    current: scene == null
                        ? null
                        : _Part.values
                              .where((p) => p.view != null)
                              .where((p) => scene.looksFrom(p.view!))
                              .firstOrNull,
                    accent: sceneHighlight,
                    foreground: widget.darkBackground
                        ? const Color(0xFFFFFFFF)
                        : const Color(0xFF000000),
                    background: widget.darkBackground
                        ? const Color(0xFF1E2127)
                        : const Color(0xFFFFFFFF),
                    name: _name,
                    press: _press,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

enum _Part {
  reset,
  right(axis: CadVec3(1, 0)),
  left(axis: CadVec3(-1, 0)),
  back(axis: CadVec3(0, 1)),
  front(axis: CadVec3(0, -1)),
  top(axis: CadVec3.unitZ),
  bottom(axis: CadVec3(0, 0, -1)),
  northEast(corner: (1, 1)),
  northWest(corner: (-1, 1)),
  southWest(corner: (-1, -1)),
  southEast(corner: (1, -1));

  const _Part({this.axis, this.corner});

  /// Where the end of an axis is, from the middle.
  final CadVec3? axis;

  /// East and north, for a quarter of the ring.
  final (int, int)? corner;

  /// Which axis, counting from X, and whether this is the end it points to.
  int get axisIndex => (index - 1) ~/ 2;
  bool get isPositive => index.isOdd;

  OrbitCamera? get view => switch (this) {
    reset => null,
    right => CadSceneController.right,
    left => CadSceneController.left,
    back => CadSceneController.back,
    front => CadSceneController.front,
    top => CadSceneController.top,
    bottom => CadSceneController.bottom,
    northEast => CadSceneController.northEast,
    northWest => CadSceneController.northWest,
    southWest => CadSceneController.southWest,
    southEast => CadSceneController.southEast,
  };
}

/// The ring and the button beside it.
class _CompassShape extends CustomClipper<Path> {
  const _CompassShape(this.layout);

  final _Layout layout;

  @override
  Path getClip(Size size) => Path()
    ..addOval(Rect.fromCircle(center: layout.middle, radius: layout.size / 2))
    ..addOval(layout.boundsOf(_Part.reset).inflate(layout.scale))
    ..fillType = PathFillType.nonZero;

  @override
  bool shouldReclip(_CompassShape old) => old.layout.scale != layout.scale;
}

/// A piece of a quarter of the ring.
typedef _RingPiece = ({_Part part, Offset from, Offset to, double depth});

/// Where everything is, seen the way [camera] looks.
class _Layout {
  _Layout(this.camera, this.scale) {
    ends = [
      for (final p in _Part.values)
        if (p.axis != null) p,
    ]..sort((a, b) => depthOf(a).compareTo(depthOf(b)));
    // From the side a ring on the ground would be a line, and no use as a
    // button: it stays open a little.
    const least = 0.3;
    final down = camera.pitch < 0 ? -1.0 : 1.0;
    final open = camera.copyWith(
      pitch: down * math.max(camera.pitch.abs(), least),
    );
    const span = math.pi / 2 - 0.14;
    pieces = [
      for (final p in _Part.values)
        if (p.corner case (final east, final north)?)
          for (var i = 0; i < _steps; i++)
            _piece(
              open,
              p,
              math.atan2(north, east) + span * (i / _steps - 0.5),
              span / _steps,
            ),
    ];
  }

  static const _steps = 16;

  _RingPiece _piece(OrbitCamera open, _Part part, double a, double by) {
    CadVec3 on(double a) => CadVec3(math.cos(a), math.sin(a));
    Offset at(CadVec3 p) =>
        middle + Offset(p.dot(open.rightAxis), -p.dot(open.upAxis)) * ring;
    return (
      part: part,
      from: at(on(a)),
      to: at(on(a + by)),
      depth: on(a + by / 2).dot(open.backAxis),
    );
  }

  final OrbitCamera camera;
  final double scale;

  /// The ends of the axes, the nearest to the viewer last.
  late final List<_Part> ends;

  /// The ring, going round.
  late final List<_RingPiece> pieces;

  double get size => 92 * scale;
  Offset get middle => Offset(size / 2, size / 2);
  double get ring => 41 * scale;
  double get ringWidth => 6 * scale;
  double get arm => 27 * scale;
  double get knob => 6.5 * scale;

  /// Where the button to go back to the plan is.
  Offset get home => Offset(knob + scale, knob + scale);

  /// How near the end of an axis is to the viewer, from -1 to 1.
  double depthOf(_Part p) => p.axis!.dot(camera.backAxis);

  /// How much larger it is for being nearer.
  double nearness(_Part p) => 1 + 0.18 * depthOf(p);

  Offset endOf(_Part p) =>
      middle +
      Offset(p.axis!.dot(camera.rightAxis), -p.axis!.dot(camera.upAxis)) *
          (arm * nearness(p));

  Rect boundsOf(_Part p) {
    if (p == _Part.reset) return Rect.fromCircle(center: home, radius: knob);
    if (p.axis != null) {
      return Rect.fromCircle(center: endOf(p), radius: knob * nearness(p));
    }
    final own = pieces.where((r) => r.part == p).toList();
    return Rect.fromCircle(center: own[_steps ~/ 2].from, radius: ringWidth);
  }

  _Part? partAt(Offset at) {
    if ((at - home).distance <= knob + scale) return _Part.reset;
    for (final p in ends.reversed) {
      if ((at - endOf(p)).distance <= knob * nearness(p) + 1.5 * scale) {
        return p;
      }
    }
    _Part? best;
    var near = ringWidth;
    for (final r in pieces) {
      final d = (at - (r.from + r.to) / 2).distance;
      if (d <= near) (near, best) = (d, r.part);
    }
    return best;
  }
}

class _CompassPainter extends CustomPainter {
  _CompassPainter({
    required this.layout,
    required this.over,
    required this.current,
    required this.accent,
    required this.foreground,
    required this.background,
    required this.name,
    required this.press,
  });

  final _Layout layout;
  final _Part? over, current;
  final Color accent, foreground, background;
  final String Function(_Part) name;
  final void Function(_Part) press;

  @override
  void paint(Canvas canvas, Size size) {
    final l = layout, k = l.scale;
    canvas.drawCircle(
      l.middle,
      l.ring + l.ringWidth / 2,
      Paint()..color = background.withValues(alpha: over == null ? 0.4 : 0.8),
    );
    // From back to front: the far side of the ring, what is behind the
    // middle, what is before it, and the near side of the ring.
    _ring(canvas, near: false);
    for (final p in l.ends) {
      if (l.depthOf(p) < 0) _end(canvas, p);
    }
    canvas.drawCircle(l.middle, 2 * k, Paint()..color = foreground);
    for (final p in l.ends) {
      if (l.depthOf(p) >= 0) _end(canvas, p);
    }
    _ring(canvas, near: true);

    final home = over == _Part.reset;
    canvas
      ..drawCircle(l.home, l.knob, Paint()..color = background)
      ..drawCircle(
        l.home,
        l.knob,
        Paint()..color = home ? accent : foreground.withValues(alpha: 0.2),
      );
    const icon = Icons.home;
    _write(
      canvas,
      String.fromCharCode(icon.codePoint),
      l.home,
      home ? background : foreground,
      icon: icon,
    );
  }

  void _ring(Canvas canvas, {required bool near}) {
    final l = layout;
    // One path for each quarter, as see-through pieces would show where they
    // meet.
    final paths = <_Part, Path>{};
    _RingPiece? last;
    for (final r in l.pieces) {
      // From straight above none of it is further away.
      if (r.depth >= -0.05 != near) continue;
      final path = paths[r.part] ??= Path();
      if (last?.part != r.part || (last!.to - r.from).distance > 0.01) {
        path.moveTo(r.from.dx, r.from.dy);
      }
      path.lineTo(r.to.dx, r.to.dy);
      last = r;
    }
    for (final MapEntry(key: p, value: path) in paths.entries) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = l.ringWidth * (near ? 0.9 : 0.7)
          ..strokeJoin = StrokeJoin.round
          ..color = p == over
              ? accent
              : foreground.withValues(
                  alpha: (p == current ? 0.7 : 0.28) * (near ? 1 : 0.6),
                ),
      );
    }
  }

  /// The end [p] of an axis, dimmer and smaller the further away it is.
  void _end(Canvas canvas, _Part p) {
    final l = layout, k = l.scale * l.nearness(p);
    final at = l.endOf(p);
    final own = Color.lerp(
      axisColors[p.axisIndex],
      background,
      math.max(0, -0.45 * l.depthOf(p)),
    )!;
    final color = p == over ? accent : own;
    final radius = l.knob * l.nearness(p);
    if (p.isPositive) {
      canvas
        ..drawLine(
          l.middle,
          at,
          Paint()
            ..color = own
            ..strokeWidth = 2 * k,
        )
        ..drawCircle(at, radius, Paint()..color = color);
      _write(
        canvas,
        'XYZ'[p.axisIndex],
        at,
        const Color(0xFFFFFFFF),
        by: l.nearness(p),
      );
      return;
    }
    canvas
      ..drawCircle(
        at,
        radius - k,
        Paint()..color = p == over ? accent : background,
      )
      ..drawCircle(
        at,
        radius - k,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 * k,
      );
  }

  void _write(
    Canvas canvas,
    String text,
    Offset at,
    Color color, {
    IconData? icon,
    double by = 1,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: (icon == null ? 9 : 11) * layout.scale * by,
          height: 1,
          fontWeight: icon == null ? FontWeight.w700 : null,
          fontFamily: icon?.fontFamily,
          package: icon?.fontPackage,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p
      ..paint(canvas, at - p.size.center(Offset.zero))
      ..dispose();
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (size) => [
        for (final p in _Part.values)
          CustomPainterSemantics(
            rect: layout.boundsOf(p),
            properties: SemanticsProperties(
              label: name(p),
              button: true,
              textDirection: TextDirection.ltr,
              onTap: () => press(p),
            ),
          ),
      ];

  @override
  bool shouldRepaint(_CompassPainter old) => true;
}
