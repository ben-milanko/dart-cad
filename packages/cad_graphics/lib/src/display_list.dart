import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'arc_span.dart';
import 'shx.dart';
import 'text_format.dart';
import 'transform.dart';

/// A resolved, device-independent drawing primitive in WCS, projected onto
/// the XY plane (plan view).
sealed class CadPrimitive {
  CadPrimitive(this.layer, this.color);

  /// Effective layer (layer "0" inside a block takes the insert's layer), so
  /// the viewer can toggle layers without rebuilding.
  final String layer;

  /// 0xRRGGBB, fully resolved (never ByLayer/ByBlock). ACI 7 is stored as
  /// [foregroundColor] so viewers can swap it for their background.
  final int color;

  /// The top-level entity of the space this was drawn from (an insert for
  /// everything inside its block), for picking. Null for primitives seen
  /// through a layout viewport.
  CadEntity? source;

  /// How solid this is drawn, from 0 to [CadOpacity.opaque].
  int opacity = CadOpacity.opaque;

  /// Drawn before everything else (solid fills), so lines stay on top.
  bool behind = false;

  /// Layers of the block references around this that are frozen in the
  /// drawing. Freezing an insert's layer hides everything in the block,
  /// whatever layer it is on; turning that layer off hides only what is on
  /// it. Kept here rather than dropped while building, so the viewer can
  /// show a frozen layer without rebuilding.
  List<String> frozenBy = const [];

  /// Where this is in space; null unless the list was built for a 3D view.
  CadSpatial? spatial;

  /// The block reference this is part of, the innermost one, in a list built
  /// for a 3D view.
  CadPlace? place;

  /// Whether this shows when [include] says which layers do.
  bool isShown(bool Function(String layer) include) =>
      include(layer) && (frozenBy.isEmpty || frozenBy.every(include));

  /// Where this counts towards the extents of the drawing.
  CadBounds get bounds;

  /// Everywhere this draws: like [bounds], but for the length of an endless
  /// line.
  CadBounds get reach => bounds;
}

/// One copy of a block where a reference puts it, itself perhaps inside
/// another. Every one drawn has its own, also of the same [insert] when that
/// is an array or in a block used twice.
class CadPlace {
  CadPlace(
    this.insert,
    this.matrix, {
    this.parent,
    this.row = 0,
    this.column = 0,
  });

  final CadInsert insert;

  /// Which copy this is when [insert] makes rows and columns of them.
  final int row, column;

  /// What [insert] is inside of; null in model space.
  final CadPlace? parent;

  /// From the coordinates of the block to those of the drawing.
  final CadMatrix matrix;

  /// The references down to this one, from the one in model space.
  List<CadInsert> get path => [...?parent?.path, insert];

  /// Whether this is [other] or inside of it.
  bool isIn(CadPlace other) =>
      identical(this, other) || (parent?.isIn(other) ?? false);
}

/// Where a primitive is in space, which its own coordinates leave out.
class CadSpatial {
  const CadSpatial({this.lines = const [], this.plane, this.ofPart = false});

  /// Interleaved x, y, z for a [CadStroke], for the pairs of a
  /// [CadSegments], or for each ring of a [CadFill]. For an endless line,
  /// where it starts and a point further on, then one the other way if it
  /// runs both ways.
  final List<Float64List> lines;

  /// For a [CadTextRun], what puts its own coordinates in space: it is
  /// written on the XY plane of this.
  final CadMatrix? plane;

  /// Whether this is an edge of a part whose faces are drawn too.
  final bool ofPart;
}

/// The faces of a part, for a 3D view. Nothing in plan: its edges are drawn
/// there.
class CadSkin extends CadFill {
  CadSkin(
    String layer,
    int color,
    this.points,
    this.faces, {
    this.whole = false,
    this.hiddenEdges,
  }) : super(layer, color, const []);

  /// Whether this is one face of a part, flat or curved, and all of it.
  /// Otherwise it is any flat pieces of one or more.
  final bool whole;

  /// In space.
  final List<CadVec3> points;

  /// Corners of each face, as indexes into [points]. Convex.
  final List<List<int>> faces;

  /// For each of [faces], the sides within a curved or flat surface: bit k for
  /// the one from corner k on. The others are sharp, however little they
  /// turn. Null when that isn't known.
  final List<int>? hiddenEdges;
}

/// A 3D scan, for a 3D view. Nothing in plan.
class CadScanSkin extends CadFill {
  CadScanSkin(String layer, int color, this.scan, this.matrix)
    : super(layer, color, const []);

  final CadScan scan;

  /// From the points of [scan], as they are in its arrays, to the
  /// coordinates of the drawing.
  final CadMatrix matrix;
}

/// Sentinel colour for ACI 7 ("white on dark, black on light").
const int foregroundColor = -1;

/// [foregroundColor] at 25% alpha.
const int foregroundTranslucent = -2;

/// The colour of the paper: a mask over what was drawn before. It can't be
/// picked, and selecting it shows only its outline.
const int backgroundColor = -3;

/// Bit set on an 0xRRGGBB colour to draw it at 25% alpha (used for hatch
/// patterns too dense to draw line by line).
const int translucentBit = 0x40000000;

/// A connected run of line segments.
class CadStroke extends CadPrimitive {
  CadStroke(
    super.layer,
    super.color,
    this.points, {
    this.closed = false,
    this.lineweight = 0,
    this.arcs,
    this.endlessFrom,
  });

  /// Interleaved x, y.
  final Float64List points;
  final bool closed;

  /// Where an endless line (RAY, XLINE) starts, null for any other. Its
  /// [points] go far enough past the drawing to look endless, and only this
  /// one counts towards the extents.
  final (double, double)? endlessFrom;

  /// The true curves some of [points] were taken from, in order; null when
  /// it is all straight.
  final List<CadArcSpan>? arcs;

  /// Hundredths of a millimetre; 0 is the thinnest line.
  final int lineweight;

  int get length => points.length ~/ 2;

  @override
  CadBounds get bounds => _endlessBounds ?? reach;

  late final CadBounds? _endlessBounds = _pointBounds(endlessFrom);

  @override
  late final CadBounds reach = () {
    final b = CadBounds();
    // Curves bulge out past their tessellated points.
    for (final a in arcs ?? const <CadArcSpan>[]) {
      a.addTo(b);
    }
    for (var i = 0; i + 1 < points.length; i += 2) {
      b.add(points[i], points[i + 1]);
    }
    return b;
  }();
}

CadBounds? _pointBounds((double, double)? p) =>
    p == null ? null : (CadBounds()..add(p.$1, p.$2));

/// Disjoint line segments (hatch patterns, dashed lines, or batched edges of a
/// part): pairs of points.
class CadSegments extends CadPrimitive {
  CadSegments(
    super.layer,
    super.color,
    this.points, {
    this.lineweight = 0,
    this.endlessFrom,
    this.ofPart = false,
  });

  /// See [CadStroke.endlessFrom].
  final (double, double)? endlessFrom;

  /// Hundredths of a millimetre; 0 is the thinnest line.
  final int lineweight;

  /// Whether these segments are visible edges of a 3D part (so snapping still
  /// sees their vertices, unlike hatch pattern lines).
  final bool ofPart;

  /// Interleaved x0, y0, x1, y1 per segment.
  final Float64List points;

  @override
  CadBounds get bounds => _endlessBounds ?? reach;

  late final CadBounds? _endlessBounds = _pointBounds(endlessFrom);

  @override
  late final CadBounds reach = () {
    final b = CadBounds();
    for (var i = 0; i + 1 < points.length; i += 2) {
      b.add(points[i], points[i + 1]);
    }
    return b;
  }();
}

/// Primitives drawn clipped to a polygon (a layout viewport's window onto
/// model space).
class CadClipGroup extends CadPrimitive {
  CadClipGroup(String layer, this.clip, this.children) : super(layer, 0);

  /// Clip polygon, interleaved x, y.
  final Float64List clip;
  final List<CadPrimitive> children;

  @override
  late final CadBounds bounds = () {
    final b = CadBounds();
    for (var i = 0; i + 1 < clip.length; i += 2) {
      b.add(clip[i], clip[i + 1]);
    }
    return b;
  }();
}

/// A filled area; rings use the even-odd rule.
class CadFill extends CadPrimitive {
  CadFill(
    super.layer,
    super.color,
    this.rings, {
    this.arcs,
    this.isBand = false,
  });

  /// Each ring is interleaved x, y, implicitly closed.
  final List<Float64List> rings;

  /// The true curves in each of [rings] (see [CadStroke.arcs]).
  final List<List<CadArcSpan>?>? arcs;

  /// Whether this is part of a line with a width of its own. Such a line is
  /// never drawn thinner than one without.
  final bool isBand;

  /// The average distance across a band.
  late final double thickness = () {
    var area = 0.0, length = 0.0;
    for (final (k, r) in rings.indexed) {
      var twice = 0.0;
      for (var i = 0; i + 1 < r.length; i += 2) {
        final j = (i + 2) % r.length;
        // From the first corner, to keep the precision of big coordinates.
        final x0 = r[i] - r[0], y0 = r[i + 1] - r[1];
        final x1 = r[j] - r[0], y1 = r[j + 1] - r[1];
        twice += x0 * y1 - x1 * y0;
        length += math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
      }
      // The rings after the first are holes.
      area += k == 0 ? twice.abs() : -twice.abs();
    }
    return length > 0 ? area.abs() / length : 0.0;
  }();

  @override
  late final CadBounds bounds = () {
    final b = CadBounds();
    for (final r in rings) {
      for (var i = 0; i + 1 < r.length; i += 2) {
        b.add(r[i], r[i + 1]);
      }
    }
    return b;
  }();
}

/// A raster image. The pixels aren't here: a viewer looks [file] up in
/// [CadDrawing.images], and draws [name] in their place without them.
class CadRaster extends CadPrimitive {
  CadRaster(
    super.layer,
    super.color, {
    required this.file,
    required this.x,
    required this.y,
    required this.across,
    required this.up,
    required this.outline,
    this.name,
    this.brightness = 50,
    this.contrast = 50,
    this.fade = 0,
  });

  /// Key into [CadDrawing.images].
  final String file;

  /// Lower-left corner of the whole image, WCS.
  final double x, y;

  /// Along the whole of its bottom edge, and up the whole of its left one.
  final (double, double) across, up;

  /// The part to show, interleaved x, y, implicitly closed.
  final Float64List outline;

  /// The file's name written across the outline; null when it has none or
  /// there is no room.
  final CadTextRun? name;

  /// 0 to 100, as in [CadImage].
  final int brightness, contrast, fade;

  @override
  late final CadBounds bounds = () {
    final b = CadBounds();
    for (var i = 0; i + 1 < outline.length; i += 2) {
      b.add(outline[i], outline[i + 1]);
    }
    return b;
  }();
}

/// Where a text anchor sits relative to the text box.
enum CadTextAnchorX { left, center, right }

enum CadTextAnchorY { baseline, bottom, middle, top }

/// A single line (or MTEXT paragraph block) of text.
class CadTextRun extends CadPrimitive {
  CadTextRun(
    super.layer,
    super.color, {
    required this.text,
    required this.x,
    required this.y,
    required this.height,
    this.rotation = 0,
    this.widthFactor = 1,
    this.oblique = 0,
    this.anchorX = CadTextAnchorX.left,
    this.anchorY = CadTextAnchorY.baseline,
    this.wrapWidth = 0,
    this.font = '',
    this.bigFont = '',
    this.strokeFonts,
    this.lineweight = 0,
    this.fitWidth = 0,
    this.maxWidth = 0,
    this.paragraphs,
  });

  /// Plain text; lines separated by '\n'.
  final String text;

  /// The same text with its inline formatting; null when it has none.
  final List<CadTextParagraph>? paragraphs;

  /// Biggest text height in the run relative to [height], and biggest
  /// glyph width relative to that of plain text.
  late final (double height, double width) maxScale = () {
    var h = 1.0, w = 1.0;
    for (final p in paragraphs ?? const <CadTextParagraph>[]) {
      for (final piece in p.pieces) {
        final f = piece.format;
        h = math.max(h, f.heightScale);
        w = math.max(w, f.heightScale * f.widthFactor);
      }
    }
    return (h, w);
  }();

  /// Anchor point, WCS.
  final double x, y;

  /// Cap height in drawing units.
  final double height;

  /// Radians, counter-clockwise.
  final double rotation;
  final double widthFactor;
  final double oblique;
  final CadTextAnchorX anchorX;
  final CadTextAnchorY anchorY;

  /// MTEXT reference width in drawing units; 0 for no wrapping.
  final double wrapWidth;
  final String font;

  /// The text style's font for East Asian characters.
  final String bigFont;

  /// The drawing's SHX fonts; null draws all in ordinary fonts.
  final CadStrokeFonts? strokeFonts;

  /// As in [CadStroke]; what is drawn in [strokeFonts] is that thick.
  final int lineweight;

  /// The SHX font that text with [format] is drawn in, or null when it is
  /// in an ordinary font.
  CadStrokeFace? strokeFace(CadTextFormat format) {
    final face = strokeFonts?.face(format.font ?? font, bigFont);
    // Rather all in one font than only the numbers in ours.
    return face != null && face.isStandIn && _foreign ? null : face;
  }

  /// Whether the text is in letters that our own fonts lack: Cyrillic,
  /// Hebrew, Arabic, Thai and so on.
  late final bool _foreign = text.contains(RegExp('[\u0400-\u1DFF]'));

  /// Whether any of it is drawn in an SHX font.
  late final bool hasStrokes = switch (paragraphs) {
    null => strokeFace(CadTextFormat.plain) != null,
    final all => all.any(
      (p) => p.pieces.any((piece) => strokeFace(piece.format) != null),
    ),
  };

  /// For aligned/fit text: the baseline length the text must span.
  final double fitWidth;

  /// Room for the text in drawing units; wider text is condensed to fit.
  /// 0 for no limit.
  final double maxWidth;

  /// Narrowest that [maxWidth] makes text, relative to its own width.
  static const minCondense = 0.5;

  /// This text condensed to [width] where it is wider. [oneLine] stops it
  /// wrapping, unless it has line breaks of its own.
  CadTextRun limitedTo(double width, {bool oneLine = false}) =>
      CadTextRun(
          layer,
          color,
          text: text,
          x: x,
          y: y,
          height: height,
          rotation: rotation,
          widthFactor: widthFactor,
          oblique: oblique,
          anchorX: anchorX,
          anchorY: anchorY,
          wrapWidth: oneLine && !text.contains('\n') ? 0 : wrapWidth,
          font: font,
          bigFont: bigFont,
          strokeFonts: strokeFonts,
          lineweight: lineweight,
          fitWidth: fitWidth,
          maxWidth: width,
          paragraphs: paragraphs,
        )
        ..opacity = opacity
        ..frozenBy = frozenBy
        ..place = place
        ..spatial = spatial;

  /// Length of [s] in characters of 0.7 text heights.
  double _chars(String s, CadTextFormat format) => switch (strokeFace(format)) {
    final face? => face.widthOf(s) / 0.7,
    null => s.length.toDouble(),
  };

  /// Characters in the longest line and number of lines, both counted in
  /// characters of the run's own size.
  (double, double) _size() {
    var longest = 0.0, lines = 0.0;
    final paragraphs = this.paragraphs;
    if (paragraphs == null) {
      for (final l in text.split('\n')) {
        longest = math.max(longest, _chars(l, CadTextFormat.plain));
        lines++;
      }
      return (longest, lines);
    }
    for (final p in paragraphs) {
      final f = p.format;
      var w = (f.left + math.max(0.0, f.firstLine)) / (0.7 * widthFactor);
      var h = p.pieces.isEmpty ? 1.0 : 0.0;
      for (final piece in p.pieces) {
        final f = piece.format;
        final (chars, rows) = switch (piece) {
          // A tab reaches up to 4 text heights.
          CadTextSpan(:final text) => (
            _chars(text, f) + 5 * '\t'.allMatches(text).length,
            1.0,
          ),
          CadTextStack(:final upper, :final lower, :final kind) =>
            kind == CadStackKind.diagonal
                ? (_chars(upper, f) + _chars(lower, f) + 1, 1.5)
                : (math.max(_chars(upper, f), _chars(lower, f)), 1.5),
        };
        w += chars * f.heightScale * f.widthFactor * math.max(1, f.tracking);
        h = math.max(h, rows * f.heightScale);
      }
      longest = math.max(longest, w);
      lines += h;
    }
    return (longest, lines);
  }

  @override
  late final CadBounds bounds = () {
    // Conservative estimate: text is roughly 0.7 em wide per character.
    // The box sits on the side of the insertion point the anchors say
    // (estimating both sides made long left-aligned notes push "zoom
    // extents" far past the sheet), then turns with the text.
    final (longest, lines) = _size();
    var w = wrapWidth > 0
        ? wrapWidth
        : (fitWidth > 0 ? fitWidth : longest * height * 0.7 * widthFactor);
    if (maxWidth > 0) w = math.min(w, math.max(maxWidth, w * minCondense));
    final h = lines * height * 1.67;
    final (x0, x1) = switch (anchorX) {
      CadTextAnchorX.left => (0.0, w),
      CadTextAnchorX.center => (-w / 2, w / 2),
      CadTextAnchorX.right => (-w, 0.0),
    };
    final (y0, y1) = switch (anchorY) {
      CadTextAnchorY.baseline => (-h, height * 1.2 * maxScale.$1),
      CadTextAnchorY.bottom => (0.0, h),
      CadTextAnchorY.middle => (-h / 2, h / 2),
      CadTextAnchorY.top => (-h, 0.0),
    };
    final c = math.cos(rotation), s = math.sin(rotation);
    final b = CadBounds();
    for (final (lx, ly) in [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]) {
      b.add(x + lx * c - ly * s, y + lx * s + ly * c);
    }
    return b;
  }();
}

/// Everything the viewer draws for one space (model or a layout).
class CadDisplayList {
  CadDisplayList(this.primitives, {required this.layers, this.unitsPerMm});

  /// Display-list units per plotted millimetre, for drawing lineweights
  /// to scale; null draws every line as a hairline.
  final double? unitsPerMm;

  final List<CadPrimitive> primitives;

  /// Layer names referenced by [primitives], in first-use order.
  final List<String> layers;

  late final CadBounds bounds = () {
    final b = CadBounds();
    for (final p in primitives) {
      b.addBounds(p.bounds);
    }
    return b;
  }();

  /// Extents of the primitives on layers [include] accepts (all when
  /// null).
  CadBounds boundsWhere(bool Function(String layer)? include) {
    if (include == null) return bounds;
    final b = CadBounds();
    for (final p in primitives) {
      if (p.isShown(include)) b.addBounds(p.bounds);
    }
    return b;
  }

  /// Extents ignoring outliers: the box holding the central [fraction] of
  /// primitive centres, grown to include primitives fully inside it. Real
  /// drawings often have stray entities far away that make "zoom extents"
  /// useless. [include] limits it to some layers (the visible ones).
  CadBounds robustBounds({
    double fraction = 0.98,
    bool Function(String layer)? include,
  }) {
    if (include == null && fraction == 0.98) {
      return _robust ??= _robustBounds(fraction, null);
    }
    return _robustBounds(fraction, include);
  }

  CadBounds? _robust;

  CadBounds _robustBounds(
    double fraction,
    bool Function(String layer)? include,
  ) {
    final candidates = include == null
        ? primitives
        : [
            for (final p in primitives)
              if (p.isShown(include)) p,
          ];
    if (candidates.length < 50) return boundsWhere(include);
    final xs = Float64List(candidates.length), ys = Float64List(xs.length);
    var n = 0;
    for (final p in candidates) {
      final b = p.bounds;
      if (b.isEmpty) continue;
      xs[n] = (b.minX + b.maxX) / 2;
      ys[n++] = (b.minY + b.maxY) / 2;
    }
    if (n == 0) return boundsWhere(include);
    final lo = ((1 - fraction) / 2 * (n - 1)).round();
    final hi = n - 1 - lo;
    final core = CadBounds()
      ..add(_nth(xs, n, lo), _nth(ys, n, lo))
      ..add(_nth(xs, n, hi), _nth(ys, n, hi));
    final out = CadBounds()..addBounds(core);
    for (final p in candidates) {
      final b = p.bounds;
      if (b.isEmpty) continue;
      if (b.minX >= core.minX - core.width &&
          b.maxX <= core.maxX + core.width &&
          b.minY >= core.minY - core.height &&
          b.maxY <= core.maxY + core.height) {
        out.addBounds(b);
      }
    }
    return out;
  }

  /// What would be at [k] if the first [n] of [a] were sorted. Puts them in
  /// another order, but doesn't sort them: this runs after every edit.
  static double _nth(Float64List a, int n, int k) {
    var low = 0, high = n - 1;
    while (low < high) {
      final x = a[low], y = a[(low + high) >> 1], z = a[high];
      final middle = math.max(math.min(x, y), math.min(math.max(x, y), z));
      var i = low, j = high;
      while (i <= j) {
        while (a[i] < middle) {
          i++;
        }
        while (a[j] > middle) {
          j--;
        }
        if (i > j) break;
        final t = a[i];
        a[i++] = a[j];
        a[j--] = t;
      }
      if (k <= j) {
        high = j;
      } else if (k >= i) {
        low = i;
      } else {
        break;
      }
    }
    return a[k];
  }
}
