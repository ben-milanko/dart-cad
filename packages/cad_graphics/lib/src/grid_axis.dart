import 'dart:math' as math;
import 'dart:typed_data';

/// One axis of a grid index: splits a set of coordinates into cells that
/// each hold about as many of them.
///
/// Even cell widths would do for most drawings, but one stray object far
/// from the rest stretches the grid until everything else shares a single
/// cell. Here a stray only widens the cell at its end.
class CadGridAxis {
  /// Splits [values] (finite, in any order) into [cells] cells.
  CadGridAxis(List<double> values, this.cells)
    : _edges = _split(values, cells),
      _first = Int32List(cells * 2 + 1) {
    if (_edges.isEmpty) return;
    _from = _edges.first;
    final width = _edges.last - _from;
    _perUnit = width > 0 ? cells * 2 / width : 0;
    for (final e in _edges) {
      _first[_slot(e) + 1]++;
    }
    for (var i = 1; i < _first.length; i++) {
      _first[i] += _first[i - 1];
    }
  }

  /// Number of cells.
  final int cells;

  /// Where each cell but the first starts, ascending.
  final Float64List _edges;

  // Even slots from the first edge to the last, to save searching all the
  // edges: [_first] is how many edges lie in the slots before each one.
  final Int32List _first;
  double _from = 0, _perUnit = 0;

  int _slot(double v) {
    final at = (v - _from) * _perUnit;
    if (!(at > 0)) return 0;
    return at >= cells * 2 - 1 ? cells * 2 - 1 : at.toInt();
  }

  static Float64List _split(List<double> values, int cells) {
    final edges = Float64List(cells - 1);
    if (values.isEmpty) return edges;
    // A sample places the edges well enough. It is random because drawings
    // are full of regular rows, which an even stride can fall in step with.
    final want = math.max(8192, cells * 32);
    final Float64List sorted;
    if (values.length <= want) {
      sorted = values is Float64List
          ? (Float64List(values.length)..setAll(0, values))
          : Float64List.fromList(values);
    } else {
      final random = math.Random(1);
      sorted = Float64List(want);
      for (var i = 0; i < want; i++) {
        sorted[i] = values[random.nextInt(values.length)];
      }
    }
    sorted.sort();
    for (var i = 1; i < cells; i++) {
      edges[i - 1] = sorted[i * sorted.length ~/ cells];
    }
    return edges;
  }

  /// The cell holding [v]; values past either end go in the end cells.
  /// Never decreases as [v] grows, so everything between two values is in
  /// the cells between theirs.
  int cellOf(double v) {
    final slot = _slot(v);
    var lo = _first[slot], hi = _first[slot + 1];
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_edges[mid] <= v) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }
}
