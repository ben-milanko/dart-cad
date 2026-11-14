import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:flutter/widgets.dart';

/// Which space of the drawing is shown.
sealed class CadSpace {
  const CadSpace();
}

class CadModelSpace extends CadSpace {
  const CadModelSpace();
  @override
  bool operator ==(Object other) => other is CadModelSpace;
  @override
  int get hashCode => 0;
  @override
  String toString() => 'Model';
}

class CadLayoutSpace extends CadSpace {
  const CadLayoutSpace(this.layout);
  final CadLayout layout;
  @override
  bool operator ==(Object other) =>
      other is CadLayoutSpace && other.layout.block == layout.block;
  @override
  int get hashCode => layout.block.hashCode;
  @override
  String toString() => layout.name;
}

/// What a primary drag or tap does in a [CadView].
enum CadTool {
  /// Drag pans; double-tap zooms to extents.
  pan,

  /// Drag a box to zoom to it; returns to [pan] afterwards.
  zoomWindow,

  /// Tap two points (snapping to vertices) to measure between them.
  measure,
}

/// Where the pointer is over a [CadView], in drawing coordinates.
@immutable
class CadPointer {
  const CadPointer(this.world, {this.snap});

  /// Drawing coordinates under the pointer.
  final Offset world;

  /// The vertex the pointer snaps to while measuring, if any.
  final Offset? snap;

  /// [snap] if there is one, else [world].
  Offset get point => snap ?? world;
}

/// A finished or in-progress distance measurement.
@immutable
class CadMeasurement {
  const CadMeasurement(this.from, this.to);
  final Offset from, to;

  double get dx => to.dx - from.dx;
  double get dy => to.dy - from.dy;
  double get distance => math.sqrt(dx * dx + dy * dy);

  /// Counter-clockwise from +X, in degrees, 0 to 360.
  double get angleDegrees {
    final a = math.atan2(dy, dx) * 180 / math.pi;
    return a < 0 ? a + 360 : a;
  }
}

/// State of a [CadView]: the drawing, visible space, layer visibility and
/// the view transform.
///
/// The view maps WCS to the widget: `screen = (wcs - center) * scale`, with
/// Y flipped so +Y is up.
class CadViewController extends ChangeNotifier {
  CadViewController(this.drawing, {bool darkBackground = true})
    : _dark = darkBackground {
    for (final l in drawing.layers.values) {
      _layerVisible[l.name] = l.visible;
    }
    final initial = drawing.initialLayout;
    if (initial != null) {
      for (final s in spaces) {
        if (s is CadLayoutSpace && s.layout.name == initial) _space = s;
      }
    }
    _rebuild();
  }

  final CadDrawing drawing;

  CadSpace _space = const CadModelSpace();
  CadSpace get space => _space;
  set space(CadSpace value) {
    if (value == _space) return;
    _space = value;
    _rebuild();
    _fitPending = true;
    notifyListeners();
  }

  /// Spaces the drawing offers: model plus every non-empty layout.
  List<CadSpace> get spaces => [
    const CadModelSpace(),
    for (final l in drawing.layouts)
      if ((drawing.block(l.block)?.entities.length ?? 0) > 0) CadLayoutSpace(l),
  ];

  late CadDisplayList _displayList;
  CadDisplayList get displayList => _displayList;

  final Map<String, bool> _layerVisible = {};

  /// Layers used by the current space, sorted by name.
  List<String> get layers =>
      (_displayList.layers.toList()..sort((a, b) => a.compareTo(b)));

  bool isLayerVisible(String layer) =>
      _layerVisible[layer] ?? drawing.layer(layer)?.visible ?? true;

  void setLayerVisible(String layer, bool visible) {
    if (isLayerVisible(layer) == visible) return;
    _layerVisible[layer] = visible;
    _contentVersion++;
    notifyListeners();
  }

  /// Shows only [layer] in the current space.
  void soloLayer(String layer) {
    for (final l in layers) {
      _layerVisible[l] = l == layer;
    }
    _contentVersion++;
    notifyListeners();
  }

  /// Number of the current space's layers that are visible.
  int get visibleLayerCount => layers.where(isLayerVisible).length;

  void setAllLayersVisible(bool visible) {
    for (final l in layers) {
      _layerVisible[l] = visible;
    }
    _contentVersion++;
    notifyListeners();
  }

  bool _lineweights = true;

  /// Whether lines are drawn at their lineweight (when the drawing says
  /// what its units are); off draws every line as a hairline.
  bool get showLineweights => _lineweights;
  set showLineweights(bool value) {
    if (value == _lineweights) return;
    _lineweights = value;
    _contentVersion++;
    notifyListeners();
  }

  bool _dark;
  bool get darkBackground => _dark;
  set darkBackground(bool value) {
    if (value == _dark) return;
    _dark = value;
    _contentVersion++;
    notifyListeners();
  }

  /// Bumped whenever the cached picture must be re-recorded.
  int get contentVersion => _contentVersion;
  int _contentVersion = 0;

  void _rebuild() {
    final b = CadDisplayListBuilder(drawing);
    _displayList = switch (_space) {
      CadModelSpace() => b.buildModel(),
      CadLayoutSpace(:final layout) => b.buildLayout(layout),
    };
    _snapIndex = null;
    _measureFrom = null;
    _measurement = null;
    _contentVersion++;
  }

  // --- units ---

  /// Short unit label for lengths in the current space ('mm', 'm', 'ft'),
  /// or '' when the drawing doesn't say.
  String get unitLabel => switch (_space) {
    CadLayoutSpace(:final layout) => layout.unitsPerMm == 1 ? 'mm' : '',
    CadModelSpace() => switch (drawing.units) {
      CadUnits.unitless => '',
      CadUnits.inches => 'in',
      CadUnits.feet => 'ft',
      CadUnits.miles => 'mi',
      CadUnits.millimeters => 'mm',
      CadUnits.centimeters => 'cm',
      CadUnits.meters => 'm',
      CadUnits.kilometers => 'km',
    },
  };

  /// A length in drawing units with sensible precision and the unit label.
  String formatLength(double v) {
    final mag = v.abs() < 1e-12 ? 0 : (math.log(v.abs()) / math.ln10).floor();
    final digits = (3 - mag).clamp(0, 4);
    final u = unitLabel;
    return u.isEmpty
        ? v.toStringAsFixed(digits)
        : '${v.toStringAsFixed(digits)} $u';
  }

  /// A coordinate rounded to what one screen pixel resolves.
  String formatCoordinate(double v) {
    final digits = _scale <= 0
        ? 2
        : (math.log(_scale) / math.ln10).ceil().clamp(0, 6);
    return v.toStringAsFixed(digits);
  }

  // --- view transform ---

  Offset _center = Offset.zero;
  double _scale = 1;
  Size _viewport = Size.zero;
  bool _fitPending = true;

  /// WCS point shown at the middle of the view.
  Offset get center => _center;

  /// Screen pixels per drawing unit.
  double get scale => _scale;

  Size get viewportSize => _viewport;

  /// Called by the view on layout.
  void attachViewport(Size size) {
    if (size == _viewport && !_fitPending) return;
    _viewport = size;
    if (_fitPending && !size.isEmpty) {
      _fitPending = false;
      _fitNow(_visibleBounds());
    }
  }

  CadBounds _visibleBounds() {
    final b = _displayList.robustBounds(include: isLayerVisible);
    // Everything hidden: fit what there is rather than nothing.
    return b.isEmpty ? _displayList.robustBounds() : b;
  }

  /// Zooms to show the whole drawing's visible layers (ignoring far
  /// outliers).
  void zoomExtents() {
    _fitNow(_visibleBounds());
    notifyListeners();
  }

  /// Zooms in (factor > 1) or out about the middle of the view.
  void zoomBy(double factor) =>
      zoomAt(Offset(_viewport.width / 2, _viewport.height / 2), factor);

  /// Zooms so the screen rectangle [rect] fills the view.
  void zoomToRect(Rect rect) {
    if (rect.width < 4 || rect.height < 4 || _viewport.isEmpty) return;
    final a = toWorld(rect.topLeft), b = toWorld(rect.bottomRight);
    final box = CadBounds()
      ..add(a.dx, a.dy)
      ..add(b.dx, b.dy);
    _center = Offset((box.minX + box.maxX) / 2, (box.minY + box.maxY) / 2);
    _scale = math.min(
      _viewport.width / box.width,
      _viewport.height / box.height,
    );
    notifyListeners();
  }

  void _fitNow(CadBounds b) {
    if (b.isEmpty || _viewport.isEmpty) {
      _center = Offset.zero;
      _scale = 1;
      return;
    }
    _center = Offset((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
    final w = math.max(b.width, 1e-9), h = math.max(b.height, 1e-9);
    _scale = math.min(_viewport.width / w, _viewport.height / h) * 0.92;
  }

  Offset toScreen(Offset wcs) => Offset(
    (wcs.dx - _center.dx) * _scale + _viewport.width / 2,
    -(wcs.dy - _center.dy) * _scale + _viewport.height / 2,
  );

  Offset toWorld(Offset screen) => Offset(
    (screen.dx - _viewport.width / 2) / _scale + _center.dx,
    -(screen.dy - _viewport.height / 2) / _scale + _center.dy,
  );

  /// Pans by a screen-space delta.
  void panBy(Offset delta) {
    _center -= Offset(delta.dx / _scale, -delta.dy / _scale);
    notifyListeners();
  }

  /// Zooms by [factor] keeping the WCS point under [focus] fixed.
  void zoomAt(Offset focus, double factor) {
    final before = toWorld(focus);
    _scale = (_scale * factor).clamp(1e-12, 1e12);
    final after = toWorld(focus);
    _center += before - after;
    notifyListeners();
  }

  // --- tools, pointer and measuring ---

  CadTool _tool = CadTool.pan;
  CadTool get tool => _tool;
  set tool(CadTool value) {
    if (value == _tool) return;
    _tool = value;
    _measureFrom = null;
    _measurement = null;
    notifyListeners();
  }

  /// The pointer over the view; notifies on every move without notifying
  /// the controller's own listeners (so hovering doesn't rebuild panels).
  final ValueNotifier<CadPointer?> pointer = ValueNotifier(null);

  CadSnapIndex? _snapIndex;
  CadSnapIndex get _snaps => _snapIndex ??= CadSnapIndex(_displayList);

  /// Snap radius in screen pixels (larger for touch).
  double snapRadius = 10;

  /// Called by the view when the pointer moves to [screen]; null when it
  /// leaves.
  void hover(Offset? screen) {
    if (screen == null || _viewport.isEmpty) {
      pointer.value = null;
      return;
    }
    final world = toWorld(screen);
    pointer.value = CadPointer(world, snap: _snapAt(world));
  }

  Offset? _snapAt(Offset world) {
    if (_tool != CadTool.measure || _scale <= 0) return null;
    final p = _snaps.nearest(
      world.dx,
      world.dy,
      snapRadius / _scale,
      include: isLayerVisible,
    );
    return p == null ? null : Offset(p.x, p.y);
  }

  Offset? _measureFrom;
  CadMeasurement? _measurement;

  /// First point of a measurement in progress (waiting for the second).
  Offset? get measureFrom => _measureFrom;

  /// The last completed measurement.
  CadMeasurement? get measurement => _measurement;

  /// Called by the view on a tap at [screen] while measuring.
  void measureTap(Offset screen) {
    final world = toWorld(screen);
    final p = _snapAt(world) ?? world;
    if (_measureFrom == null) {
      _measureFrom = p;
      _measurement = null;
    } else {
      _measurement = CadMeasurement(_measureFrom!, p);
      _measureFrom = null;
    }
    notifyListeners();
  }

  /// Drops the measurement, or leaves the current tool for [CadTool.pan].
  void cancel() {
    if (_measureFrom != null || _measurement != null) {
      _measureFrom = null;
      _measurement = null;
      notifyListeners();
    } else {
      tool = CadTool.pan;
    }
  }

  @override
  void dispose() {
    pointer.dispose();
    super.dispose();
  }
}
