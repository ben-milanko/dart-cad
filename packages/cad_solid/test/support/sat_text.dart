import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:cad_solid/src/sat_file.dart' show SatBrace, SatRef;

/// A word of the format, as against a text in the file.
class Word {
  const Word(this.name, [this.number]);

  final String name;

  /// What binary files have for some.
  final int? number;
}

const none = SatRef(-1);

/// Writes ACIS files, as nothing in the library does.
class SatText {
  SatText({this.version = 700, this.unit = 1, this.hollow = false});

  final int version;
  final double unit;

  /// Whether round faces of [solid] have normals that point to their axis.
  final bool hollow;
  final _records = <(String, List<Object>)>[];

  List<SatRef> recordsNamed(String name) => [
    for (final (i, r) in _records.indexed)
      if (r.$1 == name) SatRef(i),
  ];

  int get next => _records.length;

  /// Adds a record of [values], after those that all have, and returns the
  /// reference to it. Points are [CadVec3]s, and a truth is whether something
  /// is the other way round.
  SatRef add(String name, List<Object> values, {SatRef attribute = none}) {
    _records.add((
      name,
      [
        attribute,
        if (version >= 700) ...[-1, none],
        ...values,
      ],
    ));
    return SatRef(next - 1);
  }

  SatRef point(CadVec3 p) => add('point', [p]);
  SatRef vertex(CadVec3 p) => add('vertex', [none, point(p)]);

  SatRef edge(SatRef a, SatRef b, SatRef curve, {bool reversed = false}) =>
      add('edge', [
        a,
        if (version >= 500) 0.0,
        b,
        if (version >= 500) 1.0,
        none,
        curve,
        reversed,
        if (version >= 500) 'unknown',
      ]);

  static const Word _i = Word('I');
  List<Object> get _open => [_i, _i];

  SatRef line(CadVec3 at, CadVec3 along) =>
      add('straight-curve', [at, along, ..._open]);

  SatRef ellipse(CadVec3 at, CadVec3 normal, CadVec3 major, [double r = 1]) =>
      add('ellipse-curve', [at, normal, major, r, ..._open]);

  SatRef surface(String name, List<Object> values) =>
      add('$name-surface', [...values, ..._open, ..._open]);

  SatRef plane(CadVec3 at, CadVec3 normal) => surface('plane', [
    at,
    normal,
    ocsAxes(normal).$1,
    const Word('forward_v'),
  ]);

  SatRef cone(
    CadVec3 at,
    CadVec3 normal,
    CadVec3 major, {
    double ratio = 1,
    double sine = 0,
    double cosine = 1,
    List<Object>? range,
  }) => surface('cone', [
    at,
    normal,
    major,
    ratio,
    ...range ?? _open,
    sine,
    cosine,
    if (version >= 400) major.length,
    const Word('forward'),
  ]);

  /// The different knots with how often each is there, less one at the ends.
  static List<Object> _knots(List<double> all) {
    final inner = all.sublist(1, all.length - 1);
    return [
      for (final k in {...inner}) ...[k, inner.where((o) => o == k).length],
    ];
  }

  static const _closed = Word('open', 0);
  static const _smooth = Word('none', 0);

  static List<Object> bSpline(BSpline c) => [
    Word(c.weights == null ? 'nubs' : 'nurbs'),
    c.degree,
    _closed,
    {...c.knots}.length,
    ..._knots(c.knots),
    for (final (i, p) in c.poles.indexed) ...[p.x, p.y, p.z, ?c.weights?[i]],
    0.0,
  ];

  static List<Object> bSplineSurface(SplineSurface s) => [
    Word(s.weights == null ? 'nubs' : 'nurbs'),
    s.degreeU,
    s.degreeV,
    if (s.weights != null) const Word('both', 0),
    _closed,
    _closed,
    _smooth,
    _smooth,
    {...s.knotsU}.length,
    {...s.knotsV}.length,
    ..._knots(s.knotsU),
    ..._knots(s.knotsV),
    for (var j = 0; j < s.poles.first.length; j++)
      for (var i = 0; i < s.poles.length; i++) ...[
        s.poles[i][j].x,
        s.poles[i][j].y,
        s.poles[i][j].z,
        ?s.weights?[i][j],
      ],
    0.0,
  ];

  SatRef intcurve(List<Object> part, {bool reversed = false}) => add(
    'intcurve-curve',
    [reversed, SatBrace.open, ...part, SatBrace.close, ..._open],
  );

  SatRef splineSurface(List<Object> part, {bool reversed = false}) =>
      surface('spline', [reversed, SatBrace.open, ...part, SatBrace.close]);

  /// A face with loops of edges, each with whether it is used backwards.
  SatRef face(
    SatRef shell,
    SatRef surface,
    List<List<(SatRef, bool)>> loops, {
    bool reversed = false,
    SatRef attribute = none,
  }) {
    final at = SatRef(next + loops.fold(0, (n, l) => n + l.length + 1));
    var last = none;
    for (final l in loops) {
      final first = next, own = SatRef(first + l.length);
      for (final (i, (edge, back)) in l.indexed) {
        add('coedge', [
          SatRef(first + (i + 1) % l.length),
          SatRef(first + (i - 1) % l.length),
          none,
          edge,
          back,
          own,
          none,
        ]);
      }
      last = add('loop', [last, SatRef(first), at]);
    }
    return add('face', [
      none,
      last,
      shell,
      none,
      surface,
      reversed,
      const Word('single'),
    ], attribute: attribute);
  }

  /// A body with one shell; returns that.
  SatRef body({SatRef transform = none}) {
    final n = next;
    add('body', [SatRef(n + 1), none, transform]);
    add('lump', [none, SatRef(n + 2), SatRef(n)]);
    return add('shell', [none, none, none, none, SatRef(n + 1)]);
  }

  SatRef transform(List<num> values) => add('transform', [
    ...values.map((v) => v.toDouble()),
    const Word('rotate'),
    const Word('no_reflect'),
    const Word('no_shear'),
  ]);

  /// All of [s].
  SatRef solid(Solid s, {SatRef transform = none}) {
    final shell = body(transform: transform);
    final corners = <SolidVertex, SatRef>{};
    final edges = <SolidEdge, SatRef>{};
    SatRef corner(SolidVertex v) => corners[v] ??= vertex(v.point);
    SatRef edgeOf(SolidEdge e) =>
        edges[e] ??= edge(corner(e.start), corner(e.end), switch (e.curve) {
          LineCurve(:final origin, :final direction) => line(origin, direction),
          EllipseCurve(:final center, :final x, :final y, :final a, :final b) =>
            ellipse(center, x.cross(y), x * a, b / a),
          SplineCurve(:final spline) => intcurve([
            const Word('exactcur'),
            ...bSpline(spline),
          ]),
          CrossingCurve() => throw UnsupportedError('Not a spline'),
        });
    for (final f in s.faces) {
      final o = f.surface.frame.origin;
      final Frame3(:x, :z) = f.surface.frame;
      face(
        shell,
        switch (f.surface) {
          PlaneSurface() => plane(o, z),
          CylinderSurface(:final radius) => cone(
            o,
            z,
            x * radius,
            cosine: hollow ? -1 : 1,
          ),
          ConeSurface(:final radius, :final slope) => cone(
            o,
            z,
            x * radius,
            sine: math.sin(slope),
            cosine: math.cos(slope),
          ),
          SphereSurface(:final radius) => surface('sphere', [
            o,
            radius,
            x,
            z,
            const Word('forward_v'),
          ]),
          TorusSurface(:final radius, :final tube) => surface('torus', [
            o,
            z,
            radius,
            tube,
            x,
            const Word('forward_v'),
          ]),
          final SplineSurface s => splineSurface([
            const Word('exactsur'),
            ...bSplineSurface(s),
          ]),
          _ => throw UnsupportedError('No such surface'),
        },
        [
          for (final l in f.loops)
            [for (final u in l) (edgeOf(u.edge), u.reversed)],
        ],
        reversed: f.reversed != (hollow && f.surface is CylinderSurface),
      );
    }
    return shell;
  }

  /// As text.
  Uint8List text({bool numbered = false}) {
    final o = StringBuffer('$version ${_records.length} 1 0 \n');
    String string(String s) {
      final n = utf8.encode(s).length;
      return version >= 700 ? '@$n $s' : '$n $s';
    }

    if (version >= 200) {
      o
        ..writeln('${string('A test')} ${string('ACIS 7.0')} ${string('now')} ')
        ..writeln('$unit 9.9999999999999995e-007 1e-010 ');
    }
    for (final (i, (name, values)) in _records.indexed) {
      if (numbered) o.write('-$i ');
      o.write(name);
      for (final v in values) {
        o.write(' ');
        o.write(switch (v) {
          SatRef(:final index) => '\$$index',
          CadVec3(:final x, :final y, :final z) => '$x $y $z',
          final bool b when version < 200 => b ? '1' : '0',
          final bool b => b ? 'reversed' : 'forward',
          SatBrace.open => '{',
          SatBrace.close => '}',
          Word(:final name) => name,
          final String s => string(s),
          _ => '$v',
        });
      }
      o.writeln(' #');
    }
    o.write('End-of-ACIS-data ');
    return utf8.encode(o.toString());
  }

  /// As bytes, with integers of 8 bytes when [wide].
  Uint8List binary({bool wide = false}) {
    final o = BytesBuilder();
    void whole(int v, [int size = 4]) {
      final d = ByteData(8)..setInt32(0, v, Endian.little);
      if (v < 0) d.setInt32(4, -1, Endian.little);
      o.add(d.buffer.asUint8List(0, size));
    }

    void integer(int v) => whole(v, wide ? 8 : 4);
    void real(double v) => o.add(
      (ByteData(8)..setFloat64(0, v, Endian.little)).buffer.asUint8List(),
    );
    void string(int tag, String s) {
      final b = utf8.encode(s);
      o
        ..addByte(tag)
        ..addByte(b.length)
        ..add(b);
    }

    void token(Object v) {
      switch (v) {
        case SatRef(:final index):
          o.addByte(12);
          integer(index);
        case CadVec3(:final x, :final y, :final z):
          o.addByte(19);
          [x, y, z].forEach(real);
        case Word(name: 'I'):
          o.addByte(11);
        case Word(name: 'F'):
          o.addByte(10);
        case Word(name: 'forward' || 'forward_v' || 'single'):
          o.addByte(11);
        case Word(:final number?):
          o.addByte(21);
          integer(number);
        case Word(:final name):
          string(13, name);
        case final bool b:
          o.addByte(b ? 10 : 11);
        case final int n:
          o.addByte(4);
          integer(n);
        case final double n:
          o.addByte(6);
          real(n);
        case SatBrace.open:
          o.addByte(15);
        case SatBrace.close:
          o.addByte(16);
        case final String s:
          string(7, s);
      }
    }

    o.add(ascii.encode(wide ? 'ASM BinaryFile8' : 'ACIS BinaryFile'));
    [version, _records.length, 1, 0].forEach(integer);
    ['A test', 'ACIS', 'now', unit, 1e-6, 1e-10].forEach(token);
    for (final (name, values) in _records) {
      final parts = name.split('-');
      for (final p in parts.take(parts.length - 1)) {
        string(14, p);
      }
      string(13, parts.last);
      if (name == 'transform') {
        // Its numbers are a text.
        values.where((v) => v is! double && v is! Word).forEach(token);
        final s = values.whereType<double>().join(' ');
        o.addByte(18);
        whole(s.length);
        o.add(ascii.encode(s));
      } else {
        values.forEach(token);
      }
      o.addByte(17);
    }
    string(14, 'End');
    string(14, 'of');
    string(14, 'ACIS');
    string(13, 'data');
    return o.takeBytes();
  }
}
