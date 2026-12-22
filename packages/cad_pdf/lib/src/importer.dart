import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart' show cadCapHeight;
import 'package:cad_model/cad_model.dart';
import 'package:pdf_cos/pdf_cos.dart';
import 'package:pdf_document/pdf_document.dart';
import 'package:pdf_graphics/pdf_graphics.dart';

import 'fonts.dart';
import 'import_fonts.dart';
import 'import_images.dart';
import 'import_shapes.dart';

/// Millimetres in a PDF point.
const _mm = 25.4 / 72;

/// The interpreter pauses after this many operations for other work, which
/// importing leaves none of.
const _noPause = 0x7FFFFFFF;

/// Heaviest line a lineweight can be, in millimetres. Wider ones become
/// polylines with a width.
const _heaviest = 2.11;

class PdfImportOptions {
  const PdfImportOptions({
    this.unitsPerMm = 1,
    this.units = CadUnits.millimeters,
    this.text = true,
    this.fills = true,
    this.images = true,
    this.imagePrefix = 'pdf',
  });

  /// Drawing units per millimetre of paper: 100 for a drawing in
  /// millimetres from a page at 1:100.
  final double unitsPerMm;

  /// What a drawing unit is.
  final CadUnits units;

  /// Which kinds of content to bring in, besides lines.
  final bool text, fills, images;

  /// Start of the names given to the pictures' files.
  final String imagePrefix;
}

/// The scale the page's own measuring information gives, as the length on
/// the drawing of 1 on paper (100 is 1:100), or null when it has none.
double? pdfPageScale(PdfPage page) {
  try {
    final formats = page.measure?.x;
    if (formats == null || formats.isEmpty) return null;
    final mm = switch (formats.first.unit.trim().toLowerCase()) {
      'mm' => 1.0,
      'cm' => 10.0,
      'm' => 1000.0,
      'km' => 1e6,
      'in' || '"' => 25.4,
      'ft' || "'" => 304.8,
      'yd' => 914.4,
      'mi' => 1609344.0,
      _ => null,
    };
    if (mm == null) return null;
    final scale = formats.first.conversion * mm / _mm;
    return scale.isFinite && scale > 0 ? scale : null;
  } catch (_) {
    return null; // Damaged.
  }
}

/// Turns [pages] of [document] (all of them when null, counted from 0) into
/// a drawing: lines, arcs, circles and curves, text, filled areas and
/// pictures, on the layers the PDF has. Pages go side by side, the first
/// with its lower left corner at the origin.
///
/// What can't be brought in is left out and noted in the drawing's
/// diagnostics.
Future<CadDrawing> importPdf(
  PdfDocument document, {
  List<int>? pages,
  PdfImportOptions options = const PdfImportOptions(),
}) async {
  final drawing = CadDrawing(
    units: options.units,
    layers: {'0': const CadLayer('0')},
  );
  final parts = _Parts(drawing, document.cos, options);
  final all = pages ?? [for (var i = 0; i < document.pageCount; i++) i];
  var x = 0.0;
  for (final index in all) {
    try {
      x += await _importPage(document.page(index), index, x, parts);
    } catch (e) {
      drawing.diagnostics.add(
        CadDiagnostic(
          CadDiagnosticLevel.error,
          'page ${index + 1} could not be read to the end: $e',
        ),
      );
    }
  }
  for (final MapEntry(:key, :value) in parts.leftOut.entries) {
    drawing.omitted[key] = value;
    drawing.diagnostics.add(
      CadDiagnostic(CadDiagnosticLevel.warning, '$value left out: $key'),
    );
  }
  return drawing;
}

/// Adds a page at [x], and returns the room it takes.
Future<double> _importPage(
  PdfPage page,
  int index,
  double x,
  _Parts parts,
) async {
  final cos = page.document.cos;
  final box = page.cropBox;
  // Some big sheets are in units of more than a point.
  final own = switch (cos.resolve(page.dict['UserUnit'])) {
    CosInteger(:final value) => value.toDouble(),
    CosReal(:final value) => value,
    _ => 1.0,
  };
  final k = _mm * parts.options.unitsPerMm * (own > 0 ? own : 1);
  // As the page shows, turned if it says so.
  final (a, b, c, d) = switch (page.rotation) {
    90 => (0.0, -k, k, 0.0),
    180 => (-k, 0.0, 0.0, -k),
    270 => (0.0, k, -k, 0.0),
    _ => (k, 0.0, 0.0, k),
  };
  final turned = page.rotation % 180 != 0;
  final width = k * (turned ? box.height : box.width);
  final height = k * (turned ? box.width : box.height);
  var m = PdfMatrix(a, b, c, d, 0, 0);
  final (x0, y0) = m.apply(box.left, box.bottom);
  final (x1, y1) = m.apply(box.right, box.top);
  m = PdfMatrix(a, b, c, d, x - math.min(x0, x1), -math.min(y0, y1));

  final device = _ImportDevice(
    parts,
    m,
    k,
    ClipArea(x, 0, x + width, height),
    index,
  );
  addLetterTables(cos, page.resources);
  final interpreter = PdfInterpreter(
    cos: cos,
    device: device,
    collectCharOffsets: true,
  );
  final content = page.contentBytes();
  final walk = interpreter.beginPageContent(page, content);
  try {
    // The interpreter doesn't say which layer it is on, so it runs from one
    // change of layer to the next.
    for (final (count, layer) in _layerChanges(page, content)) {
      if (await walk.advance(operations: count, yieldInterval: _noPause)) break;
      device.layer = parts.layer(layer);
    }
    await walk.advance(yieldInterval: _noPause);
  } finally {
    walk.abandon();
  }
  device.layer = '0';
  interpreter.drawAnnotations(page, skipSubtypes: const {'Link', 'Widget'});
  device.finish();
  return width * 1.1;
}

/// Where the content of [page] goes to another layer: how many operations
/// after the last change, and to which, null being none.
Iterable<(int, String?)> _layerChanges(PdfPage page, Uint8List content) sync* {
  final cos = page.document.cos;
  final properties = cos.resolve(page.resources['Properties']);
  if (properties is! CosDictionary) return;
  final open = <String?>[];
  final cursor = ContentStreamParser.cursor(content);
  var count = 0;
  while (true) {
    final String? op;
    try {
      op = cursor.nextOperator();
    } catch (_) {
      return; // Damaged; the interpreter stops here too.
    }
    if (op == null) return;
    count++;
    final before = open.lastOrNull;
    switch (op) {
      case 'BMC':
        open.add(before);
      case 'BDC':
        final args = cursor.takeOperation().operands;
        var layer = before;
        if (args case [CosName(value: 'OC'), CosName(:final value), ...]) {
          layer = _groupName(cos, properties[value]) ?? before;
        }
        open.add(layer);
      case 'EMC':
        if (open.isNotEmpty) open.removeLast();
      default:
        continue;
    }
    if (open.lastOrNull != before) {
      yield (count, open.lastOrNull);
      count = 0;
    }
  }
}

/// The name of a layer, or of the first of several.
String? _groupName(CosDocument cos, CosObject? object) {
  final group = cos.resolve(object);
  if (group is! CosDictionary) return null;
  if (cos.resolve(group['Name']) case CosString(:final text)) return text;
  final groups = cos.resolve(group['OCGs']);
  final first = groups is CosArray && groups.items.isNotEmpty
      ? cos.resolve(groups.items.first)
      : groups;
  if (first is! CosDictionary) return null;
  final name = cos.resolve(first['Name']);
  return name is CosString ? name.text : null;
}

/// What the pages share.
class _Parts {
  _Parts(this.drawing, this.cos, this.options);

  final CadDrawing drawing;
  final CosDocument cos;
  final PdfImportOptions options;
  final leftOut = <String, int>{};
  late final images = ImportedImages(cos, drawing.images, options.imagePrefix);

  void skip(String what) => leftOut[what] = (leftOut[what] ?? 0) + 1;

  static final _notAllowed = RegExp(r'[<>/\\":;?*|=`,\x00-\x1F]');

  String layer(String? name) {
    final clean = name?.replaceAll(_notAllowed, '_').trim() ?? '';
    if (clean.isEmpty) return '0';
    if (drawing.layer(clean) case final l?) return l.name;
    drawing.layers[clean] = CadLayer(clean);
    return clean;
  }

  /// [dashes] in drawing units.
  CadLinetypeRef linetype(List<double> dashes) {
    var d = [for (final v in dashes) v.isFinite && v > 0 ? v : 0.0];
    if (d.every((v) => v == 0)) return CadLinetypeRef.byLayer;
    if (d.length.isOdd) d = [...d, ...d];
    final pattern = [for (final (i, v) in d.indexed) i.isEven ? v : -v];
    for (final l in drawing.linetypes.values) {
      if (l.pattern.length == pattern.length &&
          pattern.indexed.every(
            (p) => (l.pattern[p.$1] - p.$2).abs() <= 1e-3 * l.patternLength,
          )) {
        return CadLinetypeRef.named(l.name);
      }
    }
    // Named after its lengths, so that it can't be taken for another one in
    // a drawing this goes into.
    final name = [
      'PDF',
      for (final v in d) '${double.parse(v.toStringAsPrecision(4))}',
    ].join('_');
    drawing.linetypes[name] = CadLinetype(name, pattern: pattern);
    return CadLinetypeRef.named(name);
  }

  _Font font(PdfTextRun run) {
    // The font of a hidden text says nothing about the letters that show.
    final font = run.invisible
        ? _Font.of('', serif: false)
        : _Font.of(run.fontName ?? '', serif: run.serif);
    drawing.textStyles[font.style] ??= CadTextStyle(
      font.style,
      font: font.file,
    );
    return font;
  }
}

/// A font of the PDF as the drawing has it.
class _Font {
  const _Font(this.style, this.file, this._face, [this._narrow = 1]);

  factory _Font.of(String pdfName, {required bool serif}) {
    // Embedded parts of fonts are called ABCDEF+Arial-BoldMT.
    final name = pdfName.replaceFirst(RegExp(r'^[A-Z]{6}\+'), '');
    final lower = name.toLowerCase();
    final bold = RegExp('bold|black|heavy|demi').hasMatch(lower);
    final italic = RegExp('italic|obl').hasMatch(lower);
    String file(String regular, String b, String i, String bi) =>
        '${bold ? (italic ? bi : b) : (italic ? i : regular)}.ttf';
    final suffix = '${bold ? ' Bold' : ''}${italic ? ' Italic' : ''}';
    if (lower.contains('courier') || lower.contains('mono')) {
      return _Font(
        'Courier New$suffix',
        file('cour', 'courbd', 'couri', 'courbi'),
        _courier,
      );
    }
    // Many condensed sans faces are marked as having serifs.
    final sans = RegExp('arial|helvet|sans|univers|swiss|gothic');
    if (lower.contains('times') || serif && !sans.hasMatch(lower)) {
      return _Font(
        'Times New Roman$suffix',
        file('times', 'timesbd', 'timesi', 'timesbi'),
        bold ? _timesBold : _times,
      );
    }
    final face = bold ? _arialBold : _arial;
    if (RegExp('narrow|condensed').hasMatch(lower)) {
      return _Font(
        'Arial Narrow$suffix',
        file('arialn', 'arialnb', 'arialni', 'arialnbi'),
        face,
        0.82,
      );
    }
    return _Font(
      'Arial$suffix',
      file('arial', 'arialbd', 'ariali', 'arialbi'),
      face,
    );
  }

  static final _arial = BuiltInFace.standard('', PdfStandardFont.helvetica);
  static final _arialBold = BuiltInFace.standard(
    '',
    PdfStandardFont.helveticaBold,
  );
  static final _times = BuiltInFace.standard('', PdfStandardFont.times);
  static final _timesBold = BuiltInFace.standard('', PdfStandardFont.timesBold);
  static final _courier = BuiltInFace.standard('', PdfStandardFont.courier);

  final String style, file;
  final BuiltInFace _face;
  final double _narrow;

  /// Width of [text] in ems, or null when it isn't known.
  double? widthOf(String text) {
    var w = 0.0;
    for (final r in text.runes) {
      final a = _face.advance(r);
      if (a == null) return null;
      w += a;
    }
    return w * _narrow;
  }
}

/// How a line looks.
class _Pen {
  const _Pen(this.props, this.width);
  final CadEntityProps props;
  final double width;

  bool same(_Pen o) =>
      width == o.width &&
      props.layer == o.props.layer &&
      props.color == o.props.color &&
      props.lineweight == o.props.lineweight &&
      props.linetype.name == o.props.linetype.name;
}

/// Text that may still go on.
class _Line {
  _Line(
    this.props,
    this.font,
    this.at,
    this.angle,
    this.height,
    this.oblique, {
    required this.mirrored,
  });

  final CadEntityProps props;
  final _Font font;
  final Pt at;

  /// Direction it reads in, in radians, and the size of its em.
  final double angle, height;
  final double oblique;
  final bool mirrored;
  final text = StringBuffer();

  /// How far it goes from [at].
  double length = 0;
}

/// Makes entities of what a page shows.
class _ImportDevice implements PdfDevice {
  _ImportDevice(this.parts, this.m, this.k, this.clip, this.page)
    : tolerance = 0.02 * k,
      sheet = clip,
      _first = parts.drawing.modelSpace.length;

  final _Parts parts;

  /// From the page to the drawing, and its scale.
  final PdfMatrix m;
  final double k;

  /// How far off a shape may be: PDF coordinates are rounded.
  final double tolerance;
  final ClipArea sheet;
  final int page;

  ClipArea clip;
  final _saved = <ClipArea>[];

  String _layer = '0';
  set layer(String name) {
    _layer = name;
  }

  List<CadEntity> get _out => parts.drawing.modelSpace;

  /// The line being drawn, while the next may go on from its end.
  Outline? _open;
  _Pen? _pen;
  _Line? _line;

  /// The first entity of the page.
  final int _first;

  /// Lines and areas small enough to be letters, by their place in [_out].
  final _shapes = <(int, CadBounds)>[];

  void _noteShapes(int from, CadBounds b) {
    if (b.width > 30 * parts.options.unitsPerMm) return;
    if (b.height > 30 * parts.options.unitsPerMm) return;
    for (var i = from; i < _out.length; i++) {
      _shapes.add((i, b));
    }
  }

  void _flush() {
    _endLine();
    _endText();
  }

  void finish() {
    _flush();
    _replaceShapes();
  }

  Pt _at(double x, double y) {
    final p = m.apply(x, y);
    return (x: p.$1, y: p.$2);
  }

  // --- State

  @override
  void save() => _saved.add(clip);

  @override
  void restore() {
    if (_saved.isNotEmpty) clip = _saved.removeLast();
  }

  @override
  void clipPath(PdfPath path, PdfFillRule rule) {
    clip = clip.within([for (final o in _outlines(path)) o.flatten()]);
  }

  @override
  void setBlendMode(PdfBlendMode mode) {}

  @override
  void setOverprint({
    required bool fill,
    required bool stroke,
    required int mode,
  }) {}

  @override
  void beginGroup(double alpha, {bool knockout = false}) {}

  @override
  void endGroup() {}

  @override
  void beginSoftMasked() {}

  @override
  void endSoftMasked({
    required bool luminosity,
    required PdfRect backdrop,
    required void Function() drawMask,
    double backdropLuminance = 0,
    double transferScale = 1,
    double transferOffset = 0,
  }) {}

  // --- Lines

  CadEntityProps _props(PdfColor c, double alpha) {
    // Drawings have no transparency, so it goes towards the paper's white.
    int part(double v) =>
        ((v * alpha + 1 - alpha).clamp(0.0, 1.0) * 255).round();
    final rgb = part(c.red) << 16 | part(c.green) << 8 | part(c.blue);
    return CadEntityProps(
      layer: _layer,
      // Black shows on a dark background as AutoCAD's 7 does.
      color: rgb == 0 ? const CadIndexColor(7) : CadTrueColor(rgb),
    );
  }

  @override
  void strokePath(
    PdfPath path,
    PdfColor color,
    PdfStroke stroke,
    double alpha,
  ) {
    if (alpha < 0.02) return;
    _endText();
    final mm = stroke.width * k / parts.options.unitsPerMm;
    final wide = mm > _heaviest * 1.05;
    final pen = _Pen(
      _props(color, alpha).copyWith(
        lineweight: wide ? CadLineweight.byLayer : _lineweight(mm),
        linetype: stroke.dashArray.isEmpty
            ? null
            : parts.linetype([for (final d in stroke.dashArray) d * k]),
      ),
      wide ? stroke.width * k : 0,
    );
    for (final o in _outlines(path)) {
      if (o.pieces.isEmpty) continue;
      final b = o.bounds;
      if (clip.misses(b)) continue;
      if (clip.holds(b)) {
        _stroke(o, pen);
        continue;
      }
      for (final run in clip.clipLine(o.flatten())) {
        _stroke(
          Outline(run.first)
            ..pieces.addAll([for (final p in run.skip(1)) ArcPiece(p)]),
          pen,
        );
      }
    }
  }

  static const _weights = [
    0, 5, 9, 13, 15, 18, 20, 25, 30, 35, 40, 50, 53, 60, 70, 80, 90, 100, //
    106, 120, 140, 158, 200, 211,
  ];

  /// The nearest of the lineweights drawings can have.
  static int _lineweight(double mm) => _weights.reduce(
    (a, b) => (b - mm * 100).abs() < (a - mm * 100).abs() ? b : a,
  );

  void _stroke(Outline o, _Pen pen) {
    final open = _open;
    if (open != null) {
      final e = open.end;
      final gap = math.max((e.x - o.start.x).abs(), (e.y - o.start.y).abs());
      if (!o.closed && gap <= tolerance / 10 && _pen!.same(pen)) {
        open.pieces.addAll(o.pieces);
        return;
      }
      _endLine();
    }
    if (o.closed) {
      _write(o, pen);
    } else {
      _open = o;
      _pen = pen;
    }
  }

  void _endLine() {
    if (_open case final o?) _write(o, _pen!);
    _open = null;
  }

  void _write(Outline o, _Pen pen) {
    if (pen.width == 0) findArcs(o, tolerance);
    final from = _out.length;
    _out.addAll(strokeOf(o, pen.props, tolerance, width: pen.width));
    _noteShapes(from, o.bounds);
  }

  List<Outline> _outlines(PdfPath path) {
    final out = <Outline>[];
    Outline? o;
    // A path can go on from where it was closed without a new start.
    Outline open(Outline? last) {
      if (last != null && !last.closed) return last;
      final next = Outline(last?.start ?? (x: 0, y: 0));
      out.add(next);
      return next;
    }

    final c = path.cursor();
    while (c.moveNext()) {
      switch (c.verb) {
        case PdfPathVerb.moveTo:
          o = Outline(_at(c.x1, c.y1));
          out.add(o);
        case PdfPathVerb.lineTo:
          final to = _at(c.x1, c.y1);
          o = open(o);
          if (to != o.end) o.pieces.add(ArcPiece(to));
        case PdfPathVerb.cubicTo:
          o = open(o);
          o.pieces.add(
            curveOrArc(
              o.end,
              _at(c.x1, c.y1),
              _at(c.x2, c.y2),
              _at(c.x3, c.y3),
              tolerance,
            ),
          );
        case PdfPathVerb.close:
          o?.closed = true;
      }
    }
    return out;
  }

  // --- Areas

  @override
  void fillPath(PdfPath path, PdfColor color, PdfFillRule rule, double alpha) {
    if (alpha >= 0.02) _fill(path, _props(color, alpha));
  }

  @override
  void fillPathGradient(
    PdfPath path,
    PdfFillRule rule,
    PdfGradient gradient,
    double alpha,
  ) {
    if (alpha >= 0.02) _fill(path, _props(gradient.averageColor, alpha));
  }

  @override
  void fillMesh(PdfMesh mesh, double alpha) => parts.skip('shaded area');

  static const _white = CadTrueColor(0xFFFFFF);

  void _fill(PdfPath path, CadEntityProps props) {
    _flush();
    if (!parts.options.fills) return;
    final outlines = [
      for (final o in _outlines(path))
        if (o.pieces.length > 1 || o.pieces.any((p) => p is CurvePiece)) o,
    ];
    if (outlines.isEmpty) return;
    final b = CadBounds();
    for (final o in outlines) {
      b.addBounds(o.bounds);
    }
    if (clip.misses(b)) return;
    if (clip.holds(b)) {
      _area(outlines, props);
      return;
    }
    final loops = clip.clipFill([for (final o in outlines) o.flatten()]);
    if (loops == null) {
      // Better too much of it than none.
      _area(outlines, props);
      return;
    }
    _area([
      for (final l in loops)
        Outline(l.first)
          ..pieces.addAll([for (final p in l.skip(1)) ArcPiece(p)]),
    ], props);
  }

  void _area(List<Outline> outlines, CadEntityProps props) {
    if (outlines.isEmpty) return;
    final b = CadBounds();
    for (final o in outlines) {
      b.addBounds(o.bounds);
    }
    if (props.color == _white) {
      // The paper itself.
      if (b.width >= (sheet.right - sheet.left) * 0.98 &&
          b.height >= (sheet.top - sheet.bottom) * 0.98) {
        return;
      }
      if (outlines.length == 1) {
        _out.add(
          CadWipeout(
            props.copyWith(color: CadColor.byLayer),
            boundary: [
              for (final p in _corners(outlines.single.flatten()))
                CadVec3(p.x, p.y),
            ],
            frame: false,
          ),
        );
        return;
      }
    }
    _out.add(
      CadHatch(
        props,
        solid: true,
        pattern: 'SOLID',
        loops: [
          for (final o in outlines)
            if (o.pieces.any((p) => p is CurvePiece))
              [
                for (final p in _corners(o.flatten()))
                  CadPolylineVertex(p.x, p.y),
              ]
            else
              _openLoop(verticesOf(o.start, o.pieces)),
        ],
      ),
    );
    _noteShapes(_out.length - 1, b);
  }

  /// Without the first corner again at the end.
  static List<Pt> _corners(List<Pt> l) =>
      l.length > 2 && l.first == l.last ? l.sublist(0, l.length - 1) : l;

  static List<CadPolylineVertex> _openLoop(List<CadPolylineVertex> v) =>
      v.length > 2 && v.first.x == v.last.x && v.first.y == v.last.y
      ? v.sublist(0, v.length - 1)
      : v;

  // --- Text

  @override
  void drawText(PdfTextRun run) {
    if (run.invisible) {
      // Scans have their text under the picture, to search in. It is of use
      // only where the letters are drawn as shapes, which it can replace.
      if (run.overlaysDrawnText && parts.options.text) _overlay(run);
      return;
    }
    if ((run.fill ? run.fillAlpha : run.strokeAlpha) < 0.02) return;
    _endLine();
    final color = run.fill ? run.color : run.strokeColor ?? run.color;
    final alpha = run.fill ? run.fillAlpha : run.strokeAlpha;
    final props = _props(color, alpha);
    // Spaces, or nothing; codes no letter is known for have a width.
    if (run.text.isEmpty ? run.width == 0 : run.text.trim().isEmpty) return;
    if (!parts.options.text || !_readable(run.text)) {
      _endText();
      if (parts.options.text && !_outlineText(run, props)) {
        parts.skip('text without its letters');
      }
      return;
    }
    for (final w in _words(run)) {
      final line = _lineOf(run, w, props);
      if (line == null) continue;
      if (!_goesOn(line, spaced: w.text.startsWith(' '))) {
        _endText();
        _line = line;
      }
    }
  }

  /// [run] in the parts it is really in, as tables are often one text with
  /// wide gaps: their letters, and where they start and end in ems.
  static List<({String text, double from, double to})> _words(PdfTextRun run) {
    final at = run.charOffsets, text = run.text;
    final whole = (
      text: text,
      from: run.leadingSpace,
      to: run.visibleWidth ?? run.width,
    );
    if (at == null ||
        at.length != text.length + 1 ||
        math.max(run.letterSpacing, run.wordSpacing) < 0.8) {
      return [whole];
    }
    final out = <({String text, double from, double to})>[];
    var start = 0;
    for (var i = 0; i < text.length; i++) {
      final gap = run.letterSpacing + (text[i] == ' ' ? run.wordSpacing : 0);
      if (gap < 0.8 && i < text.length - 1) continue;
      final part = text.substring(start, i + 1);
      if (part.trim().isNotEmpty) {
        final before = part.length - part.trimLeft().length;
        final after = part.length - part.trimRight().length;
        out.add((
          text: part.trim(),
          from: at[start + before],
          to: at[i + 1 - after] - (after == 0 ? gap : run.letterSpacing),
        ));
      }
      start = i + 1;
    }
    return out;
  }

  /// The part [w] of [run] as a text of its own; null when it doesn't show.
  _Line? _lineOf(
    PdfTextRun run,
    ({String text, double from, double to}) w,
    CadEntityProps props,
  ) {
    final text = w.text.trim();
    if (text.isEmpty) return null;
    final t = run.transform.concat(m);
    final at = t.apply(w.from, 0);
    final middle = t.apply((w.from + w.to) / 2, 0.3);
    final end = t.apply(w.to, 0.3);
    if (![at, middle, end].any((p) => clip.contains(p.$1, p.$2))) return null;
    final along = math.sqrt(t.a * t.a + t.b * t.b);
    final det = t.a * t.d - t.b * t.c;
    if (along == 0 || det == 0) return null;
    final height = det.abs() / along;
    // How far the letters lean over: where up goes along the line.
    final lean = (t.a * t.c + t.b * t.d) / along;
    return _Line(
        props,
        parts.font(run),
        (x: at.$1, y: at.$2),
        math.atan2(t.b, t.a),
        height,
        math.atan2(lean, height),
        mirrored: det < 0,
      )
      ..text.write(text)
      ..length = (w.to - w.from) * along;
  }

  /// Adds [next] to the text before it when it goes on on the same line.
  bool _goesOn(_Line next, {required bool spaced}) {
    final l = _line;
    if (l == null) return false;
    final dx = next.at.x - l.at.x, dy = next.at.y - l.at.y;
    final go = dx * math.cos(l.angle) + dy * math.sin(l.angle);
    final off = -dx * math.sin(l.angle) + dy * math.cos(l.angle);
    final gap = (go - l.length) / l.height;
    if (l.font.style != next.font.style ||
        l.props.color != next.props.color ||
        l.props.layer != next.props.layer ||
        l.mirrored != next.mirrored ||
        (l.height - next.height).abs() > l.height * 0.02 ||
        (l.angle - next.angle).abs() > 1e-3 ||
        (l.oblique - next.oblique).abs() > 0.01 ||
        off.abs() > l.height * 0.05 ||
        gap < -0.3 ||
        gap > 0.8) {
      return false;
    }
    if (gap > 0.15 || spaced) l.text.write(' ');
    l.text.write(next.text);
    l.length = go + next.length;
    return true;
  }

  // --- Text whose letters are drawn as shapes

  final _overlays = <_Line>[];

  void _overlay(PdfTextRun run) {
    if (!_readable(run.text)) return;
    for (final w in _words(run)) {
      final line = _lineOf(run, w, const CadEntityProps());
      if (line != null) _overlays.add(line);
    }
  }

  /// Puts the texts in place of the shapes that draw them.
  void _replaceShapes() {
    if (_overlays.isEmpty) return;
    // Shapes by where their middle is, in squares of 5 mm of paper.
    final cell = 5 * parts.options.unitsPerMm;
    (int, int) square(double x, double y) =>
        ((x / cell).floor(), (y / cell).floor());
    final shapes = <(int, int), List<(int, CadBounds)>>{};
    for (final (i, b) in _shapes) {
      final at = square((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
      (shapes[at] ??= []).add((i, b));
    }
    final gone = <int>{};
    final texts = <int, CadText>{};
    for (final l in _overlays) {
      final h = l.height, c = math.cos(l.angle), s = math.sin(l.angle);
      final up = l.mirrored ? -1 : 1;
      bool inside(double x, double y) {
        final dx = x - l.at.x, dy = y - l.at.y;
        final along = dx * c + dy * s, above = (dy * c - dx * s) * up;
        return along > -h * 0.2 &&
            along < l.length + h * 0.3 &&
            above > -h * 0.4 &&
            above < h * 1.2;
      }

      final box = CadBounds();
      for (final (x, y) in [
        (0.0, -h * 0.4),
        (0.0, h * 1.2),
        (l.length, -h * 0.4),
        (l.length, h * 1.2),
      ]) {
        box.add(l.at.x + x * c - y * up * s, l.at.y + x * s + y * up * c);
      }
      final (x0, y0) = square(box.minX, box.minY);
      final (x1, y1) = square(box.maxX, box.maxY);
      final letters = <int>[];
      for (var x = x0; x <= x1; x++) {
        for (var y = y0; y <= y1; y++) {
          for (final (i, b) in shapes[(x, y)] ?? const <(int, CadBounds)>[]) {
            if (!gone.contains(i) &&
                inside(b.minX, b.minY) &&
                inside(b.maxX, b.maxY) &&
                inside(b.minX, b.maxY) &&
                inside(b.maxX, b.minY)) {
              letters.add(i);
            }
          }
        }
      }
      if (letters.isEmpty) continue; // It has a picture under it.
      letters.sort();
      gone.addAll(letters);
      // Here the capitals are as high as the font's size.
      texts[letters.first] = _textOf(l, _out[letters.first].props, 1);
    }
    final kept = [
      for (var i = _first; i < _out.length; i++)
        if (texts[i] case final t?) t else if (!gone.contains(i)) _out[i],
    ];
    _out
      ..length = _first
      ..addAll(kept);
  }

  /// False for codes the PDF doesn't say the letters of.
  static bool _readable(String text) =>
      text.isNotEmpty &&
      text.runes.every(
        (r) => r >= 0x20 && r != 0xFFFD && !(r >= 0xE000 && r <= 0xF8FF),
      );

  /// Draws the letters of [run] as areas.
  bool _outlineText(PdfTextRun run, CadEntityProps props) {
    if (!run.hasOutlines) return false;
    for (final g in run.glyphs!) {
      final outline = g.outline;
      if (outline == null) continue;
      final t = run.transform;
      final path = PdfPathBuilder();
      final c = outline.cursor();
      (double, double) at(double x, double y) =>
          t.apply(x + g.offset, y + g.offsetY);
      while (c.moveNext()) {
        final (x1, y1) = at(c.x1, c.y1);
        switch (c.verb) {
          case PdfPathVerb.moveTo:
            path.moveTo(x1, y1);
          case PdfPathVerb.lineTo:
            path.lineTo(x1, y1);
          case PdfPathVerb.cubicTo:
            final (x2, y2) = at(c.x2, c.y2);
            final (x3, y3) = at(c.x3, c.y3);
            path.cubicTo(x1, y1, x2, y2, x3, y3);
          case PdfPathVerb.close:
            path.close();
        }
      }
      _fill(path.takePath(), props);
    }
    return true;
  }

  void _endText() {
    final l = _line;
    _line = null;
    if (l == null) return;
    _out.add(_textOf(l, l.props, cadCapHeight));
  }

  /// [capitals] is the height of capitals as part of the font's size.
  static CadText _textOf(_Line l, CadEntityProps props, double capitals) {
    final text = l.text.toString();
    final height = l.height * capitals;
    final own = l.font.widthOf(text);
    var factor = own == null || own == 0
        ? 1.0
        : l.length * cadCapHeight / (own * height);
    if ((factor - 1).abs() < 0.01) factor = 1;
    // Seen from behind, a mirrored text reads the right way.
    final flip = l.mirrored ? -1.0 : 1.0;
    return CadText(
      props.copyWith(
        lineweight: CadLineweight.byLayer,
        linetype: CadLinetypeRef.byLayer,
      ),
      text: text.replaceAll('%%', '%%%%%%'),
      position: CadVec3(l.at.x * flip, l.at.y),
      height: height,
      rotation: l.mirrored ? math.pi - l.angle : l.angle,
      widthFactor: factor.clamp(0.1, 10),
      oblique: l.oblique.abs() < 0.01 ? 0 : l.oblique,
      style: l.font.style,
      normal: CadVec3(0, 0, flip),
    );
  }

  // --- Pictures

  @override
  void drawImage(PdfImageRequest request) {
    _flush();
    if (!parts.options.images || request.alpha < 0.02) return;
    final t = request.transform.concat(m);
    final b = CadBounds();
    for (final (x, y) in const [
      (0.0, 0.0),
      (1.0, 0.0),
      (0.0, 1.0),
      (1.0, 1.0),
    ]) {
      final p = t.apply(x, y);
      b.add(p.$1, p.$2);
    }
    if (clip.misses(b)) return;
    final image = parts.images.add(request, page);
    if (image == null) {
      parts.skip('picture in a format that can\'t be read');
      return;
    }
    final (:file, width: w, height: h) = image;
    _out.add(
      CadImage(
        CadEntityProps(layer: _layer),
        path: file,
        position: CadVec3(t.e, t.f),
        u: CadVec3(t.a / w, t.b / w),
        v: CadVec3(t.c / h, t.d / h),
        pixelWidth: w.toDouble(),
        pixelHeight: h.toDouble(),
        clip: _clipOf(t, w, h, b),
        clipped: !clip.holds(b),
        fade: ((1 - request.alpha) * 100).round(),
        frame: false,
      ),
    );
  }

  /// The part of a picture of [w] by [h] pixels that shows.
  List<CadVec3> _clipOf(PdfMatrix t, int w, int h, CadBounds b) {
    if (clip.holds(b)) return const [];
    final corners = <Pt>[
      for (final (x, y) in const [(0, 0), (1, 0), (1, 1), (0, 1)])
        switch (t.apply(x.toDouble(), y.toDouble())) {
          (final x, final y) => (x: x, y: y),
        },
    ];
    final back = t.inverted();
    if (back == null) return const [];
    var shown = clip.clipFill([corners]);
    if (shown == null || shown.length != 1) {
      // At least the box around it.
      final ClipArea(:left, :bottom, :right, :top) = clip;
      shown = ClipArea(left, bottom, right, top).clipFill([corners])!;
    }
    if (shown.length != 1) return const [];
    return [
      for (final p in shown.single)
        switch (back.apply(p.x, p.y)) {
          (final x, final y) => CadVec3(x * w - 0.5, (1 - y) * h - 0.5),
        },
    ];
  }
}
