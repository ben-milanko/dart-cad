// Regions and solids, from the kernel's own binary data (SAB).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dwg/src/acis.dart';
import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

/// Writes a body record by record.
class _Sab {
  _Sab({this.magic = 'ACIS BinaryFile'}) {
    _b.add(latin1.encode(magic));
    for (final v in [700, 0, 1, 0]) {
      _integer(v);
    }
    text('A test');
    text('ACIS 7.00');
    text('today');
    real(1);
    real(1e-6);
    real(1e-10);
  }

  final String magic;
  final _b = BytesBuilder();
  var records = 0;

  void _integer(int v) {
    final d = ByteData(magic.endsWith('8') ? 8 : 4)
      ..setInt32(0, v, Endian.little);
    if (v < 0 && magic.endsWith('8')) d.setInt32(4, -1, Endian.little);
    _b.add(d.buffer.asUint8List());
  }

  void _double(double v) => _b.add(
    (ByteData(8)..setFloat64(0, v, Endian.little)).buffer.asUint8List(),
  );

  void tag(int t, [List<int> bytes = const []]) => _b
    ..addByte(t)
    ..add(bytes);

  void name(String s) {
    final parts = s.split('-');
    for (final (i, p) in parts.indexed) {
      tag(i == parts.length - 1 ? 13 : 14, [p.length, ...latin1.encode(p)]);
    }
  }

  void text(String s) => tag(7, [s.length, ...latin1.encode(s)]);
  void ref(int i) {
    tag(12);
    _integer(i);
  }

  void number(int v) {
    tag(4);
    _integer(v);
  }

  void real(double v) {
    tag(6);
    _double(v);
  }

  void flag(bool v) => tag(v ? 10 : 11);
  void vector(CadVec3 v, {bool position = false}) {
    tag(position ? 19 : 20);
    [v.x, v.y, v.z].forEach(_double);
  }

  /// A record that starts as they all do; returns its index.
  int record(String kind, void Function() rest) {
    name(kind);
    ref(-1);
    number(-1);
    ref(-1);
    rest();
    tag(17);
    return records++;
  }

  int point(CadVec3 p) {
    final at = record('point', () => vector(p, position: true));
    return record('vertex', () {
      ref(99); // its edge, which comes later or never
      ref(at);
    });
  }

  int straight() => record('straight-curve', () {
    vector(CadVec3.zero, position: true);
    vector(const CadVec3(1, 0));
    flag(false);
    flag(false);
  });

  int ellipse(CadVec3 c, CadVec3 normal, CadVec3 major, double ratio) =>
      record('ellipse-curve', () {
        vector(c, position: true);
        vector(normal);
        vector(major);
        real(ratio);
        flag(false);
        flag(false);
      });

  void edge(
    int from,
    int to,
    int curve, {
    (double, double)? range = (0, 1),
    bool reversed = false,
  }) => record('edge', () {
    ref(from);
    if (range != null) real(range.$1);
    ref(to);
    if (range != null) real(range.$2);
    ref(-1); // its coedge
    ref(curve);
    flag(reversed);
    text('unknown');
  });

  void transform(String s) => record(
    'transform',
    () => tag(18, [s.length, 0, 0, 0, ...latin1.encode(s)]),
  );

  Uint8List end() {
    for (final (t, s) in [
      (14, 'End'),
      (14, 'of'),
      (14, 'ACIS'),
      (13, 'data'),
    ]) {
      tag(t, [s.length, ...latin1.encode(s)]);
    }
    // What another program added.
    tag(0, [0xFE, 0xFF]);
    return _b.toBytes();
  }
}

/// A 2 by 1 rectangle at [x].
Uint8List _rectangle([double x = 0]) {
  final s = _Sab();
  final p = [
    for (final (dx, dy) in [(0, 0), (2, 0), (2, 1), (0, 1)])
      s.point(CadVec3(x + dx, dy.toDouble())),
  ];
  final c = s.straight();
  for (var i = 0; i < 4; i++) {
    s.edge(p[i], p[(i + 1) % 4], c);
  }
  return s.end();
}

Uint8List _u32s(List<int> v) =>
    Uint8List.sublistView(Uint32List.fromList(v)); // little-endian hosts

/// The section, with records of [inline] in a data segment and [apart] in
/// blob segments of at most [part] bytes.
Uint8List _store(
  Map<int, Uint8List> inline, {
  Map<int, Uint8List> apart = const {},
  int part = 100,
}) {
  final out = BytesBuilder()..add(Uint8List(0x80));
  void pad() {
    while (out.length % 16 != 0) {
      out.addByte(0x70);
    }
  }

  void segment(String name, int number, int offset) => out
    ..add([0xAC, 0xD5, ...latin1.encode(name)])
    ..add(_u32s([number, 0, 0, 0, 1, 0, 0, offset, 0x55555555, 0x55555555]));

  var number = 2;
  final records = <(int, Uint8List)>[
    for (final e in inline.entries)
      (
        e.key,
        (BytesBuilder()
              ..add(_u32s([e.value.length]))
              ..add(e.value))
            .toBytes(),
      ),
  ];
  for (final e in apart.entries) {
    final parts = <int>[];
    for (var i = 0; i < e.value.length; i += part) {
      final bytes = e.value.sublist(i, math.min(i + part, e.value.length));
      parts.addAll([number, bytes.length]);
      segment('blob01', number++, 0);
      out
        ..add(_u32s([e.value.length, 0, i, 0, i ~/ part, 0, bytes.length, 0]))
        ..add(bytes);
      pad();
    }
    records.add((
      e.key,
      _u32s([
        0xBB106BB1, e.value.length, 0, parts.length ~/ 2, 0x28, part, 0, 0, //
        0, 0, ...parts,
      ]),
    ));
  }
  final base = (0x30 + records.length * 20 + 15) ~/ 16;
  segment('_data_', number, base);
  final start = out.length - 0x30;
  var at = 0;
  for (final (handle, bytes) in records) {
    out.add(_u32s([20, 1, handle, 0, at]));
    at += bytes.length;
  }
  while (out.length < start + base * 16) {
    out.addByte(0x62);
  }
  for (final (_, bytes) in records) {
    out.add(bytes);
  }
  pad();
  return out.toBytes();
}

/// Reads [b] from a whole file, with [store] beside the objects.
CadDrawing _file(DwgBuild b, Uint8List store) {
  final (data, map) = b.objectData();
  return readDwg(
    r2004Container(b.version, [
      SectionSpec('AcDb:Classes', b.classSectionR18(0)),
      SectionSpec('AcDb:Handles', objectMapBytes(map)),
      SectionSpec('AcDb:AcDbObjects', data),
      SectionSpec('AcDb:AcDsPrototype_1b', store),
    ]),
  );
}

const _p = CadEntityProps(layer: 'L');

void main() {
  group('the store', () {
    test('finds records by handle, whole or in parts', () {
      final a = _rectangle(), b = _rectangle(10);
      final s = readSolidStore(_store({0x40: a}, apart: {0x41: b}));
      expect(s.keys, [0x40, 0x41]);
      expect(s[0x40], a);
      expect(s[0x41], b);
    });

    test('leaves out what is cut off or points nowhere', () {
      final whole = _store({0x40: _rectangle(), 0x41: _rectangle()});
      final cut = Uint8List.sublistView(whole, 0, whole.length - 40);
      expect(readSolidStore(cut).keys, [0x40]);
      for (var n = 0; n < whole.length; n += 7) {
        readSolidStore(Uint8List.sublistView(whole, 0, n));
      }
      final apart = _store({}, apart: {0x41: _rectangle()});
      for (var n = 0; n < apart.length; n += 7) {
        final r = readSolidStore(Uint8List.sublistView(apart, 0, n));
        expect(r, isEmpty, reason: '$n of ${apart.length}');
      }
      // The first blob segment gone.
      expect(readSolidStore(Uint8List.fromList(apart)..[0x80] = 0), isEmpty);
    });
  });

  group('edges', () {
    test('straight ones', () {
      final e = readAcisEdges(_rectangle(5), _p);
      expect(e, hasLength(4));
      expect(e.first.props, same(_p));
      expect((e.first as CadLine).start, const CadVec3(5, 0));
      expect((e.first as CadLine).end, const CadVec3(7, 0));
    });

    test('8-byte integers and edges without a range', () {
      final s = _Sab(magic: 'ASM BinaryFile8');
      final a = s.point(CadVec3.zero), b = s.point(const CadVec3(1, 2, 3));
      s.edge(a, b, s.straight(), range: null);
      // Its curve has no meaning without one.
      s.edge(
        a,
        b,
        s.ellipse(CadVec3.zero, CadVec3.unitZ, const CadVec3(1, 0), 1),
        range: null,
      );
      final e = readAcisEdges(s.end(), _p).single as CadLine;
      expect(e.end, const CadVec3(1, 2, 3));
    });

    test('circles, arcs and ellipses, and arcs run backwards', () {
      final s = _Sab();
      final v = s.point(const CadVec3(3, 0));
      final c = s.ellipse(
        const CadVec3(1, 0),
        CadVec3.unitZ,
        const CadVec3(2, 0),
        1,
      );
      s
        ..edge(v, v, c, range: (0, 2 * math.pi))
        ..edge(v, v, c, range: (0, math.pi / 2))
        ..edge(v, v, c, range: (-math.pi / 2, 0), reversed: true);
      final flat = s.ellipse(
        const CadVec3(1, 0),
        CadVec3.unitZ,
        const CadVec3(0, 2),
        0.5,
      );
      s
        ..edge(v, v, flat, range: (0, 2 * math.pi))
        ..edge(v, v, flat, range: (1, 2));
      final e = readAcisEdges(s.end(), _p);
      final circle = e[0] as CadCircle;
      expect((circle.center, circle.radius), (const CadVec3(1, 0), 2));
      for (final a in [e[1] as CadArc, e[2] as CadArc]) {
        expect(a.startAngle, closeTo(0, 1e-12));
        expect(a.endAngle, closeTo(math.pi / 2, 1e-12));
      }
      final ellipse = e[3] as CadEllipse;
      expect(ellipse.majorAxis, const CadVec3(0, 2));
      expect(ellipse.ratio, 0.5);
      expect((ellipse.startParam, ellipse.endParam), (0, 2 * math.pi));
      expect(
        ((e[4] as CadEllipse).startParam, (e[4] as CadEllipse).endParam),
        (1, 2),
      );
    });

    test('the body is where its transform puts it', () {
      final s = _Sab()
        // A quarter turn, a move and double the size.
        ..transform('0 1 0 -1 0 0 0 0 1 10 20 30 2 rotate no_reflect no_shear');
      final a = s.point(const CadVec3(1, 0)), b = s.point(const CadVec3(0, 1));
      s
        ..edge(a, b, s.straight())
        ..edge(
          a,
          b,
          s.ellipse(CadVec3.zero, CadVec3.unitZ, const CadVec3(1, 0), 1),
          range: (0, math.pi / 2),
        );
      final e = readAcisEdges(s.end(), _p);
      final line = e[0] as CadLine;
      expect(line.start, const CadVec3(10, 22, 30));
      expect(line.end, const CadVec3(8, 20, 30));
      final arc = e[1] as CadArc;
      expect((arc.center, arc.radius), (const CadVec3(10, 20, 30), 2));
      expect(arc.startAngle, closeTo(math.pi / 2, 1e-12));
      expect(arc.endAngle, closeTo(math.pi, 1e-12));

      final odd = _Sab()..transform('1 0 0');
      odd.edge(
        odd.point(CadVec3.zero),
        odd.point(const CadVec3(1, 0)),
        odd.straight(),
      );
      final kept = readAcisEdges(odd.end(), _p).single as CadLine;
      expect(kept.end, const CadVec3(1, 0));
    });

    test('splines, with and without weights', () {
      const points = [
        CadVec3(0, 0),
        CadVec3(1, 1),
        CadVec3(2, 0),
        CadVec3(3, 1),
      ];
      Uint8List spline(
        String kind, {
        List<(double, int)> knots = const [(0, 2), (0.5, 1), (1, 2)],
        double? count,
        int left = 4,
      }) {
        final s = _Sab();
        final a = s.point(points.first), b = s.point(points.last);
        final c = s.record('intcurve-curve', () {
          s
            ..flag(false)
            ..tag(15)
            ..name('exactcur')
            ..tag(21, [0, 0, 0, 0])
            ..name(kind)
            ..number(2)
            ..tag(21, [0, 0, 0, 0])
            ..number(count?.toInt() ?? knots.length);
          for (final (v, n) in knots) {
            s
              ..real(v)
              ..number(n);
          }
          for (final p in points.take(left)) {
            s
              ..real(p.x)
              ..real(p.y)
              ..real(p.z);
            if (kind == 'nurbs') s.real(0.5);
          }
          s
            ..name('null_surface')
            ..tag(16);
        });
        s.edge(a, b, c);
        return s.end();
      }

      for (final kind in ['nubs', 'nurbs']) {
        final e = readAcisEdges(spline(kind), _p).single as CadSpline;
        expect(e.degree, 2);
        expect(e.knots, [0, 0, 0, 0.5, 1, 1, 1]);
        expect(e.controlPoints, points);
        expect(e.weights, kind == 'nurbs' ? List.filled(4, 0.5) : isEmpty);
        expect(e.closed, isFalse);
      }
      expect(readAcisEdges(spline('other'), _p), isEmpty);
      expect(readAcisEdges(spline('nubs', left: 3), _p), isEmpty);
      expect(readAcisEdges(spline('nubs', count: 0), _p), isEmpty);
      expect(
        readAcisEdges(spline('nubs', knots: [(0, 9), (1, 1)]), _p),
        isEmpty,
      );
    });

    test('a point, an unknown curve and a flat ellipse draw nothing', () {
      final s = _Sab();
      final v = s.point(CadVec3.zero);
      s
        ..edge(v, v, -1)
        ..edge(v, v, s.record('helix-curve', () => s.flag(false)))
        ..edge(v, v, s.ellipse(CadVec3.zero, CadVec3.unitZ, CadVec3.zero, 1))
        ..edge(v, v, s.record('ellipse-curve', () => s.flag(false)))
        ..edge(-1, v, s.straight());
      expect(readAcisEdges(s.end(), _p), isEmpty);
    });

    test('every kind of value is stepped over', () {
      final s = _Sab();
      s.record('odd-thing', () {
        s
          ..tag(2, [65])
          ..tag(3, [1, 0])
          ..tag(5, [0, 0, 0, 0])
          ..tag(8, [1, 0, 65])
          ..tag(9, [1, 0, 0, 0, 65])
          ..tag(22, List.filled(16, 0))
          ..tag(14, [1, 65]);
      });
      // References count from the first record.
      final a = s.point(CadVec3.zero), b = s.point(const CadVec3(1, 0));
      s.edge(a, b, s.straight());
      expect(readAcisEdges(s.end(), _p), hasLength(1));
    });

    test('data cut short gives what comes before', () {
      final whole = _rectangle();
      expect(readAcisEdges(Uint8List(100), _p), isEmpty);
      for (var n = 0; n < whole.length; n++) {
        final e = readAcisEdges(Uint8List.sublistView(whole, 0, n), _p);
        expect(e.length, lessThanOrEqualTo(4));
      }
    });
  });

  test('a region is drawn as one object, in its own colour', () {
    final b = DwgBuild(DwgVersion.r2018)..standardTables();
    for (final (h, hidden) in [(0x40, false), (0x41, true), (0x42, false)]) {
      b.add(
        b.entity(DwgType.region, h, Ent(color: 1, invisible: hidden))
          ..d.bit(false),
      );
    }
    final d = _file(b, _store({0x40: _rectangle(), 0x41: _rectangle()}));
    final insert = d.modelSpace.single as CadInsert;
    expect(insert.props.color, const CadIndexColor(1));
    final block = d.blocks[insert.block]!;
    expect(block.entities, hasLength(4));
    expect(block.entities.first.props.color, CadColor.byBlock);
    final notes = d.diagnostics.map((d) => d.message).join('\n');
    expect(notes, contains('only edges are drawn: REGION x1'));
    // The third has no shape in the file.
    expect(notes, contains('entity types not drawn yet: REGION x1'));
  });
}
