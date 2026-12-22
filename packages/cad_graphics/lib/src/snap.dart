import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'display_list.dart';

/// A point a measuring cursor can snap to.
class CadSnapPoint {
  const CadSnapPoint(this.x, this.y, this.layer);
  final double x, y;
  final String layer;

  @override
  String toString() => 'CadSnapPoint($x, $y, $layer)';
}

/// Vertices of a display list in a uniform grid, for "nearest vertex"
/// queries while measuring.
///
/// Indexes stroke vertices (so line and polyline ends, polygon corners and
/// the points of tessellated curves) and text insertion points. Hatch
/// segments and fills are left out: their vertices are pattern noise.
/// Geometry inside a clip group (a layout viewport) is indexed only within
/// the clip's bounding box.
class CadSnapIndex {
  CadSnapIndex(CadDisplayList list) {
    _collect(list.primitives, null);
    final b = CadBounds();
    for (var i = 0; i < _xs.length; i++) {
      b.add(_xs[i], _ys[i]);
    }
    _bounds = b;
    // Aim for a few points per cell on average.
    final n = math.max(1, _xs.length);
    final side = math.max(1, math.sqrt(n / 4).ceil());
    _cols = side;
    _rows = side;
    _cellW = b.isEmpty ? 1 : math.max(b.width / side, 1e-9);
    _cellH = b.isEmpty ? 1 : math.max(b.height / side, 1e-9);
    final counts = Int32List(_cols * _rows + 1);
    for (var i = 0; i < _xs.length; i++) {
      counts[_cell(_xs[i], _ys[i]) + 1]++;
    }
    for (var c = 1; c < counts.length; c++) {
      counts[c] += counts[c - 1];
    }
    _start = Int32List.fromList(counts);
    _order = Int32List(_xs.length);
    final fill = Int32List.fromList(counts);
    for (var i = 0; i < _xs.length; i++) {
      _order[fill[_cell(_xs[i], _ys[i])]++] = i;
    }
  }

  final _xs = <double>[];
  final _ys = <double>[];
  final _prims = <CadPrimitive>[];
  late final CadBounds _bounds;
  late final int _cols, _rows;
  late final double _cellW, _cellH;
  late final Int32List _start, _order;

  /// Number of indexed points.
  int get length => _xs.length;

  void _add(double x, double y, CadPrimitive p, CadBounds? clip) {
    if (!x.isFinite || !y.isFinite) return;
    if (clip != null &&
        (x < clip.minX || x > clip.maxX || y < clip.minY || y > clip.maxY)) {
      return;
    }
    _xs.add(x);
    _ys.add(y);
    _prims.add(p);
  }

  void _collect(List<CadPrimitive> prims, CadBounds? clip) {
    for (final p in prims) {
      switch (p) {
        case CadStroke(:final points):
          for (var i = 0; i + 1 < points.length; i += 2) {
            _add(points[i], points[i + 1], p, clip);
          }
        case CadTextRun(:final x, :final y):
          _add(x, y, p, clip);
        case CadClipGroup(:final children):
          _collect(children, p.bounds);
        case CadSegments() || CadFill() || CadRaster():
          break;
      }
    }
  }

  int _cell(double x, double y) {
    final cx = ((x - _bounds.minX) / _cellW).floor().clamp(0, _cols - 1);
    final cy = ((y - _bounds.minY) / _cellH).floor().clamp(0, _rows - 1);
    return cy * _cols + cx;
  }

  /// The indexed point nearest (x, y) within [radius] that shows
  /// when [include] says which layers do, or null.
  CadSnapPoint? nearest(
    double x,
    double y,
    double radius, {
    bool Function(String layer)? include,
  }) {
    if (_xs.isEmpty || _bounds.isEmpty) return null;
    if (x < _bounds.minX - radius ||
        x > _bounds.maxX + radius ||
        y < _bounds.minY - radius ||
        y > _bounds.maxY + radius) {
      return null;
    }
    final c0 = ((x - radius - _bounds.minX) / _cellW).floor().clamp(
      0,
      _cols - 1,
    );
    final c1 = ((x + radius - _bounds.minX) / _cellW).floor().clamp(
      0,
      _cols - 1,
    );
    final r0 = ((y - radius - _bounds.minY) / _cellH).floor().clamp(
      0,
      _rows - 1,
    );
    final r1 = ((y + radius - _bounds.minY) / _cellH).floor().clamp(
      0,
      _rows - 1,
    );
    var best = -1;
    var bestD = radius * radius;
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final cell = r * _cols + c;
        for (var k = _start[cell]; k < _start[cell + 1]; k++) {
          final i = _order[k];
          final dx = _xs[i] - x, dy = _ys[i] - y;
          final d = dx * dx + dy * dy;
          if (d <= bestD && (include == null || _prims[i].isShown(include))) {
            bestD = d;
            best = i;
          }
        }
      }
    }
    return best < 0
        ? null
        : CadSnapPoint(_xs[best], _ys[best], _prims[best].layer);
  }
}
