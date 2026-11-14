import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'cad_painter.dart';
import 'cad_view_controller.dart';

/// Pan/zoom canvas for a drawing.
///
/// Mouse wheel and pinch zoom about the pointer; drag pans (also with the
/// middle or right mouse button); double-tap zooms to extents. With
/// [CadTool.zoomWindow] a drag zooms to the box; with [CadTool.measure]
/// taps measure between two points, snapping to vertices.
///
/// Keys (when focused): F or Home zooms to extents, + and - zoom, arrows
/// pan, M measures, Z zooms to a window, Escape cancels.
///
/// Drawn from a cached [ui.Picture], so panning and zooming don't re-walk
/// the display list.
class CadView extends StatefulWidget {
  const CadView({
    super.key,
    required this.controller,
    this.accentColor = const Color(0xFFFF9800),
    this.autofocus = true,
  });

  final CadViewController controller;

  /// Colour of the measure line, snap marker and zoom box.
  final Color accentColor;

  final bool autofocus;

  @override
  State<CadView> createState() => _CadViewState();
}

class _CadViewState extends State<CadView> {
  ui.Picture? _picture;
  int _pictureVersion = -1;

  /// Zoom bucket (power of two of the view scale) the picture was recorded
  /// for; weighted lines are re-recorded when it changes so none drops
  /// below a pixel.
  int? _pictureZoom;
  Offset _origin = Offset.zero;
  Offset _lastFocal = Offset.zero;
  double _lastScale = 1;

  /// Zoom-window box being dragged, in screen space.
  final _box = ValueNotifier<Rect?>(null);
  Offset? _boxStart;
  Offset? _downAt;

  CadViewController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
  }

  @override
  void didUpdateWidget(CadView old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      _pictureVersion = -1;
    }
  }

  @override
  void dispose() {
    _c.removeListener(_changed);
    _picture?.dispose();
    _box.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  ui.Picture _ensurePicture() {
    final weighted = _c.showLineweights && _c.displayList.unitsPerMm != null;
    final zoom = weighted && _c.scale > 0
        ? (math.log(_c.scale) / math.ln2).floor()
        : null;
    if (_picture == null ||
        _pictureVersion != _c.contentVersion ||
        _pictureZoom != zoom) {
      _picture?.dispose();
      final b = _c.displayList.robustBounds();
      _origin = b.isEmpty
          ? Offset.zero
          : Offset((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
      _picture = CadPictureRecorder(
        displayList: _c.displayList,
        origin: _origin,
        isLayerVisible: _c.isLayerVisible,
        foreground: _c.darkBackground
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF000000),
        showLineweights: _c.showLineweights,
        pixelsPerUnit: zoom == null ? null : math.pow(2, zoom).toDouble(),
      ).record();
      _pictureVersion = _c.contentVersion;
      _pictureZoom = zoom;
    }
    return _picture!;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final keys = HardwareKeyboard.instance;
    if (keys.isMetaPressed || keys.isControlPressed || keys.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final step = _c.viewportSize.shortestSide / 8;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.keyF || k == LogicalKeyboardKey.home) {
      _c.zoomExtents();
    } else if (k == LogicalKeyboardKey.equal ||
        k == LogicalKeyboardKey.add ||
        k == LogicalKeyboardKey.numpadAdd) {
      _c.zoomBy(1.25);
    } else if (k == LogicalKeyboardKey.minus ||
        k == LogicalKeyboardKey.numpadSubtract) {
      _c.zoomBy(0.8);
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      _c.panBy(Offset(step, 0));
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _c.panBy(Offset(-step, 0));
    } else if (k == LogicalKeyboardKey.arrowUp) {
      _c.panBy(Offset(0, step));
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _c.panBy(Offset(0, -step));
    } else if (k == LogicalKeyboardKey.keyM && e is KeyDownEvent) {
      _c.tool = _c.tool == CadTool.measure ? CadTool.pan : CadTool.measure;
    } else if (k == LogicalKeyboardKey.keyZ && e is KeyDownEvent) {
      _c.tool = _c.tool == CadTool.zoomWindow
          ? CadTool.pan
          : CadTool.zoomWindow;
    } else if (k == LogicalKeyboardKey.escape) {
      _box.value = null;
      _boxStart = null;
      _c.cancel();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final tool = _c.tool;
    return Focus(
      autofocus: widget.autofocus,
      onKeyEvent: _onKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          _c.attachViewport(size);
          return MouseRegion(
            cursor: tool == CadTool.pan
                ? SystemMouseCursors.basic
                : SystemMouseCursors.precise,
            onHover: (e) => _c.hover(e.localPosition),
            onExit: (_) => _c.hover(null),
            child: Listener(
              onPointerDown: (e) {
                Focus.of(context).requestFocus();
                _downAt = e.localPosition;
              },
              onPointerSignal: (e) {
                if (e is PointerScrollEvent) {
                  _c.zoomAt(e.localPosition, math.exp(-e.scrollDelta.dy / 400));
                }
              },
              onPointerMove: (e) {
                // Middle/right drag pans whatever the tool (CAD habit).
                if (e.kind == PointerDeviceKind.mouse &&
                    e.buttons & (kMiddleMouseButton | kSecondaryMouseButton) !=
                        0) {
                  _c.panBy(e.delta);
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onDoubleTap: tool == CadTool.pan ? _c.zoomExtents : null,
                onTapDown: (d) =>
                    _c.snapRadius = d.kind == PointerDeviceKind.touch ? 24 : 10,
                onTapUp: tool == CadTool.measure
                    ? (d) {
                        _c.hover(d.localPosition);
                        _c.measureTap(d.localPosition);
                      }
                    : null,
                onScaleStart: (d) {
                  _lastFocal = d.localFocalPoint;
                  _lastScale = 1;
                  if (tool == CadTool.zoomWindow && d.pointerCount == 1) {
                    // The gesture starts after the drag slop; the box
                    // starts where the pointer went down.
                    _boxStart = _downAt ?? d.localFocalPoint;
                  }
                },
                onScaleUpdate: (d) {
                  final start = _boxStart;
                  if (start != null && d.pointerCount == 1) {
                    _box.value = Rect.fromPoints(start, d.localFocalPoint);
                    _c.hover(d.localFocalPoint);
                    return;
                  }
                  _boxStart = null;
                  _box.value = null;
                  _c.panBy(d.localFocalPoint - _lastFocal);
                  if (d.scale != _lastScale) {
                    _c.zoomAt(d.localFocalPoint, d.scale / _lastScale);
                  }
                  _lastFocal = d.localFocalPoint;
                  _lastScale = d.scale;
                },
                onScaleEnd: (_) {
                  final box = _box.value;
                  _boxStart = null;
                  _box.value = null;
                  if (box != null) {
                    _c.zoomToRect(box);
                    _c.tool = CadTool.pan;
                  }
                },
                child: CustomPaint(
                  size: size,
                  painter: _Painter(
                    picture: _ensurePicture(),
                    origin: _origin,
                    center: _c.center,
                    scale: _c.scale,
                    background: _c.darkBackground
                        ? const Color(0xFF1E2127)
                        : const Color(0xFFFFFFFF),
                  ),
                  foregroundPainter: _OverlayPainter(
                    controller: _c,
                    box: _box,
                    accent: widget.accentColor,
                    dark: _c.darkBackground,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Measure line, snap marker and zoom box, repainted on pointer moves
/// without re-recording the drawing.
class _OverlayPainter extends CustomPainter {
  _OverlayPainter({
    required this.controller,
    required this.box,
    required this.accent,
    required this.dark,
  }) : super(repaint: Listenable.merge([controller, controller.pointer, box]));

  final CadViewController controller;
  final ValueNotifier<Rect?> box;
  final Color accent;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = controller;
    final line = Paint()
      ..color = accent
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final b = box.value;
    if (b != null) {
      canvas.drawRect(b, Paint()..color = accent.withValues(alpha: 0.12));
      canvas.drawRect(b, line);
    }

    if (c.tool != CadTool.measure) return;
    final pointer = c.pointer.value;
    final snap = pointer?.snap;
    if (snap != null) {
      final p = c.toScreen(snap);
      canvas.drawRect(Rect.fromCenter(center: p, width: 10, height: 10), line);
    }

    final from = c.measureFrom;
    final done = c.measurement;
    CadMeasurement? m;
    if (from != null && pointer != null) {
      m = CadMeasurement(from, pointer.point);
    } else if (done != null) {
      m = done;
    }
    if (m == null) {
      if (from != null) _dot(canvas, c.toScreen(from));
      return;
    }
    final a = c.toScreen(m.from), z = c.toScreen(m.to);
    canvas.drawLine(a, z, line);
    _dot(canvas, a);
    _dot(canvas, z);
    _label(
      canvas,
      size,
      Offset.lerp(a, z, 0.5)!,
      '${c.formatLength(m.distance)}  ·  ${m.angleDegrees.toStringAsFixed(1)}°',
    );
  }

  void _dot(Canvas canvas, Offset p) =>
      canvas.drawCircle(p, 3.5, Paint()..color = accent);

  void _label(Canvas canvas, Size size, Offset at, String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: dark ? const Color(0xFF1E2127) : const Color(0xFFFFFFFF),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    const pad = EdgeInsets.symmetric(horizontal: 8, vertical: 4);
    var r = Rect.fromCenter(
      center: at - const Offset(0, 18),
      width: tp.width + pad.horizontal,
      height: tp.height + pad.vertical,
    );
    // Keep it on screen.
    final dx = r.left < 4
        ? 4 - r.left
        : (r.right > size.width - 4 ? size.width - 4 - r.right : 0.0);
    final dy = r.top < 4
        ? 4 - r.top
        : (r.bottom > size.height - 4 ? size.height - 4 - r.bottom : 0.0);
    r = r.shift(Offset(dx, dy));
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()..color = accent,
    );
    tp.paint(canvas, r.topLeft + Offset(pad.left, pad.top));
    tp.dispose();
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.controller != controller ||
      old.accent != accent ||
      old.dark != dark ||
      old.box != box;
}

class _Painter extends CustomPainter {
  _Painter({
    required this.picture,
    required this.origin,
    required this.center,
    required this.scale,
    required this.background,
  });

  final ui.Picture picture;
  final Offset origin;
  final Offset center;
  final double scale;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(origin.dx - center.dx, center.dy - origin.dy);
    canvas.drawPicture(picture);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.picture != picture ||
      old.center != center ||
      old.scale != scale ||
      old.background != background;
}

/// Human-readable summary of a drawing, for status bars.
String describeDrawing(CadDrawing d) {
  final format = switch (d.format) {
    CadFormat.dwg => 'DWG',
    CadFormat.dgnV7 => 'DGN V7',
    CadFormat.dgnV8 => 'DGN V8',
    CadFormat.unknown => 'Unknown',
  };
  final version = d.format == CadFormat.dwg
      ? ' ${dwgReleaseName(d.version)}'
      : '';
  return '$format$version';
}

/// AutoCAD release for a DWG version string (`AC1032` → `2018`).
String dwgReleaseName(String version) => switch (version) {
  'AC1012' => 'R13',
  'AC1014' => 'R14',
  'AC1015' => '2000',
  'AC1018' => '2004',
  'AC1021' => '2007',
  'AC1024' => '2010',
  'AC1027' => '2013',
  'AC1032' => '2018',
  _ => version,
};
