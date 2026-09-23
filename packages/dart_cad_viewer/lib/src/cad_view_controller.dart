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
          if ((drawing.block(l.block)?.entities.length ?? 0) > 0)
            CadLayoutSpace(l),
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
    _contentVersion++;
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
      _fitNow(_displayList.robustBounds());
    }
  }

  /// Zooms to show the whole drawing (ignoring far outliers).
  void zoomExtents() {
    _fitNow(_displayList.robustBounds());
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
      -(wcs.dy - _center.dy) * _scale + _viewport.height / 2);

  Offset toWorld(Offset screen) => Offset(
      (screen.dx - _viewport.width / 2) / _scale + _center.dx,
      -(screen.dy - _viewport.height / 2) / _scale + _center.dy);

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
}
