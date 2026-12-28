import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:pdf_cos/pdf_cos.dart';
import 'package:pdf_document/pdf_document.dart';

import 'content.dart';
import 'fonts.dart';
import 'images.dart';
import 'page_layout.dart';
import 'text_layout.dart';

/// How a drawing's colours come out.
enum CadPdfColors {
  color,
  grayscale,

  /// Black, except for pure white, which drawings use to blank out what is
  /// underneath.
  monochrome,
}

class CadPdfOptions {
  const CadPdfOptions({
    this.paper,
    this.unitsPerMm,
    this.modelUnitsPerMm,
    this.modelArea,
    this.colors = CadPdfColors.color,
    this.defaultLineweight = 25,
    this.minLineweight = 5,
    this.isLayerVisible,
    this.hidden = const {},
    this.fontLookup,
    this.fallbackFonts = const [],
    this.fontsFor,
    this.title,
  });

  /// Paper to use instead of each layout's own. It is turned to suit the
  /// drawing, which is scaled to fit unless [unitsPerMm] is set.
  final CadPaper? paper;

  /// Drawing units per millimetre of paper, instead of the drawing's own
  /// plot scale: 100 for a drawing in millimetres at 1:100.
  final double? unitsPerMm;

  /// As [unitsPerMm], for model space alone: layouts have a scale of their
  /// own.
  final double? modelUnitsPerMm;

  /// The part of model space to show, instead of all of it.
  final CadBounds? modelArea;
  final CadPdfColors colors;

  /// What the "Default" lineweight comes out as, in hundredths of a
  /// millimetre. AutoCAD plots it at 0.25 mm.
  final int defaultLineweight;

  /// Thinnest line, in hundredths of a millimetre: a PDF line of no width
  /// is one printer dot, which can't be seen.
  final int minLineweight;

  /// Which layers show; null is as the drawing says. Layers that don't plot
  /// never do.
  final bool Function(String layer)? isLayerVisible;

  /// Objects of the sheets to leave out.
  final Set<CadEntity> hidden;

  /// Finds the drawing's fonts, for embedding. Without it (and for what it
  /// doesn't find) text is in the fonts every PDF reader has, which cover
  /// Western European languages, Greek and common symbols.
  final CadPdfFontLookup? fontLookup;

  /// Font files to take characters from that the other fonts don't have.
  final List<Uint8List> fallbackFonts;

  /// Font files that may have a character none of the fonts above has, best
  /// first. Called once for each such character.
  final Iterable<Uint8List> Function(int rune)? fontsFor;

  /// Document title.
  final String? title;
}

/// A page of a [CadPdfResult].
class CadPdfPage {
  const CadPdfPage(
    this.layout,
    this.width,
    this.height,
    this.unitsPerMm, {
    this.cutOff = false,
  });

  /// Null for model space.
  final CadLayout? layout;

  /// Paper, in millimetres.
  final double width, height;

  /// Drawing units per millimetre of paper.
  final double unitsPerMm;

  /// The model, or the part asked for, is bigger than the paper at the scale
  /// asked for.
  final bool cutOff;
}

class CadPdfResult {
  const CadPdfResult(
    this.bytes,
    this.pages,
    this.missingCharacters, [
    this.missingImages = const {},
  ]);

  final Uint8List bytes;
  final List<CadPdfPage> pages;

  /// Characters none of the fonts had; they show as question marks.
  final Set<String> missingCharacters;

  /// Files of images that show as a frame with their name, because
  /// [CadDrawing.images] doesn't have them or they aren't JPEG or PNG.
  final Set<String> missingImages;
}

/// Exports [sheets] of [drawing], a page each; null is model space. Left
/// out, it is every layout with something on it, or model space when there
/// is none.
///
/// A layout comes out on the paper and at the scale it is set up for. When
/// the drawing doesn't give the paper, it is the standard sheet the drawing
/// fits at its plot scale; without that either, the drawing is scaled to
/// fit an A3 sheet.
CadPdfResult exportCadPdf(
  CadDrawing drawing, {
  List<CadLayout?>? sheets,
  CadPdfOptions options = const CadPdfOptions(),
}) {
  final graphics = CadDisplayListBuilder(
    drawing,
    defaultLineweight: options.defaultLineweight,
    hidden: options.hidden,
  );
  bool plots(String layer) {
    final l = drawing.layer(layer);
    if (l != null && !l.plottable) return false;
    // AutoCAD never plots its dimension points, whatever the layer says.
    if (layer.toUpperCase() == 'DEFPOINTS') return false;
    return options.isLayerVisible?.call(layer) ?? l?.visible ?? true;
  }

  CadDisplayList build(CadLayout? layout) =>
      layout == null ? graphics.buildModel() : graphics.buildLayout(layout);

  final lists = <(CadLayout?, CadDisplayList)>[
    if (sheets != null)
      for (final s in sheets) (s, build(s))
    else
      for (final l in drawing.layouts)
        if (build(l) case final list when list.primitives.isNotEmpty) (l, list),
  ];
  if (lists.isEmpty) lists.add((null, build(null)));

  final pdf = CosDocumentBuilder();
  final fonts = PdfFontSet(
    lookup: options.fontLookup,
    fallback: options.fallbackFonts,
    fontsFor: options.fontsFor,
  );
  final images = PdfImageSet(drawing.images, pdf.add);
  final alphas = {255};
  final pages = <CadPdfPage>[];
  final contents = <CosReference>[];
  for (final (layout, list) in lists) {
    final isModel = layout == null;
    final area = isModel && !(options.modelArea?.isEmpty ?? true)
        ? options.modelArea
        : null;
    final shown =
        area ??
        (isModel ? list.robustBounds(include: plots) : list.boundsWhere(plots));
    final scale = isModel
        ? options.modelUnitsPerMm ?? options.unitsPerMm
        : options.unitsPerMm;
    final place = placeOnPage(
      content: shown,
      isModel: isModel,
      page: layout?.page,
      unitsPerMm: list.unitsPerMm,
      paper: options.paper,
      scale: scale,
    );
    final content = _PageWriter(
      place,
      fonts,
      images,
      options,
      plots,
      alphas,
    ).write(list, area);
    final packed = Uint8List.fromList(const ZLibEncoder().encodeBytes(content));
    contents.add(
      pdf.add(
        CosStream(
          CosDictionary({
            'Filter': const CosName('FlateDecode'),
            'Length': CosInteger(packed.length),
          }),
          packed,
        ),
      ),
    );
    // A little over is only how the edge is rounded.
    bool over(double size, double paper) =>
        size > paper * place.unitsPerMm * 1.001;
    pages.add(
      CadPdfPage(
        layout,
        place.width,
        place.height,
        place.unitsPerMm,
        cutOff:
            isModel &&
            (over(shown.width, place.width) ||
                over(shown.height, place.height)),
      ),
    );
  }

  final resources = pdf.add(
    CosDictionary({
      'Font': fonts.build(pdf.add),
      'ExtGState': CosDictionary({
        for (final alpha in alphas)
          'G$alpha': CosDictionary({
            'ca': CosReal(alpha / 255),
            'CA': CosReal(alpha / 255),
          }),
        ...images.states.entries,
      }),
      'XObject': images.xObjects,
    }),
  );
  final tree = CosDictionary({'Type': const CosName('Pages')});
  final treeRef = pdf.add(tree);
  tree['Kids'] = CosArray([
    for (final (i, p) in pages.indexed)
      pdf.add(
        CosDictionary({
          'Type': const CosName('Page'),
          'Parent': treeRef,
          'MediaBox': CosArray([
            const CosInteger(0),
            const CosInteger(0),
            CosReal(p.width * _pointsPerMm),
            CosReal(p.height * _pointsPerMm),
          ]),
          'Resources': resources,
          'Contents': contents[i],
        }),
      ),
  ]);
  tree['Count'] = CosInteger(pages.length);
  final root = pdf.add(
    CosDictionary({'Type': const CosName('Catalog'), 'Pages': treeRef}),
  );
  final info = pdf.add(
    CosDictionary({
      'Producer': CosString.fromText('dart-cad'),
      if (options.title case final t?) 'Title': CosString.fromText(t),
    }),
  );
  var bytes = pdf.build(root: root, info: info);
  if (fonts.hasEmbedded) {
    // Fonts go in whole; this leaves only the glyphs shown.
    bytes = PdfCompressor.optimize(
      PdfDocument.open(bytes),
      options: const PdfCompressionOptions(recompressStreams: false),
    ).bytes;
  }
  return CadPdfResult(bytes, pages, {
    for (final r in fonts.missing) String.fromCharCode(r),
  }, images.missing);
}

const _pointsPerMm = 72 / 25.4;

/// Writes a display list as a page's content.
class _PageWriter {
  _PageWriter(
    this.place,
    this.fonts,
    this.images,
    this.options,
    this.isLayerVisible,
    this.alphas,
  ) : _scale = _pointsPerMm / place.unitsPerMm;

  final PagePlacement place;
  final PdfFontSet fonts;
  final PdfImageSet images;
  final CadPdfOptions options;
  final bool Function(String layer) isLayerVisible;

  /// Every opacity a page has a graphics state for, out of 255.
  final Set<int> alphas;

  /// Points per drawing unit.
  final double _scale;

  final _out = PdfContent();

  double _x(double x) => (x - place.x0) * _scale;
  double _y(double y) => (y - place.y0) * _scale;

  // What the stream has set, to write only changes. Null is unknown.
  int? _strokeColor, _fillColor;
  double? _lineWidth;
  int _alpha = 255;

  /// Opacity of the primitive being drawn.
  int _opacity = CadOpacity.opaque;

  /// Operator that paints the path being built; null when there is none.
  String? _pending;
  int _pendingPoints = 0;

  /// Shows only [area] when given.
  Uint8List write(CadDisplayList list, [CadBounds? area]) {
    // Round ends and joins, as in the viewer.
    _out.op('1 J 1 j');
    if (area != null) {
      _out
        ..number(_x(area.minX))
        ..number(_y(area.minY))
        ..number(area.width * _scale)
        ..number(area.height * _scale)
        ..op('re W n');
    }
    final page = CadBounds()
      ..add(place.x0, place.y0)
      ..add(
        place.x0 + place.width * place.unitsPerMm,
        place.y0 + place.height * place.unitsPerMm,
      );
    _draw(list.primitives, page);
    _flush();
    return _out.takeBytes();
  }

  void _flush() {
    if (_pending case final op?) _out.op(op);
    _pending = null;
    _pendingPoints = 0;
  }

  /// Lets a path go on when [op] and the colours stay the same.
  void _path(String op) {
    // Readers slow down on endless paths.
    if (_pending != op || _pendingPoints > 5000) _flush();
    _pending = op;
  }

  int _rgb(int color) {
    if (color == foregroundColor || color == foregroundTranslucent) return 0;
    if (color == backgroundColor) return 0xFFFFFF;
    final rgb = color & 0xFFFFFF;
    switch (options.colors) {
      case CadPdfColors.color:
        return rgb;
      case CadPdfColors.monochrome:
        return rgb == 0xFFFFFF ? rgb : 0;
      case CadPdfColors.grayscale:
        final g =
            (0.299 * (rgb >> 16) +
                    0.587 * (rgb >> 8 & 0xFF) +
                    0.114 * (rgb & 0xFF))
                .round();
        return g << 16 | g << 8 | g;
    }
  }

  void _setAlpha(int alpha) {
    if (alpha == _alpha) return;
    _flush();
    alphas.add(alpha);
    _out.op('/G$alpha gs');
    _alpha = alpha;
  }

  void _color(int color, {required bool stroke}) {
    final faint =
        color == foregroundTranslucent ||
        color != foregroundColor &&
            color != backgroundColor &&
            color & translucentBit != 0;
    _setAlpha(faint ? (_opacity / 4).round() : _opacity);
    final rgb = _rgb(color);
    if (rgb == (stroke ? _strokeColor : _fillColor)) return;
    _flush();
    for (final shift in const [16, 8, 0]) {
      _out.number((rgb >> shift & 0xFF) / 255);
    }
    _out.op(stroke ? 'RG' : 'rg');
    if (stroke) {
      _strokeColor = rgb;
    } else {
      _fillColor = rgb;
    }
  }

  void _width(double points) {
    if (points == _lineWidth) return;
    _flush();
    _out
      ..number(points)
      ..op('w');
    _lineWidth = points;
  }

  double _weight(int lineweight) =>
      math.max(lineweight, options.minLineweight) / 100 * _pointsPerMm;

  static bool _overlap(CadBounds a, CadBounds b, double by) =>
      a.minX - by <= b.maxX &&
      a.maxX + by >= b.minX &&
      a.minY - by <= b.maxY &&
      a.maxY + by >= b.minY;

  /// Draws what of [primitives] can show inside [window].
  void _draw(List<CadPrimitive> primitives, CadBounds window) {
    for (final p in primitives) {
      if (p is! CadClipGroup && !p.isShown(isLayerVisible)) continue;
      final bounds = p.reach;
      if (bounds.isEmpty) continue;
      final reach = switch (p) {
        CadStroke(:final lineweight) ||
        CadSegments(:final lineweight) => _weight(lineweight) / _scale,
        // Its bounds are an estimate.
        CadTextRun(:final height) => height * 2,
        CadFill() || CadRaster() || CadClipGroup() => 0.0,
      };
      if (!_overlap(bounds, window, reach)) continue;
      _opacity = p.opacity.clamp(0, 255);
      switch (p) {
        case CadClipGroup():
          _clip(p, window);
        case CadStroke():
          _color(p.color, stroke: true);
          _width(_weight(p.lineweight));
          _path('S');
          _outline(p.points, p.arcs, close: p.closed);
        case CadSegments():
          _color(p.color, stroke: true);
          _width(_weight(p.lineweight));
          final xy = p.points;
          for (var i = 0; i + 3 < xy.length; i += 4) {
            _path('S');
            _polyline(Float64List.sublistView(xy, i, i + 4));
          }
        case CadFill():
          _color(p.color, stroke: false);
          _fill(p);
        case CadTextRun():
          _flush();
          _text(p);
        case CadRaster():
          _flush();
          _image(p);
      }
    }
  }

  void _clip(CadClipGroup g, CadBounds window) {
    final b = g.bounds;
    final inside = CadBounds()
      ..add(math.max(b.minX, window.minX), math.max(b.minY, window.minY))
      ..add(math.min(b.maxX, window.maxX), math.min(b.maxY, window.maxY));
    _flush();
    final (stroke, fill, width, alpha) = (
      _strokeColor,
      _fillColor,
      _lineWidth,
      _alpha,
    );
    _out.op('q');
    _polyline(g.clip, close: true);
    _out.op('W n');
    _pendingPoints = 0;
    _draw(g.children, inside);
    _flush();
    _out.op('Q');
    _strokeColor = stroke;
    _fillColor = fill;
    _lineWidth = width;
    _alpha = alpha;
  }

  /// Adds a line through [xy] that follows its true curves, [arcs].
  void _outline(Float64List xy, List<CadArcSpan>? arcs, {required bool close}) {
    if (arcs == null) return _polyline(xy, close: close);
    void to(double x, double y, String operator) {
      _out.point(_x(x), _y(y), operator);
      _pendingPoints++;
    }

    to(xy[0], xy[1], 'm');
    visitCadPieces(
      xy,
      false,
      arcs,
      line: (_, _, x, y) {
        if (x.isFinite && y.isFinite) to(x, y, 'l');
      },
      arc: (a) {
        // A cubic for each eighth of a turn is within 5 millionths of the
        // radius.
        final n = math.max(1, (a.sweep.abs() / (math.pi / 4) - 1e-9).ceil());
        final step = a.sweep / n;
        final reach = 4 / 3 * math.tan(step / 4);
        for (var i = 0; i < n; i++) {
          final t = a.t0 + step * i, e = t + step;
          // The tangent at an angle is the point a quarter turn on.
          double x(double at, double by) =>
              a.xAt(at) + (a.xAt(at + math.pi / 2) - a.cx) * by;
          double y(double at, double by) =>
              a.yAt(at) + (a.yAt(at + math.pi / 2) - a.cy) * by;
          to(x(t, reach), y(t, reach), '');
          to(x(e, -reach), y(e, -reach), '');
          to(a.xAt(e), a.yAt(e), 'c');
        }
      },
    );
    if (close) _out.op('h');
  }

  /// Adds a line through [xy], leaving out points that round to the one
  /// before.
  void _polyline(Float64List xy, {bool close = false}) {
    if (close) xy = _open(xy);
    int thousandths(double v) => (v * 1000).round();
    var drawn = false;
    double? lastX, lastY;
    late double x, y;
    for (var i = 0; i + 1 < xy.length; i += 2) {
      x = _x(xy[i]);
      y = _y(xy[i + 1]);
      if (!x.isFinite || !y.isFinite) continue;
      if (lastX == null) {
        _out.point(x, y, 'm');
      } else if (thousandths(x) == thousandths(lastX) &&
          thousandths(y) == thousandths(lastY!)) {
        continue;
      } else {
        _out.point(x, y, 'l');
        drawn = true;
      }
      lastX = x;
      lastY = y;
      _pendingPoints++;
    }
    if (lastX == null) return;
    // With round ends, a line that goes nowhere is a dot.
    if (!drawn) _out.point(lastX, lastY!, 'l');
    if (close) _out.op('h');
  }

  void _fill(CadFill p) {
    // Wide polylines are a quad per segment. As one path, readers don't
    // show the seams between them; all have to wind the same way.
    if (p.arcs == null &&
        p.rings.length == 1 &&
        _open(p.rings.single).length <= 8) {
      final ring = p.rings.single;
      _path('f');
      _polyline(_area(ring) < 0 ? _reversed(ring) : ring, close: true);
      return;
    }
    _flush();
    for (final (i, r) in p.rings.indexed) {
      _outline(r, p.arcs?[i], close: true);
    }
    _pending = 'f*';
    _flush();
  }

  /// [ring] without a last point that repeats the first.
  static Float64List _open(Float64List ring) {
    final n = ring.length;
    return n > 4 && ring[0] == ring[n - 2] && ring[1] == ring[n - 1]
        ? Float64List.sublistView(ring, 0, n - 2)
        : ring;
  }

  static double _area(Float64List r) {
    var a = 0.0;
    for (var i = 0; i + 1 < r.length; i += 2) {
      final j = (i + 2) % r.length;
      // From the first corner, to keep the precision of big coordinates.
      a +=
          (r[i] - r[0]) * (r[j + 1] - r[1]) - (r[j] - r[0]) * (r[i + 1] - r[1]);
    }
    return a;
  }

  static Float64List _reversed(Float64List r) {
    final out = Float64List(r.length);
    for (var i = 0; i + 1 < r.length; i += 2) {
      out[i] = r[r.length - 2 - i];
      out[i + 1] = r[r.length - 1 - i];
    }
    return out;
  }

  void _image(CadRaster r) {
    final matrix = [
      r.across.$1 * _scale,
      r.across.$2 * _scale,
      r.up.$1 * _scale,
      r.up.$2 * _scale,
      _x(r.x),
      _y(r.y),
    ];
    if (!matrix.every((v) => v.isFinite)) return;
    final name = images.nameOf(r);
    if (name == null) {
      if (r.name case final text?) _text(text);
      return;
    }
    // Without decoding a JPEG its colours can only go by blending: the
    // lightness of the picture with the lack of colour of white.
    final gray = options.colors != CadPdfColors.color;
    _out.op('q');
    if (gray) _out.op('/G255 gs 1 g');
    _polyline(r.outline, close: true);
    _pendingPoints = 0;
    _out.op(gray ? 'W f' : 'W n');
    _out.op('/${images.stateOf(r.fade, _opacity, gray: gray)} gs');
    for (final v in matrix) {
      _out.number(v, 6);
    }
    _out
      ..op('cm')
      ..op('/$name Do')
      ..op('Q');
  }

  void _text(CadTextRun t) {
    if (!(t.height > 0) || !t.height.isFinite) return;
    final x = _x(t.x), y = _y(t.y);
    if (!x.isFinite || !y.isFinite || !t.rotation.isFinite) return;
    final layout = TextLayout(t, fonts);
    final unit = t.height * _scale; // points per layout unit
    var across = t.widthFactor > 0 ? t.widthFactor : 1.0;
    if (t.fitWidth > 0 && layout.width > 0) {
      across = t.fitWidth / t.height / layout.width;
    }
    final slant = math.tan(t.oblique);
    final cos = math.cos(t.rotation), sin = math.sin(t.rotation);
    // Layout coordinates to directions on the page.
    (double, double) turn(double dx, double dy) {
      final sx = dx * across + dy * slant;
      return (sx * cos - dy * sin, sx * sin + dy * cos);
    }

    for (final r in layout.rules) {
      final (ax, ay) = turn(r.x0, r.y0);
      final (bx, by) = turn(r.x1, r.y1);
      _color(r.color, stroke: true);
      _width(math.max(r.width * unit, _weight(0)));
      // Flat ends, so that rules don't stick out.
      _out
        ..op('0 J')
        ..point(x + ax * unit, y + ay * unit, 'm')
        ..point(x + bx * unit, y + by * unit, 'l')
        ..op('S 1 J');
    }
    for (final part in layout.strokes) {
      _color(part.color, stroke: true);
      _width(_weight(t.lineweight));
      for (final line in part.lines) {
        for (var i = 0; i + 1 < line.length; i += 2) {
          final (dx, dy) = turn(part.x + line[i], part.y + line[i + 1]);
          _out.point(x + dx * unit, y + dy * unit, i == 0 ? 'm' : 'l');
        }
      }
      if (part.lines.isNotEmpty) _out.op('S');
    }
    if (layout.texts.isEmpty) return;
    for (final part in layout.texts) {
      _color(part.color, stroke: false);
      final (ox, oy) = turn(part.x, part.y);
      final (a, b) = turn(part.scaleX, 0);
      final (c, d) = turn(part.slant, 1);
      _out
        ..op('BT')
        ..raw('/${part.face.name} ')
        ..number(part.size * unit)
        ..op('Tf');
      if (part.isHidden) _out.op('3 Tr');
      if (part.spacing != 0) {
        _out
          ..number(part.spacing * unit)
          ..op('Tc');
      }
      for (final v in [a, b, c, d]) {
        _out.number(v, 6);
      }
      _out.point(x + ox * unit, y + oy * unit, 'Tm');
      switch (part.face) {
        case final BuiltInFace face:
          _out.show(face.encode(part.text));
        case EmbeddedFace(:final font):
          _out.op('<${font.encodeHex(part.text)}> Tj');
      }
      // Character spacing outlives the text object.
      if (part.spacing != 0) _out.op('0 Tc');
      if (part.isHidden) _out.op('0 Tr');
      _out.op('ET');
    }
  }
}
