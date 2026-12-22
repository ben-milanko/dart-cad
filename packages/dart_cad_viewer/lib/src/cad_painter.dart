import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:flutter/painting.dart';

import 'cad_view.dart' show CadView;

/// Adds a polyline to [path] at `(wcs - origin) * scale + shift`, Y down.
///
/// [arcs] go in as conics, which are exact and which the GPU splits for the
/// size they are shown at, so a curve stays smooth however far in the
/// picture is zoomed, and a small one costs fewer verbs than its points.
void addCadPath(
  Path path,
  Float64List xy,
  bool closed,
  List<CadArcSpan>? arcs,
  Offset origin, {
  double scale = 1,
  Offset shift = Offset.zero,
}) {
  final ox = origin.dx, oy = origin.dy, sx = shift.dx, sy = shift.dy;
  path.moveTo((xy[0] - ox) * scale + sx, (oy - xy[1]) * scale + sy);
  var i = 2;
  void linesTo(int end) {
    for (; i + 1 < end; i += 2) {
      path.lineTo((xy[i] - ox) * scale + sx, (oy - xy[i + 1]) * scale + sy);
    }
  }

  for (final a in arcs ?? const <CadArcSpan>[]) {
    linesTo((a.first + 1) * 2);
    // At most an eighth of a turn each.
    final n = math.max(1, (a.sweep.abs() / (math.pi / 4) - 1e-9).ceil());
    final half = a.sweep / n / 2;
    final w = math.cos(half);
    final cx = a.cx - ox, cy = oy - a.cy;
    for (var k = 0; k < n; k++) {
      // The control point is where the end tangents meet.
      final t = a.t0 + half * (2 * k + 1), e = a.t0 + half * (2 * k + 2);
      final ct = math.cos(t) / w, st = math.sin(t) / w;
      final ce = math.cos(e), se = math.sin(e);
      path.conicTo(
        (cx + a.ux * ct + a.vx * st) * scale + sx,
        (cy - a.uy * ct - a.vy * st) * scale + sy,
        (cx + a.ux * ce + a.vx * se) * scale + sx,
        (cy - a.uy * ce - a.vy * se) * scale + sy,
        w,
      );
    }
    i = (a.first + a.count + 1) * 2;
  }
  linesTo(xy.length);
  if (closed) path.close();
}

/// Records a display list into a [ui.Picture] in a local, Y-down frame:
/// `local = (wcs.x - origin.x, -(wcs.y - origin.y))`.
///
/// Subtracting [origin] keeps real-world coordinates (UTM/MGA eastings in
/// the millions) within float32 precision on the GPU.
class CadPictureRecorder {
  CadPictureRecorder({
    required this.displayList,
    required this.origin,
    required this.isLayerVisible,
    required this.foreground,
    this.fontFamily,
    this.showLineweights = true,
    this.pixelsPerUnit,
    this.colorOverride,
    this.hairlineWidth = 0,
    this.devicePixelRatio = 1,
  });

  /// Device pixels per logical pixel of the screen the picture is for
  /// (see [maxGlyphDevicePixels]).
  final double devicePixelRatio;

  /// Width (in drawing units) of lines with no lineweight; 0 is one
  /// device pixel. Highlights pass a few pixels' worth.
  final double hairlineWidth;

  /// Draws everything in this colour (selection highlights, previews).
  final Color? colorOverride;

  final CadDisplayList displayList;
  final Offset origin;
  final bool Function(String layer) isLayerVisible;

  /// Colour used for ACI 7.
  final Color foreground;

  /// Font for all text; null uses the platform default. SHX and drawing
  /// fonts aren't mapped yet.
  final String? fontFamily;

  /// Draws lines at their lineweight when the display list knows its
  /// units per millimetre; otherwise every line is a hairline.
  final bool showLineweights;

  /// Screen pixels per drawing unit the picture will be shown at. Lines
  /// that would come out thinner than a pixel are drawn as hairlines, so
  /// weighted lines never look fainter than unweighted ones.
  final double? pixelsPerUnit;

  /// Stroke width in drawing units for a lineweight (hundredths of a mm);
  /// 0 is a hairline.
  double _width(int lineweight) {
    final perMm = displayList.unitsPerMm;
    if (!showLineweights || perMm == null || lineweight <= 0) {
      return hairlineWidth;
    }
    final w = lineweight / 100 * perMm;
    final ppu = pixelsPerUnit;
    if (ppu != null && w * ppu < 1) return 0;
    return w;
  }

  static const _layoutFontSize = 100.0;

  /// Cap height as a fraction of font size for the fallback font.
  static const _capHeight = 0.7;

  ui.Picture record() {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = hairlineWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Batch consecutive strokes of one colour and width into one path.
    Path? batch;
    int? batchColor;
    var batchWidth = 0.0;
    void flush() {
      if (batch != null) {
        canvas.drawPath(
          batch!,
          stroke
            ..color = _color(batchColor!)
            ..strokeWidth = batchWidth,
        );
        batch = null;
        batchColor = null;
      }
    }

    void start(int color, double width) {
      if (batchColor != color || batchWidth != width) {
        flush();
        batch = Path();
        batchColor = color;
        batchWidth = width;
      }
    }

    final points = <Offset>[];
    void draw(List<CadPrimitive> primitives) {
      for (final p in primitives) {
        if (p is! CadClipGroup && !isLayerVisible(p.layer)) continue;
        switch (p) {
          case CadClipGroup():
            flush();
            final clip = Path();
            final c = p.clip;
            clip.moveTo(c[0] - origin.dx, -(c[1] - origin.dy));
            for (var i = 2; i + 1 < c.length; i += 2) {
              clip.lineTo(c[i] - origin.dx, -(c[i + 1] - origin.dy));
            }
            clip.close();
            canvas.save();
            canvas.clipPath(clip);
            draw(p.children);
            flush();
            canvas.restore();
          case CadStroke():
            if (p.length == 1) {
              flush();
              points
                ..clear()
                ..add(_pt(p.points[0], p.points[1]));
              canvas.drawPoints(
                ui.PointMode.points,
                points,
                stroke
                  ..color = _color(p.color)
                  ..strokeWidth = _width(p.lineweight),
              );
              continue;
            }
            start(p.color, _width(p.lineweight));
            addCadPath(batch!, p.points, p.closed, p.arcs, origin);
          case CadSegments():
            start(p.color, _width(p.lineweight));
            final xy = p.points;
            for (var i = 0; i + 3 < xy.length; i += 4) {
              batch!.moveTo(xy[i] - origin.dx, -(xy[i + 1] - origin.dy));
              batch!.lineTo(xy[i + 2] - origin.dx, -(xy[i + 3] - origin.dy));
            }
          case CadFill():
            flush();
            final path = Path()..fillType = PathFillType.evenOdd;
            for (var i = 0; i < p.rings.length; i++) {
              addCadPath(path, p.rings[i], true, p.arcs?[i], origin);
            }
            canvas.drawPath(path, fill..color = _color(p.color));
          case CadTextRun():
            flush();
            _drawText(canvas, p);
        }
      }
    }

    draw(displayList.primitives);
    flush();
    return rec.endRecording();
  }

  Offset _pt(double x, double y) => Offset(x - origin.dx, -(y - origin.dy));

  Color _color(int c) {
    if (colorOverride case final o?) {
      return c & translucentBit != 0 || c == foregroundTranslucent
          ? o.withAlpha(0x40)
          : o;
    }
    if (c == foregroundColor) return foreground;
    if (c == foregroundTranslucent) return foreground.withAlpha(0x40);
    if (c & translucentBit != 0) {
      return Color(0x40000000 | (c & 0xFFFFFF));
    }
    return Color(0xFF000000 | c);
  }

  /// Text drawn smaller than this on screen (pixels) is left out: it
  /// can't be read, and each size is another glyph rasterisation.
  static const minTextPixels = 0.5;

  /// Glyphs bigger than this many device pixels are left out. Impeller
  /// rasterises glyphs at their on-screen size into a texture atlas, and a
  /// few huge glyphs overflow the device's texture limit, which fails the
  /// atlas for the whole frame (every label in the app goes blank). Text
  /// this big fills most of a phone screen per letter.
  static const maxGlyphDevicePixels = 1024.0;

  void _drawText(Canvas canvas, CadTextRun t) {
    if (t.height <= 0 || !t.height.isFinite) return;
    final ppu = pixelsPerUnit;
    if (ppu != null) {
      // The picture is shown at up to twice ppu (see CadView's zoom
      // buckets).
      final px = t.height * ppu;
      final widest = px * 2 * devicePixelRatio * math.max(1.0, t.widthFactor);
      if (px * 2 < minTextPixels || widest > maxGlyphDevicePixels) return;
    }
    // Lay out at a fixed size and scale, so tiny or huge drawing units
    // don't hit font-size limits.
    final k = t.height / (_capHeight * _layoutFontSize);
    final maxWidth = t.wrapWidth > 0 ? t.wrapWidth / k : double.infinity;
    final painter = _layout(t, maxWidth);
    final baseline = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    var sx = k * t.widthFactor;
    if (t.fitWidth > 0 && painter.width > 0) sx = t.fitWidth / painter.width;
    final w = painter.width;
    final dx = switch (t.anchorX) {
      CadTextAnchorX.left => 0.0,
      CadTextAnchorX.center => -w / 2,
      CadTextAnchorX.right => -w,
    };
    // Vertical anchors are relative to the first line for single-line text
    // and to the whole block for MTEXT.
    final capTop = baseline - _capHeight * _layoutFontSize;
    final dy = switch (t.anchorY) {
      CadTextAnchorY.baseline => -baseline,
      CadTextAnchorY.bottom =>
        t.wrapWidth > 0 || t.text.contains('\n') ? -painter.height : -baseline,
      CadTextAnchorY.middle =>
        t.wrapWidth > 0 || t.text.contains('\n')
            ? -painter.height / 2
            : -(capTop + baseline) / 2,
      CadTextAnchorY.top => -capTop,
    };
    canvas.save();
    canvas.translate(t.x - origin.dx, -(t.y - origin.dy));
    canvas.rotate(-t.rotation);
    if (t.oblique != 0) {
      canvas.transform(
        Float64List.fromList([
          1, 0, 0, 0, //
          -math.tan(t.oblique), 1, 0, 0,
          0, 0, 1, 0,
          0, 0, 0, 1,
        ]),
      );
    }
    canvas.scale(sx, k);
    painter.paint(canvas, Offset(dx, dy));
    canvas.restore();
  }

  /// Laid-out text, shared across recordings: re-recording after an edit,
  /// a layer toggle or a lineweight zoom step reuses every layout, and
  /// sheets repeat the same strings (DGN often stores text a character
  /// at a time). Paragraphs are immutable once laid out, and a picture
  /// keeps what it drew alive, so evicting is safe.
  static final _layouts =
      <(String, int, String?, CadTextAnchorX, double), TextPainter>{};
  static const _maxLayouts = 50000;

  /// Number of cached text layouts (for tests).
  static int get cachedLayouts => _layouts.length;

  /// Drops every cached text layout.
  static void clearLayoutCache() {
    for (final p in _layouts.values) {
      p.dispose();
    }
    _layouts.clear();
  }

  TextPainter _layout(CadTextRun t, double maxWidth) {
    final color = _color(t.color);
    final key = (t.text, color.toARGB32(), fontFamily, t.anchorX, maxWidth);
    final hit = _layouts.remove(key);
    if (hit != null) {
      _layouts[key] = hit; // most recently used last
      return hit;
    }
    final painter = TextPainter(
      text: TextSpan(
        text: t.text,
        style: TextStyle(
          color: color,
          fontFamily: fontFamily ?? CadView.defaultFontFamily,
          fontSize: _layoutFontSize,
          height: 1.25,
        ),
      ),
      textAlign: switch (t.anchorX) {
        CadTextAnchorX.left => TextAlign.left,
        CadTextAnchorX.center => TextAlign.center,
        CadTextAnchorX.right => TextAlign.right,
      },
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    _layouts[key] = painter;
    if (_layouts.length > _maxLayouts) {
      final oldest = _layouts.keys.first;
      _layouts.remove(oldest)!.dispose();
    }
    return painter;
  }
}
