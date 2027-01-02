import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart' show CadOpacity;
import 'package:flutter/painting.dart';

import 'cad_text_layout.dart';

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
    this.background,
    this.fontFamily,
    this.showLineweights = true,
    double? unitsPerMm,
    this.pixelsPerUnit,
    this.colorOverride,
    this.hairlineWidth = 0,
    this.devicePixelRatio = 1,
    this.images = const {},
  }) : unitsPerMm = unitsPerMm ?? displayList.unitsPerMm;

  /// Drawing units per millimetre of paper, for lineweights; the display
  /// list's own unless it is seen through a viewport.
  final double? unitsPerMm;

  /// Pictures for the display list's [CadRaster]s, by their file. Null
  /// draws nothing (still being decoded); a file not listed shows its name.
  final Map<String, ui.Image?> images;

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

  /// Colour of the paper, which masks are filled with; null leaves them out.
  final Color? background;

  /// Font for all text; null uses the drawing's fonts where the platform
  /// has them or something like them (see [resolveCadFont]).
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
    final perMm = unitsPerMm;
    if (!showLineweights || perMm == null || lineweight <= 0) {
      return hairlineWidth;
    }
    final w = lineweight / 100 * perMm;
    final ppu = pixelsPerUnit;
    if (ppu != null && w * ppu < 1) return 0;
    return w;
  }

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

    // Batch consecutive strokes of one colour and width: straight 2-point
    // segments go through drawRawPoints(PointMode.lines) in a single engine
    // call instead of building huge Paths verb by verb.
    Path? batch;
    var segCoords = Float32List(256);
    var segLen = 0;
    int? batchColor;
    var batchOpacity = CadOpacity.opaque;
    var batchWidth = 0.0;
    var batchPaint = foreground;
    void flushSegs() {
      if (segLen == 0) return;
      canvas.drawRawPoints(
        ui.PointMode.lines,
        Float32List.sublistView(segCoords, 0, segLen),
        stroke
          ..color = batchPaint
          ..strokeWidth = batchWidth,
      );
      segLen = 0;
    }

    void flush() {
      if (segLen != 0) {
        flushSegs();
        batchColor = null;
      }
      if (batch != null) {
        canvas.drawPath(
          batch!,
          stroke
            ..color = batchPaint
            ..strokeWidth = batchWidth,
        );
        batch = null;
        batchColor = null;
      }
    }

    void startPath(CadPrimitive p, double width) {
      final color = p.color;
      if (segLen != 0) {
        flushSegs();
        batchColor = null;
      }
      if (batch == null ||
          batchColor != color ||
          batchOpacity != p.opacity ||
          batchWidth != width) {
        flush();
        batch = Path();
        batchColor = color;
        batchOpacity = p.opacity;
        batchPaint = _color(color, p.opacity);
        batchWidth = width;
      }
    }

    void startSegs(CadPrimitive p, double width, int moreFloats) {
      final color = p.color;
      if (batch != null) flush();
      if (batchColor != color ||
          batchOpacity != p.opacity ||
          batchWidth != width) {
        flushSegs();
        batchColor = color;
        batchOpacity = p.opacity;
        batchPaint = _color(color, p.opacity);
        batchWidth = width;
      }
      final need = segLen + moreFloats;
      if (need > segCoords.length) {
        var cap = segCoords.length * 2;
        while (cap < need) {
          cap *= 2;
        }
        segCoords = Float32List(cap)..setRange(0, segLen, segCoords);
      }
    }

    void text(CadTextRun t) => _drawText(canvas, t, flush, (ink, matrix) {
      final width = _width(t.lineweight);
      if (segLen != 0) {
        flushSegs();
        batchColor = null;
      }
      if (batch == null || batchPaint != ink.color || batchWidth != width) {
        flush();
        batch = Path();
        batchPaint = ink.color;
        batchWidth = width;
      }
      // Not a colour that [startPath] or [startSegs] would add to.
      batchColor = null;
      batch!.addPath(ink.path, Offset.zero, matrix4: matrix);
    });

    final points = <Offset>[];
    final ox = origin.dx, oy = origin.dy;
    final layerShownCache = <String, bool>{};
    bool layerShown(String layer) =>
        layerShownCache[layer] ??= isLayerVisible(layer);
    void draw(List<CadPrimitive> primitives) {
      for (final p in primitives) {
        if (p is! CadClipGroup && !p.isShown(layerShown)) continue;
        switch (p) {
          case CadClipGroup():
            flush();
            final clip = Path();
            final c = p.clip;
            clip.moveTo(c[0] - ox, oy - c[1]);
            for (var i = 2; i + 1 < c.length; i += 2) {
              clip.lineTo(c[i] - ox, oy - c[i + 1]);
            }
            clip.close();
            canvas.save();
            canvas.clipPath(clip);
            draw(p.children);
            flush();
            canvas.restore();
          case CadStroke():
            final xy = p.points;
            if (xy.length == 2) {
              flush();
              points
                ..clear()
                ..add(Offset(xy[0] - ox, oy - xy[1]));
              canvas.drawPoints(
                ui.PointMode.points,
                points,
                stroke
                  ..color = _color(p.color, p.opacity)
                  ..strokeWidth = _width(p.lineweight),
              );
              continue;
            }
            if (xy.length == 4 && p.arcs == null && !p.closed) {
              startSegs(p, _width(p.lineweight), 4);
              final s = segCoords;
              s[segLen] = xy[0] - ox;
              s[segLen + 1] = oy - xy[1];
              s[segLen + 2] = xy[2] - ox;
              s[segLen + 3] = oy - xy[3];
              segLen += 4;
            } else {
              startPath(p, _width(p.lineweight));
              addCadPath(batch!, xy, p.closed, p.arcs, origin);
            }
          case CadSegments():
            final xy = p.points;
            final n = xy.length & ~3;
            if (n == 0) continue;
            startSegs(p, _width(p.lineweight), n);
            final s = segCoords;
            var dst = segLen;
            for (var i = 0; i < n; i += 4) {
              s[dst] = xy[i] - ox;
              s[dst + 1] = oy - xy[i + 1];
              s[dst + 2] = xy[i + 2] - ox;
              s[dst + 3] = oy - xy[i + 3];
              dst += 4;
            }
            segLen = dst;
          case CadFill():
            // Highlights and previews show the frame of a mask alone.
            if (p.color == backgroundColor &&
                (background == null || colorOverride != null)) {
              continue;
            }
            final ppu = pixelsPerUnit;
            if (p.isBand && ppu != null && p.thickness * ppu < 1) {
              startPath(p, hairlineWidth);
              for (final (i, r) in p.rings.indexed) {
                addCadPath(batch!, r, true, p.arcs?[i], origin);
              }
              continue;
            }
            flush();
            final path = Path()..fillType = PathFillType.evenOdd;
            for (var i = 0; i < p.rings.length; i++) {
              addCadPath(path, p.rings[i], true, p.arcs?[i], origin);
            }
            canvas.drawPath(path, fill..color = _color(p.color, p.opacity));
          case CadTextRun():
            text(p);
          case CadRaster():
            // Highlights and previews show the frame alone.
            if (colorOverride != null) continue;
            flush();
            if (!images.containsKey(p.file)) {
              if (p.name case final name?) text(name);
            } else if (images[p.file] case final image?) {
              _drawImage(canvas, p, image);
            }
        }
      }
    }

    draw(displayList.primitives);
    flush();
    return rec.endRecording();
  }

  void _drawImage(Canvas canvas, CadRaster p, ui.Image image) {
    final o = p.outline;
    final clip = Path()..moveTo(o[0] - origin.dx, -(o[1] - origin.dy));
    for (var i = 2; i + 1 < o.length; i += 2) {
      clip.lineTo(o[i] - origin.dx, -(o[i + 1] - origin.dy));
    }
    clip.close();
    final w = image.width, h = image.height;
    final (ax, ay) = p.across;
    final (ux, uy) = p.up;
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(
        0,
        0,
        0,
        (1 - p.fade.clamp(0, 100) / 100) * p.opacity / CadOpacity.opaque,
      );
    if (p.brightness != 50 || p.contrast != 50) {
      // 50 is as the file has it, 0 and 100 are black and white, or flat
      // grey and twice the contrast. AutoCAD's exact curve isn't published.
      final c = p.contrast / 50;
      final b = 128 - 128 * c + (p.brightness - 50) / 50 * 255;
      paint.colorFilter = ColorFilter.matrix([
        c, 0, 0, 0, b, //
        0, c, 0, 0, b,
        0, 0, c, 0, b,
        0, 0, 0, 1, 0,
      ]);
    }
    canvas.save();
    canvas.clipPath(clip);
    // From pixels, whose rows run down from the top left corner.
    canvas.transform(
      Float64List.fromList([
        ax / w, -ay / w, 0, 0, //
        -ux / h, uy / h, 0, 0,
        0, 0, 1, 0,
        p.x + ux - origin.dx, -(p.y + uy - origin.dy), 0, 1,
      ]),
    );
    canvas.drawImage(image, Offset.zero, paint);
    canvas.restore();
  }

  Color _color(int c, [int opacity = CadOpacity.opaque]) {
    final color = _solid(c);
    // Highlights stay as clear as they are for anything else.
    if (opacity >= CadOpacity.opaque || colorOverride != null) return color;
    return color.withValues(alpha: color.a * opacity / CadOpacity.opaque);
  }

  Color _solid(int c) {
    if (colorOverride case final o?) {
      // The colours that aren't RGB are negative, with every bit set.
      return c >= 0 && c & translucentBit != 0 || c == foregroundTranslucent
          ? o.withAlpha(0x40)
          : o;
    }
    if (c == foregroundColor) return foreground;
    if (c == backgroundColor) return background ?? const Color(0x00000000);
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

  /// Draws [t], after [flush] when anything goes straight on the canvas.
  /// Its lines in SHX fonts go to [ink], with a matrix to the picture.
  void _drawText(
    Canvas canvas,
    CadTextRun t,
    void Function() flush,
    void Function(CadTextInk ink, Float64List matrix) ink,
  ) {
    if (t.height <= 0 || !t.height.isFinite) return;
    final ppu = pixelsPerUnit;
    var glyphs = true;
    if (ppu != null) {
      // The picture is shown at up to twice ppu (see CadView's zoom
      // buckets).
      final (tallest, broadest) = t.maxScale;
      final px = t.height * ppu * tallest;
      final widest =
          t.height *
          ppu *
          2 *
          devicePixelRatio *
          math.max(tallest, broadest * t.widthFactor);
      glyphs = widest <= maxGlyphDevicePixels;
      if (px * 2 < minTextPixels || !glyphs && !t.hasStrokes) return;
    }
    // Lay out at a fixed size and scale, so tiny or huge drawing units
    // don't hit font-size limits.
    final k = t.height / CadTextLayout.capHeight;
    final layout = _layout(t, k);
    final (sx, dx, dy) = _place(t, layout, k);
    final c = math.cos(t.rotation), s = math.sin(t.rotation);
    final slant = math.tan(t.oblique);
    // Scaled, slanted, turned, then moved to its place.
    final ux = c * sx, uy = -s * sx;
    final vx = (s - c * slant) * k, vy = (c + s * slant) * k;
    final matrix = Float64List(16)
      ..[0] = ux
      ..[1] = uy
      ..[4] = vx
      ..[5] = vy
      ..[10] = 1
      ..[12] = t.x - origin.dx + ux * dx + vx * dy
      ..[13] = -(t.y - origin.dy) + uy * dx + vy * dy
      ..[15] = 1;
    if (glyphs && layout.hasGlyphs) {
      flush();
      canvas.save();
      canvas.transform(matrix);
      layout.paint(canvas, Offset.zero);
      canvas.restore();
    }
    for (final i in layout.ink) {
      ink(i, matrix);
    }
  }

  /// Horizontal scale and top-left corner of [layout], which holds [t] at
  /// 1/[k] of its size, relative to the text's anchor.
  static (double, double, double) _place(
    CadTextRun t,
    CadTextLayout layout,
    double k,
  ) {
    final baseline = layout.baseline;
    var sx = k * t.widthFactor * layout.widthFactor;
    final w = layout.width;
    if (t.fitWidth > 0 && w > 0) sx = t.fitWidth / w;
    if (t.maxWidth > 0 && w * sx > t.maxWidth) {
      sx *= math.max(CadTextRun.minCondense, t.maxWidth / (w * sx));
    }
    final dx = switch (t.anchorX) {
      CadTextAnchorX.left => 0.0,
      CadTextAnchorX.center => -w / 2,
      CadTextAnchorX.right => -w,
    };
    // Vertical anchors are relative to the first line for single-line text
    // and to the whole block for MTEXT.
    final block = t.wrapWidth > 0 || t.text.contains('\n');
    final dy = switch (t.anchorY) {
      CadTextAnchorY.baseline => -baseline,
      CadTextAnchorY.bottom => block ? -layout.height : -baseline,
      CadTextAnchorY.middle =>
        block ? -layout.height / 2 : -(layout.capTop + baseline) / 2,
      CadTextAnchorY.top => -layout.capTop,
    };
    return (sx, dx, dy);
  }

  /// Corners of the box [t] is drawn in, in drawing coordinates, going
  /// round from its top left. Lays the text out, so this is for a few runs.
  /// With [capBox], measure from the baseline to the capitals instead of
  /// including the font's line spacing. Use for single-line labels only.
  static List<Offset> textCorners(
    CadTextRun t, {
    String? fontFamily,
    bool capBox = false,
  }) {
    if (!(t.height > 0) || !t.height.isFinite) return const [];
    final k = t.height / CadTextLayout.capHeight;
    final layout = CadTextLayout(
      t,
      maxWidth: t.wrapWidth > 0
          ? t.wrapWidth / (k * t.widthFactor)
          : double.infinity,
      fontFamily: fontFamily,
      resolveColor: (_) => const Color(0xFF000000),
    );
    final (sx, dx, top) = _place(t, layout, k);
    final dy = top + (capBox ? layout.capTop : 0);
    final w = layout.width;
    final h = capBox ? layout.baseline - layout.capTop : layout.height;
    layout.dispose();
    final cos = math.cos(t.rotation), sin = math.sin(t.rotation);
    final slant = math.tan(t.oblique);
    return [
      for (final (x, y) in [
        (dx, dy),
        (dx + w, dy),
        (dx + w, dy + h),
        (dx, dy + h),
      ])
        () {
          final v = -y * k, u = x * sx + v * slant;
          return Offset(t.x + u * cos - v * sin, t.y + u * sin + v * cos);
        }(),
    ];
  }

  /// Laid-out text, shared across recordings: re-recording after an edit,
  /// a layer toggle or a lineweight zoom step reuses every layout, and
  /// sheets repeat the same strings (DGN often stores text a character
  /// at a time). Paragraphs are immutable once laid out, and a picture
  /// keeps what it drew alive, so evicting is safe.
  static final _layouts = <Object, CadTextLayout>{};
  static const _maxLayouts = 50000;

  /// Number of cached text layouts (for tests).
  static int get cachedLayouts => _layouts.length;

  /// Changes when what was recorded may have been in other fonts than there
  /// are now.
  static int get fontsVersion => _fontsVersion;
  static int _fontsVersion = 0;

  /// Drops every cached text layout.
  static void clearLayoutCache() {
    for (final l in _layouts.values) {
      l.dispose();
    }
    _layouts.clear();
    CadTextLayout.forgetFonts();
    _fontsVersion++;
  }

  CadTextLayout _layout(CadTextRun t, double k) {
    final color = _color(t.color, t.opacity);
    final paragraphs = t.paragraphs;
    final maxWidth = t.wrapWidth > 0
        ? t.wrapWidth / (k * t.widthFactor)
        : double.infinity;
    final Object key = (
      t.text,
      color.toARGB32(),
      fontFamily ?? CadTextLayout.fontKey(t.font),
      fontFamily == null ? t.strokeFace(CadTextFormat.plain) : null,
      t.anchorX,
      maxWidth,
      paragraphs == null
          ? null
          // Colours inside the text depend on these too.
          : (
              CadTextParagraphsKey(paragraphs),
              t.strokeFonts,
              t.bigFont,
              t.widthFactor,
              foreground,
              colorOverride,
              t.opacity,
            ),
    );
    if (_layouts.length < _maxLayouts ~/ 2) {
      final hit = _layouts[key];
      if (hit != null) return hit;
    } else {
      final hit = _layouts.remove(key);
      if (hit != null) {
        _layouts[key] = hit; // most recently used last
        return hit;
      }
    }
    final layout = CadTextLayout(
      t,
      maxWidth: maxWidth,
      fontFamily: fontFamily,
      resolveColor: (c) => _color(c, t.opacity),
    );
    _layouts[key] = layout;
    if (_layouts.length > _maxLayouts) {
      final oldest = _layouts.keys.first;
      _layouts.remove(oldest)!.dispose();
    }
    return layout;
  }
}
