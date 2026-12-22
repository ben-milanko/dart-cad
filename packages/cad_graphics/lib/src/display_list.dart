import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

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

  /// Drawn before everything else (solid fills), so lines stay on top.
  bool behind = false;

  /// Layers of the block references around this that are frozen in the
  /// drawing. Freezing an insert's layer hides everything in the block,
  /// whatever layer it is on; turning that layer off hides only what is on
  /// it. Kept here rather than dropped while building, so the viewer can
  /// show a frozen layer without rebuilding.
  List<String> frozenBy = const [];

  /// Whether this shows when [include] says which layers do.
  bool isShown(bool Function(String layer) include) =>
      include(layer) && (frozenBy.isEmpty || frozenBy.every(include));

  CadBounds get bounds;
}

/// Sentinel colour for ACI 7 ("white on dark, black on light").
const int foregroundColor = -1;

/// [foregroundColor] at 25% alpha.
const int foregroundTranslucent = -2;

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
  });

  /// Interleaved x, y.
  final Float64List points;
  final bool closed;

  /// Hundredths of a millimetre; 0 is the thinnest line.
  final int lineweight;

  int get length => points.length ~/ 2;

  @override
  late final CadBounds bounds = () {
    final b = CadBounds();
    for (var i = 0; i + 1 < points.length; i += 2) {
      b.add(points[i], points[i + 1]);
    }
    return b;
  }();
}

/// Disjoint line segments (hatch patterns): pairs of points.
class CadSegments extends CadPrimitive {
  CadSegments(super.layer, super.color, this.points, {this.lineweight = 0});

  /// Hundredths of a millimetre; 0 is the thinnest line.
  final int lineweight;

  /// Interleaved x0, y0, x1, y1 per segment.
  final Float64List points;

  @override
  late final CadBounds bounds = () {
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
  CadFill(super.layer, super.color, this.rings);

  /// Each ring is interleaved x, y, implicitly closed.
  final List<Float64List> rings;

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
    this.fitWidth = 0,
  });

  /// Plain text; lines separated by '\n'.
  final String text;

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

  /// For aligned/fit text: the baseline length the text must span.
  final double fitWidth;

  @override
  late final CadBounds bounds = () {
    // Conservative estimate: text is roughly 0.7 em wide per character.
    // The box sits on the side of the insertion point the anchors say
    // (estimating both sides made long left-aligned notes push "zoom
    // extents" far past the sheet), then turns with the text.
    final lines = text.split('\n');
    final longest = lines.fold<int>(0, (m, l) => l.length > m ? l.length : m);
    final w = wrapWidth > 0
        ? wrapWidth
        : (fitWidth > 0 ? fitWidth : longest * height * 0.7 * widthFactor);
    final h = lines.length * height * 1.67;
    final (x0, x1) = switch (anchorX) {
      CadTextAnchorX.left => (0.0, w),
      CadTextAnchorX.center => (-w / 2, w / 2),
      CadTextAnchorX.right => (-w, 0.0),
    };
    final (y0, y1) = switch (anchorY) {
      CadTextAnchorY.baseline => (-h, height * 1.2),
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
    final xs = <double>[], ys = <double>[];
    for (final p in candidates) {
      final b = p.bounds;
      if (b.isEmpty) continue;
      xs.add((b.minX + b.maxX) / 2);
      ys.add((b.minY + b.maxY) / 2);
    }
    if (xs.isEmpty) return boundsWhere(include);
    xs.sort();
    ys.sort();
    final lo = ((1 - fraction) / 2 * (xs.length - 1)).round();
    final hi = xs.length - 1 - lo;
    final core = CadBounds()
      ..add(xs[lo], ys[lo])
      ..add(xs[hi], ys[hi]);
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
}
