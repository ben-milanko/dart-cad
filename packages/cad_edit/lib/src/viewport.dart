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
  double? twist,
  List<String>? frozenLayers,
  bool? on,
  bool? locked,
  CadViewStyle? style,
  CadEntity? boundary,
}) => CadViewport(
  props ?? v.props,
  center: center ?? v.center,
  width: width ?? v.width,
  height: height ?? v.height,
  viewCenter: viewCenter ?? v.viewCenter,
  viewHeight: viewHeight ?? v.viewHeight,
  viewTarget: v.viewTarget,
  viewDirection: v.viewDirection,
  twist: twist ?? v.twist,
  frozenLayers: frozenLayers ?? v.frozenLayers,
  on: on ?? v.on,
  locked: locked ?? v.locked,
  style: style ?? v.style,
  boundary: boundary ?? v.boundary,
);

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
  var scale = fullSize;
  if (!model.isEmpty && (model.width > 0 || model.height > 0)) {
    final most = math.min(
      model.width > 0 ? on.width / model.width : double.infinity,
      model.height > 0 ? on.height / model.height : double.infinity,
    );
    scale =
        plotScales
            .map((s) => s * fullSize)
            .where((s) => s <= most * (1 + 1e-9))
            .firstOrNull ??
        // Smaller than any of them.
        most;
  }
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

/// Whether what [v] shows can be worked on in it: it is on, and looks
/// straight down at the model.
bool isPlanViewport(CadViewport v) =>
    v.on &&
    v.width > 0 &&
    v.height > 0 &&
    v.viewHeight > 0 &&
    v.viewDirection.isUnitZ;

/// Where the sheet point (x, y) is in the model, for a plan view.
(double, double) sheetToModel(CadViewport v, double x, double y) {
  final u = (x - v.center.x) / v.scale + v.viewCenter.x;
  final w = (y - v.center.y) / v.scale + v.viewCenter.y;
  final c = math.cos(v.twist), s = math.sin(v.twist);
  return (u * c + w * s + v.viewTarget.x, w * c - u * s + v.viewTarget.y);
}

/// Where the model point (x, y) shows on the sheet, for a plan view.
(double, double) modelToSheet(CadViewport v, double x, double y) {
  final dx = x - v.viewTarget.x, dy = y - v.viewTarget.y;
  final c = math.cos(v.twist), s = math.sin(v.twist);
  return (
    (dx * c - dy * s - v.viewCenter.x) * v.scale + v.center.x,
    (dx * s + dy * c - v.viewCenter.y) * v.scale + v.center.y,
  );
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
