import 'dart:math' as math;

import 'geometry.dart';

/// What part of a layout a sheet shows.
enum CadPlotArea {
  /// The sheet itself: the layout's origin is the lower-left corner of the
  /// printable area.
  layout,

  /// Everything drawn on the layout.
  extents,

  /// [CadPageSetup.window].
  window,
}

/// The paper a layout is plotted on. Lengths are millimetres, on the sheet
/// as it is read: a sheet plotted sideways already has its sides swapped.
class CadPageSetup {
  const CadPageSetup({
    required this.width,
    required this.height,
    this.left = 0,
    this.bottom = 0,
    this.right = 0,
    this.top = 0,
    this.offsetX = 0,
    this.offsetY = 0,
    this.centered = false,
    this.scaleToFit = false,
    this.area = CadPlotArea.layout,
    this.window,
  });

  /// From the plot settings AutoCAD stores with a layout, which DWG and DXF
  /// share. [margins] are left, bottom, right and top of the paper before
  /// [rotation], which counts quarter turns counter-clockwise. [flags],
  /// [plotType] and [standardScale] are the stored codes (DXF groups 70, 74
  /// and 75). Null when the paper has no usable size.
  static CadPageSetup? fromPlotSettings({
    required double paperWidth,
    required double paperHeight,
    required List<double> margins,
    double offsetX = 0,
    double offsetY = 0,
    int rotation = 0,
    int flags = 0,
    int plotType = 5,
    int standardScale = 16,
    double windowX0 = 0,
    double windowY0 = 0,
    double windowX1 = 0,
    double windowY1 = 0,
  }) {
    bool usable(double v) => v.isFinite && v > 0 && v < _biggest;
    if (!usable(paperWidth) || !usable(paperHeight)) return null;
    double length(double v) => v.isFinite && v.abs() < _biggest ? v : 0;
    final turns = rotation & 3;
    // Turning the drawing counter-clockwise puts its left edge along the
    // bottom of the paper, its bottom along the right, and so on round.
    double margin(int side) => length(margins[(side + turns) % 4]);
    final sideways = turns.isOdd;
    final corners = [windowX0, windowY0, windowX1, windowY1];
    CadBounds? window;
    if (plotType == 4 && corners.every((v) => v.isFinite)) {
      final b = CadBounds()
        ..add(windowX0, windowY0)
        ..add(windowX1, windowY1);
      if (b.width > 0 && b.height > 0) window = b;
    }
    return CadPageSetup(
      width: sideways ? paperHeight : paperWidth,
      height: sideways ? paperWidth : paperHeight,
      left: margin(0),
      bottom: margin(1),
      right: margin(2),
      top: margin(3),
      offsetX: length(offsetX),
      offsetY: length(offsetY),
      centered: flags & 4 != 0,
      scaleToFit: flags & 16 != 0 && standardScale == 0,
      // The last display, the limits and named views aren't in the model,
      // so those plot everything there is.
      area: switch (plotType) {
        5 => CadPlotArea.layout,
        4 when window != null => CadPlotArea.window,
        _ => CadPlotArea.extents,
      },
      window: window,
    );
  }

  /// Where the paper lies in the layout, whose drawing has the extents
  /// [content] and is plotted at [unitsPerMm]: the drawing coordinates of the
  /// paper's lower-left corner and the scale. Null when the scale is needed
  /// and isn't known.
  ({double x, double y, double unitsPerMm})? place(
    CadBounds content,
    double? unitsPerMm,
  ) {
    final own = unitsPerMm != null && unitsPerMm.isFinite && unitsPerMm > 0
        ? unitsPerMm
        : null;
    final fromLeft = left + offsetX, fromBottom = bottom + offsetY;
    if (area == CadPlotArea.layout) {
      return own == null
          ? null
          : (x: -fromLeft * own, y: -fromBottom * own, unitsPerMm: own);
    }
    final plotted = window ?? content;
    if (plotted.isEmpty) return null;
    final roomX = math.max(1.0, width - left - right);
    final roomY = math.max(1.0, height - bottom - top);
    var u = own ?? 0;
    if (own == null || scaleToFit) {
      u = math.max(plotted.width / roomX, plotted.height / roomY);
      if (!(u > 0 && u.isFinite)) u = 1;
    }
    final x = centered ? left + (roomX - plotted.width / u) / 2 : fromLeft;
    final y = centered ? bottom + (roomY - plotted.height / u) / 2 : fromBottom;
    return (x: plotted.minX - x * u, y: plotted.minY - y * u, unitsPerMm: u);
  }

  /// No plotter takes 100 m of paper; a file that says so is damaged.
  static const _biggest = 100000.0;

  final double width, height;

  /// Margins the plotter can't print in.
  final double left, bottom, right, top;

  /// Where the plotted area starts, from the printable area's corner.
  final double offsetX, offsetY;

  /// The plotted area sits in the middle of the paper instead (never for
  /// [CadPlotArea.layout]).
  final bool centered;

  /// The plotted area is scaled to fill the printable one, whatever
  /// `CadLayout.unitsPerMm` says.
  final bool scaleToFit;
  final CadPlotArea area;

  /// Drawing units; only for [CadPlotArea.window].
  final CadBounds? window;
}
