import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// A paper size in millimetres.
class CadPaper {
  const CadPaper(this.width, this.height, {this.margin = 10});

  final double width, height;

  /// Left free all round when a drawing is scaled to fit.
  final double margin;

  static const a0 = CadPaper(841, 1189);
  static const a1 = CadPaper(594, 841);
  static const a2 = CadPaper(420, 594);
  static const a3 = CadPaper(297, 420);
  static const a4 = CadPaper(210, 297);
  static const letter = CadPaper(215.9, 279.4);
  static const legal = CadPaper(215.9, 355.6);
  static const tabloid = CadPaper(279.4, 431.8);
  static const ansiC = CadPaper(431.8, 558.8);
  static const ansiD = CadPaper(558.8, 863.6);
  static const ansiE = CadPaper(863.6, 1117.6);

  static const _iso = [a4, a3, a2, a1, a0];
  static const _all = [
    ..._iso, //
    letter, legal, tabloid, ansiC, ansiD, ansiE,
  ];

  /// This paper the way round that suits [width] by [height].
  CadPaper turnedFor(double width, double height) =>
      (width > height) == (this.width > this.height)
      ? this
      : CadPaper(this.height, this.width, margin: margin);
}

/// Where a drawing sits on its page.
class PagePlacement {
  const PagePlacement({
    required this.width,
    required this.height,
    required this.unitsPerMm,
    required this.x0,
    required this.y0,
  });

  /// Paper, in millimetres.
  final double width, height;
  final double unitsPerMm;

  /// Drawing coordinates of the page's lower-left corner.
  final double x0, y0;
}

/// Biggest side a PDF page can have: 14400 points.
const maxPageMm = 5080.0;

/// Places [content] (the extents of what shows). [page] and [unitsPerMm]
/// are the drawing's own; [paper] replaces them, scaling to fit, and
/// [scale] (drawing units per millimetre) keeps that paper to a scale.
PagePlacement placeOnPage({
  required CadBounds content,
  required bool isModel,
  CadPageSetup? page,
  double? unitsPerMm,
  CadPaper? paper,
  double? scale,
}) {
  double? usable(double? v) => v != null && v.isFinite && v > 0 ? v : null;
  final own = usable(unitsPerMm);
  final asked = usable(scale);
  if (content.isEmpty) {
    content = CadBounds()..add(0, 0);
  }

  if (paper == null &&
      asked == null &&
      page != null &&
      page.width <= maxPageMm &&
      page.height <= maxPageMm &&
      (own != null || page.area != CadPlotArea.layout)) {
    return _fromSetup(page, content, own);
  }

  if (paper == null && (asked ?? own) != null) {
    // The scale is known and the paper isn't: a DGN sheet, whose border is
    // usually drawn to the paper's edge.
    final u = asked ?? own!;
    final w = content.width / u, h = content.height / u;
    final sheet = _sheetFor(w, h);
    if (sheet != null) return _centered(content, sheet, u);
    if ((asked != null || !isModel) && w <= maxPageMm && h <= maxPageMm) {
      return _centered(content, CadPaper(w, h), u);
    }
  }

  final sheet = (paper ?? CadPaper.a3).turnedFor(content.width, content.height);
  return _centered(content, sheet, asked ?? _fit(content, sheet));
}

PagePlacement _fromSetup(CadPageSetup page, CadBounds content, double? own) {
  final left = page.left + page.offsetX, bottom = page.bottom + page.offsetY;
  if (page.area == CadPlotArea.layout) {
    return PagePlacement(
      width: page.width,
      height: page.height,
      unitsPerMm: own!,
      x0: -left * own,
      y0: -bottom * own,
    );
  }
  final area = page.window ?? content;
  final roomX = math.max(1.0, page.width - page.left - page.right);
  final roomY = math.max(1.0, page.height - page.bottom - page.top);
  final u = own == null || page.scaleToFit
      ? _ratio(area.width, area.height, roomX, roomY)
      : own;
  final x = page.centered ? page.left + (roomX - area.width / u) / 2 : left;
  final y = page.centered
      ? page.bottom + (roomY - area.height / u) / 2
      : bottom;
  return PagePlacement(
    width: page.width,
    height: page.height,
    unitsPerMm: u,
    x0: area.minX - x * u,
    y0: area.minY - y * u,
  );
}

/// The standard sheet [w] by [h] mm was drawn for: one it matches, or the
/// smallest ISO sheet that holds it.
CadPaper? _sheetFor(double w, double h) {
  bool about(double a, double b) => (a - b).abs() <= b * 0.02;
  for (final p in CadPaper._all) {
    final t = p.turnedFor(w, h);
    if (about(w, t.width) && about(h, t.height)) return t;
  }
  for (final p in CadPaper._iso) {
    final t = p.turnedFor(w, h);
    if (w <= t.width && h <= t.height) return t;
  }
  return null;
}

double _fit(CadBounds content, CadPaper p) => _ratio(
  content.width,
  content.height,
  math.max(1, p.width - p.margin * 2),
  math.max(1, p.height - p.margin * 2),
);

/// Units per millimetre at which [w] by [h] units fill [roomX] by [roomY].
double _ratio(double w, double h, double roomX, double roomY) {
  final u = math.max(w / roomX, h / roomY);
  return u > 0 && u.isFinite ? u : 1;
}

PagePlacement _centered(CadBounds b, CadPaper p, double u) => PagePlacement(
  width: p.width,
  height: p.height,
  unitsPerMm: u,
  x0: (b.minX + b.maxX) / 2 - p.width / 2 * u,
  y0: (b.minY + b.maxY) / 2 - p.height / 2 * u,
);
