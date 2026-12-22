import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'snippet.dart';

/// A file with a dimension style, a block with an attribute, and
/// [entities] in model space.
CadDrawing _read(String entities) => readDxf(
  dxf('''
0 SECTION
2 TABLES
0 LTYPE
5 A0
2 DASHED
49 1
49 -1
0 LTYPE
5 A1
2 ByLayer
0 STYLE
5 A2
2 Notes
0 DIMSTYLE
105 A3
2 Iso
40 2
41 3
77 1
147 0.5
176 1
341 A4
0 BLOCK_RECORD
5 A4
2 _Dot
0 BLOCK_RECORD
5 A5
2 TAG
0 ENDSEC
0 SECTION
2 BLOCKS
0 BLOCK
2 _Dot
0 ENDBLK
0 BLOCK
2 TAG
10 1
20 1
0 ATTDEF
5 A6
2 NO
1 x
10 2
20 1
40 1
0 ENDBLK
0 BLOCK
2 *T1
0 MTEXT
1 cell
11 1
21 0
0 ENDBLK
0 BLOCK
2 *T2
0 MTEXT
1 cell
11 0
21 1
0 ENDBLK
0 ENDSEC
0 SECTION
2 ENTITIES
$entities
0 ENDSEC
0 EOF
'''),
);

CadDrawing _resave(CadDrawing d) => readDxf(encodeDxf(d));

const _points = '''
10 0
20 0
10 20
20 20''';

/// A multileader around [content], with [own] groups after the context.
String _multi(String content, {String line = '', String own = ''}) =>
    '''
0 MULTILEADER
330 1F
8 M
62 5
300 CONTEXT_DATA{
40 2
41 2.5
140 3
$content
302 LEADER{
290 1
10 10
20 10
11 1
21 0
40 4
304 LEADER_LINE{
10 0
20 0
$line
305 }
304 LEADER_LINE{
10 0
20 20
305 }
303 }
301 }
$own''';

void main() {
  test('leaders draw with their dimension style', () {
    final d = _read('0 LEADER\n3 iso\n$_points');
    final l = d.modelSpace.single as CadLeader;
    expect((l.arrowSize, l.arrowBlock), (6, '_Dot'));
    expect(l.props.color, const CadIndexColor(1));
    expect(l.vertices, hasLength(2));
    expect(d.diagnostics.join(), isNot(contains('not drawn')));
  });

  test('overrides on the leader win, and survive saving', () {
    final d = _read('''
0 LEADER
3 Iso
$_points
1001 ACAD
1000 DSTYLE
1002 {
1070 40
1040 0
1070 41
1040 1.5
1070 176
1070 256
1070 341
1005 0
1002 }
0 LEADER
3 Missing
$_points
1001 ACAD
1000 something else
''');
    for (final x in [d, _resave(d), _resave(_resave(d))]) {
      final [a, b] = x.modelSpace.cast<CadLeader>();
      expect((a.arrowSize, a.arrowBlock), (1.5, ''));
      expect(b.arrowSize, CadLeader.defaultArrowSize);
    }
    expect((d.modelSpace.first as CadLeader).props.color, CadColor.byLayer);
    // Nothing to say about a leader that looks like its style.
    final plain = writeDxf(_read('0 LEADER\n3 Iso\n$_points'));
    expect(plain, isNot(contains('DSTYLE')));
  });

  test('a leader runs on under a note above it', () {
    final d = _read('''
0 LEADER
3 Iso
73 0
41 12
$_points
0 LEADER
3 Iso
73 0
41 12
74 1
10 0
20 0
10 0
20 20
''');
    for (final x in [d, _resave(d)]) {
      final [a, b] = x.modelSpace.cast<CadLeader>();
      expect(a.vertices.last, const CadVec3(33, 20));
      expect(b.vertices.last, const CadVec3(-13, 20));
      expect(a.vertices, hasLength(3));
    }
  });

  group('multileaders', () {
    test('with a text', () {
      final d = _read(
        _multi(
          '''
290 1
304 Hello
11 0
21 0
31 1
340 A2
12 15
22 11
13 1
23 0
43 20
171 2
90 -1023410175''',
          line: '92 -1040121857\n93 2',
          own: '''
170 1
91 -1023410173
341 A0
171 50
291 1
342 A4''',
        ),
      );
      final [a as CadLeader, b as CadLeader, t as CadMText] = d.modelSpace;
      expect(a.vertices, const [
        CadVec3.zero,
        CadVec3(10, 10),
        CadVec3(14, 10),
      ]);
      expect(a.props.color, const CadTrueColor(0x00FFFF));
      expect(b.props.color, const CadIndexColor(3));
      expect((b.props.linetype.name, b.props.lineweight), ('DASHED', 50));
      expect((b.arrowSize, b.arrowBlock), (3, '_Dot'));
      expect((t.text, t.height, t.width), ('Hello', 2.5, 40));
      expect((t.position, t.attachment), (const CadVec3(15, 11), 2));
      expect((t.style, t.props.layer), ('Notes', 'M'));
      expect(t.props.color, const CadIndexColor(1));
      expect(d.omitted, isEmpty);
      expect(d.simplified, {'MULTILEADER': 1});

      final back = _resave(d);
      expect(writeDxf(back), writeDxf(d));
      final l = back.modelSpace[1] as CadLeader;
      expect((l.arrowSize, l.arrowBlock), (3, '_Dot'));
      expect(l.vertices, b.vertices);
    });

    test('with a block and its attribute', () {
      final d = _read(
        _multi(
          '''
290 0
296 1
341 A5
15 16
25 10
16 2
26 2
36 2
46 0
93 -1073741824''',
          own: '''
170 2
341 A1
330 A6
177 1
302 42
330 FF
302 lost''',
        ),
      );
      final ins = d.modelSpace.last as CadInsert;
      expect((ins.block, ins.position), ('TAG', const CadVec3(16, 10)));
      expect(ins.props.color, CadColor.byLayer);
      final a = ins.attributes.single as CadAttribute;
      expect((a.tag, a.text, a.height), ('NO', '42', 2));
      expect(a.position, const CadVec3(18, 10));
      final l = d.modelSpace.first as CadLeader;
      expect(l.splined, isTrue);
      expect(l.props.color, const CadIndexColor(5));
      expect(l.props.linetype.isByLayer, isTrue);
    });

    test('without lines, or empty', () {
      final d = _read('${_multi('290 0', own: '170 0')}\n0 MLEADER');
      expect(d.modelSpace, isEmpty);
      expect(d.omitted, {'MULTILEADER': 2});
    });
  });

  test('tables are references to their block, turned if need be', () {
    final d = _read('''
0 ACAD_TABLE
2 *T1
10 5
20 6
11 1
21 0
0 ACAD_TABLE
2 *T1
11 0
21 1
0 ACAD_TABLE
2 *T2
11 0
21 1
0 ACAD_TABLE
''');
    final [a, b, c] = d.modelSpace.cast<CadInsert>();
    expect((a.block, a.position, a.rotation), ('*T1', const CadVec3(5, 6), 0));
    expect(b.rotation, closeTo(math.pi / 2, 1e-12));
    expect(c.rotation, 0);
    expect(d.simplified, {'ACAD_TABLE': 3});
    expect(d.omitted, {'ACAD_TABLE (no block)': 1});
  });

  group('leaders and their notes', () {
    const p = CadEntityProps();
    const text = CadMText(p, text: 'Weld', position: _end, height: 3);
    const iso = CadDimStyle('Iso', {
      CadDimVar.textAbove: 1,
      CadDimVar.gap: 0.5,
      CadDimVar.scale: 2.0,
    });
    CadLeader to(CadEntity? note, {double under = 0, bool left = false}) =>
        CadLeader(
          p,
          vertices: [
            left ? const CadVec3(40, 0) : CadVec3.zero,
            _end,
            if (under > 0) _end + CadVec3(left ? -under : under, 0),
          ],
          style: 'Iso',
          note: note,
          underlined: under > 0,
        );
    CadDrawing drawing(List<CadEntity> all) =>
        CadDrawing(modelSpace: all, dimStyles: {'Iso': iso});

    test('belong together after a save', () {
      const tolerance = CadTolerance(p, text: 'x', position: _end);
      const block = CadInsert(p, block: 'B', position: _end);
      final all = [
        to(text),
        to(text, under: 11),
        to(text, under: 11, left: true),
        to(tolerance),
        to(block),
        to(null),
        text,
        tolerance,
        block,
      ];
      final d = drawing(all);
      d.blocks['B'] = CadBlock(
        'B',
        entities: const [CadPoint(p, position: _end)],
      );
      for (final back in [_resave(d), _resave(_resave(d))]) {
        expect(back.simplified, isEmpty);
        final now = back.modelSpace;
        expect(now, hasLength(all.length));
        for (var i = 0; i < 6; i++) {
          final was = all[i] as CadLeader, l = now[i] as CadLeader;
          expect(l.vertices, was.vertices, reason: '$i');
          expect(l.underlined, was.underlined);
          expect(
            l.note,
            was.note == null
                ? isNull
                : same(now[all.indexWhere((e) => identical(e, was.note))]),
          );
        }
      }
    });

    test('the file has no line under a note beside it', () {
      final file = writeDxf(drawing([to(text), text]));
      final tags = [for (final l in file.split('\n')) l.trim()];
      // DIMTAD is off for this leader.
      final at = tags.indexOf('DSTYLE');
      expect(
        tags.sublist(at, tags.length).join(' '),
        contains('1070 77 1070 0'),
      );
    });

    test('keep the line under a note in a style that has none', () {
      final d = drawing([to(text, under: 11), text]);
      d.dimStyles['Iso'] = const CadDimStyle('Iso');
      final l = _resave(d).modelSpace.first as CadLeader;
      expect(l.vertices, hasLength(3));
      expect(l.note, isNotNull);
    });

    test('whose note is elsewhere is just a leader', () {
      final d = _resave(drawing([to(text)]));
      expect((d.modelSpace.single as CadLeader).note, isNull);
      expect(d.simplified, isEmpty);
    });
  });
}

const _end = CadVec3(20, 20);
