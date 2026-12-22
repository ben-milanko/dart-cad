import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dgn/src/v7.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'dgn_builders.dart';

/// 2D points in UORs (1000 per master unit with the default TCB).
List<int> _pts2(List<(int, int)> pts) {
  final b = Uint8List(pts.length * 8);
  final w = V7Body(b);
  for (var i = 0; i < pts.length; i++) {
    w.s32(i * 8, pts[i].$1);
    w.s32(i * 8 + 4, pts[i].$2);
  }
  return b;
}

List<int> _pts3(List<(int, int, int)> pts) {
  final b = Uint8List(pts.length * 12);
  final w = V7Body(b);
  for (var i = 0; i < pts.length; i++) {
    w.s32(i * 12, pts[i].$1);
    w.s32(i * 12 + 4, pts[i].$2);
    w.s32(i * 12 + 8, pts[i].$3);
  }
  return b;
}

Uint8List _line(
  (int, int) a,
  (int, int) b, {
  int level = 1,
  bool complex = false,
}) => v7Element(
  type: 3,
  size: 52,
  level: level,
  complex: complex,
  body: (w) => w.bytesAt(36, _pts2([a, b])),
);

Uint8List _lineString(
  List<(int, int)> pts, {
  int type = 4,
  int props = 0,
  bool complex = false,
  List<int> linkages = const [],
  int? count,
}) => v7Element(
  type: type,
  size: 38 + pts.length * 8,
  props: props,
  complex: complex,
  linkages: linkages,
  body: (w) {
    w.u16(36, count ?? pts.length);
    w.bytesAt(38, _pts2(pts));
  },
);

Uint8List _text2d(
  String s, {
  int height = 1000 * 1000 ~/ 6,
  int rotationDeg = 0,
  (int, int) origin = (0, 0),
  List<int>? raw,
  int? count,
}) {
  final str = raw ?? s.codeUnits;
  return v7Element(
    type: 17,
    size: 60 + ((str.length + 1) & ~1),
    body: (w) {
      w.u8(36, 1);
      w.u8(37, 2);
      w.s32(38, height);
      w.s32(42, height);
      w.s32(46, rotationDeg * 360000);
      w.bytesAt(50, _pts2([origin]));
      w.u8(58, count ?? str.length);
      w.bytesAt(60, str);
    },
  );
}

CadDrawing _read(List<Uint8List> els, {bool tcb = true, bool is3d = false}) =>
    readDgn(v7File([if (tcb) v7Tcb(is3d: is3d), ...els]));

void main() {
  test('vaxBytes round-trips through vaxDouble', () {
    for (final v in [1.0, -2.5, 0.001, 123456.789, 1e10, 0.0]) {
      expect(vaxDouble(vaxBytes(v), 0), closeTo(v, v.abs() * 1e-15));
    }
  });

  test('TCB sets working units and global origin', () {
    final d = readDgn(
      v7File([
        v7Tcb(uorPerSub: 10, subPerMaster: 100, ox: 2000, oy: 3000),
        // A second TCB doesn't change the units.
        v7Tcb(uorPerSub: 1, subPerMaster: 1),
        _line((2000, 3000), (4000, 3500)),
      ]),
    );
    expect(d.format, CadFormat.dgnV7);
    expect(d.version, 'V7 2D');
    final l = d.modelSpace.single as CadLine;
    expect(l.start, const CadVec3(0, 0, 0));
    expect(l.end.x, closeTo(2, 1e-12));
    expect(l.end.y, closeTo(0.5, 1e-12));
    expect(d.layers.keys, ['Level 1']);
    expect(d.linetypes.keys, contains('DGN_STYLE_1'));
  });

  test('zero working units fall back to one UOR per master unit', () {
    final d = readDgn(
      v7File([v7Tcb(uorPerSub: 0, subPerMaster: 0), _line((0, 0), (5, 0))]),
    );
    expect((d.modelSpace.single as CadLine).end.x, 5);
  });

  test('symbology: colour, weight, style and level', () {
    final d = _read([
      v7Element(
        type: 3,
        size: 52,
        level: 7,
        color: 3,
        weight: 2,
        style: 2,
        body: (w) => w.bytesAt(36, _pts2([(0, 0), (1000, 0)])),
      ),
      v7Element(
        type: 3,
        size: 52,
        color: 0,
        body: (w) => w.bytesAt(36, _pts2([(0, 0), (1000, 0)])),
      ),
    ]);
    final a = d.modelSpace[0] as CadLine;
    expect(a.props.layer, 'Level 7');
    expect(a.props.color, const CadTrueColor(0xFF0000));
    expect(a.props.lineweight, dgnLineweight(2));
    expect(a.props.linetype.name, 'DGN_STYLE_2');
    final b = d.modelSpace[1] as CadLine;
    // Colour 0 is white in the default table: drawn as ACI 7.
    expect(b.props.color, const CadIndexColor(7));
    expect(b.props.linetype.name, 'Continuous');
    expect(d.layers.keys, ['Level 1', 'Level 7']);
  });

  test('colour table element replaces the default palette', () {
    final table = v7Element(
      type: 5,
      level: 1,
      size: 38 + 768,
      body: (w) {
        w.bytesAt(38, [1, 2, 3]); // background -> index 255
        w.bytesAt(41, [0x12, 0x34, 0x56]); // index 0
        w.bytesAt(44, [0xAB, 0xCD, 0xEF]); // index 1
      },
    );
    final d = _read([
      table,
      // A short colour table is ignored.
      v7Element(type: 5, level: 1, size: 40),
      v7Element(
        type: 3,
        size: 52,
        color: 1,
        body: (w) => w.bytesAt(36, _pts2([(0, 0), (1000, 0)])),
      ),
      v7Element(
        type: 3,
        size: 52,
        color: 255,
        body: (w) => w.bytesAt(36, _pts2([(0, 0), (1000, 0)])),
      ),
    ]);
    expect(d.modelSpace[0].props.color, const CadTrueColor(0xABCDEF));
    // The last one is the background, however the table has it.
    expect(d.modelSpace[1].props.color, CadColor.background);
  });

  test('line strings, point strings and degenerate cases', () {
    final d = _read([
      _lineString([(0, 0), (1000, 0), (1000, 1000)]),
      // One point, and two coincident points: a point.
      _lineString([(5000, 5000)]),
      _lineString([(6000, 6000), (6000, 6000)]),
      // No points: nothing.
      _lineString([]),
      // Point string with the H bit: separate points.
      _lineString([(0, 0), (2000, 0)], type: 22, props: 0x8000),
      // Point string without it: drawn as a line string.
      _lineString([(0, 0), (2000, 0)], type: 22),
      // A count larger than the element holds stops at the end.
      _lineString([(0, 0), (3000, 0)], count: 9),
    ]);
    final m = d.modelSpace;
    expect(m[0], isA<CadPolyline>());
    expect((m[0] as CadPolyline).vertices.length, 3);
    expect((m[0] as CadPolyline).closed, isFalse);
    expect(m[1], isA<CadPoint>());
    expect((m[1] as CadPoint).position, const CadVec3(5, 5, 0));
    expect(m[2], isA<CadPoint>());
    expect(m[3], isA<CadPoint>());
    expect(m[4], isA<CadPoint>());
    expect(m[5], isA<CadPolyline>());
    expect((m[6] as CadPolyline).vertices.length, 2);
    expect(m.length, 7);
  });

  test('shapes: closed outlines, fills and holes', () {
    final square = [(0, 0), (1000, 0), (1000, 1000), (0, 1000), (0, 0)];
    final d = _read([
      _lineString(square, type: 6),
      _lineString(square, type: 6, linkages: v7FillLinkage(3)),
      // A hole is not filled.
      _lineString(square, type: 6, props: 0x8000, linkages: v7FillLinkage(3)),
      // A linkage that isn't a fill.
      _lineString(
        square,
        type: 6,
        linkages: [7, 0x10, 0x99, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
      ),
      // A linkage area starting with a zero header word.
      _lineString(square, type: 6, linkages: Uint8List(8)),
      // Old-style 4-word linkage (no size bit), then a fill.
      _lineString(
        square,
        type: 6,
        linkages: [0, 0x20, 0x55, 0, 0, 0, 0, 0, ...v7FillLinkage(4)],
      ),
      // Too few points.
      _lineString([(0, 0)], type: 6),
    ]);
    final m = d.modelSpace;
    final outline = m[0] as CadPolyline;
    expect(outline.closed, isTrue);
    expect(outline.vertices.length, 4);
    final fill = m[1] as CadHatch;
    expect(fill.solid, isTrue);
    expect(fill.props.color, const CadTrueColor(0xFF0000));
    expect(m[2], isA<CadPolyline>());
    expect(m[3], isA<CadPolyline>());
    expect(m[4], isA<CadPolyline>());
    expect(m[5], isA<CadPolyline>());
    expect(m[6], isA<CadHatch>());
    expect(m[7], isA<CadPolyline>());
    expect(m.length, 8);
  });

  test('curves: exact, with the slopes worked out from the points around', () {
    final pts = [for (var i = 0; i < 7; i++) (i * 1000, (i % 2) * 1000)];
    final d = _read([
      _lineString(pts, type: 11),
      _lineString(pts.sublist(0, 3), type: 11),
      _lineString(pts.sublist(0, 1), type: 11),
    ]);
    final s = d.modelSpace[0] as CadSpline;
    expect(s.degree, 3);
    // The first and last two points are not drawn: two pieces remain.
    expect(s.controlPoints.length, 7);
    expect(s.knots.length, 11);
    expect(s.controlPoints.first, const CadVec3(2, 0, 0));
    expect(s.controlPoints[3], const CadVec3(3, 1, 0));
    expect(s.controlPoints.last, const CadVec3(4, 0, 0));
    // A zigzag is level at every point and moves steadily along x.
    expect(s.controlPoints[1].x, closeTo(2 + 1 / 3, 1e-9));
    expect(s.controlPoints[1].y, closeTo(0, 1e-9));
    expect(d.modelSpace[1], isA<CadPolyline>());
    expect(d.modelSpace.length, 2);
  });

  test('curves: a repeated point makes no piece', () {
    final d = _read([
      _lineString([
        (0, 0),
        (1000, 0),
        (2000, 0),
        (2000, 0),
        (3000, 0),
        (3000, 1000),
        (3000, 2000),
        (3000, 3000),
      ], type: 11),
    ]);
    final s = d.modelSpace.single as CadSpline;
    expect(s.controlPoints.length, 7);
    expect(s.controlPoints.last, const CadVec3(3, 1, 0));
    expect(s.controlPoints[1].y, closeTo(0, 1e-9));
  });

  test('2D ellipses and arcs', () {
    final ellipse = v7Element(
      type: 15,
      size: 72,
      body: (w) {
        w.vax(36, 2000);
        w.vax(44, 1000);
        w.s32(52, 90 * 360000);
        w.vax(56, 5000);
        w.vax(64, 6000);
      },
    );
    Uint8List arc(int start, int sweep) => v7Element(
      type: 16,
      size: 80,
      body: (w) {
        w.s32(36, start * 360000);
        w.s32(40, sweep);
        w.vax(44, 1000);
        w.vax(52, 1000);
        w.s32(60, 0);
        w.vax(64, 0);
        w.vax(72, 0);
      },
    );
    final d = _read([
      ellipse,
      arc(0, 90 * 360000),
      // Sign-magnitude negative sweep.
      arc(90, 0x80000000 | (45 * 360000)),
      // Zero sweep: a full circle.
      arc(0, 0),
    ]);
    final e = d.modelSpace[0] as CadEllipse;
    expect(e.center.x, closeTo(5, 1e-12));
    expect(e.center.y, closeTo(6, 1e-12));
    expect(e.majorAxis.x, closeTo(0, 1e-12));
    expect(e.majorAxis.y, closeTo(2, 1e-12));
    expect(e.ratio, closeTo(0.5, 1e-12));
    final a = d.modelSpace[1] as CadEllipse;
    expect(a.startParam, 0);
    expect(a.endParam, closeTo(math.pi / 2, 1e-12));
    final b = d.modelSpace[2] as CadEllipse;
    expect(b.startParam, closeTo(math.pi / 4, 1e-12));
    expect(b.endParam, closeTo(math.pi / 2, 1e-12));
    final c = d.modelSpace[3] as CadEllipse;
    expect(c.endParam - c.startParam, closeTo(2 * math.pi, 1e-12));
  });

  test('a zero-radius ellipse has ratio 1', () {
    final d = _read([v7Element(type: 15, size: 72)]);
    expect((d.modelSpace.single as CadEllipse).ratio, 1);
  });

  test('2D text, UTF-16 text, empty text and overlong counts', () {
    final d = _read([
      _text2d('Hello', rotationDeg: 30, origin: (1000, 2000)),
      _text2d('', raw: [0xFF, 0xFD, 0x41, 0x00, 0x3A, 0x04, 0, 0]),
      _text2d('   '),
      // Count past the element: read to the end of the element.
      _text2d('Cut', count: 200),
      // Zero height.
      _text2d('Flat', height: 0),
    ]);
    final texts = d.modelSpace.cast<CadText>();
    final t = texts.first;
    expect(t.text, 'Hello');
    expect(t.position, const CadVec3(1, 2, 0));
    expect(t.height, closeTo(1, 1e-5));
    expect(t.rotation, closeTo(math.pi / 6, 1e-12));
    expect(t.widthFactor, closeTo(1, 1e-9));
    expect(t.style, 'font 2');
    expect(texts.elementAt(1).text, 'Aк');
    expect(texts.elementAt(2).text, startsWith('Cut'));
    expect(texts.elementAt(3).widthFactor, 1);
    expect(texts.length, 4);
  });

  test('3D elements: points, quaternion conics and text', () {
    // Identity quaternion (q4 is the real part) scaled to 2^31.
    void quat(V7Body w, int at) {
      w.s32(at, 0);
      w.s32(at + 4, 0);
      w.s32(at + 8, 0);
      w.s32(at + 12, 0x7FFFFFFF);
    }

    final d = _read(is3d: true, [
      v7Element(
        type: 3,
        size: 60,
        body: (w) => w.bytesAt(36, _pts3([(0, 0, 0), (1000, 2000, 3000)])),
      ),
      v7Element(
        type: 15,
        size: 92,
        body: (w) {
          w.vax(36, 1000);
          w.vax(44, 1000);
          quat(w, 52);
          w.vax(68, 1000);
          w.vax(76, 2000);
          w.vax(84, 3000);
        },
      ),
      v7Element(
        type: 16,
        size: 100,
        body: (w) {
          w.s32(36, 0);
          w.s32(40, 180 * 360000);
          w.vax(44, 1000);
          w.vax(52, 500);
          quat(w, 60);
        },
      ),
      v7Element(
        type: 17,
        size: 80,
        body: (w) {
          w.s32(38, 1000 * 1000 ~/ 6);
          w.s32(42, 1000 * 1000 ~/ 6);
          quat(w, 46);
          w.bytesAt(62, _pts3([(1000, 1000, 1000)]));
          w.u8(74, 3);
          w.bytesAt(76, 'abc'.codeUnits);
        },
      ),
    ]);
    expect(d.version, 'V7 3D');
    final l = d.modelSpace[0] as CadLine;
    expect(l.end, const CadVec3(1, 2, 3));
    final e = d.modelSpace[1] as CadEllipse;
    expect(e.center, const CadVec3(1, 2, 3));
    expect(e.normal.z, closeTo(1, 1e-6));
    expect(e.majorAxis.x, closeTo(1, 1e-6));
    final a = d.modelSpace[2] as CadEllipse;
    expect(a.ratio, closeTo(0.5, 1e-12));
    final t = d.modelSpace[3] as CadText;
    expect(t.text, 'abc');
    expect(t.position, const CadVec3(1, 1, 1));
    expect(t.rotation, closeTo(0, 1e-6));
  });

  test('3D flag from the TCB element header', () {
    final tcb = v7Tcb();
    tcb[0] = 0xC8;
    final d = readDgn(v7File([tcb]));
    expect(d.version, 'V7 3D');
  });

  test('complex chains join their components', () {
    Uint8List header(int type, int n) =>
        v7Element(type: type, size: 44, body: (w) => w.u16(38, n));
    final d = _read([
      header(12, 3),
      _line((0, 0), (1000, 0), complex: true),
      _lineString([(1000, 0), (1000, 1000), (2000, 1000)], complex: true),
      // An arc component stays separate.
      v7Element(
        type: 16,
        size: 80,
        complex: true,
        body: (w) => w.vax(44, 1000),
      ),
      // Complex shape of lines only: closed outline with a fill.
      v7Element(
        type: 14,
        size: 44,
        body: (w) => w.u16(38, 3),
        linkages: v7FillLinkage(2),
      ),
      _line((0, 0), (1000, 0), complex: true),
      _line((1000, 0), (1000, 1000), complex: true),
      _line((1000, 1000), (0, 0), complex: true),
      // A header whose components are missing.
      header(12, 5),
      _line((0, 0), (5000, 0)),
      // A complex shape that only holds one point's worth.
      header(14, 1),
      _lineString([(0, 0)], complex: true),
    ]);
    final m = d.modelSpace;
    final chain = m[0] as CadPolyline;
    expect(chain.vertices.length, 4);
    expect(m[1], isA<CadEllipse>());
    expect(m[2], isA<CadHatch>());
    final shape = m[3] as CadPolyline;
    expect(shape.closed, isTrue);
    expect(shape.vertices.length, 3);
    expect(m[4], isA<CadLine>());
    expect(m.length, 6);
    expect(m[5], isA<CadPoint>());
  });

  test('complex shapes with curved edges are filled', () {
    Uint8List part(int type, int size, void Function(V7Body) body) =>
        v7Element(type: type, size: size, complex: true, body: body);
    final d = _read([
      v7Element(
        type: 14,
        size: 44,
        body: (w) => w.u16(38, 4),
        linkages: v7FillLinkage(2),
      ),
      // A half circle on the x axis, closed by a line.
      part(16, 80, (w) {
        w.s32(40, 180 * 360000);
        w.vax(44, 1000);
        w.vax(52, 1000);
      }),
      _line((-1000, 0), (1000, 0), complex: true),
      // A closed component isn't an edge, and neither is text.
      _lineString([(0, 0), (9000, 0), (0, 9000)], type: 6, complex: true),
      v7Element(type: 99, size: 44, complex: true),
    ]);
    final m = d.modelSpace;
    expect(m.map((e) => e.runtimeType), [CadHatch, CadPolyline, CadPolyline]);
    final loop = (m[0] as CadHatch).loops.single;
    expect(loop.length, 3);
    expect(loop.first.bulge, isNot(0));
    // The half circle is one segment to edit.
    final outline = m[1] as CadPolyline;
    expect(outline.closed, isTrue);
    expect(outline.vertices.map((v) => v.bulge), [closeTo(1, 1e-9), 0]);
  });

  test('skipped elements: deleted, invisible, construction, cells', () {
    final d = _read([
      v7Element(type: 3, size: 52, deleted: true),
      v7Element(type: 3, size: 52, props: 0x0080),
      v7Element(type: 3, size: 52, props: 0x0002),
      v7Element(type: 2, size: 92),
      v7Element(type: 7, size: 60),
      v7Element(type: 8, size: 40),
      v7Element(type: 10, size: 40),
      v7Element(type: 5, level: 3, size: 40),
      // No display header: skipped.
      v7Element(type: 3, size: 20),
      // Unknown types are counted in a diagnostic.
      v7Element(type: 66, size: 40),
      v7Element(type: 66, size: 40),
      v7Element(type: 18, size: 40),
    ]);
    expect(d.modelSpace, isEmpty);
    final info = d.diagnostics.single;
    expect(info.level, CadDiagnosticLevel.info);
    expect(info.message, contains('type 66 x2'));
    expect(info.message, contains('type 18 x1'));
  });

  test('truncated element gives a warning, no elements throws', () {
    final f = v7File([v7Tcb(), _line((0, 0), (1, 1))], endMarker: false);
    final cut = Uint8List.sublistView(f, 0, f.length - 4);
    final d = readDgn(cut);
    expect(
      d.diagnostics.map((m) => m.message),
      contains(contains('runs past the end')),
    );
    expect(
      () => readDgn(Uint8List.fromList([0x08, 0x09, 0xFF, 0xFF])),
      throwsA(
        isA<DgnFormatException>().having(
          (e) => e.toString(),
          'toString',
          contains('no elements'),
        ),
      ),
    );
  });

  test('a file without a TCB uses unit scale', () {
    final d = _read(tcb: false, [_line((0, 0), (3, 4))]);
    expect((d.modelSpace.single as CadLine).end, const CadVec3(3, 4, 0));
  });

  test('V7 files reference no other files', () {
    expect(dgnReferencedFiles(v7File([v7Tcb()])), isEmpty);
  });

  test('DgnType constants', () {
    expect(DgnType.tcb, 9);
    expect(DgnType.pointString, 22);
  });
}
