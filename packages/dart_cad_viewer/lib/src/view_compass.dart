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
/// ends of the axes for the six sides, the ring between them for the four
/// corner views, and the middle to go back to the plan.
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
        // Round, as the corners are for the drawing behind.
        return ClipOval(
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

/// Where everything is, seen the way [camera] looks.
class _Layout {
  _Layout(this.camera, this.scale) {
    final back = camera.backAxis;
    ends = [
      for (final p in _Part.values)
        if (p.axis != null) p,
    ]..sort((a, b) => a.axis!.dot(back).compareTo(b.axis!.dot(back)));
  }

  final OrbitCamera camera;
  final double scale;

  /// The ends of the axes, the nearest to the viewer last.
  late final List<_Part> ends;

  double get size => 92 * scale;
  Offset get middle => Offset(size / 2, size / 2);
  double get ring => 41 * scale;
  double get ringWidth => 6 * scale;
  double get arm => 27 * scale;
  double get knob => 6.5 * scale;

  Offset endOf(_Part p) =>
      middle +
      Offset(p.axis!.dot(camera.rightAxis), -p.axis!.dot(camera.upAxis)) * arm;

  /// The angle on the screen, clockwise from the right, of the middle of a
  /// quarter of the ring. The ring lies flat in the view, so that it can be
  /// used from the side too: what is further away is at its top.
  double angleOf(_Part p) {
    final (east, north) = p.corner!;
    final c = math.cos(camera.yaw), s = math.sin(camera.yaw);
    final x = -s * east + c * north;
    final away = -(c * east + s * north);
    final up = camera.pitch < 0 ? -away : away;
    return -(math.atan2(up, x) + camera.roll);
  }

  Rect boundsOf(_Part p) {
    if (p == _Part.reset) return Rect.fromCircle(center: middle, radius: knob);
    if (p.axis != null) {
      return Rect.fromCircle(center: endOf(p), radius: knob);
    }
    return Rect.fromCircle(
      center: middle + Offset.fromDirection(angleOf(p), ring),
      radius: ringWidth,
    );
  }

  _Part? partAt(Offset at) {
    final d = at - middle;
    if (d.distance <= knob) return _Part.reset;
    for (final p in ends.reversed) {
      if ((at - endOf(p)).distance <= knob + 1.5 * scale) return p;
    }
    if ((d.distance - ring).abs() > ringWidth) return null;
    for (final p in _Part.values) {
      if (p.corner == null) continue;
      if (math.cos(d.direction - angleOf(p)) >= math.sqrt1_2 - 1e-9) return p;
    }
    return null;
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
    const span = math.pi / 2 - 0.14;
    for (final p in _Part.values) {
      if (p.corner == null) continue;
      canvas.drawArc(
        Rect.fromCircle(center: l.middle, radius: l.ring),
        l.angleOf(p) - span / 2,
        span,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = l.ringWidth
          ..color = p == over
              ? accent
              : foreground.withValues(alpha: p == current ? 0.7 : 0.25),
      );
    }
    for (final p in l.ends) {
      final at = l.endOf(p);
      final color = p == over ? accent : axisColors[p.axisIndex];
      if (p.isPositive) {
        canvas
          ..drawLine(
            l.middle,
            at,
            Paint()
              ..color = axisColors[p.axisIndex]
              ..strokeWidth = 2 * k,
          )
          ..drawCircle(at, l.knob, Paint()..color = color);
        _write(canvas, 'XYZ'[p.axisIndex], at, const Color(0xFFFFFFFF));
      } else {
        canvas
          ..drawCircle(
            at,
            l.knob - k,
            Paint()..color = p == over ? accent : background,
          )
          ..drawCircle(
            at,
            l.knob - k,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5 * k,
          );
      }
    }
    canvas
      ..drawCircle(l.middle, l.knob, Paint()..color = background)
      ..drawCircle(
        l.middle,
        l.knob,
        Paint()..color = over == _Part.reset ? accent : _faint,
      );
    const home = Icons.home;
    _write(
      canvas,
      String.fromCharCode(home.codePoint),
      l.middle,
      over == _Part.reset ? background : foreground,
      icon: home,
    );
  }

  Color get _faint => foreground.withValues(alpha: 0.2);

  void _write(
    Canvas canvas,
    String text,
    Offset at,
    Color color, {
    IconData? icon,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: (icon == null ? 9 : 11) * layout.scale,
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
