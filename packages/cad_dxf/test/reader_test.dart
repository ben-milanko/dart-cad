import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'snippet.dart';

T only<T>(List<CadEntity> es) {
  final found = es.whereType<T>().toList();
  expect(found, hasLength(1));
  return found.single;
}

String messages(CadDrawing d) => d.diagnostics.join('\n');

void main() {
  group('R12', () {
    final d = readDxf(
      dxf(r'''
999 hand-written R12 file
0 SECTION
2 HEADER
9 $ACADVER
1 AC1009
9 $TILEMODE
70 0
0 ENDSEC
0 SECTION
2 TABLES
0 TABLE
2 LTYPE
70 1
0 LTYPE
2 DASHED
70 0
3 __ __
72 65
73 2
40 0.75
49 0.5
49 -0.25
0 ENDTAB
0 TABLE
2 LAYER
0 LAYER
2 OFF
70 5
62 -3
6 DASHED
0 LAYER
2 ZERO
62 0
0 LAYER
2
62 1
0 ENDTAB
0 TABLE
2 STYLE
0 STYLE
2 ROMANS
70 0
40 0
41 0
50 15
3 romans.shx
0 STYLE
2
3 ltypeshp.shx
0 ENDTAB
0 ENDSEC
0 SECTION
2 BLOCKS
0 BLOCK
8 0
2 XREF
70 4
10 1
20 2
30 3
1 ..\site.dwg
0 ENDBLK
0 BLOCK
2 B1
70 0
0 LINE
10 0
20 0
11 1
21 0
0 ATTDEF
1 default
2 TAG
0 ENDBLK
0 BLOCK
2 $MODEL_SPACE
0 POINT
10 9
20 9
0 ENDBLK
0 ENDSEC
0 SECTION
2 ENTITIES
0 POLYLINE
8 PL
66 1
10 0
20 0
30 2.5
40 0.5
41 0.25
70 1
0 VERTEX
10 0
20 0
42 1
0 VERTEX
10 10
20 0
40 2
41 3
0 VERTEX
10 10
20 10
0 SEQEND
0 POLYLINE
70 8
0 VERTEX
10 1
20 2
30 3
70 32
0 VERTEX
10 4
20 5
30 6
70 32
0 SEQEND
0 POLYLINE
70 4
0 VERTEX
10 0
20 0
70 16
0 VERTEX
10 1
20 1
70 8
0 VERTEX
10 2
20 0
70 8
0 SEQEND
0 POLYLINE
70 64
71 4
72 2
0 VERTEX
10 0
20 0
70 192
0 VERTEX
10 1
20 0
70 192
0 VERTEX
10 1
20 1
70 192
0 VERTEX
10 0
20 1
70 192
0 VERTEX
70 128
71 1
72 2
73 -3
74 4
0 VERTEX
70 128
71 1
72 2
73 3
0 VERTEX
70 128
71 1
72 9
73 3
0 SEQEND
0 POLYLINE
70 16
71 2
72 3
0 VERTEX
10 0
20 0
0 VERTEX
10 1
20 0
0 VERTEX
10 2
20 0
0 VERTEX
10 0
20 1
0 VERTEX
10 1
20 1
0 VERTEX
10 2
20 1
0 SEQEND
0 POLYLINE
70 16
71 3
72 3
0 VERTEX
10 0
20 0
0 SEQEND
0 INSERT
8 INS
2 B1
10 5
20 6
41 2
50 90
70 0
0 ATTRIB
8 ATT
10 5
20 7
40 1
1 visible^Jtext
2 TAG
70 0
72 4
11 6
21 7
74 3
0 ATTRIB
10 5
20 8
40 1
1 invisible
2 TAG2
70 1
0 SEQEND
0 INSERT
2 B1
10 0
20 0
0 DIMENSION
8 DIM
2 *D1
0 DIMENSION
8 DIM
0 TRACE
10 0
20 0
11 1
21 0
12 0
22 1
13 1
23 1
0 SOLID
10 0
20 0
11 1
21 0
12 0
22 1
0 3DFACE
10 0
20 0
11 1
21 0
12 1
22 1
0 3DLINE
10 0
20 0
11 5
21 5
0 TEXT
10 1
20 2
40 3
1 cara^ t
72 1
73 2
11 4
21 2
0 LEADER
0 MLINE
0 MLINE
0 LINE
67 1
10 0
20 0
11 420
21 297
0 VIEWPORT
67 1
10 210
20 148
40 420
41 297
0 ENDSEC
0 EOF
'''),
    );

    test('header and tables', () {
      expect(d.format, CadFormat.dxf);
      expect(d.version, 'AC1009');
      expect(d.units, CadUnits.unitless);
      expect(d.linetypes['DASHED']!.pattern, [0.5, -0.25]);
      expect(d.linetypes['DASHED']!.description, '__ __');
      final off = d.layers['OFF']!;
      expect(off.on, isFalse);
      expect(off.frozen, isTrue);
      expect(off.locked, isTrue);
      expect(off.color, const CadIndexColor(3));
      expect(off.linetype, 'DASHED');
      expect(off.lineweight, CadLineweight.byDefault);
      expect(off.plottable, isTrue);
      expect(d.layers['ZERO']!.color, const CadIndexColor(7));
      expect(d.layers.length, 2, reason: 'nameless layer skipped');
      final s = d.textStyles['ROMANS']!;
      expect(s.font, 'romans.shx');
      expect(s.widthFactor, 1);
      expect(s.oblique, closeTo(15 * math.pi / 180, 1e-12));
      expect(d.textStyles, hasLength(1), reason: 'shape file skipped');
    });

    test('blocks, xrefs and an R12 model space block', () {
      final x = d.blocks['XREF']!;
      expect(x.isXref, isTrue);
      expect(x.xrefPath, r'..\site.dwg');
      expect(x.basePoint, const CadVec3(1, 2, 3));
      expect(d.blocks['B1']!.entities, [
        isA<CadLine>(),
        isA<CadAttributeDefinition>().having((a) => a.text, 'text', 'default'),
      ]);
      expect(d.modelSpace.whereType<CadPoint>().single.position.x, 9);
    });

    test('2D polyline with bulges, widths, elevation and closed flag', () {
      final pl = d.modelSpace.whereType<CadPolyline>().firstWhere(
        (p) => p.props.layer == 'PL',
      );
      expect(pl.is3d, isFalse);
      expect(pl.closed, isTrue);
      expect(pl.elevation, 2.5);
      expect(pl.vertices.map((v) => v.bulge), [1, 0, 0]);
      expect(pl.vertices.map((v) => v.startWidth), [0.5, 2, 0.5]);
      expect(pl.vertices.map((v) => v.endWidth), [0.25, 3, 0.25]);
    });

    test('3D, spline-fit, polyface and mesh polylines', () {
      final p3 = d.modelSpace.whereType<CadPolyline>().where((p) => p.is3d);
      expect(p3.first.vertices.map((v) => v.z), [3, 6]);
      // A 2x3 mesh becomes 2 rows and 3 columns; the short mesh is empty.
      expect(p3.length, 1 + 2 + 3);
      final fit = d.modelSpace.whereType<CadPolyline>().toList()[2];
      expect(fit.vertices.map((v) => v.x), [1, 2]);
      final faces = d.modelSpace.whereType<CadFace>().toList();
      // Two valid pface faces plus the 3DFACE entity.
      expect(faces, hasLength(3));
      expect(faces[0].hiddenEdges, 4);
      expect(faces[0].corners[3], const CadVec3(0, 1, 0));
      expect(faces[1].corners[3], faces[1].corners[2]);
      expect(faces[2].corners[3], const CadVec3(1, 1, 0));
    });

    test(
      'inserts keep their attributes; a dimension needs a block or points',
      () {
        final ins = d.modelSpace.whereType<CadInsert>().toList();
        expect(ins.first.block, 'B1');
        expect(ins.first.scale, const CadVec3(2, 1, 1));
        expect(ins.first.rotation, closeTo(math.pi / 2, 1e-12));
        expect(ins.first.columns, 1);
        final hidden = ins.first.attributes[1] as CadAttribute;
        expect(hidden.text, 'invisible');
        expect(hidden.tag, 'TAG2');
        expect(hidden.hidden, isTrue);
        final a = ins.first.shownAttributes.single as CadAttribute;
        expect(a.tag, 'TAG');
        expect(a.text, 'visible\ntext');
        expect(a.hAlign, CadTextHAlign.middle);
        expect(a.vAlign, CadTextVAlign.top);
        expect(a.alignPoint, const CadVec3(6, 7));
        expect(a.props.layer, 'ATT');
        expect(ins[1].attributes, isEmpty);
        expect(ins, hasLength(2));
        // One without a block or points is left out.
        final dimension = only<CadDimension>(d.modelSpace);
        expect(dimension.props.layer, 'DIM');
        expect(dimension.picture, isEmpty);
      },
    );

    test('solids, traces, text and old 3DLINE', () {
      final solids = d.modelSpace.whereType<CadSolid>().toList();
      expect(solids, hasLength(2));
      expect(solids[1].corners[3], solids[1].corners[2]);
      expect(d.modelSpace.whereType<CadLine>().single.end, const CadVec3(5, 5));
      final t = only<CadText>(d.modelSpace);
      expect(t.text, 'cara^t');
      expect(t.hAlign, CadTextHAlign.center);
      expect(t.vAlign, CadTextVAlign.middle);
    });

    test('paper space gets a layout, opened first under TILEMODE 0', () {
      final ps = d.blocks['*Paper_Space']!;
      expect(ps.entities.map((e) => e.runtimeType), [CadLine, CadViewport]);
      final vp = ps.entities.last as CadViewport;
      expect(vp.viewCenter, vp.center);
      expect(vp.viewHeight, 297);
      expect(vp.on, isTrue);
      expect(d.layouts.single.block, '*Paper_Space');
      expect(d.initialLayout, 'Layout1');
    });

    test('unsupported entities are summarised', () {
      final text = messages(d);
      expect(text, contains('entity types not drawn yet: MLINE x2'));
      expect(text, contains('DIMENSION (no block) x1'));
    });
  });

  group('R2000+ structure', () {
    final d = readDxf(
      dxf(r'''
0 SECTION
2 HEADER
9 $ACADVER
1 AC1032
9 $INSUNITS
70 6
9 $TILEMODE
70 0
0 ENDSEC
0 SECTION
2 CLASSES
0 CLASS
1 LAYOUT
0 ENDSEC
0 SECTION
2 TABLES
0 TABLE
2 LAYER
0 LAYER
5 10
102 {ACAD_XDICTIONARY
360 99
102 }
330 2
100 AcDbSymbolTableRecord
100 AcDbLayerTableRecord
2 Walls
70 0
62 5
420 1193046
6 Continuous
370 25
290 0
1001 ACAD
1000 xdata is ignored
0 LAYER
5 11
2 Doors
62 2
0 ENDTAB
0 TABLE
2 BLOCK_RECORD
0 BLOCK_RECORD
5 1F
2 *Model_Space
0 BLOCK_RECORD
5 1B
2 *Paper_Space
0 BLOCK_RECORD
5 40
2 *Paper_Space0
0 ENDTAB
0 ENDSEC
0 SECTION
2 BLOCKS
0 BLOCK
5 20
330 1F
2 *Model_Space
0 ENDBLK
0 BLOCK
330 1B
2 *Paper_Space
0 ENDBLK
0 BLOCK
5 41
330 40
2 *Paper_Space0
67 1
0 CIRCLE
330 40
10 1
20 1
40 1
0 ENDBLK
0 BLOCK
5 50
330 4F
2 Orphan
0 BLOCK
2 orphan
0 POINT
0 ENDBLK
0 ENDSEC
0 SECTION
2 THUMBNAILIMAGE
90 0
0 ENDSEC
0 SECTION
2 ENTITIES
0 LINE
5 60
330 1F
100 AcDbEntity
8 Walls
62 256
6 BYBLOCK
370 -2
48 0.5
60 1
100 AcDbLine
10 0
20 0
30 0
11 1
21 1
31 1
0 LINE
5 61
330 1B
67 1
8 Doors
62 0
6 HIDDEN
0 LINE
5 62
330 99
420 16711680
62 1
0 LINE
330 1F
62 300
0 MTEXT
330 1F
10 1
20 2
40 2.5
41 10
71 12
50 90
3 first-
3 second-
1 last \U+00E9
101 Embedded Object
10 99
0 MTEXT
330 1F
1 plain
71 0
0 VIEWPORT
330 1B
67 1
10 100
20 100
40 50
41 40
12 5
22 6
16 0
26 0
36 0
17 1
27 2
37 3
45 20
51 30
331 11
341 10
341 77
90 163840
0 VIEWPORT
330 1B
10 1
20 1
41 2
0 INSERT
330 1F
100 AcDbMInsertBlock
2 B
10 1
20 2
41 2
42 3
43 4
70 0
71 3
44 5
45 6
210 0
220 0
230 -1
0 SEQEND
0 ENDSEC
0 SECTION
2 OBJECTS
0 DICTIONARY
5 C
0 LAYOUT
5 1E
102 {ACAD_REACTORS
330 1A
102 }
330 1A
100 AcDbPlotSettings
1 page setup
72 0
142 1
143 2
100 AcDbLayout
1 Front
71 2
330 1B
0 LAYOUT
330 1A
100 AcDbPlotSettings
1
72 2
142 1
143 1
100 AcDbLayout
1 Back
71 1
330 40
0 LAYOUT
100 AcDbPlotSettings
72 1
142 0
100 AcDbLayout
1 Model
71 0
330 1F
0 LAYOUT
100 AcDbLayout
1 Lost
330 FFF
0 ENDSEC
0 EOF
'''),
    );

    test('header', () {
      expect(d.version, 'AC1032');
      expect(d.units, CadUnits.meters);
    });

    test('layer with true colour, lineweight and no-plot', () {
      final l = d.layers['Walls']!;
      expect(l.color, const CadTrueColor(0x123456));
      expect(l.lineweight, 25);
      expect(l.plottable, isFalse);
      expect(l.on, isTrue);
    });

    test('entities go to the block their owner names', () {
      expect(d.modelSpace.whereType<CadLine>(), hasLength(3));
      final ps = d.blocks['*Paper_Space']!.entities;
      expect(ps.whereType<CadLine>().single.props.layer, 'Doors');
      expect(ps.whereType<CadViewport>(), hasLength(2));
      expect(d.blocks['*Paper_Space0']!.entities.single, isA<CadCircle>());
    });

    test('entity properties', () {
      final lines = d.modelSpace.whereType<CadLine>().toList();
      final a = lines[0].props;
      expect(a.layer, 'Walls');
      expect(a.color, CadColor.byLayer);
      expect(a.linetype.isByBlock, isTrue);
      expect(a.lineweight, CadLineweight.byBlock);
      expect(a.linetypeScale, 0.5);
      expect(a.visible, isFalse);
      expect(lines[0].end, const CadVec3(1, 1, 1));
      expect(lines[1].props.color, const CadTrueColor(0xFF0000));
      expect(lines[2].props.color, CadColor.byLayer);
      expect(lines[2].props.layer, '0');
      final paperLine = d.blocks['*Paper_Space']!.entities.first;
      expect(paperLine.props.color, CadColor.byBlock);
      expect(paperLine.props.linetype.name, 'HIDDEN');
    });

    test('MTEXT joins chunks, decodes escapes and stops at embedded data', () {
      final m = d.modelSpace.whereType<CadMText>().toList();
      expect(m[0].text, 'first-second-last é');
      expect(m[0].position, const CadVec3(1, 2));
      expect(m[0].width, 10);
      expect(m[0].attachment, 9);
      expect(m[0].xAxis.x, closeTo(0, 1e-12));
      expect(m[0].xAxis.y, closeTo(1, 1e-12));
      expect(m[1].text, 'plain');
      expect(m[1].attachment, 1);
      expect(m[1].xAxis, const CadVec3(1, 0, 0));
    });

    test('viewports: view, frozen layers by handle, off flag', () {
      final vps = d.blocks['*Paper_Space']!.entities
          .whereType<CadViewport>()
          .toList();
      final v = vps.first;
      expect(v.viewCenter, const CadVec3(5, 6));
      expect(v.viewHeight, 20);
      expect(v.viewTarget, const CadVec3(1, 2, 3));
      expect(v.viewDirection, CadVec3.unitZ, reason: 'zero direction');
      expect(v.twist, closeTo(math.pi / 6, 1e-12));
      expect(v.frozenLayers, ['Doors', 'Walls']);
      expect(v.on, isFalse);
      expect(v.scale, 2);
      expect(vps[1].viewCenter, const CadVec3(1, 1));
    });

    test('layers as one viewport shows them, some of it damaged', () {
      final d = readDxf(
        dxf('''
0 SECTION
2 TABLES
0 TABLE
2 LAYER
0 LAYER
5 A1
2 Walls
0 ENDTAB
0 ENDSEC
0 SECTION
2 ENTITIES
0 VIEWPORT
5 B1
10 0
20 0
40 10
41 10
0 VIEWPORT
5 B2
10 0
20 0
40 10
41 10
0 ENDSEC
0 SECTION
2 OBJECTS
0 DICTIONARY
5 C1
330 A1
0 DICTIONARY
5 C2
330 A9
0 XRECORD
5 D1
102 {ACAD_REACTORS
330 C1
102 }
330 C1
102 {ADSK_LYR_COLOR_OVERRIDE
420 -1023410175
335 B1
420 -1023410174
102 }
102 {ADSK_LYR_COLOR_OVERRIDE
335 B2
420 -1056964608
102 }
102 {ADSK_LYR_ALPHA_OVERRIDE
335 B2
440 0
102 }
102 {ADSK_LYR_LINETYPE_OVERRIDE
335 B2
343 E9
102 }
0 XRECORD
5 D2
330 C2
102 {ADSK_LYR_COLOR_OVERRIDE
335 B1
420 -1023410175
102 }
0 XRECORD
5 D3
330 C9
102 {ADSK_LYR_COLOR_OVERRIDE
335 B1
420 -1023410175
102 }
0 ENDSEC
0 EOF
'''),
      );
      final [one, two] = d.modelSpace.cast<CadViewport>();
      expect(one.layerLooks.keys, ['Walls']);
      expect(one.layerLooks['Walls']!.color, const CadIndexColor(2));
      expect(two.layerLooks, isEmpty);
    });

    test('minsert arrays and an INSERT SEQEND without attributes', () {
      final i = only<CadInsert>(d.modelSpace);
      expect(i.scale, const CadVec3(2, 3, 4));
      expect(i.columns, 1, reason: '0 columns read as 1');
      expect(i.rows, 3);
      expect(i.columnSpacing, 5);
      expect(i.rowSpacing, 6);
      expect(i.normal, const CadVec3(0, 0, -1));
    });

    test('a sheet with no paper size has no plot scale', () {
      double? perMm(String size) => readDxf(
        dxf('''
0 SECTION
2 BLOCKS
0 BLOCK
2 *Paper_Space
0 ENDBLK
0 ENDSEC
0 SECTION
2 TABLES
0 TABLE
2 BLOCK_RECORD
0 BLOCK_RECORD
5 1B
2 *Paper_Space
0 ENDTAB
0 ENDSEC
0 SECTION
2 OBJECTS
0 LAYOUT
100 AcDbPlotSettings
$size
72 0
142 1
143 1
100 AcDbLayout
1 Sheet
330 1B
0 ENDSEC
0 EOF
'''),
      ).layouts.single.unitsPerMm;
      expect(perMm('44 0\n45 0'), isNull);
      expect(perMm('44 297\n45 210'), closeTo(1 / 25.4, 1e-15));
    });

    test('layouts from LAYOUT objects, sorted, with plot scale', () {
      expect(d.layouts.map((l) => l.name), ['Back', 'Front']);
      expect(d.layouts.map((l) => l.block), ['*Paper_Space0', '*Paper_Space']);
      expect(d.layouts[0].unitsPerMm, isNull, reason: 'pixel units');
      expect(d.layouts[1].unitsPerMm, closeTo(2 / 25.4, 1e-15));
      expect(d.initialLayout, 'Front');
      expect(messages(d), contains('layout "Lost" has no block record'));
    });

    test('duplicate block names keep one definition', () {
      expect(d.blocks.keys.where((k) => k.toUpperCase() == 'ORPHAN'), [
        'Orphan',
      ]);
      expect(d.blocks['Orphan']!.entities.single, isA<CadPoint>());
      expect(messages(d), contains('duplicate block definition "orphan"'));
    });
  });

  group('HATCH', () {
    CadHatch hatch(String body) =>
        only<CadHatch>(readDxf(entitiesDxf('0 HATCH\n$body')).modelSpace);

    test('polyline paths with bulges, pattern lines, seeds ignored', () {
      final h = hatch('''
100 AcDbHatch
10 0
20 0
30 2
210 0
220 0
230 1
2 ANSI37
70 0
71 0
91 2
92 7
72 1
73 1
93 3
10 0
20 0
42 0.5
10 1
20 0
42 0
10 1
20 1
42 0
97 1
330 ABC
92 2
72 0
73 1
93 2
10 5
20 5
10 6
20 6
75 0
76 1
52 0
41 1
77 0
78 2
53 45
43 0
44 0
45 -1
46 1
79 2
49 1
49 -0.5
53 135
43 0.5
44 0.5
45 1
46 1
79 0
98 1
10 0.1
20 0.1
''');
      expect(h.pattern, 'ANSI37');
      expect(h.solid, isFalse);
      expect(h.elevation, 2);
      expect(h.loops, hasLength(2));
      expect(h.loops[0].map((v) => v.bulge), [0.5, 0, 0]);
      expect(h.loops[1].map((v) => v.x), [5, 6]);
      expect(h.patternLines, hasLength(2));
      expect(h.patternLines[0].angle, closeTo(math.pi / 4, 1e-12));
      expect(h.patternLines[0].offset, const CadVec3(-1, 1));
      expect(h.patternLines[0].dashes, [1, -0.5]);
      expect(h.patternLines[1].base, const CadVec3(0.5, 0.5));
      expect(h.patternLines[1].dashes, isEmpty);
    });

    test('edge paths are tessellated', () {
      final h = hatch('''
2 SOLID
70 1
91 1
92 1
93 5
72 1
10 0
20 0
11 10
21 0
72 2
10 10
20 5
40 5
50 270
51 90
73 1
72 2
10 10
20 5
40 5
50 270
51 90
73 0
72 3
10 0
20 5
11 0
21 5
40 0.5
50 0
51 180
73 1
72 4
94 3
73 1
74 0
95 8
96 4
40 0
40 0
40 0
40 0
40 1
40 1
40 1
40 1
10 0
20 0
42 1
10 1
20 2
42 0.5
10 3
20 2
42 0.5
10 4
20 0
42 1
97 2
11 0
21 0
11 4
21 0
12 1
22 0
13 1
23 0
97 0
75 1
76 1
98 0
''');
      expect(h.solid, isTrue);
      expect(h.pattern, 'SOLID');
      expect(h.patternLines, isEmpty);
      final loop = h.loops.single;
      expect(loop.first.x, 0);
      expect(loop.length, greaterThan(50));
      // The ccw arc bulges right of x=10, the cw one back on the left.
      expect(loop.map((v) => v.x).reduce(math.max), closeTo(15, 1e-9));
      expect(loop.map((v) => v.y).reduce(math.max), closeTo(10, 1e-9));
      expect(loop.last.x, closeTo(4, 1e-9));
      expect(loop.last.y, closeTo(0, 1e-9));
    });

    test('degenerate spline edges fall back to fit or control points', () {
      final h = hatch('''
91 2
92 0
93 1
72 4
94 3
95 0
96 2
10 0
20 0
10 1
20 1
92 0
93 1
72 4
94 3
95 0
96 0
97 2
11 7
21 7
11 8
21 8
''');
      expect(h.loops[0].map((v) => v.x), [0, 1]);
      expect(h.loops[1].map((v) => v.x), [7, 8]);
    });

    test('unknown edge types stop the loop with a warning', () {
      final d = readDxf(
        entitiesDxf('''
0 HATCH
91 1
92 0
93 2
72 9
'''),
      );
      expect(only<CadHatch>(d.modelSpace).loops.single, isEmpty);
      expect(messages(d), contains('unknown hatch edge type 9'));
    });

    test('truncated paths', () {
      final h = hatch('''
91 3
92 2
93 3
10 0
20 0
10 1
''');
      expect(h.loops.single.single.x, 0);
    });
  });

  group('splines and simple entities', () {
    test('SPLINE control, weights and fit points', () {
      final s = only<CadSpline>(
        readDxf(
          entitiesDxf('''
0 SPLINE
70 5
71 2
40 0
40 0
40 0
40 1
40 1
40 1
10 0
20 0
30 0
41 1
10 1
20 1
41 0.7
10 2
20 0
30 5
41 1
11 9
21 9
31 9
'''),
        ).modelSpace,
      );
      expect(s.degree, 2);
      expect(s.closed, isTrue);
      expect(s.knots, [0, 0, 0, 1, 1, 1]);
      expect(s.controlPoints, const [
        CadVec3(0, 0),
        CadVec3(1, 1),
        CadVec3(2, 0, 5),
      ]);
      expect(s.weights, [1, 0.7, 1]);
      expect(s.fitPoints, const [CadVec3(9, 9, 9)]);
    });

    test('LWPOLYLINE constant width, per-vertex widths, ids', () {
      final p = only<CadPolyline>(
        readDxf(
          entitiesDxf('''
0 LWPOLYLINE
90 2
70 129
43 0.5
38 3
10 0
20 0
91 7
40 1
41 2
42 0.25
10 5
20 5
210 0
220 1
230 0
'''),
        ).modelSpace,
      );
      expect(p.closed, isTrue);
      expect(p.constantWidth, 0.5);
      expect(p.elevation, 3);
      expect(p.normal, const CadVec3(0, 1, 0));
      expect(p.vertices[0].startWidth, 1);
      expect(p.vertices[0].endWidth, 2);
      expect(p.vertices[0].bulge, 0.25);
      expect(p.vertices[1].startWidth, 0.5);
    });

    test('ELLIPSE defaults and ARC degrees', () {
      final d = readDxf(
        entitiesDxf('''
0 ELLIPSE
10 1
20 1
11 2
21 0
0 ARC
10 0
20 0
40 1
50 90
51 180
'''),
      );
      final e = only<CadEllipse>(d.modelSpace);
      expect(e.ratio, 1);
      expect(e.startParam, 0);
      expect(e.endParam, 2 * math.pi);
      final a = only<CadArc>(d.modelSpace);
      expect(a.startAngle, closeTo(math.pi / 2, 1e-12));
      expect(a.endAngle, closeTo(math.pi, 1e-12));
    });

    test('orphan followers are ignored', () {
      final d = readDxf(
        entitiesDxf('''
0 VERTEX
10 0
0 ATTRIB
1 x
0 SEQEND
0 POINT
10 1
'''),
      );
      expect(d.modelSpace.single, isA<CadPoint>());
      expect(messages(d), contains('VERTEX x1'));
    });
  });

  group('malformed input', () {
    test('empty input', () {
      final d = readDxf(Uint8List(0));
      expect(d.modelSpace, isEmpty);
      expect(d.diagnostics.single.level, CadDiagnosticLevel.error);
    });

    test('garbage group codes are skipped and reported', () {
      final d = readDxf(
        Uint8List.fromList(
          utf8.encode(
            '  0\nSECTION\n  2\nENTITIES\nnot a code\n  0\nPOINT\n'
            ' 10\n1.5\n 20\nabc\n  0\nENDSEC\n  0\nEOF\n 999',
          ),
        ),
      );
      final p = only<CadPoint>(d.modelSpace);
      expect(p.position, const CadVec3(1.5, 0));
      final text = messages(d);
      expect(text, contains('skipped 1 malformed group code lines'));
      expect(text, contains('1 unreadable numbers'));
      expect(text, contains('ends with a group code but no value'));
    });

    test('missing ENDSEC and EOF', () {
      final d = readDxf(
        dxf('''
0 SECTION
2 ENTITIES
0 POINT
10 1
0 SECTION
2 OBJECTS
'''),
      );
      expect(d.modelSpace, hasLength(1));
      final text = messages(d);
      expect(text, contains('section ENTITIES has no ENDSEC'));
      expect(text, contains('no EOF marker'));
    });

    test('Windows-1252 text without escapes', () {
      final bytes = Uint8List.fromList([
        ...latin1.encode('  0\nSECTION\n  2\nTABLES\n  0\nLAYER\n  2\n'),
        0x80, 0xE9, // € é in Windows-1252
        ...latin1.encode('\n  0\nENDSEC\n  0\nEOF\n'),
      ]);
      final d = readDxf(bytes);
      expect(d.layers.keys.single, '€é');
      expect(messages(d), contains('Windows-1252'));
    });

    Uint8List withCodePage(String page, List<int> name) => Uint8List.fromList([
      ...latin1.encode(
        '  0\nSECTION\n  2\nHEADER\n  9\n\$ACADVER\n  1\nAC1015\n'
        '  9\n\$DWGCODEPAGE\n  3\n$page\n  0\nENDSEC\n'
        '  0\nSECTION\n  2\nTABLES\n  0\nLAYER\n  2\n',
      ),
      ...name,
      ...latin1.encode('\n  0\nENDSEC\n  0\nEOF\n'),
    ]);

    test('text in the declared code page', () {
      for (final (page, bytes, name) in [
        ('ANSI_1251', [0xD1, 0xF2, 0xE5, 0xED, 0xE0], 'Стена'),
        ('dos866', [0x91, 0xE2, 0xA5, 0xAD, 0xA0], 'Стена'),
        ('ANSI_932', [0x95, 0x5C], '表'),
        ('ANSI_936', [0xC7, 0xBD], '墙'),
        ('ANSI_949', [0xBA, 0xAE], '벽'),
        ('ANSI_950', [0xC0, 0xF0], '牆'),
        ('ANSI_1253', [0xD4, 0xEF, 0xDF, 0xF7, 0xEF, 0xF2], 'Τοίχος'),
      ]) {
        final d = readDxf(withCodePage(page, bytes));
        expect(d.layers.keys.single, name, reason: page);
        // Saving escapes what it can't write as ASCII, so nothing is lost.
        expect(readDxf(encodeDxf(d)).layers.keys, contains(name));
      }
    });

    test('UTF-8 wins over the declared code page', () {
      // C7 BD is a UTF-8 letter too; a double-byte page is believed over it
      // unless there is longer UTF-8 in the file.
      final cn = readDxf(withCodePage('ANSI_936', utf8.encode('墙é')));
      expect(cn.layers.keys.single, '墙é');
      final d = readDxf(withCodePage('ANSI_1251', utf8.encode('Стена')));
      expect(d.layers.keys.single, 'Стена');
    });

    test('an unsupported code page is reported', () {
      final d = readDxf(withCodePage('ANSI_1361', [0x95, 0xC7]));
      expect(d.layers.keys.single, '•Ç');
      expect(messages(d), contains('code page ANSI_1361 is not supported'));
    });

    test('UTF-8 with BOM and CR-only line ends survive', () {
      final d = readDxf(
        Uint8List.fromList(
          utf8.encode('﻿  0\nSECTION\n  2\nTABLES\n  0\nLAYER\n  2\nÄ\r'),
        ),
      );
      expect(d.layers.keys.single, 'Ä');
    });

    test('unknown units and tags before the first record', () {
      final d = readDxf(
        dxf(r'''
999 comment
0 SECTION
2 HEADER
9 $INSUNITS
70 10
9 $ACADVER
0 ENDSEC
0 EOF
'''),
      );
      expect(d.units, CadUnits.unitless);
      expect(d.version, '');
      expect(messages(d), contains(r'$INSUNITS 10 has no model equivalent'));
    });

    test('a lone code is not a file', () {
      final d = readDxf(Uint8List.fromList(utf8.encode('0')));
      expect(messages(d), contains('no DXF data found'));
    });
  });

  group('binary DXF', () {
    test('R12 one-byte codes with the 255 escape', () {
      final b = BytesBuilder()
        ..add(latin1.encode('AutoCAD Binary DXF\r\n\x1A\x00'));
      void code(int c) {
        if (c < 255) {
          b.addByte(c);
        } else {
          b
            ..addByte(255)
            ..add([c & 0xFF, c >> 8]);
        }
      }

      void str(int c, String v) {
        code(c);
        b
          ..add(latin1.encode(v))
          ..addByte(0);
      }

      void dbl(int c, double v) {
        code(c);
        b.add(
          (ByteData(8)..setFloat64(0, v, Endian.little)).buffer.asUint8List(),
        );
      }

      void i16(int c, int v) {
        code(c);
        b.add(
          (ByteData(2)..setInt16(0, v, Endian.little)).buffer.asUint8List(),
        );
      }

      str(0, 'SECTION');
      str(2, 'ENTITIES');
      str(0, 'LINE');
      str(8, 'L');
      i16(62, 3);
      dbl(10, 1.25);
      dbl(20, 2);
      dbl(11, 3);
      dbl(21, 4);
      i16(1070, 7); // escaped code, outside xdata context here
      str(0, 'ENDSEC');
      str(0, 'EOF');
      final d = readDxf(b.toBytes());
      final l = only<CadLine>(d.modelSpace);
      expect(l.start, const CadVec3(1.25, 2));
      expect(l.end, const CadVec3(3, 4));
      expect(l.props.color, const CadIndexColor(3));
      expect(messages(d), contains('binary DXF'));
    });

    test('strings in the declared code page', () {
      // Bytes D0 90 are both UTF-8 for one letter and two in Windows-1251.
      Uint8List file(
        String version,
        List<List<int>> names, [
        String page = 'ANSI_1251',
      ]) {
        final b = BytesBuilder()
          ..add(latin1.encode('AutoCAD Binary DXF\r\n\x1A\x00'));
        void str(int c, List<int> v) => b
          ..add([c, 0])
          ..add(v)
          ..addByte(0);
        str(0, latin1.encode('SECTION'));
        str(2, latin1.encode('HEADER'));
        str(9, latin1.encode(r'$ACADVER'));
        str(1, latin1.encode(version));
        str(9, latin1.encode(r'$DWGCODEPAGE'));
        str(3, latin1.encode(page));
        str(0, latin1.encode('ENDSEC'));
        str(0, latin1.encode('SECTION'));
        str(2, latin1.encode('TABLES'));
        for (final n in names) {
          str(0, latin1.encode('LAYER'));
          str(2, n);
        }
        str(0, latin1.encode('ENDSEC'));
        str(0, latin1.encode('EOF'));
        return b.toBytes();
      }

      Iterable<String> chinese(String version) => readDxf(
        file(version, [
          [0xC7, 0xBD],
        ], 'ANSI_936'),
      ).layers.keys;
      expect(chinese('AC1015'), ['墙']);
      expect(chinese('AC1021'), ['ǽ']);

      final d = readDxf(
        file('AC1015', [
          [0xD0, 0x90],
          [0xD1, 0xF2],
        ]),
      );
      expect(d.layers.keys, ['Рђ', 'Ст']);
      expect(messages(d), contains('decoded as Windows-1251'));
      expect(
        readDxf(
          file('AC1015', [
            [0xD0, 0x90],
          ]),
        ).layers.keys,
        ['А'],
      );
      expect(
        readDxf(
          file('AC1021', [
            [0xD0, 0x90],
            [0xD1, 0xF2],
          ]),
        ).layers.keys,
        ['А', 'Ст'],
      );
    });

    test('truncated binary DXF', () {
      final bytes = Uint8List.fromList([
        ...latin1.encode('AutoCAD Binary DXF\r\n\x1A\x00'),
        0, 0, ...latin1.encode('SECTION'), 0, //
        2, 0, ...latin1.encode('ENTITIES'), 0,
        0, 0, ...latin1.encode('POINT'), 0,
        10, 0, 1, 2, 3,
      ]);
      final d = readDxf(bytes);
      expect(d.modelSpace.single, isA<CadPoint>());
      expect(messages(d), contains('binary DXF is truncated'));
      expect(isBinaryDxf(bytes), isTrue);
      expect(isBinaryDxf(Uint8List(3)), isFalse);
    });
  });

  test('owners, layouts and names that only partly line up', () {
    final d = readDxf(
      dxf('''
0 SECTION
2 TABLES
0 BLOCK_RECORD
5 1B
2 *PAPER_SPACE
0 BLOCK_RECORD
5 30
2 *Paper_Space1
0 BLOCK_RECORD
5 31
2 *Paper_Space2
0 ENDSEC
0 SECTION
2 BLOCKS
0 BLOCK
330 1B
2 *Paper_Space
0 ENDBLK
0 ENDSEC
0 SECTION
2 ENTITIES
0 POINT
330 30
62 abc
0 HATCH
91 1
92 0
93 1
72 4
94 1
95 5
96 3
40 0
40 0
40 0.5
40 1
40 1
10 0
20 0
10 1
20 1
10 2
20 0
0 ENDSEC
0 SECTION
2 OBJECTS
0 LAYOUT
1 No subclass markers
330 FF
0 LAYOUT
100 AcDbLayout
1 Sheet
71 1
330 1B
0 LAYOUT
100 AcDbLayout
1 Extra
71 2
330 30
0 LAYOUT
100 AcDbLayout
1 Empty
71 3
330 31
0 ENDSEC
0 EOF
'''),
    );
    expect(d.blocks['*Paper_Space1']!.entities.single, isA<CadPoint>());
    expect(d.layouts.map((l) => '${l.name}=${l.block}'), [
      'Sheet=*Paper_Space',
      'Extra=*Paper_Space1',
      'Empty=*Paper_Space2',
    ]);
    expect(d.blocks['*Paper_Space2']!.entities, isEmpty);
    expect(messages(d), contains('1 unreadable numbers'));
    expect(messages(d), contains('layout "No subclass markers" has no block'));
    final loop = d.modelSpace.whereType<CadHatch>().single.loops.single;
    expect(loop.first, isA<CadPolylineVertex>());
    expect(loop.map((v) => v.y).reduce(math.max), closeTo(1, 1e-12));
  });
}
