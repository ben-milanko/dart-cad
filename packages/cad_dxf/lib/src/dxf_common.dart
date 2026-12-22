import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// Escapes a string for an R2000 (code page) DXF file.
///
/// Everything outside printable ASCII becomes `\U+XXXX` (UTF-16 code units,
/// so characters beyond the BMP become a surrogate pair of escapes), which
/// is how AutoCAD writes characters its code page lacks. Control characters
/// are escaped the same way so a value never spans lines.
String escapeDxfString(String s) {
  var plain = !s.contains(r'\U+') && !s.toUpperCase().contains(r'\M+');
  for (var i = 0; plain && i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c < 0x20 || c > 0x7E) plain = false;
  }
  if (plain) return s;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    // A literal `\U+XXXX` or `\M+nXXXX` keeps its meaning by escaping the
    // backslash.
    if (c < 0x20 ||
        c > 0x7E ||
        (c == 0x5C && _anyEscape.matchAsPrefix(s, i) != null)) {
      b.write('\\U+${c.toRadixString(16).toUpperCase().padLeft(4, '0')}');
    } else {
      b.writeCharCode(c);
    }
  }
  return b.toString();
}

/// Length of [s] once escaped by [escapeDxfString], per code unit.
int escapedLength(int codeUnit) => codeUnit < 0x20 || codeUnit > 0x7E ? 7 : 1;

final _unicodeEscape = RegExp(r'\\U\+([0-9A-Fa-f]{4})');
final _anyEscape = RegExp(r'\\(?:U\+|[Mm]\+[1-5])[0-9A-Fa-f]{4}');

/// Decodes `\U+XXXX` escapes (pairs of surrogate escapes combine) and
/// `\M+nXXXX` ones.
String unescapeDxfString(String s) {
  if (!s.contains(r'\')) return s;
  return CadCodePage.expandMultibyteEscapes(s).replaceAllMapped(
    _unicodeEscape,
    (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
  );
}

/// Decodes the `^J`-style caret escapes some writers use for control
/// characters in TEXT values (`^ ` is a literal caret).
String uncaretDxfString(String s) {
  if (!s.contains('^')) return s;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '^' && i + 1 < s.length) {
      final n = s[i + 1];
      final mapped = switch (n) {
        ' ' => '^',
        'J' => '\n',
        'I' => '\t',
        'M' => '\r',
        _ => null,
      };
      if (mapped != null) {
        b.write(mapped);
        i++;
        continue;
      }
    }
    b.write(c);
  }
  return b.toString();
}

/// Protects carets that [uncaretDxfString] would otherwise decode.
String caretSafe(String s) {
  if (!s.contains('^')) return s;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '^' && i + 1 < s.length && ' JIM'.contains(s[i + 1])) {
      b.write(r'\U+005E');
    } else {
      b.write(c);
    }
  }
  return b.toString();
}

/// The value of `$DWGCODEPAGE` in [bytes] (text or binary DXF), or null.
///
/// Searches the raw bytes, since the text can't be decoded before the page
/// is known.
String? declaredCodePage(Uint8List bytes) =>
    _codePageVariable.firstMatch(_head(bytes))?[1];

/// Whether `$ACADVER` in [bytes] says R2007 or later, where text is UTF-8.
bool isR2007Dxf(Uint8List bytes) =>
    (_versionVariable.firstMatch(_head(bytes))?[1] ?? '').compareTo('AC1021') >=
    0;

String _head(Uint8List bytes) {
  // The variables are the first in the header; the limit only bounds the
  // search in files without them.
  return latin1.decode(
    Uint8List.sublistView(bytes, 0, math.min(bytes.length, 1 << 20)),
  );
}

// The value follows a group code (3 or 1): a line of its own in a text
// file, one or two bytes in a binary one.
final _codePageVariable = RegExp(
  r'\$DWGCODEPAGE(?:[ \t]*\r?\n[ \t]*3[ \t]*\r?\n[ \t]*|\x00\x03\x00?)'
  r'([A-Za-z0-9_-]+)',
);

final _versionVariable = RegExp(
  r'\$ACADVER(?:[ \t]*\r?\n[ \t]*1[ \t]*\r?\n[ \t]*|\x00\x01\x00?)'
  r'(AC[0-9]+)',
);

/// [bytes] as UTF-8 (always so for R2007+ files), or null when they aren't
/// valid UTF-8.
String? decodeUtf8(Uint8List bytes) {
  try {
    return const Utf8Decoder().convert(bytes);
  } on FormatException {
    return null;
  }
}

/// Formats a double so it reads back bit-for-bit.
String formatDxfDouble(double v) {
  if (!v.isFinite) return '0.0';
  if (v == v.truncateToDouble() && v.abs() < 1e15) {
    return v.toStringAsFixed(1);
  }
  return v.toString();
}

/// Lineweights AutoCAD accepts, in hundredths of a millimetre.
const validLineweights = [
  0, 5, 9, 13, 15, 18, 20, 25, 30, 35, 40, 50, //
  53, 60, 70, 80, 90, 100, 106, 120, 140, 158, 200, 211,
];

/// Snaps [lw] to a lineweight AutoCAD accepts (logical values pass).
int snapLineweight(int lw) {
  if (lw == CadLineweight.byLayer ||
      lw == CadLineweight.byBlock ||
      lw == CadLineweight.byDefault) {
    return lw;
  }
  if (lw < 0) return CadLineweight.byDefault;
  var best = validLineweights.first;
  for (final v in validLineweights) {
    if ((v - lw).abs() < (best - lw).abs()) best = v;
  }
  return best;
}

final _nearest = <int, int>{};

/// Nearest AutoCAD Color Index (1-255) to a 0xRRGGBB colour.
int nearestAci(int rgb) => _nearest.putIfAbsent(rgb, () {
  final r = (rgb >> 16) & 0xFF, g = (rgb >> 8) & 0xFF, b = rgb & 0xFF;
  var best = 7, bestD = 1 << 30;
  for (var i = 1; i < 256; i++) {
    final c = aciToRgb(i);
    final dr = ((c >> 16) & 0xFF) - r;
    final dg = ((c >> 8) & 0xFF) - g;
    final db = (c & 0xFF) - b;
    final d = dr * dr + dg * dg + db * db;
    if (d < bestD) {
      bestD = d;
      best = i;
    }
  }
  return best;
});

const radToDeg = 180 / math.pi;
const degToRad = math.pi / 180;

/// Bounds of the drawing's model space, for `$EXTMIN`/`$EXTMAX`.
(CadVec3, CadVec3)? modelExtents(Iterable<CadEntity> entities) {
  var minX = double.infinity, minY = double.infinity, minZ = double.infinity;
  var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
  var maxZ = double.negativeInfinity;
  void add(CadVec3 p, [double r = 0]) {
    if (!p.x.isFinite || !p.y.isFinite || !p.z.isFinite) return;
    minX = math.min(minX, p.x - r);
    minY = math.min(minY, p.y - r);
    minZ = math.min(minZ, p.z);
    maxX = math.max(maxX, p.x + r);
    maxY = math.max(maxY, p.y + r);
    maxZ = math.max(maxZ, p.z);
  }

  for (final e in entities) {
    switch (e) {
      case CadLine():
        add(e.start);
        add(e.end);
      case CadPoint():
        add(e.position);
      case CadCircle():
        add(e.center, e.radius);
      case CadArc():
        add(e.center, e.radius);
      case CadEllipse():
        add(e.center, e.majorAxis.length);
      case CadPolyline():
        for (final v in e.vertices) {
          add(CadVec3(v.x, v.y, e.is3d ? v.z : e.elevation));
        }
      case CadSolid():
        e.corners.forEach(add);
      case CadFace():
        e.corners.forEach(add);
      case CadSpline():
        e.controlPoints.forEach(add);
        e.fitPoints.forEach(add);
      case CadText():
        add(e.position);
      case CadMText():
        add(e.position);
      case CadInsert():
        add(e.position);
      case CadViewport():
        add(e.center);
      case CadLeader():
        e.vertices.forEach(add);
      case CadRay():
        break; // Endless.
      case CadWipeout():
        e.boundary.forEach(add);
      case CadMLine():
        for (final v in e.vertices) {
          add(v.point);
        }
      case CadTolerance():
        add(e.position);
      case CadImage():
        final w = e.u * e.pixelWidth, h = e.v * e.pixelHeight;
        add(e.position);
        add(e.position + w);
        add(e.position + h);
        add(e.position + w + h);
      case CadHatch():
        for (final l in e.loops) {
          for (final v in l) {
            add(CadVec3(v.x, v.y, e.elevation));
          }
        }
    }
  }
  if (minX > maxX) return null;
  return (CadVec3(minX, minY, minZ), CadVec3(maxX, maxY, maxZ));
}

/// A B-spline of [degree] (lowered when there are too few points) through
/// [points]: global interpolation with chord-length parameters and
/// averaged knots (Piegl & Tiller, The NURBS Book, 9.2.1). Returns the
/// degree, knots and control points, or null for fewer than two points.
(int, List<double>, List<CadVec3>)? interpolateSpline(
  List<CadVec3> points,
  int degree,
) {
  final m = points.length;
  if (m < 2) return null;
  final p = degree.clamp(1, m - 1);
  final n = m - 1;
  var total = 0.0;
  for (var k = 1; k < m; k++) {
    total += (points[k] - points[k - 1]).length;
  }
  final u = List<double>.filled(m, 0);
  for (var k = 1; k < m; k++) {
    u[k] = total == 0
        ? k / n
        : u[k - 1] + (points[k] - points[k - 1]).length / total;
  }
  u[n] = 1;
  final knots = [
    ...List<double>.filled(p + 1, 0),
    for (var j = 1; j <= n - p; j++)
      [for (var i = j; i < j + p; i++) u[i]].reduce((a, b) => a + b) / p,
    ...List<double>.filled(p + 1, 1),
  ];

  // Row k of the collocation matrix is non-zero only within p columns of
  // the diagonal, so it is stored as a band (column c at c - k + p). The
  // matrix is totally positive: elimination without pivoting is stable
  // and fills nothing outside the band.
  final w = 2 * p + 1;
  final band = List.generate(m, (_) => List<double>.filled(w, 0));
  double at(int r, int c) => band[r][c - r + p];
  for (var k = 0; k < m; k++) {
    final span = _findSpan(n, p, u[k], knots);
    final basis = _basis(span, u[k], p, knots);
    // Averaged knots keep span within [k, k + p]; this only guards.
    if (span < k || span > k + p) return null;
    for (var j = 0; j <= p; j++) {
      band[k][span - k + j] = basis[j];
    }
  }
  final xs = [for (final q in points) q.x];
  final ys = [for (final q in points) q.y];
  final zs = [for (final q in points) q.z];
  for (var i = 0; i < m; i++) {
    final pivot = at(i, i);
    for (var r = i + 1; r < m && r <= i + p; r++) {
      final f = at(r, i) / pivot;
      for (var c = i; c < m && c <= i + p; c++) {
        band[r][c - r + p] -= f * at(i, c);
      }
      xs[r] -= f * xs[i];
      ys[r] -= f * ys[i];
      zs[r] -= f * zs[i];
    }
  }
  for (var i = m - 1; i >= 0; i--) {
    for (var c = i + 1; c < m && c <= i + p; c++) {
      xs[i] -= at(i, c) * xs[c];
      ys[i] -= at(i, c) * ys[c];
      zs[i] -= at(i, c) * zs[c];
    }
    final d = at(i, i);
    xs[i] /= d;
    ys[i] /= d;
    zs[i] /= d;
    // Repeated fit points make the system singular.
    if (!xs[i].isFinite || !ys[i].isFinite || !zs[i].isFinite) return null;
  }
  return (p, knots, [for (var i = 0; i < m; i++) CadVec3(xs[i], ys[i], zs[i])]);
}

/// The knot span holding [t] (The NURBS Book A2.1).
int _findSpan(int n, int p, double t, List<double> knots) {
  if (t >= knots[n + 1]) return n;
  var lo = p, hi = n + 1;
  var mid = (lo + hi) ~/ 2;
  while (t < knots[mid] || t >= knots[mid + 1]) {
    if (t < knots[mid]) {
      hi = mid;
    } else {
      lo = mid;
    }
    mid = (lo + hi) ~/ 2;
  }
  return mid;
}

/// The p+1 non-zero basis functions at [t] in knot span [span] (A2.2).
List<double> _basis(int span, double t, int p, List<double> knots) {
  final n = List<double>.filled(p + 1, 0);
  final left = List<double>.filled(p + 1, 0);
  final right = List<double>.filled(p + 1, 0);
  n[0] = 1;
  for (var j = 1; j <= p; j++) {
    left[j] = t - knots[span + 1 - j];
    right[j] = knots[span + j] - t;
    var saved = 0.0;
    for (var r = 0; r < j; r++) {
      final tmp = n[r] / (right[r + 1] + left[j - r]);
      n[r] = saved + right[r + 1] * tmp;
      saved = left[j - r] * tmp;
    }
    n[j] = saved;
  }
  return n;
}
