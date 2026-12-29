import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'display_list.dart';
import 'grid_axis.dart';

/// A point a measuring cursor can snap to.
class CadSnapPoint {
  const CadSnapPoint(this.x, this.y, this.layer);
  final double x, y;
  final String layer;

  @override
  String toString() => 'CadSnapPoint($x, $y, $layer)';
}

/// Vertices of a display list in a grid, for "nearest vertex"
/// queries while measuring.
///
/// Indexes stroke vertices (so line and polyline ends, polygon corners and
/// the points of tessellated curves) and text insertion points. Hatch
/// segments and fills are left out: their vertices are pattern noise.
/// Geometry inside a clip group (a layout viewport) is indexed only within
/// the clip's bounding box.
class CadSnapIndex {
  CadSnapIndex(CadDisplayList list) {
    final total = _count(list.primitives, null);
    final xs = Float64List(total);
    final ys = Float64List(total);
    final prims = List<CadPrimitive?>.filled(total, null);
    var count = 0;
    final b = CadBounds();
    void add(double x, double y, CadPrimitive p, CadBounds? clip) {
      if (!x.isFinite || !y.isFinite) return;
      if (clip != null &&
          (x < clip.minX || x > clip.maxX || y < clip.minY || y > clip.maxY)) {
        return;
      }
      xs[count] = x;
      ys[count] = y;
      prims[count] = p;
      count++;
      b.add(x, y);
    }

    void collect(List<CadPrimitive> list, CadBounds? clip) {
      for (final p in list) {
        switch (p) {
          case CadStroke(:final (double, double) endlessFrom):
            add(endlessFrom.$1, endlessFrom.$2, p, clip);
          case CadStroke(:final points):
            for (var i = 0; i + 1 < points.length; i += 2) {
              add(points[i], points[i + 1], p, clip);
            }
          case CadTextRun(:final x, :final y):
            add(x, y, p, clip);
          case CadClipGroup(:final children):
            collect(children, p.bounds);
          case CadSegments(ofPart: true, :final points):
            for (var i = 0; i + 1 < points.length; i += 2) {
              add(points[i], points[i + 1], p, clip);
            }
          case CadSegments() || CadFill() || CadRaster():
            break;
        }
      }
    }

    collect(list.primitives, null);
    _xs = count == total ? xs : Float64List.sublistView(xs, 0, count);
    _ys = count == total ? ys : Float64List.sublistView(ys, 0, count);
    _prims = count == total ? prims : prims.sublist(0, count);
    _bounds = b;
    // Aim for a few points per cell on average.
    final n = math.max(1, count);
    final side = math.max(1, math.sqrt(n / 4).ceil());
    _cols = CadGridAxis(_xs, side);
    _rows = CadGridAxis(_ys, side);
    final counts = Int32List(side * side + 1);
    final cells = Int32List(count);
    for (var i = 0; i < count; i++) {
      final cell = _rows.cellOf(_ys[i]) * side + _cols.cellOf(_xs[i]);
      cells[i] = cell;
      counts[cell + 1]++;
    }
    for (var c = 1; c < counts.length; c++) {
      counts[c] += counts[c - 1];
    }
    _start = counts;
    _order = Int32List(count);
    final fill = Int32List(counts.length)..setAll(0, counts);
    for (var i = 0; i < count; i++) {
      _order[fill[cells[i]]++] = i;
    }
  }

  late final Float64List _xs;
  late final Float64List _ys;
  late final List<CadPrimitive?> _prims;
  late final CadBounds _bounds;
  late final CadGridAxis _cols, _rows;
  late final Int32List _start, _order;

  /// Number of indexed points.
  int get length => _xs.length;

  static int _count(List<CadPrimitive> prims, CadBounds? clip) {
    var n = 0;
    for (final p in prims) {
      switch (p) {
        case CadStroke(endlessFrom: != null):
          n++;
        case CadStroke(:final points):
          n += points.length ~/ 2;
        case CadTextRun():
          n++;
        case CadClipGroup(:final children):
          n += _count(children, p.bounds);
        case CadSegments(ofPart: true, :final points):
          n += points.length ~/ 2;
        case CadSegments() || CadFill() || CadRaster():
          break;
      }
    }
    return n;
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
    final c0 = _cols.cellOf(x - radius), c1 = _cols.cellOf(x + radius);
    final r0 = _rows.cellOf(y - radius), r1 = _rows.cellOf(y + radius);
    final side = _cols.cells;
    var best = -1;
    var bestD = radius * radius;
    for (var r = r0; r <= r1; r++) {
      final row = r * side;
      for (var c = c0; c <= c1; c++) {
        final cell = row + c;
        for (var k = _start[cell]; k < _start[cell + 1]; k++) {
          final i = _order[k];
          final dx = _xs[i] - x, dy = _ys[i] - y;
          final d = dx * dx + dy * dy;
          if (d <= bestD && (include == null || _prims[i]!.isShown(include))) {
            bestD = d;
            best = i;
          }
        }
      }
    }
    return best < 0
        ? null
        : CadSnapPoint(_xs[best], _ys[best], _prims[best]!.layer);
  }
}
