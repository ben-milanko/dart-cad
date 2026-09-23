import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'cad_painter.dart';
import 'cad_view_controller.dart';

/// Pan/zoom canvas for a drawing.
///
/// Mouse wheel and pinch zoom about the pointer, drag pans, double-tap zooms
/// to extents. Drawn from a cached [ui.Picture], so panning and zooming
/// don't re-walk the display list.
class CadView extends StatefulWidget {
  const CadView({super.key, required this.controller});

  final CadViewController controller;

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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      _c.attachViewport(size);
      return Listener(
        onPointerSignal: (e) {
          if (e is PointerScrollEvent) {
            _c.zoomAt(e.localPosition, math.exp(-e.scrollDelta.dy / 400));
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: _c.zoomExtents,
          onScaleStart: (d) {
            _lastFocal = d.localFocalPoint;
            _lastScale = 1;
          },
          onScaleUpdate: (d) {
            _c.panBy(d.localFocalPoint - _lastFocal);
            if (d.scale != _lastScale) {
              _c.zoomAt(d.localFocalPoint, d.scale / _lastScale);
            }
            _lastFocal = d.localFocalPoint;
            _lastScale = d.scale;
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
          ),
        ),
      );
    });
  }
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
  final count = d.modelSpace.length;
  return '${d.format.name.toUpperCase()} ${d.version} · '
      '$count model entities · ${d.layers.length} layers';
}
