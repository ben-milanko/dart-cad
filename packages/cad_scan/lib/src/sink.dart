import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// Collects what a reader finds, in arrays that grow. Beyond [most] points
/// it keeps every second one, then every fourth and so on, unless there are
/// triangles, which need them all.
class ScanSink {
  ScanSink({this.most = 1 << 30, int expect = 0, int expectTriangles = 0})
    : _cap = _within(expect, most),
      _triCap = expectTriangles > 0 ? expectTriangles : 0,
      _points = Float32List(3 * _within(expect, most)),
      _triangles = Int32List(expectTriangles > 0 ? expectTriangles * 3 : 0);

  static int _within(int n, int most) => n < 1024
      ? 1024
      : n > most
      ? most + 1
      : n;

  final int most;

  int _cap;
  int _triCap;
  Float32List _points;
  Uint32List? _colors;
  Int32List _triangles;
  int _n = 0, _t = 0, _seen = 0, _step = 1, _stepMask = 0;
  bool _hasTriangles = false;
  double _ox = 0, _oy = 0, _oz = 0;

  int get length => _n;

  /// Says that there will be triangles, so no points are left out.
  void surface() => _hasTriangles = true;

  void point(double x, double y, double z, [int color = -1]) {
    final seen = _seen++;
    if ((seen & _stepMask) != 0) return;
    if (_n == 0) {
      // The first real point is near enough to all the others.
      if ((x + y + z).isFinite) {
        _ox = x;
        _oy = y;
        _oz = z;
      }
    }
    if (_n >= most && !_hasTriangles) {
      _halve();
      if ((seen & _stepMask) != 0) return;
    }
    if (_n == _cap) {
      _cap *= 2;
      _points = Float32List(_cap * 3)..setAll(0, _points);
      if (_colors case final c?) {
        _colors = Uint32List(_cap)..setAll(0, c);
      }
    }
    final at = _n * 3;
    _points[at] = x - _ox;
    _points[at + 1] = y - _oy;
    _points[at + 2] = z - _oz;
    if (color >= 0) {
      final c = _colors ??= Uint32List(_cap)..fillRange(0, _n, 0xC0C0C0);
      c[_n] = color;
    } else if (_colors != null) {
      _colors![_n] = 0xC0C0C0;
    }
    _n++;
  }

  void _halve() {
    final colors = _colors;
    final pts = _points;
    var to = 0;
    for (
      var i = 0, src = 0, dst = 0;
      i < _n;
      i += 2, to++, src += 6, dst += 3
    ) {
      pts[dst] = pts[src];
      pts[dst + 1] = pts[src + 1];
      pts[dst + 2] = pts[src + 2];
      if (colors != null) colors[to] = colors[i];
    }
    _n = to;
    _step *= 2;
    _stepMask = _step - 1;
  }

  void triangle(int a, int b, int c) {
    if (_t == _triCap) {
      _triCap = _triCap == 0 ? 1024 : _triCap * 2;
      _triangles = Int32List(_triCap * 3)..setAll(0, _triangles);
    }
    final at = _t++ * 3;
    _triangles[at] = a;
    _triangles[at + 1] = b;
    _triangles[at + 2] = c;
  }

  /// Everything so far, times [scale].
  CadScan build() => CadScan(
    origin: CadVec3(_ox, _oy, _oz),
    points: Float32List.sublistView(_points, 0, _n * 3),
    colors: _colors == null ? null : Uint32List.sublistView(_colors!, 0, _n),
    triangles: _t == 0 ? null : Int32List.sublistView(_triangles, 0, _t * 3),
    thinnedBy: _step,
  );
}

/// Finds points that are exactly the same, for files that repeat the
/// corners of every triangle.
class PointIndex {
  PointIndex(int expect)
    : _slots = Int32List(_powerAbove(expect * 2)),
      _mask = _powerAbove(expect * 2) - 1,
      _x = Float32List(expect),
      _y = Float32List(expect),
      _z = Float32List(expect);

  static int _powerAbove(int n) {
    var p = 1024;
    while (p < n) {
      p *= 2;
    }
    return p;
  }

  final Int32List _slots;
  final int _mask;
  final Float32List _x, _y, _z;
  int _n = 0;

  int get length => _n;

  static final _float = Float32List(3);
  static final _bits = Uint32List.sublistView(_float);

  /// The number of the point. It is new when it equals [length] before the
  /// call.
  int addIndex(double x, double y, double z) {
    // Adding zero makes one zero of the two there are.
    _float[0] = x + 0.0;
    _float[1] = y + 0.0;
    _float[2] = z + 0.0;
    final fx = _float[0], fy = _float[1], fz = _float[2];
    final mask = _mask;
    final slots = _slots;
    var h = _bits[0] ^ ((_bits[1] << 7) & 0xFFFFFFFF) ^ (_bits[2] >>> 5);
    h = ((h & 0xFFFF) * 40503 + (h >>> 16) * 30011) & 0x7FFFFFFF;
    var at = (h ^ (h >>> 13)) & mask;
    final xs = _x, ys = _y, zs = _z;
    while (true) {
      final i = slots[at] - 1;
      if (i < 0) break;
      if (xs[i] == fx && ys[i] == fy && zs[i] == fz) {
        return i;
      }
      at = (at + 1) & mask;
    }
    final idx = _n++;
    xs[idx] = fx;
    ys[idx] = fy;
    zs[idx] = fz;
    slots[at] = idx + 1;
    return idx;
  }

  /// The number of the point, and whether it is new.
  (int, bool) add(double x, double y, double z) {
    final before = _n;
    final i = addIndex(x, y, z);
    return (i, i == before);
  }
}
