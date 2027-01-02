import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cad_icon_art.dart';

/// DartCAD's own icons, one for each tool. [paintGlyph] draws them.
enum CadGlyph {
  // Draw.
  line,
  polyline,
  circle,
  arc,
  rectangle,
  ellipse,
  polygon,
  point,
  spline,
  constructionLine,
  ray,
  donut,
  cloud,
  hatch,
  divide,
  measurePoints,
  // Modify.
  move,
  copy,
  rotate,
  scale,
  mirror,
  offset,
  stretch,
  trim,
  extend,
  fillet,
  chamfer,
  breakLine,
  array,
  polarArray,
  join,
  explode,
  matchProperties,
  erase,
  lengthen,
  align,
  editPolyline,
  removeDuplicates,
  purge,
  // Annotate.
  text,
  mtext,
  find,
  dimension,
  dimAligned,
  dimRadius,
  dimDiameter,
  dimAngular,
  dimOrdinate,
  dimContinue,
  dimBaseline,
  dimStyle,
  textStyle,
  leader,
  // Blocks and files brought in.
  block,
  insert,
  blockPanel,
  devTools,
  linkFile,
  linkPanel,
  editBlock,
  closeBlock,
  attribute,
  editAttributes,
  updateAttributes,
  importPdf,
  tracePhoto,
  tracePaper,
  importStep,
  scan,
  scanAlign,
  scanSlice,
  scanFit,
  scanCompare,
  fonts,
  // Layers and selection.
  layers,
  layerIsolate,
  layerRestore,
  layerOff,
  layerOn,
  layerFreeze,
  layerThaw,
  layerLock,
  layerUnlock,
  layerCurrent,
  toCurrentLayer,
  selectSimilar,
  isolate,
  hide,
  show,
  selectAll,
  // Inquiry.
  measure,
  area,
  list,
  id,
  calculator,
  info,
  // Layouts.
  newLayout,
  newView,
  viewport,
  clipViewport,
  viewportPanel,
  fourViews,
  alignViewports,
  viewportSettings,
  viewportLayers,
  modelSpace,
  paperSpace,
  pageSetup,
  // Files and editing.
  newFile,
  open,
  sampleModel,
  save,
  saveAs,
  saveDwg,
  exportPdf,
  print,
  undo,
  redo,
  cut,
  paste,
  copyBase,
  pasteOriginal,
  // Getting around, and what is shown.
  select,
  pan,
  zoomWindow,
  zoomExtents,
  zoomSelection,
  zoomIn,
  zoomOut,
  lineweights,
  darkBackground,
  backgroundColors,
  sidePanel,
  properties,
  layerPanel,
  commandLine,
  resetPanels,
  // Seen from.
  orbit,
  plan,
  viewTop,
  viewBottom,
  viewFront,
  viewBack,
  viewLeft,
  viewRight,
  viewSouthwest,
  viewSoutheast,
  viewNortheast,
  viewNorthwest,
  perspective,
  // Drawn as.
  styleWireframe,
  styleHidden,
  styleShaded,
  styleShadedEdges,
  styleXray,
  styleRealistic,
  styleConceptual,
  styleGrays,
  styleSketchy,
  // Solids.
  solids,
  box,
  wedge,
  cylinder,
  cone,
  sphere,
  torus,
  extrude,
  revolve,
  sweep,
  helix,
  loft,
  ruledShell,
  pressPull,
  shell,
  material,
  cutView,
  light,
  union,
  subtract,
  intersect,
  filletEdge,
  chamferEdge,
  thread,
  // Any object in space.
  move3d,
  rotate3d,
  rotateAxis,
  scale3d,
  mirror3d,
  array3d,
  // Assemblies.
  assemble,
  mate,
  clash,
  partsList,
  historyTree,
  // Sheet metal.
  sheetMetal,
  newSheetMetal,
  sheetSketch,
  flange,
  addEdge,
  hem,
  jog,
  bend,
  closeCorner,
  miter,
  holeRound,
  holeRectangular,
  stampRound,
  stampRectangular,
  louvre,
  bead,
  stiffener,
  unbend,
  bendTable,
  history,
  placeFlat,
  lasercut,
  exportSheet,
  workshopDrawing,
  viewBase,
  viewProjected,
  viewSection,
  viewDetail,
  viewBreak,
  viewEdit,
  viewUpdate,
  flatLines,
  exportStep,
  exportStl,
  // Sketches.
  sketch,
  coincident,
  midpoint,
  horizontal,
  vertical,
  parallel,
  perpendicular,
  tangent,
  collinear,
  equal,
  symmetric,
  concentric,
  fixed,
  construction,
}

/// What an icon's colours stand for.
enum IconInk {
  /// What is there already.
  ink,

  /// The same, further back.
  soft,

  /// What the tool makes.
  blue,

  /// Points picked.
  orange,

  /// What the tool takes away.
  red,

  /// The faces of a solid: its top, left and right.
  top,
  left,
  right,
}

/// A tool's icon, in the colours of the theme's brightness. Below 24 pixels
/// it is drawn from a simpler design with heavier lines, so that it stays
/// readable; [CadIcon.small] and [CadIcon.large] are the ribbon's sizes.
class CadIcon extends StatelessWidget {
  const CadIcon(this.glyph, {super.key, this.size = small});

  static const small = 16.0, large = 32.0;

  final CadGlyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _GlyphPainter(glyph, Theme.of(context).brightness),
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.brightness);
  final CadGlyph glyph;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 32);
    paintGlyph(glyph, IconPen(canvas, brightness, small: size.width < 24));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.brightness != brightness;
}

/// Draws icons on a grid of 32 by 32, with y down.
class IconPen {
  IconPen(this.canvas, this.brightness, {required this.small});

  final Canvas canvas;
  final Brightness brightness;

  /// For the design with less in it.
  final bool small;
  bool get big => !small;

  double get _width => small ? 2.5 : 2;

  Color color(IconInk ink) {
    final dark = brightness == Brightness.dark;
    return Color(switch (ink) {
      IconInk.ink => dark ? 0xFFD8DDE6 : 0xFF3A424E,
      IconInk.soft => dark ? 0xFF818A98 : 0xFF9AA3B0,
      IconInk.blue => dark ? 0xFF5FA8FF : 0xFF1769E0,
      IconInk.orange => dark ? 0xFFFFB454 : 0xFFE07A00,
      IconInk.red => dark ? 0xFFFF7A70 : 0xFFD63A2F,
      IconInk.top => dark ? 0xFFA9D0FF : 0xFFBBD8FF,
      IconInk.left => dark ? 0xFF4C8FE0 : 0xFF6CA6F2,
      IconInk.right => dark ? 0xFF2C62A8 : 0xFF3C7DD6,
    });
  }

  Paint _stroke(IconInk ink, double? width) => Paint()
    ..color = color(ink)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width ?? _width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill(IconInk ink, double alpha) =>
      Paint()..color = color(ink).withValues(alpha: alpha);

  static Path _polygon(List<double> xy, bool close) => Path()
    ..addPolygon([
      for (var i = 0; i < xy.length; i += 2) Offset(xy[i], xy[i + 1]),
    ], close);

  /// A line through [xy], as x and y in turn.
  void line(
    List<double> xy, [
    IconInk ink = IconInk.ink,
    double? width,
    bool close = false,
  ]) => canvas.drawPath(_polygon(xy, close), _stroke(ink, width));

  void shape(List<double> xy, [IconInk ink = IconInk.ink, double? width]) =>
      line(xy, ink, width, true);

  void fill(List<double> xy, [IconInk ink = IconInk.blue, double alpha = 1]) =>
      canvas.drawPath(_polygon(xy, true), _fill(ink, alpha));

  /// Short strokes from one point to another.
  void dashes(
    double x0,
    double y0,
    double x1,
    double y1, [
    IconInk ink = IconInk.soft,
  ]) {
    final a = Offset(x0, y0), d = Offset(x1, y1) - a;
    final n = math.max(1, (d.distance / (small ? 10 : 6)).round());
    for (var i = 0; i < n; i++) {
      final p = a + d * (i / (n - 0.4)), q = a + d * ((i + 0.6) / (n - 0.4));
      line([p.dx, p.dy, q.dx, q.dy], ink);
    }
  }

  void circle(double x, double y, double r, [IconInk ink = IconInk.ink]) =>
      canvas.drawCircle(Offset(x, y), r, _stroke(ink, null));

  void disc(
    double x,
    double y,
    double r, [
    IconInk ink = IconInk.blue,
    double alpha = 1,
  ]) => canvas.drawCircle(Offset(x, y), r, _fill(ink, alpha));

  void oval(
    double x,
    double y,
    double rx,
    double ry, [
    IconInk ink = IconInk.ink,
    IconInk? fill,
  ]) {
    final r = Rect.fromCenter(
      center: Offset(x, y),
      width: 2 * rx,
      height: 2 * ry,
    );
    if (fill != null) canvas.drawOval(r, _fill(fill, 1));
    canvas.drawOval(r, _stroke(ink, null));
  }

  /// Part of a circle or ellipse, in degrees clockwise from three o'clock.
  void arc(
    double x,
    double y,
    double r,
    double from,
    double sweep, [
    IconInk ink = IconInk.ink,
    double? ry,
  ]) => canvas.drawArc(
    Rect.fromCenter(center: Offset(x, y), width: 2 * r, height: 2 * (ry ?? r)),
    from * math.pi / 180,
    sweep * math.pi / 180,
    false,
    _stroke(ink, null),
  );

  /// A path in the drawing's own words.
  void path(
    void Function(Path p) build, [
    IconInk ink = IconInk.ink,
    IconInk? fill,
    double alpha = 1,
  ]) {
    final p = Path();
    build(p);
    if (fill != null) canvas.drawPath(p, _fill(fill, alpha));
    canvas.drawPath(p, _stroke(ink, null));
  }

  /// A picked point.
  void node(double x, double y, [IconInk ink = IconInk.orange]) {
    final s = small ? 6.0 : 5.0;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(x, y), width: s, height: s),
      _fill(ink, 1),
    );
  }

  /// An arrowhead at a point, looking in a direction in degrees, clockwise
  /// from the right.
  void head(double x, double y, double degrees, [IconInk ink = IconInk.blue]) {
    final a = degrees * math.pi / 180, l = small ? 9.0 : 7.0;
    final u = Offset(math.cos(a), math.sin(a)), v = Offset(-u.dy, u.dx);
    final b = Offset(x, y) - u * l;
    final p = b + v * (l * 0.55), q = b - v * (l * 0.55);
    fill([x, y, p.dx, p.dy, q.dx, q.dy], ink);
  }

  void arrow(
    double x0,
    double y0,
    double x1,
    double y1, [
    IconInk ink = IconInk.blue,
  ]) {
    final a = math.atan2(y1 - y0, x1 - x0);
    line([x0, y0, x1 - 4 * math.cos(a), y1 - 4 * math.sin(a)], ink);
    head(x1, y1, a * 180 / math.pi, ink);
  }

  /// A box seen from a corner: the middle of its near top corner, how far it
  /// reaches sideways and how tall it is.
  void cube(
    double x,
    double y,
    double w,
    double h, {
    IconInk? top = IconInk.top,
    IconInk? left = IconInk.left,
    IconInk? right = IconInk.right,
    IconInk? edges = IconInk.ink,
  }) {
    final d = w / 2;
    final faces = [
      ([x, y, x - w, y - d, x, y - 2 * d, x + w, y - d], top),
      ([x, y, x - w, y - d, x - w, y - d + h, x, y + h], left),
      ([x, y, x + w, y - d, x + w, y - d + h, x, y + h], right),
    ];
    for (final (f, ink) in faces) {
      if (ink != null) fill(f, ink);
    }
    if (edges == null) return;
    for (final (f, _) in faces) {
      shape(f, edges, small ? 2 : 1.5);
    }
  }

  /// A sheet of paper with a folded corner.
  void page([double x = 6, double y = 3, double w = 20, double h = 26]) {
    final r = x + w, b = y + h;
    path(
      (p) => p
        ..moveTo(x, y)
        ..lineTo(r - 7, y)
        ..lineTo(r, y + 7)
        ..lineTo(r, b)
        ..lineTo(x, b)
        ..close(),
    );
    if (big) line([r - 7, y, r - 7, y + 7, r, y + 7]);
  }

  /// The letter A, from [x] with its foot at [y].
  void letterA(double x, double y, double size, [IconInk ink = IconInk.ink]) {
    final w = size * 0.8;
    line([x, y, x + w / 2, y - size, x + w, y], ink, small ? 3 : 2.5);
    line(
      [x + w * 0.2, y - size * 0.34, x + w * 0.8, y - size * 0.34],
      ink,
      small ? 2.5 : 2,
    );
  }
}
