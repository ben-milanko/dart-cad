import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'objects.dart';

/// Reads the picture that an application stores with its own kinds of object
/// (proxy graphics, spec chapter 29), for programs that don't know them: a
/// list of drawing calls.
///
/// Entities come out in the coordinates of the object, on layer "0" and
/// "ByBlock", so that a block of them takes on the properties of whatever
/// refers to it. A 3D solid comes out as its edges. Damaged or unknown calls
/// are left out.
List<CadEntity> readProxyGraphics(
  Uint8List bytes, {
  required CadLinetypeRef Function(int index) linetype,
  required String Function(String font, String bigFont) textStyle,
  required CadCodePage codePage,
}) => (_ProxyReader(bytes, linetype, textStyle, codePage)..run()).entities;

/// The skin of the solid in a picture that [readProxyGraphics] reads the edges
/// of: its faces, which aren't among those entities.
List<CadSurface> readProxySurfaces(Uint8List bytes) {
  final reader = _ProxyReader(
    bytes,
    (_) => CadLinetypeRef.byBlock,
    (_, _) => '',
    CadCodePage.windows1252,
    wantSurfaces: true,
  )..run();
  return reader.surfaces;
}

/// Whether a picture holds what [readProxySurfaces] reads.
bool hasProxySurfaces(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  for (var at = 8; at + 8 <= bytes.length;) {
    if (data.getUint32(at + 4, Endian.little) == 9) return true;
    final size = data.getUint32(at, Endian.little);
    if (size < 8) break;
    at += size;
  }
  return false;
}

/// An affine map: where the origin and the three axes go.
class _Map {
  const _Map(this.o, this.x, this.y, this.z);

  static const identity = _Map(
    CadVec3.zero,
    CadVec3(1, 0),
    CadVec3(0, 1),
    CadVec3.unitZ,
  );

  final CadVec3 o, x, y, z;

  CadVec3 vector(CadVec3 v) => x * v.x + y * v.y + z * v.z;
  CadVec3 point(CadVec3 p) => o + vector(p);

  /// This after [inner].
  _Map after(_Map inner) =>
      _Map(point(inner.o), vector(inner.x), vector(inner.y), vector(inner.z));
}

class _ProxyReader {
  _ProxyReader(
    this.bytes,
    this.linetypeAt,
    this.styleOf,
    this.codePage, {
    this.wantSurfaces = false,
  }) : data = ByteData.sublistView(bytes);

  final Uint8List bytes;
  final ByteData data;
  final CadLinetypeRef Function(int index) linetypeAt;
  final String Function(String font, String bigFont) styleOf;
  final CadCodePage codePage;

  final entities = <CadEntity>[];

  /// Whether to read just the [surfaces].
  final bool wantSurfaces;
  final surfaces = <CadSurface>[];

  /// Shells that aren't filled, wanted only if no lines draw their edges:
  /// where each is, and the state it is drawn in. They are most of the
  /// picture of a solid, so they are read only then.
  final _shells = <(int, int, _Map, CadEntityProps)>[];
  var _hasLines = false;

  int _pos = 0, _end = 0;

  CadColor _color = CadColor.byBlock;
  CadLinetypeRef _linetype = CadLinetypeRef.byBlock;
  int _lineweight = CadLineweight.byBlock;
  double _linetypeScale = 1;
  bool _fill = false;
  CadEntityProps? _props;
  final _maps = [_Map.identity];

  _Map get _map => _maps.last;

  CadEntityProps get props => _props ??= CadEntityProps(
    color: _color,
    linetype: _linetype,
    linetypeScale: _linetypeScale,
    lineweight: _lineweight,
  );

  void run() {
    // The total size and the number of calls come first.
    var at = 8;
    while (at + 8 <= bytes.length) {
      final size = data.getUint32(at, Endian.little);
      final call = data.getUint32(at + 4, Endian.little);
      if (size < 8 || at + size > bytes.length) break;
      _pos = at + 8;
      _end = at + size;
      try {
        _call(call);
      } on RangeError {
        // Shorter than what it should hold.
      } on FormatException {
        // As above.
      }
      at += size;
    }
    // Solids list their faces and then their edges. Without the edges, those
    // of the faces do.
    if (_hasLines && !wantSurfaces) return;
    for (final (start, end, map, props) in _shells) {
      _pos = start;
      _end = end;
      _maps.add(map);
      _props = props;
      try {
        _shell(filled: false);
      } on RangeError {
        // Points that aren't there.
      } on FormatException {
        // Shorter than what it should hold.
      }
    }
  }

  int _int() {
    if (_pos + 4 > _end) throw const FormatException();
    final v = data.getInt32(_pos, Endian.little);
    _pos += 4;
    return v;
  }

  double _double() {
    if (_pos + 8 > _end) throw const FormatException();
    final v = data.getFloat64(_pos, Endian.little);
    _pos += 8;
    if (!v.isFinite) throw const FormatException();
    return v;
  }

  CadVec3 _vec() => CadVec3(_double(), _double(), _double());

  /// A count of things [size] bytes long, which have to fit.
  int _count(int size) {
    final n = _int();
    if (n < 0 || n * size > _end - _pos) throw const FormatException();
    return n;
  }

  List<CadVec3> _points() {
    final n = _count(24);
    return [for (var i = 0; i < n; i++) _map.point(_vec())];
  }

  void _call(int call) {
    // Of what draws, only the shells.
    if (wantSurfaces && (call < 14 && call != 9 || call >= 36)) return;
    switch (call) {
      case 2: // circle
        final c = _vec(), r = _double(), n = _vec();
        _arc(c, r, n, ocsAxes(n).$1, 2 * math.pi);
      case 3: // circle through three points
        _arc3(full: true);
      case 4: // arc
        final c = _vec(), r = _double(), n = _vec(), from = _vec();
        _arc(c, r, n, from, _double());
      case 5: // arc through three points
        _arc3(full: false);
      case 6 || 32: // polyline; 32 adds its normal
        _line(_points());
      case 7: // polygon
        final p = _points();
        _fill ? _polygon(p) : _line(p, closed: true);
      case 8:
        _mesh();
      case 9:
        if (_fill) {
          _shell(filled: true);
        } else {
          _shells.add((_pos, _end, _map, props));
        }
      case 10 || 36: // text; 36 in Unicode
        final at = _vec(), n = _vec(), dir = _vec();
        final h = _double(), w = _double(), slant = _double();
        final text = _string(wide: call == 36);
        _text(text, at, n, dir, h, w, slant, styleOf('', ''));
      case 11 || 38: // text with its font; 38 in Unicode
        _styledText(wide: call == 38);
      case 14: // colour by number
        _color = colorFrom(_int(), null);
        _props = null;
      case 18:
        _linetype = linetypeAt(_int());
        _props = null;
      case 20: // 1 fills, 2 doesn't
        _fill = _int() == 1;
      case 22: // true colour
        _color = colorFrom(256, _int());
        _props = null;
      case 23:
        final w = _int();
        _lineweight = w >= CadLineweight.byDefault && w <= 211
            ? w
            : CadLineweight.byBlock;
        _props = null;
      case 24:
        _linetypeScale = _double();
        _props = null;
      case 29 || 30: // push a matrix, stored by rows
        final m = [for (var i = 0; i < 12; i++) _double()];
        _maps.add(
          _map.after(
            _Map(
              CadVec3(m[3], m[7], m[11]),
              CadVec3(m[0], m[4], m[8]),
              CadVec3(m[1], m[5], m[9]),
              CadVec3(m[2], m[6], m[10]),
            ),
          ),
        );
      case 31:
        if (_maps.length > 1) _maps.removeLast();
      case 44: // elliptical arc
        final c = _vec(), n = _vec();
        final a = _double(), b = _double();
        final from = _double(), to = _double(), turn = _double();
        final (x, y, _) = ocsAxes(n);
        final major = x * math.cos(turn) + y * math.sin(turn);
        final minor = n.normalized().cross(major);
        _ellipse(c, major * a, minor * b, from, to);
    }
  }

  void _line(List<CadVec3> p, {bool closed = false}) {
    if (p.isEmpty) return;
    _hasLines = true;
    if (p.length == 2 || p.length == 1) {
      entities.add(
        p.length == 1 || p[0] == p[1]
            ? CadPoint(props, position: p[0])
            : CadLine(props, start: p[0], end: p[1]),
      );
      return;
    }
    entities.add(_polyline(p, closed));
  }

  CadPolyline _polyline(List<CadVec3> p, bool closed) => CadPolyline(
    props,
    vertices: [for (final v in p) CadPolylineVertex(v.x, v.y, z: v.z)],
    closed: closed,
    is3d: true,
  );

  void _arc3({required bool full}) {
    final a = _vec(), b = _vec(), c = _vec();
    final u = b - a, v = c - a, n = u.cross(v);
    final d = 2 * n.dot(n);
    if (d == 0) {
      _line([
        for (final p in [a, b, c]) _map.point(p),
      ]);
      return;
    }
    final center =
        a + (v.cross(n) * u.dot(u) + n.cross(u) * v.dot(v)) * (1 / d);
    final from = a - center, to = c - center, r = from.length;
    final up = n.normalized();
    final side = up.cross(from);
    var sweep = math.atan2(to.dot(side), to.dot(from));
    if (sweep <= 0) sweep += 2 * math.pi;
    _arc(center, r, up, from, full ? 2 * math.pi : sweep);
  }

  /// An arc that turns by [sweep] about [normal] from the direction [from].
  void _arc(CadVec3 c, double r, CadVec3 normal, CadVec3 from, double sweep) {
    if (r <= 0 || sweep == 0) return;
    final n = normal.normalized();
    final x = from.normalized();
    var y = n.cross(x);
    if (sweep < 0) y = y * -1;
    final u = _map.vector(x), v = _map.vector(y);
    final angle = math.min(sweep.abs(), 2 * math.pi);
    final scale = u.length;
    if (scale == 0) return;
    if ((v.length - scale).abs() > 1e-6 * scale ||
        u.dot(v).abs() > 1e-6 * scale * scale) {
      return _ellipse(c, x * r, y * r, 0, angle);
    }
    _hasLines = true;
    final up = u.cross(v).normalized();
    // Exactly +Z, so that flat arcs stay plain ones.
    final axis = up.x.abs() < 1e-12 && up.y.abs() < 1e-12 && up.z > 0
        ? CadVec3.unitZ
        : up;
    final center = wcsToOcs(axis, _map.point(c));
    if (angle > 2 * math.pi - 1e-9) {
      entities.add(
        CadCircle(props, center: center, radius: r * scale, normal: axis),
      );
      return;
    }
    final s = wcsToOcs(axis, u);
    final start = math.atan2(s.y, s.x);
    entities.add(
      CadArc(
        props,
        center: center,
        radius: r * scale,
        startAngle: start,
        endAngle: start + angle,
        normal: axis,
      ),
    );
  }

  /// Points along `c + major cos t + minor sin t`: a map can skew it, which
  /// an ellipse with its axes square to each other can't follow.
  void _ellipse(
    CadVec3 c,
    CadVec3 major,
    CadVec3 minor,
    double from,
    double to,
  ) {
    var sweep = to - from;
    if (sweep <= 0 || sweep > 2 * math.pi) sweep = 2 * math.pi;
    final n = math.max(8, (sweep / (2 * math.pi) * 96).ceil());
    _line([
      for (var i = 0; i <= n; i++)
        _map.point(
          c +
              major * math.cos(from + sweep * i / n) +
              minor * math.sin(from + sweep * i / n),
        ),
    ]);
  }

  void _polygon(List<CadVec3> p) {
    if (p.length < 3) return;
    // White is what nanoCAD backs its notes with, to cover what is behind
    // the text: the colour of the paper, whatever that is here.
    if (_color == const CadTrueColor(0xFFFFFF)) {
      entities.add(CadWipeout(props, boundary: p, frame: false));
      return;
    }
    var n = CadVec3.zero;
    for (var i = 1; i + 1 < p.length; i++) {
      n = n + (p[i] - p[0]).cross(p[i + 1] - p[0]);
    }
    if (n.length == 0) return;
    n = n.normalized();
    if (n.x.abs() < 1e-9 && n.y.abs() < 1e-9) n = CadVec3.unitZ;
    final q = [for (final v in p) wcsToOcs(n, v)];
    entities.add(
      q.length <= 4
          ? CadSolid(
              props,
              // The last two change places in this one.
              corners: [q[0], q[1], q.last, q[2]],
              normal: n,
            )
          : CadHatch(
              props,
              loops: [
                [for (final v in q) CadPolylineVertex(v.x, v.y)],
              ],
              solid: true,
              elevation: q.first.z,
              normal: n,
            ),
    );
  }

  /// A grid of rows by columns, as the lines of the grid.
  void _mesh() {
    final rows = _int(), columns = _int();
    if (rows < 1 ||
        columns < 1 ||
        rows > bytes.length ||
        columns > bytes.length ||
        rows * columns * 24 > _end - _pos) {
      return;
    }
    final p = [for (var i = 0; i < rows * columns; i++) _map.point(_vec())];
    for (var r = 0; r < rows; r++) {
      _line(p.sublist(r * columns, (r + 1) * columns));
    }
    for (var c = 0; c < columns; c++) {
      _line([for (var r = 0; r < rows; r++) p[r * columns + c]]);
    }
  }

  void _shell({required bool filled}) {
    final p = _points();
    final n = _count(4);
    final list = [for (var i = 0; i < n; i++) _int()];
    // Each face is a count and that many points; a negative count is a hole
    // in the face before it.
    final corners = <List<int>>[];
    var edges = 0;
    for (var i = 0; i < n;) {
      final k = list[i].abs();
      if (k == 0 || i + 1 + k > n) break;
      final face = list.sublist(i + 1, i + 1 + k);
      for (final c in face) {
        RangeError.checkValidIndex(c, p);
      }
      if (!wantSurfaces || list[i] > 0) corners.add(face);
      edges += k;
      i += 1 + k;
    }
    if (wantSurfaces) {
      surfaces.add(CadSurface(props, points: p, faces: corners));
      return;
    }
    final faces = [
      for (final f in corners) [for (final i in f) p[i]],
    ];
    if (filled) {
      faces.forEach(_polygon);
      return;
    }
    // Properties of the edges, a list for each bit set: colours, layers,
    // linetypes, markers and whether they show.
    List<bool>? shown;
    try {
      final flags = _int();
      for (final bit in const [1, 2, 4, 0x20]) {
        if (flags & bit != 0) _pos += edges * 4;
      }
      if (flags & 0x40 != 0) {
        shown = [for (var i = 0; i < edges; i++) _int() != 0];
      }
    } on FormatException {
      shown = null;
    }
    var e = 0;
    for (final f in faces) {
      for (var i = 0; i < f.length; i++, e++) {
        if (shown != null && !shown[e]) continue;
        final a = f[i], b = f[(i + 1) % f.length];
        if (a != b) entities.add(CadLine(props, start: a, end: b));
      }
    }
  }

  void _styledText({required bool wide}) {
    final at = _vec(), n = _vec(), dir = _vec();
    final text = _string(wide: wide);
    _int(); // length of the text
    _int(); // whether to leave its %% codes alone
    final h = _double(), w = _double(), slant = _double();
    _double(); // tracking
    for (var i = 0; i < 5; i++) {
      _int(); // backwards, upside down, vertical, underlined, overlined
    }
    String font, bigFont;
    if (wide) {
      for (var i = 0; i < 4; i++) {
        _int(); // bold, italic, character set, pitch
      }
      final face = _string(wide: true);
      font = _string(wide: true);
      bigFont = _string(wide: true);
      if (font.isEmpty) font = face;
    } else {
      font = _string(wide: false);
      bigFont = _string(wide: false);
    }
    _text(text, at, n, dir, h, w, slant, styleOf(font, bigFont));
  }

  void _text(
    String text,
    CadVec3 at,
    CadVec3 normal,
    CadVec3 direction,
    double height,
    double width,
    double slant,
    String style,
  ) {
    final x = _map.vector(direction.normalized());
    final y = _map.vector(normal.normalized().cross(direction.normalized()));
    final n = x.cross(y);
    if (text.isEmpty || height <= 0 || n.length == 0) return;
    var up = n.normalized();
    if (up.x.abs() < 1e-9 && up.y.abs() < 1e-9 && up.z > 0) {
      up = CadVec3.unitZ;
    }
    final d = wcsToOcs(up, x);
    entities.add(
      CadText(
        props,
        text: text,
        position: wcsToOcs(up, _map.point(at)),
        height: height * y.length,
        rotation: math.atan2(d.y, d.x),
        widthFactor: (width > 0 ? width : 1) * x.length / y.length,
        oblique: slant,
        style: style,
        normal: up,
      ),
    );
  }

  /// Up to a zero, and then on to the next multiple of four bytes.
  String _string({required bool wide}) {
    final start = _pos, step = wide ? 2 : 1;
    while (true) {
      if (_pos + step > _end) throw const FormatException();
      final c = wide ? data.getUint16(_pos, Endian.little) : bytes[_pos];
      _pos += step;
      if (c == 0) break;
    }
    final end = _pos - step;
    _pos = (_pos + 3) & ~3;
    return wide
        ? String.fromCharCodes([
            for (var i = start; i < end; i += 2)
              data.getUint16(i, Endian.little),
          ])
        : codePage.decode(Uint8List.sublistView(bytes, start, end));
  }
}
