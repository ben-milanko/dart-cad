// Wipeouts, multilines, construction lines, tolerances and the draw order.
import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'compare.dart';
import 'snippet.dart';

const _p = CadEntityProps();

String _file(String entities, {String tables = '', String objects = ''}) =>
    '''
0 SECTION
2 TABLES
0 LTYPE
5 A0
2 Center
49 1
49 -1
0 STYLE
5 A2
2 Notes
0 DIMSTYLE
105 A3
2 Iso
40 2
140 3
147 -0.5
176 1
178 2
340 A2
$tables
0 ENDSEC
0 SECTION
2 ENTITIES
$entities
0 ENDSEC
0 SECTION
2 OBJECTS
$objects
0 ENDSEC
0 EOF
''';

CadDrawing _read(String entities, {String tables = '', String objects = ''}) =>
    readDxf(dxf(_file(entities, tables: tables, objects: objects)));

CadDrawing _resave(CadDrawing d) => readDxf(encodeDxf(d));

/// [entities] after a save.
List<CadEntity> _saved(List<CadEntity> entities) {
  final d = _resave(CadDrawing(modelSpace: entities));
  expect([d.omitted, d.simplified], everyElement(isEmpty));
  return d.modelSpace;
}

const _wall = '''
0 MLINESTYLE
5 E1
2 WALL
70 1043
3 outer wall
62 8
51 90
52 45
71 3
49 1
62 1
6 CENTER
49 0
62 5
420 1056816
6 BYBLOCK
49 -1
62 0
6 BYLAYER''';

const _mline = '''
0 MLINE
2 wall
340 E1
40 2
70 1
71 1
72 2
73 1
10 0
20 0
11 0
21 0
12 1
22 0
13 0
23 1
74 2
41 2
41 0
75 0
11 10
21 0
31 1
12 1
22 0
13 0
23 1
74 4
41 2
41 0
41 4
41 6
75 0''';

void main() {
  test('rays and construction lines', () {
    final d = _read('''
0 RAY
10 1
20 2
30 3
11 0
21 1
0 XLINE
10 1
20 2''');
    for (final e in [d, _resave(d)]) {
      final [ray, line] = e.modelSpace.cast<CadRay>();
      expect((ray.start, ray.bothWays), (const CadVec3(1, 2, 3), false));
      expect(ray.direction, const CadVec3(0, 1));
      expect((line.direction, line.bothWays), (const CadVec3(1, 0), true));
    }
    // They have no end to count towards the extents.
    expect(writeDxf(d), isNot(contains('nan')));
  });

  test('whether images show frames belongs to the drawing', () {
    for (final (code, frame) in [(0, false), (1, true), (2, true)]) {
      final d = _read(
        '0 IMAGE\n10 1\n20 2\n13 4\n23 4\n340 FF',
        objects: '0 RASTERVARIABLES\n70 $code',
      );
      expect((d.modelSpace.single as CadImage).frame, frame);
      expect((_resave(d).modelSpace.single as CadImage).frame, frame);
    }
  });

  group('wipeouts', () {
    const mask = '''
0 WIPEOUT
10 0
20 0
11 10
21 0
12 0
22 5
13 1
23 1
280 1
71 2
91 4
14 -0.5
24 0.5
14 0.5
24 0.5
14 -0.5
24 -0.5
14 -0.5
24 0.5''';
    const boundary = [CadVec3(0, 0), CadVec3(10, 0), CadVec3(0, 5)];

    test('are read, and the same after a save', () {
      final d = _read(mask);
      final w = d.modelSpace.single as CadWipeout;
      expect([w.boundary, w.frame], [boundary, isTrue]);
      final again = _resave(_resave(d)).modelSpace.single as CadWipeout;
      expect(again.boundary, hasLength(3));
      for (var i = 0; i < 3; i++) {
        expectVec(again.boundary[i], boundary[i]);
      }
      expect(again.frame, isTrue);
    });

    test('whether frames show belongs to the drawing', () {
      final d = _read(mask, objects: '0 WIPEOUTVARIABLES\n70 0');
      expect((d.modelSpace.single as CadWipeout).frame, isFalse);
      expect((_resave(d).modelSpace.single as CadWipeout).frame, isFalse);
      // One that shows makes all show.
      final mixed = _saved([
        const CadWipeout(_p, boundary: boundary, frame: false),
        const CadWipeout(_p, boundary: boundary),
      ]);
      expect(mixed.cast<CadWipeout>().every((w) => w.frame), isTrue);
    });

    test('the whole image without a clip', () {
      final d = _read(mask.replaceFirst('280 1', '280 0'));
      expect((d.modelSpace.single as CadWipeout).boundary, hasLength(4));
    });

    test('on a slope, facing down, or without area', () {
      const slope = [
        CadVec3(0, 0, 1),
        CadVec3(0, 4, 3),
        CadVec3(4, 4, 3),
        CadVec3(4, 0, 1),
      ];
      const line = [CadVec3(0, 0), CadVec3(1, 0), CadVec3(2, 0)];
      final [a, b, c] = _saved([
        const CadWipeout(_p, boundary: slope),
        CadWipeout(_p, boundary: boundary.reversed.toList()),
        const CadWipeout(_p, boundary: line),
        // Nothing to hide with two corners.
        const CadWipeout(_p, boundary: [CadVec3.zero, CadVec3(1, 0)]),
      ]).cast<CadWipeout>();
      for (var i = 0; i < 4; i++) {
        expectVec(a.boundary[i], slope[i]);
      }
      expectVec(b.boundary.first, boundary.last);
      expectVec(c.boundary.last, line.last);
    });
  });

  group('multilines', () {
    test('with their style', () {
      final d = _read(_mline, objects: _wall);
      expect(d.diagnostics.join(), isNot(contains('MLINE')));
      for (final e in [d, _resave(d)]) {
        final m = e.modelSpace.single as CadMLine;
        expect((m.scale, m.justification, m.closed), (2, 1, false));
        expect((m.startCap, m.endCap), (true, true));
        expect(m.vertices, hasLength(2));
        final v = m.vertices.last;
        expect(v.point, const CadVec3(10, 0, 1));
        expect((v.direction, v.miter), const (CadVec3(1, 0), CadVec3(0, 1)));
        expect(v.params.first, [2, 0, 4, 6]);
        final s = m.style;
        expect((s.name, s.description, s.flags), ('WALL', 'outer wall', 1043));
        expect(s.fillColor, const CadIndexColor(8));
        expect(s.startAngle, angle(math.pi / 2));
        expect(s.endAngle, angle(math.pi / 4));
        expect(
          [for (final l in s.elements) (l.offset, l.color)],
          const [
            (1.0, CadIndexColor(1)),
            (0.0, CadTrueColor(0x102030)),
            (-1.0, CadColor.byBlock),
          ],
        );
        expect(
          [for (final l in s.elements) l.linetype.toString()],
          [
            equalsIgnoringCase(CadLinetypeRef.named('Center').toString()),
            CadLinetypeRef.byBlock.toString(),
            CadLinetypeRef.byLayer.toString(),
          ],
        );
      }
    });

    test('closed, without caps, and without a style', () {
      final d = _read(_mline.replaceFirst('71 1', '71 15'));
      final m = d.modelSpace.single as CadMLine;
      expect((m.closed, m.startCap, m.endCap), (true, false, false));
      expect((m.style.name, m.style.elements.length), ('wall', 2));
      final again = _resave(d).modelSpace.single as CadMLine;
      expect(
        (again.closed, again.startCap, again.endCap),
        (true, false, false),
      );
      // The missing lines have no parameters.
      expect(again.vertices.first.params, [
        [2, 0],
        <double>[],
      ]);
    });

    test('cuts in the fill are reported as lost', () {
      final d = _read(_mline.replaceFirst('75 0', '75 1\n42 3'));
      expect(d.simplified, {'MLINE': 1});
    });

    test('two styles of one name both survive', () {
      CadMLine mline(CadMLineStyle style) => CadMLine(
        _p,
        style: style,
        vertices: const [
          CadMLineVertex(
            CadVec3.zero,
            direction: CadVec3(1, 0),
            miter: CadVec3(0, 1),
            params: [
              [1, 0],
            ],
          ),
        ],
      );
      final saved = _saved([
        mline(const CadMLineStyle('Standard')),
        mline(const CadMLineStyle('standard', flags: 1)),
        mline(const CadMLineStyle('a|b', fillColor: CadColor.byBlock)),
        mline(const CadMLineStyle('')),
        const CadMLine(_p, style: CadMLineStyle('X'), vertices: []),
      ]).cast<CadMLine>();
      expect([for (final m in saved) m.style.flags], [0, 1, 0, 0]);
      expect({for (final m in saved) m.style.name.toUpperCase()}, hasLength(4));
      expect(saved[2].style.name, 'a_b');
      expect(saved[2].style.fillColor, CadColor.byBlock);
    });
  });

  group('tolerances', () {
    const tolerance = r'''
0 TOLERANCE
3 iso
10 5
20 6
11 0
21 1
1 {\Fgdt;j}%%v0.1^J{\Fgdt;b}%%v0.2''';

    test('take their look from the dimension style', () {
      final d = _read(tolerance);
      for (final e in [d, _resave(d)]) {
        final t = e.modelSpace.single as CadTolerance;
        expect(t.text, '{\\Fgdt;j}%%v0.1\n{\\Fgdt;b}%%v0.2');
        expect((t.position, t.xAxis), const (CadVec3(5, 6), CadVec3(0, 1)));
        expect(t.style.toUpperCase(), 'ISO');
        expect((t.textHeight, t.gap, t.textStyle), (6, 1, 'Notes'));
        expect(
          (t.lineColor, t.textColor),
          const (CadIndexColor(1), CadIndexColor(2)),
        );
      }
      expect(writeDxf(d), isNot(contains('DSTYLE')));
    });

    test('overrides win, and survive a save', () {
      final d = _read('''
$tolerance
1001 ACAD
1000 DSTYLE
1002 {
1070 140
1040 4
1070 178
1070 256
1002 }''');
      for (final e in [d, _resave(d)]) {
        final t = e.modelSpace.single as CadTolerance;
        expect((t.textHeight, t.gap), (8, 1));
        expect(t.textColor, CadColor.byLayer);
      }
    });

    test('a style that is not in the file', () {
      final t =
          _saved([
                const CadTolerance(
                  _p,
                  text: 'A',
                  position: CadVec3.zero,
                  style: 'Gone',
                  textHeight: 5,
                  textStyle: 'Notes',
                  lineColor: CadTrueColor(0xFF0000),
                ),
              ]).single
              as CadTolerance;
      expect((t.textHeight, t.gap, t.textStyle), (5, 0.09, 'Notes'));
      expect(t.lineColor, const CadIndexColor(1));
    });
  });

  group('the draw order', () {
    const lines = '''
0 POINT
5 21
10 1
0 POINT
5 22
10 2
0 POINT
5 23
10 3''';
    List<double> order(CadDrawing d) => [
      for (final e in d.modelSpace.cast<CadPoint>()) e.position.x,
    ];
    String table(String entries) => '''
0 SORTENTSTABLE
5 E5
330 E4
100 AcDbSortentsTable
330 1F
$entries''';
    const records = '''
0 BLOCK_RECORD
5 1F
2 *Model_Space''';

    test('is applied, and kept by the order in the file', () {
      final d = _read(
        lines,
        tables: records,
        objects: table('331 21\n5 23\n331 23\n5 21\n331 22\n5 junk'),
      );
      expect(order(d), [3, 2, 1]);
      expect(order(_resave(d)), [3, 2, 1]);
      expect(d.omitted, isEmpty);
    });

    test('keeps the viewport of the sheet itself first', () {
      const paper = '''
0 VIEWPORT
5 21
67 1
40 1
0 VIEWPORT
5 22
67 1
40 2
0 POINT
5 23
67 1''';
      final d = _read(
        paper,
        tables: '''
0 BLOCK_RECORD
5 1F
2 *Paper_Space''',
        objects: table('331 21\n5 23\n331 22\n5 21\n331 23\n5 22'),
      );
      final [a, b, c] = d.block('*Paper_Space')!.entities;
      expect((a as CadViewport).width, 1);
      expect((b as CadViewport).width, 2);
      expect(c, isA<CadPoint>());
    });

    test('of a block that is not there changes nothing', () {
      expect(order(_read(lines, objects: table('331 21\n5 99'))), [1, 2, 3]);
    });
  });

  test('hatch arcs stay arcs', () {
    final d = _read('''
0 HATCH
2 SOLID
70 1
91 1
92 1
93 2
72 2
10 0
20 0
40 5
50 0
51 180
73 1
72 1
10 -5
20 0
11 5
21 0
97 0
75 0
76 1''');
    for (final e in [d, _resave(d)]) {
      final loop = (e.modelSpace.single as CadHatch).loops.single;
      expect(loop.first.bulge, closeTo(math.tan(math.pi / 8), 1e-9));
      expect(loop.length, lessThan(6));
    }
  });
}
