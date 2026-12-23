import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'affine.dart';
import 'measure.dart';

/// [v] with some fields replaced.
CadViewport copyViewport(
  CadViewport v, {
  CadEntityProps? props,
  CadVec3? center,
  double? width,
  double? height,
  CadVec3? viewCenter,
  double? viewHeight,
  CadVec3? viewTarget,
  CadVec3? viewDirection,
  double? twist,
  List<String>? frozenLayers,
  bool? on,
  bool? locked,
  CadViewStyle? style,
  CadEntity? boundary,
  String? name,
  Map<String, CadLayerLook>? layerLooks,
}) => CadViewport(
  props ?? v.props,
  center: center ?? v.center,
  width: width ?? v.width,
  height: height ?? v.height,
  viewCenter: viewCenter ?? v.viewCenter,
  viewHeight: viewHeight ?? v.viewHeight,
  viewTarget: viewTarget ?? v.viewTarget,
  viewDirection: viewDirection ?? v.viewDirection,
  twist: twist ?? v.twist,
  frozenLayers: frozenLayers ?? v.frozenLayers,
  on: on ?? v.on,
  locked: locked ?? v.locked,
  style: style ?? v.style,
  boundary: boundary ?? v.boundary,
  name: name ?? v.name,
  layerLooks: layerLooks ?? v.layerLooks,
);

/// Whether [v] hides [layer], which others show.
bool isFrozenIn(CadViewport v, String layer) {
  final u = layer.toUpperCase();
  return v.frozenLayers.any((l) => l.toUpperCase() == u);
}

/// [v] with [layer] hidden in it alone, or shown again.
CadViewport freezeIn(CadViewport v, String layer, bool frozen) {
  final u = layer.toUpperCase();
  return copyViewport(
    v,
    frozenLayers: [
      for (final l in v.frozenLayers)
        if (l.toUpperCase() != u) l,
      if (frozen) layer,
    ],
  );
}

/// How [v] shows [layer] instead of as the layer says; null for the same.
CadLayerLook? layerLookIn(CadViewport v, String layer) {
  final u = layer.toUpperCase();
  for (final MapEntry(:key, :value) in v.layerLooks.entries) {
    if (key.toUpperCase() == u) return value;
  }
  return null;
}

/// [v] showing [layer] with [look], or as the layer says for null.
CadViewport withLayerLook(CadViewport v, String layer, CadLayerLook? look) {
  final u = layer.toUpperCase();
  return copyViewport(
    v,
    layerLooks: {
      for (final MapEntry(:key, :value) in v.layerLooks.entries)
        if (key.toUpperCase() != u) key: value,
      if (look != null && !look.isPlain) layer: look,
    },
  );
}

/// The window of [v] on its sheet.
CadBounds viewportBounds(CadViewport v) => CadBounds()
  ..add(v.center.x - v.width / 2, v.center.y - v.height / 2)
  ..add(v.center.x + v.width / 2, v.center.y + v.height / 2);

/// Whether a viewport can be cut to [e]: it is closed, and lies flat on the
/// sheet.
bool canCutViewport(CadEntity e) =>
    CadViewport.canBeBoundary(e) &&
    areaOf(e) != null &&
    switch (e) {
      CadCircle(:final normal) || CadEllipse(:final normal) => _upright(normal),
      CadPolyline(:final normal) => e.is3d || _upright(normal),
      _ => true,
    };

bool _upright(CadVec3 normal) =>
    normal.x.abs() + normal.y.abs() <= 1e-9 * normal.z.abs();

/// [v] cut to [shape], a closed object on its sheet (see [canCutViewport]),
/// or to a rectangle again for null. The model stays where it was on the
/// sheet, at the same scale.
CadViewport cutViewport(CadViewport v, CadEntity? shape) {
  final cut = v.withBoundary(shape);
  return shape == null ? cut : _fitWindow(cut, _bounds(viewportOutline(cut)));
}

/// The box round [shape], a closed object on a sheet.
CadBounds outlineBounds(CadEntity shape) =>
    viewportBounds(cutViewport(_nowhere, shape));

const _nowhere = CadViewport(
  CadEntityProps(),
  center: CadVec3.zero,
  width: 1,
  height: 1,
  viewCenter: CadVec3.zero,
  viewHeight: 1,
);

CadBounds _bounds(List<double> ring) {
  final b = CadBounds();
  for (var i = 0; i + 1 < ring.length; i += 2) {
    b.add(ring[i], ring[i + 1]);
  }
  return b;
}

/// Whether (x, y) on the sheet is in the window of [v], whatever its shape.
bool viewportHolds(CadViewport v, double x, double y) {
  if (v.boundary == null) {
    return (x - v.center.x).abs() <= v.width / 2 &&
        (y - v.center.y).abs() <= v.height / 2;
  }
  final r = viewportOutline(v);
  var inside = false;
  for (var i = 0, j = r.length - 2; i < r.length; j = i, i += 2) {
    if (r[i + 1] > y != r[j + 1] > y &&
        x < (r[j] - r[i]) * (y - r[i + 1]) / (r[j + 1] - r[i + 1]) + r[i]) {
      inside = !inside;
    }
  }
  return inside;
}

/// [v] with its window changed to [to]. The model stays where it was on the
/// sheet, at the same scale: a bigger window shows more of it. A window cut
/// to a shape has that stretched. [v] itself when [to] has no size.
CadViewport resizeViewport(CadViewport v, CadBounds to) {
  if (to.isEmpty || to.width <= 0 || to.height <= 0) return v;
  final shape = v.boundary;
  final from = viewportBounds(v);
  if (shape == null || from.width <= 0 || from.height <= 0) {
    return _fitWindow(v, to);
  }
  final m =
      CadMatrix.translation(to.minX, to.minY) *
      CadMatrix.scale(to.width / from.width, to.height / from.height, 1) *
      CadMatrix.translation(-from.minX, -from.minY);
  final parts = transformAffine(shape, m);
  if (parts != null && parts.length == 1) return cutViewport(v, parts.single);
  // Arcs in a polyline don't stay arcs, so it is made of short sides.
  final ring = viewportOutline(v);
  return cutViewport(
    v,
    CadPolyline(
      shape.props,
      vertices: [
        for (var i = 0; i < ring.length; i += 2)
          if (m.map(CadVec3(ring[i], ring[i + 1])) case final p)
            CadPolylineVertex(p.x, p.y),
      ],
      closed: true,
    ),
  );
}

CadViewport _fitWindow(CadViewport v, CadBounds to) {
  final s = v.scale;
  final center = CadVec3(
    (to.minX + to.maxX) / 2,
    (to.minY + to.maxY) / 2,
    v.center.z,
  );
  return copyViewport(
    v,
    center: center,
    width: to.width,
    height: to.height,
    viewCenter: CadVec3(
      v.viewCenter.x + (center.x - v.center.x) / s,
      v.viewCenter.y + (center.y - v.center.y) / s,
      v.viewCenter.z,
    ),
    viewHeight: to.height / s,
  );
}

/// [v] showing the model at [scale] sheet units to a model unit, about the
/// same point in the middle.
CadViewport scaleViewport(CadViewport v, double scale) =>
    scale > 0 && scale.isFinite && v.height > 0
    ? copyViewport(v, viewHeight: v.height / scale)
    : v;

/// The sides a model is usually looked at from.
enum CadStandardView {
  top(CadVec3.unitZ),
  bottom(CadVec3(0, 0, -1)),
  front(CadVec3(0, -1, 0)),
  back(CadVec3(0, 1, 0)),
  left(CadVec3(-1, 0, 0)),
  right(CadVec3(1, 0, 0)),
  southWest(CadVec3(-1, -1, 1)),
  southEast(CadVec3(1, -1, 1)),
  northEast(CadVec3(1, 1, 1)),
  northWest(CadVec3(-1, 1, 1));

  const CadStandardView(this.direction);

  /// From the model towards the viewer.
  final CadVec3 direction;

  /// The one that [v] shows, upright; null for another.
  static CadStandardView? of(CadViewport v) {
    if (v.twist.abs() > 1e-9) return null;
    final d = v.viewDirection.normalized();
    for (final s in values) {
      if ((s.direction.normalized() - d).length < 1e-6) return s;
    }
    return null;
  }
}

/// [v] seen from [direction], turned by [twist], at the same scale. What was
/// in the middle stays there, taken to be as deep as the middle of [model],
/// the box round the model, or for want of that at the target of the view.
CadViewport turnViewport(
  CadViewport v,
  CadVec3 direction, {
  double twist = 0,
  (CadVec3, CadVec3)? model,
}) {
  final (_, _, toViewer) = v.axes;
  var about = v.toModel(v.center);
  if (model case (final low, final high)?) {
    about += toViewer * ((low + high) * 0.5 - about).dot(toViewer);
  }
  return copyViewport(
    v,
    viewDirection: direction,
    viewTarget: about,
    viewCenter: CadVec3.zero,
    twist: twist,
  );
}

/// [v] with all of [model], the box round the model, in the middle of it, at
/// the largest of [plotScales] that shows it whole, or at the scale it has
/// with [keepScale]. [fullSize] is [fullSizeScale].
CadViewport fitViewport(
  CadViewport v,
  (CadVec3, CadVec3) model, {
  double fullSize = 1,
  bool keepScale = false,
}) {
  final (low, high) = model;
  final (right, up, _) = v.axes;
  final b = CadBounds();
  for (var i = 0; i < 8; i++) {
    final p =
        CadVec3(
          i & 1 == 0 ? low.x : high.x,
          i & 2 == 0 ? low.y : high.y,
          i & 4 == 0 ? low.z : high.z,
        ) -
        v.viewTarget;
    b.add(p.dot(right), p.dot(up));
  }
  return copyViewport(
    v,
    viewCenter: CadVec3((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2),
    viewHeight: keepScale
        ? null
        : v.height / _fitting(viewportBounds(v), b, fullSize),
  );
}

/// [v] with its view moved, and at the scale of [to], so that the model is in
/// line in both: straight above or below each other, or side by side,
/// whichever way they lie. The window stays. Null when they look from sides
/// that have no such line in common, as from a corner and from the front.
CadViewport? alignViewport(CadViewport v, CadViewport to) {
  final (right, up, _) = v.axes;
  final (toRight, toUp, _) = to.axes;
  bool same(CadVec3 a, CadVec3 b) => a.dot(b) > 1 - 1e-9;
  final columns = same(right, toRight), rows = same(up, toUp);
  if (!columns && !rows) return null;
  final dx = (v.center.x - to.center.x).abs();
  final dy = (v.center.y - to.center.y).abs();
  final beside = rows && (!columns || dx > dy);
  final next = scaleViewport(v, to.scale);
  // Any point of the model will do, as the axis is the same.
  final p = to.toModel(to.center);
  final off = next.toSheet(p) - to.toSheet(p);
  return copyViewport(
    next,
    viewCenter:
        next.viewCenter +
        (beside ? CadVec3(0, off.y) : CadVec3(off.x, 0)) * (1 / next.scale),
  );
}

/// [v] showing the model as [from] does: scale, direction, style, layers,
/// lock and whether it is on. The middle of what it shows stays, and all of
/// it when it is locked.
CadViewport matchViewport(CadViewport v, CadViewport from) {
  var next = v;
  if (!v.locked) {
    final turn = v.viewDirection.normalized() - from.viewDirection.normalized();
    if (turn.length > 1e-9 || v.twist != from.twist) {
      next = turnViewport(v, from.viewDirection, twist: from.twist);
    }
    next = scaleViewport(next, from.scale);
  }
  return copyViewport(
    next,
    style: from.style,
    frozenLayers: from.frozenLayers,
    layerLooks: from.layerLooks,
    locked: from.locked,
    on: from.on,
  );
}

/// Four viewports that fill [window] with [gap] between them: the front of
/// [model], the box round the model, what is seen from above and from the
/// side, and all of it from a corner. The first three are at one scale and in
/// line with each other, so that a part can be read across them.
///
/// In third angle projection each view is on the side it is seen from: above
/// over the front, the right side to the right. In [firstAngle] it is on the
/// other one: above under the front, the left side to the right.
List<CadViewport> fourViewports(
  CadEntityProps props,
  CadBounds window,
  (CadVec3, CadVec3) model, {
  double fullSize = 1,
  double gap = 0,
  bool firstAngle = false,
}) {
  final width = (window.width - gap) / 2, height = (window.height - gap) / 2;
  CadViewport at(CadStandardView view, {bool right = false, bool top = false}) {
    final empty = CadViewport(
      props,
      center: CadVec3(
        right ? window.maxX - width / 2 : window.minX + width / 2,
        top ? window.maxY - height / 2 : window.minY + height / 2,
      ),
      width: width,
      height: height,
      viewCenter: CadVec3.zero,
      viewHeight: height,
      viewDirection: view.direction,
      style: CadViewStyle.hidden,
    );
    return fitViewport(empty, model, fullSize: fullSize);
  }

  final views = [
    at(CadStandardView.front, top: firstAngle),
    at(CadStandardView.top, top: !firstAngle),
    at(
      firstAngle ? CadStandardView.left : CadStandardView.right,
      right: true,
      top: firstAngle,
    ),
  ];
  final scale = views.map((v) => v.scale).reduce(math.min);
  final corner = at(
    firstAngle ? CadStandardView.southWest : CadStandardView.southEast,
    right: true,
    top: !firstAngle,
  );
  return [
    for (final v in views) copyViewport(v, viewHeight: height / scale),
    // No larger than the others.
    corner.scale > scale
        ? copyViewport(corner, viewHeight: height / scale)
        : corner,
  ];
}

/// The largest of [plotScales] at which [model] fits [window].
double _fitting(CadBounds window, CadBounds model, double fullSize) {
  if (model.isEmpty || !(model.width > 0 || model.height > 0)) return fullSize;
  final most = math.min(
    model.width > 0 ? window.width / model.width : double.infinity,
    model.height > 0 ? window.height / model.height : double.infinity,
  );
  return plotScales
          .map((s) => s * fullSize)
          .where((s) => s <= most * (1 + 1e-9))
          .firstOrNull ??
      // Smaller than any of them.
      most;
}

/// Millimetres in a [unit]; null when the drawing doesn't say what its unit
/// is.
double? millimetersPer(CadUnits unit) => switch (unit) {
  CadUnits.unitless => null,
  CadUnits.inches => 25.4,
  CadUnits.feet => 304.8,
  CadUnits.miles => 1609344,
  CadUnits.millimeters => 1,
  CadUnits.centimeters => 10,
  CadUnits.meters => 1000,
  CadUnits.kilometers => 1e6,
};

/// What [CadViewport.scale] is at true size, 1:1: sheet units per model unit
/// when a millimetre of the model takes a millimetre of paper. Drawings that
/// don't say what their unit is are taken to use the sheet's.
double fullSizeScale(CadDrawing drawing, CadLayout layout) {
  final perMm = layout.unitsPerMm;
  final model = millimetersPer(drawing.units);
  return perMm == null || model == null || !(perMm > 0) || !perMm.isFinite
      ? 1
      : model * perMm;
}

/// Scales drawings are plotted at, as fractions of true size, largest first.
const plotScales = <double>[
  10, 5, 2, 1, //
  1 / 2, 1 / 5, 1 / 10, 1 / 20, 1 / 25, 1 / 50, 1 / 100, 1 / 200, 1 / 250,
  1 / 500, 1 / 1000, 1 / 1250, 1 / 2000, 1 / 2500, 1 / 5000, 1 / 10000,
];

/// [scale] (a fraction of true size) as `1:50` or `2:1`.
String formatPlotScale(double scale) {
  String number(double v) {
    final near = v.roundToDouble();
    if ((v - near).abs() <= 1e-6 * v) return near.toStringAsFixed(0);
    return v
        .toStringAsFixed(v < 100 ? 3 : 1)
        .replaceFirst(RegExp(r'\.?0+$'), '');
  }

  if (!(scale > 0) || !scale.isFinite) return '';
  return scale > 1 + 1e-9 ? '${number(scale)}:1' : '1:${number(1 / scale)}';
}

/// The fraction of true size [text] gives as `1:50`, `1/50`, `1=50` or
/// `0.02`; null when it gives none.
double? parsePlotScale(String text) {
  final parts = text.trim().split(RegExp('[:/=]'));
  if (parts.length > 2) return null;
  final n = [for (final p in parts) double.tryParse(p.trim())];
  if (n.any((v) => v == null || !(v > 0) || !v.isFinite)) return null;
  final v = n.length == 1 ? n.single! : n.first! / n.last!;
  return v > 0 && v.isFinite ? v : null;
}

/// A viewport with the window [on] a sheet that shows all of [model], at the
/// largest of [plotScales] that fits it. [fullSize] is [fullSizeScale].
CadViewport viewportShowing(
  CadEntityProps props,
  CadBounds on,
  CadBounds model, {
  double fullSize = 1,
}) {
  final scale = _fitting(on, model, fullSize);
  return CadViewport(
    props,
    center: CadVec3((on.minX + on.maxX) / 2, (on.minY + on.maxY) / 2),
    width: on.width,
    height: on.height,
    viewCenter: model.isEmpty
        ? CadVec3.zero
        : CadVec3((model.minX + model.maxX) / 2, (model.minY + model.maxY) / 2),
    viewHeight: on.height / scale,
  );
}

/// The first viewport of a layout, which AutoCAD keeps for the sheet itself:
/// it covers [sheet] and draws nothing.
CadViewport sheetViewport(CadBounds sheet) {
  final center = CadVec3(
    (sheet.minX + sheet.maxX) / 2,
    (sheet.minY + sheet.maxY) / 2,
  );
  return CadViewport(
    const CadEntityProps(),
    center: center,
    width: sheet.width,
    height: sheet.height,
    viewCenter: center,
    viewHeight: sheet.height,
  );
}

/// Whether [v] is on and has a size, so that the model shows in it.
bool showsModel(CadViewport v) =>
    v.on && v.width > 0 && v.height > 0 && v.viewHeight > 0;

/// Whether what [v] shows can be worked on in it: it is on, and looks
/// straight down at the model.
bool isPlanViewport(CadViewport v) => showsModel(v) && v.viewDirection.isUnitZ;

/// Where the sheet point (x, y) is in the model, for a plan view.
(double, double) sheetToModel(CadViewport v, double x, double y) {
  final p = v.toModel(CadVec3(x, y));
  return (p.x, p.y);
}

/// Where the model point (x, y) shows on the sheet, for a plan view.
(double, double) modelToSheet(CadViewport v, double x, double y) {
  final p = v.toSheet(CadVec3(x, y));
  return (p.x, p.y);
}

/// [v] with its view moved by (dx, dy) on the sheet.
CadViewport panViewport(CadViewport v, double dx, double dy) => copyViewport(
  v,
  viewCenter: CadVec3(
    v.viewCenter.x - dx / v.scale,
    v.viewCenter.y - dy / v.scale,
    v.viewCenter.z,
  ),
);

/// [v] zoomed by [factor] about the sheet point (x, y).
CadViewport zoomViewport(CadViewport v, double x, double y, double factor) {
  final next = scaleViewport(v, v.scale * factor);
  if (identical(next, v)) return v;
  final by = 1 / v.scale - 1 / next.scale;
  return copyViewport(
    next,
    viewCenter: CadVec3(
      v.viewCenter.x + (x - v.center.x) * by,
      v.viewCenter.y + (y - v.center.y) * by,
      v.viewCenter.z,
    ),
  );
}
