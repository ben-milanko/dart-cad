import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'fixtures.dart';
import 'snippet.dart';

/// Reads a listing, saves it, and reads the result.
(CadDrawing, CadDrawing) resave(String listing) {
  final d = readDxf(dxf(listing));
  return (d, readDxf(encodeDxf(d)));
}

/// The groups of each record of [type] in the file written for [d].
List<List<(int, String)>> records(CadDrawing d, String type) {
  final lines = writeDxf(d).split('\n');
  final out = <List<(int, String)>>[];
  var inside = false;
  for (var i = 0; i + 1 < lines.length; i += 2) {
    final code = int.parse(lines[i].trim()), value = lines[i + 1];
    if (code == 0) {
      inside = value == type;
      if (inside) out.add([]);
    } else if (inside) {
      out.last.add((code, value));
    }
  }
  return out;
}

const _drawing = r'''
0 SECTION
2 HEADER
9 $LTSCALE
40 25.0
9 $PDMODE
70 35
9 $PDSIZE
40 junk
9 $LWDISPLAY
290 1
0 ENDSEC
0 SECTION
2 TABLES
0 TABLE
2 STYLE
0 STYLE
5 A1
2 Notes
3 arial.ttf
0 ENDTAB
0 TABLE
2 DIMSTYLE
0 DIMSTYLE
105 A2
100 AcDbSymbolTableRecord
2 Big
70 0
40 2.5
41 4
69 1
178 1
340 A1
341 A3
342 DEAD
0 DIMSTYLE
105 A4
2
0 ENDTAB
0 TABLE
2 BLOCK_RECORD
0 BLOCK_RECORD
5 A3
2 Tick
0 BLOCK_RECORD
5 B0
2 *Model_Space
0 BLOCK_RECORD
5 B1
2 *Paper_Space
0 ENDTAB
0 ENDSEC
0 SECTION
2 BLOCKS
0 BLOCK
2 Tick
70 0
0 LINE
10 0
20 0
11 1
21 1
0 ENDBLK
0 BLOCK
2 Title
70 2
10 0
20 0
0 ATTDEF
8 Tags
10 1
20 2
40 3
1 none
3 Drawing number?
2 DWGNO
70 12
74 2
11 1
21 2
0 ENDBLK
0 ENDSEC
0 SECTION
2 ENTITIES
0 INSERT
2 Title
66 1
10 0
20 0
0 ATTRIB
10 1
20 2
40 3
1 S-101
2 DWGNO
70 0
0 ATTRIB
10 1
20 6
40 3
1 $12
2 COST
70 9
0 SEQEND
0 LEADER
8 Notes
100 AcDbLeader
3 BIG
71 1
72 1
73 3
76 3
10 1
20 1
30 0
10 4
20 5
30 0
10 6
20 5
30 0
210 0
220 0
230 1
211 -1
221 0
231 0
0 IMAGE
10 100
20 50
30 0
11 0.5
21 0
31 0
12 0
22 0.5
32 0
13 640
23 480
340 C1
70 15
280 1
281 60
282 40
283 20
71 2
91 3
14 0
24 0
14 640
24 0
14 640
24 480
0 IMAGE
10 0
20 0
13 640
23 480
340 C1
0 ENDSEC
0 SECTION
2 OBJECTS
0 IMAGEDEF
5 C1
1 C:\plans\site photo.png
10 640
20 480
0 LAYOUT
5 D0
100 AcDbPlotSettings
2 none_device
70 1712
100 AcDbLayout
1 Model
71 0
330 B0
0 LAYOUT
5 D1
100 AcDbPlotSettings
1 A1 plot
2 Plotter.pc3
4 ISO_A1
44 594.0
45 841.0
142 1.0
143 2.0
72 1
7 mono.ctb
76 9
100 AcDbLayout
1 Sheet
71 1
330 B1
0 ENDSEC
0 EOF
''';

void main() {
  group('a saved DXF keeps', () {
    final (before, after) = resave(_drawing);

    test('everything here, so there is nothing to warn about', () {
      for (final d in [before, after]) {
        expect(d.omitted, isEmpty);
        expect(d.simplified, isEmpty);
      }
      expect(writeDxf(after), writeDxf(before));
    });

    test('attribute tags, hidden attributes and flags', () {
      final ins = after.modelSpace.whereType<CadInsert>().single;
      final [a, b] = ins.attributes.cast<CadAttribute>();
      expect((a.tag, a.text, a.hidden), ('DWGNO', 'S-101', false));
      expect((b.tag, b.text, b.hidden, b.preset), ('COST', r'$12', true, true));
      expect(ins.shownAttributes, [a]);
    });

    test('attribute definitions of a block', () {
      final def = after.block('Title')!.attributeDefinitions.single;
      expect(def.prompt, 'Drawing number?');
      expect((def.tag, def.text, def.props.layer), ('DWGNO', 'none', 'Tags'));
      expect((def.verify, def.preset, def.constant), (true, true, false));
      expect(def.vAlign, CadTextVAlign.middle);
    });

    test('leaders', () {
      final l = after.modelSpace.whereType<CadLeader>().single;
      expect(l.vertices, const [CadVec3(1, 1), CadVec3(4, 5), CadVec3(6, 5)]);
      expect((l.arrow, l.splined, l.style), (true, true, 'Big'));
      expect(l.horizontal, const CadVec3(-1, 0));
      expect(l.props.layer, 'Notes');
    });

    test('images, sharing one definition per file', () {
      final [a, b] = after.modelSpace.whereType<CadImage>().toList();
      expect(a.path, r'C:\plans\site photo.png');
      expect(b.path, a.path);
      expect(a.position, const CadVec3(100, 50));
      expect((a.u, a.v), const (CadVec3(0.5, 0), CadVec3(0, 0.5)));
      expect((a.pixelWidth, a.pixelHeight), (640, 480));
      expect((a.clipped, a.clip.length), (true, 3));
      expect(
        (a.displayFlags, a.brightness, a.contrast, a.fade),
        (15, 60, 40, 20),
      );
      expect(records(before, 'IMAGEDEF'), hasLength(1));
      expect(records(before, 'IMAGEDEF_REACTOR'), hasLength(2));
      expect(writeDxf(before), contains('site photo\n350'));
    });

    test('linetype scale and display settings', () {
      expect(after.linetypeScale, 25);
      final text = writeDxf(before);
      expect(text, contains('\$PDMODE\n 70\n35\n'));
      expect(text, contains('\$LWDISPLAY\n290\n1\n'));
      expect(text, isNot(contains(r'$PDSIZE')));
    });

    test('dimension styles, with their text style and arrow block', () {
      final styles = records(before, 'DIMSTYLE');
      expect(styles.map((s) => s.firstWhere((t) => t.$1 == 2).$2), [
        'Standard',
        'Big',
      ]);
      final big = styles.last;
      expect(big, contains((40, '2.5')));
      expect(big, contains((41, '4.0')));
      expect(big, contains((178, '1')));
      expect(big.map((t) => t.$1), isNot(contains(69)));
      expect(big.map((t) => t.$1), isNot(contains(342)));
      String handleOf(String type, String name) => records(before, type)
          .firstWhere((r) => r.contains((2, name)))
          .firstWhere((t) => t.$1 == 5)
          .$2;
      expect(big, contains((340, handleOf('STYLE', 'Notes'))));
      expect(big, contains((341, handleOf('BLOCK_RECORD', 'Tick'))));
    });

    test('page setups', () {
      final sheet = records(before, 'LAYOUT').last;
      expect(
        sheet,
        containsAll([
          (2, 'Plotter.pc3'),
          (4, 'ISO_A1'),
          (45, '841.0'),
          (7, 'mono.ctb'),
        ]),
      );
      expect(sheet, isNot(contains((76, '9'))));
      expect(after.layouts.single.unitsPerMm, 2);
    });

    test('page setups through a new name and a copy, not other paper', () {
      final d = readDxf(dxf(_drawing));
      final old = d.layouts.single;
      CadLayout layout(String name, String block, CadPageSetup? page) =>
          CadLayout(
            name,
            block: block,
            tabOrder: d.layouts.length + 1,
            unitsPerMm: 2,
            page: page,
          );
      d.layouts
        ..clear()
        ..add(layout('Renamed', old.block, old.page));
      d.blocks['Copy'] = CadBlock('Copy');
      d.layouts.add(layout('Copy', 'Copy', old.page));
      final [_, renamed, copy] = records(d, 'LAYOUT');
      for (final (r, name) in [(renamed, 'Renamed'), (copy, 'Copy')]) {
        expect(r, containsAll([(1, name), (2, 'Plotter.pc3')]));
      }

      d.layouts
        ..clear()
        ..add(
          layout(
            'Sheet',
            old.block,
            const CadPageSetup(width: 210, height: 297),
          ),
        );
      final sheet = records(d, 'LAYOUT').last;
      expect(sheet, containsAll([(2, 'none_device'), (7, 'mono.ctb')]));
      expect(sheet.firstWhere((t) => t.$1 == 44).$2, startsWith('210'));
    });
  });

  test('an invalid linetype scale reads as 1', () {
    expect(
      readDxf(entitiesDxf('', header: '9 \$LTSCALE\n40 0')).linetypeScale,
      1,
    );
  });

  test('an image whose definition is missing keeps its place', () {
    final d = readDxf(entitiesDxf('0 IMAGE\n10 1\n20 2\n13 4\n23 4\n340 FF'));
    expect(d.modelSpace.whereType<CadImage>().single.path, '');
    expect(d.diagnostics.join(), contains('no file name'));
    final back = readDxf(encodeDxf(d)).modelSpace.single as CadImage;
    expect(back.position, const CadVec3(1, 2));
  });

  test('leaders and values from other formats get usable names', () {
    final d = CadDrawing(
      modelSpace: [
        const CadLeader(
          CadEntityProps(),
          vertices: [CadVec3.zero, CadVec3(1, 1)],
          style: 'Mine',
        ),
        const CadInsert(
          CadEntityProps(),
          block: 'B',
          position: CadVec3.zero,
          attributes: [
            CadText(
              CadEntityProps(),
              text: 'x',
              position: CadVec3.zero,
              height: 1,
            ),
          ],
        ),
      ],
    );
    final back = readDxf(encodeDxf(d));
    expect((back.modelSpace.first as CadLeader).style, 'Mine');
    final a = (back.modelSpace.last as CadInsert).attributes.single;
    expect((a as CadAttribute).tag, 'ATTR1');
  });

  group('losses are counted:', () {
    test('entities, objects and records left out', () {
      final d = readDxf(
        dxf('''
0 SECTION
2 TABLES
0 VIEW
2 North
0 LTYPE
2 GAS
49 1
74 2
0 ENDSEC
0 SECTION
2 BLOCKS
0 BLOCK
2 *Model_Space
0 ATTDEF
2 A
0 ENDBLK
0 BLOCK
2 *Paper_Space
0 ATTDEF
2 A
0 ENDBLK
0 BLOCK
2 B
0 ATTDEF
2 A
101 Embedded Object
1001 OTHER
0 ENDBLK
0 ENDSEC
0 SECTION
2 ENTITIES
0 MULTILEADER
0 MULTILEADER
0 ATTDEF
2 A
0 POINT
10 0
20 0
1001 MYAPP
1000 value
0 POINT
10 0
20 0
1001 ACAD
1000 value
0 ENDSEC
0 SECTION
2 OBJECTS
0 GROUP
0 DICTIONARY
0 ENDSEC
0 EOF
'''),
      );
      expect(d.omitted, {'VIEW': 1, 'XDATA': 2, 'MULTILEADER': 2, 'GROUP': 1});
      expect(d.simplified, {'LTYPE': 1, 'ATTDEF': 1});
      expect(
        d.modelSpace.whereType<CadAttributeDefinition>().map((a) => a.tag),
        ['A', 'A'],
      );
      expect(d.block('*Paper_Space')!.attributeDefinitions, hasLength(1));
    });

    test('attribute definitions outside a block are saved in place', () {
      const definition = CadAttributeDefinition(
        CadEntityProps(layer: 'Tags'),
        tag: 'NO',
        text: '1',
        prompt: 'Number?',
        position: CadVec3(3, 4),
        height: 2,
        hidden: true,
      );
      final back = readDxf(
        encodeDxf(
          CadDrawing(
            layers: {'Tags': const CadLayer('Tags')},
            modelSpace: [
              definition,
              const CadPoint(CadEntityProps(), position: CadVec3.zero),
            ],
          ),
        ),
      );
      expect(back.omitted, isEmpty);
      final a = back.modelSpace.first as CadAttributeDefinition;
      expect((a.tag, a.text, a.prompt, a.hidden), ('NO', '1', 'Number?', true));
      expect((a.position, a.props.layer), (const CadVec3(3, 4), 'Tags'));
    });

    test('entities kept in a plainer form', () {
      final d = readDxf(
        entitiesDxf('''
0 LINE
39 5
10 0
20 0
0 TEXT
71 2
1 mirrored
0 MTEXT
44 1.5
1 spaced
0 MTEXT
1 filled
90 1
0 MTEXT
1 columns
101 Embedded Object
71 2
0 MTEXT
1 plain
101 Embedded Object
71 0
0 LWPOLYLINE
70 128
10 0
20 0
0 POLYLINE
70 4
0 SEQEND
0 HATCH
71 1
91 0
0 LEADER
340 7F
10 0
20 0
0 LEADER
340 0
10 0
20 0
0 DIMENSION
2 *D1
'''),
      );
      expect(d.omitted, isEmpty);
      expect(d.simplified, {
        'LINE': 1,
        'TEXT': 1,
        'MTEXT': 3,
        'LWPOLYLINE': 1,
        'POLYLINE': 1,
        'HATCH': 1,
        'LEADER': 1,
      });
      // The saved file holds exactly what the model does.
      final back = readDxf(encodeDxf(d));
      expect(back.omitted, isEmpty);
      expect(back.simplified, isEmpty);
    });

    test('nothing in a file this package wrote', () {
      final d = readDxf(encodeDxf(richDrawing()));
      expect(d.omitted, isEmpty);
      expect(d.simplified, isEmpty);
    });
  });

  test('what was loaded from an xref is not saved', () {
    const loaded = CadEntityProps(
      layer: 'SITE|Walls',
      linetype: CadLinetypeRef.named('SITE|Dots'),
    );
    const secret = CadText(
      loaded,
      text: 'SECRET',
      position: CadVec3.zero,
      height: 1,
      style: 'SITE|Notes',
    );
    CadInsert insert(String block) =>
        CadInsert(const CadEntityProps(), block: block, position: CadVec3.zero);
    final d = CadDrawing(
      layers: {
        // Loaded; loaded and then changed here; the file's own.
        'SITE|Walls': const CadLayer('SITE|Walls', fromXref: true),
        'SITE|Doors': const CadLayer(
          'SITE|Doors',
          color: CadIndexColor(3),
          linetype: 'SITE|Dashed',
        ),
        'Own': const CadLayer('Own'),
        // Of an xref nested in SITE, which isn't saved.
        'GRID|Lines': const CadLayer('GRID|Lines'),
        // No such xref, so not a name AutoCAD accepts.
        'A|B': const CadLayer('A|B'),
      },
      linetypes: {
        'SITE|Dashed': const CadLinetype(
          'SITE|Dashed',
          pattern: [2, -1],
          fromXref: true,
        ),
        'SITE|Dots': const CadLinetype('SITE|Dots', fromXref: true),
      },
      textStyles: {
        'SITE|Notes': const CadTextStyle('SITE|Notes', fromXref: true),
      },
      modelSpace: [insert('SITE')],
      blocks: {
        'SITE': CadBlock(
          'SITE',
          isXref: true,
          isOverlay: true,
          xrefPath: r'..\site.dwg',
          entities: [secret, insert('SITE|Door'), insert('GRID')],
        ),
        'SITE|Door': CadBlock(
          'SITE|Door',
          fromXref: true,
          entities: [
            secret,
            const CadAttributeDefinition(
              loaded,
              tag: 'T',
              text: '',
              position: CadVec3.zero,
              height: 1,
            ),
          ],
        ),
        'GRID': CadBlock(
          'GRID',
          isXref: true,
          xrefPath: 'grid.dwg',
          fromXref: true,
          entities: [secret],
        ),
      },
    );
    expect(writeDxf(d), isNot(contains('SECRET')));
    final back = readDxf(encodeDxf(d));
    expect(back.blocks.keys.where((n) => !n.startsWith('*')), ['SITE']);
    final site = back.block('SITE')!;
    expect(site.entities, isEmpty);
    expect((site.isXref, site.isOverlay), (true, true));
    expect(site.xrefPath, r'..\site.dwg');
    expect(back.layers.keys, ['0', 'SITE|Doors', 'Own', 'A_B']);
    expect(back.layer('SITE|Doors')!.color, const CadIndexColor(3));
    expect(back.linetypes['SITE|Dashed']!.pattern, [2, -1]);
    expect(back.linetypes.keys, isNot(contains('SITE|Dots')));
    expect(back.textStyles.keys, ['Standard']);
    expect(back.modelSpace.single, isA<CadInsert>());

    final flags = {
      for (final r in records(d, 'LAYER'))
        r.firstWhere((t) => t.$1 == 2).$2: r.firstWhere((t) => t.$1 == 70).$2,
    };
    expect(flags['SITE|Doors'], '48', reason: 'marked as the xref\'s');
    expect(flags['Own'], '0');
  });
}
