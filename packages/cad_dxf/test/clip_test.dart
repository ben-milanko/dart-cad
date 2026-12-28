import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'snippet.dart';

const _p = CadEntityProps();

CadLine _line(double x0, double y0, double x1, double y1, [String l = '0']) =>
    CadLine(
      CadEntityProps(layer: l),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

List<CadVec3> _box(double x0, double y0, double x1, double y1) => [
  CadVec3(x0, y0),
  CadVec3(x1, y0),
  CadVec3(x1, y1),
  CadVec3(x0, y1),
];

const _triangle = [CadVec3(0, 0), CadVec3(9, 0), CadVec3(0, 9)];

/// A DGN-like drawing: a sheet showing the design through [refs].
CadDrawing _sheet(
  List<CadInsert> refs, {
  CadVec3 base = CadVec3.zero,
  List<CadEntity> more = const [],
}) {
  final model = <CadEntity>[
    _line(10, 10, 90, 10),
    _line(0, 0, 100, 0, 'Frames'),
  ];
  return CadDrawing(
    format: CadFormat.dgnV8,
    layers: {'0': const CadLayer('0'), 'Frames': const CadLayer('Frames')},
    modelSpace: model,
    initialLayout: 'Sheet',
    layouts: [const CadLayout('Sheet', block: 'S', tabOrder: 1)],
    blocks: {
      'M': CadBlock('M', basePoint: base, entities: model),
      'V': CadBlock(
        'V',
        basePoint: base,
        entities: [model.first],
        viewOf: 'M',
        hiddenLayers: {'Frames'},
      ),
      'S': CadBlock('S', entities: [...refs, _line(0, 80, 9, 80), ...more]),
    },
  );
}

CadDrawing _resave(CadDrawing d) => readDxf(encodeDxf(d));

List<CadEntity> _paper(CadDrawing d) =>
    d.block(d.layouts.first.block)!.entities;

void _expectPoints(List<CadVec3> a, List<CadVec3> b) {
  expect(a, hasLength(b.length));
  for (var i = 0; i < a.length; i++) {
    expect((a[i] - b[i]).length, lessThan(1e-6), reason: '$i: ${a[i]} ${b[i]}');
  }
}

void main() {
  group('sheets showing model space', () {
    test('are saved with viewports, cropped and following the model', () {
      const base = CadVec3(3, 4), position = CadVec3(60, 20);
      const turn = math.pi / 6;
      final d = _sheet([
        CadInsert(
          _p,
          block: 'V',
          position: position,
          scale: const CadVec3(0.5, 0.5, 0.5),
          rotation: turn,
          clip: [..._box(20, 10, 100, 60), const CadVec3(20, 10)],
        ),
      ], base: base);
      final before = _paper(d);
      final back = _resave(d);
      expect(_paper(d), same(before), reason: 'the open drawing is untouched');

      final views = _paper(back).whereType<CadViewport>().toList();
      expect(views, hasLength(2), reason: 'the paper and the view');
      expect(_paper(back).whereType<CadInsert>(), isEmpty);
      expect(_paper(back).whereType<CadLine>(), hasLength(1));
      final v = views.last;
      expect((v.center.x, v.center.y, v.width, v.height), (60, 35, 80, 50));
      expect(v.frozenLayers, ['Frames']);
      expect(back.layer(v.props.layer)!.plottable, isFalse);
      // A model point lands where the reference put it.
      const at = CadVec3(40, 10);
      CadVec3 turned(CadVec3 p, double a) => CadVec3(
        p.x * math.cos(a) - p.y * math.sin(a),
        p.x * math.sin(a) + p.y * math.cos(a),
      );
      _expectPoints(
        [v.center + (turned(at, v.twist) - v.viewCenter) * v.scale],
        [position + turned(at - base, turn) * 0.5],
      );
      // Model space once, not again as blocks nothing uses.
      expect(back.modelSpace, hasLength(2));
      expect(back.blocks.keys, isNot(contains('M')));
      expect(back.blocks.keys, isNot(contains('V')));
      expect(back.initialLayout, 'Sheet');
      expect(back.omitted, isEmpty);
    });

    test('a layer already called Defpoints is kept', () {
      final d = _sheet([
        CadInsert(
          _p,
          block: 'M',
          position: CadVec3.zero,
          clip: _box(0, 0, 5, 5),
        ),
      ]);
      d.layers['DEFPOINTS'] = const CadLayer(
        'DEFPOINTS',
        color: CadIndexColor(3),
      );
      final back = _resave(d);
      expect(back.layer('Defpoints')!.color, const CadIndexColor(3));
      expect(_paper(back).whereType<CadViewport>().last.frozenLayers, isEmpty);
    });

    final box = _box(0, 0, 5, 5);
    CadInsert ref({
      CadVec3 scale = const CadVec3(1, 1, 1),
      int rows = 1,
      CadVec3 normal = CadVec3.unitZ,
      required List<CadVec3> clip,
    }) => CadInsert(
      _p,
      block: 'M',
      position: CadVec3.zero,
      scale: scale,
      rows: rows,
      normal: normal,
      clip: clip,
    );
    for (final (why, insert) in [
      ('not a rectangle', ref(clip: _triangle)),
      (
        'a rectangle on its corner',
        ref(
          clip: const [
            CadVec3(5, 0),
            CadVec3(10, 5),
            CadVec3(5, 10),
            CadVec3(0, 5),
          ],
        ),
      ),
      ('five corners', ref(clip: [...box, const CadVec3(-3, 2)])),
      ('crossed', ref(clip: [box[0], box[2], box[1], box[3]])),
      ('doubling back', ref(clip: [box[0], box[1], box[0], box[2]])),
      ('stretched', ref(scale: const CadVec3(1, 2, 1), clip: box)),
      ('mirrored', ref(scale: const CadVec3(-1, 1, 1), clip: box)),
      ('an array', ref(rows: 2, clip: box)),
      ('seen from below', ref(normal: const CadVec3(0, 0, -1), clip: box)),
    ]) {
      test('stay clipped references when $why', () {
        final back = _resave(_sheet([insert]));
        final i = _paper(back).whereType<CadInsert>().single;
        _expectPoints(i.clip, insert.clip);
        expect(back.block(i.block)!.entities, hasLength(2));
        expect(_paper(back).whereType<CadViewport>(), isEmpty);
      });
    }

    test('stay references when not cropped or empty', () {
      for (final clip in [<CadVec3>[], _box(0, 0, 5, 0)]) {
        final back = _resave(_sheet([ref(clip: clip)]));
        expect(_paper(back).whereType<CadViewport>(), isEmpty);
        expect(_paper(back).whereType<CadInsert>(), hasLength(1));
      }
    });

    test('join the viewports a sheet has, after its own', () {
      final back = _resave(
        _sheet(
          [ref(clip: box)],
          more: const [
            CadViewport(
              _p,
              center: CadVec3.zero,
              width: 1,
              height: 1,
              viewCenter: CadVec3.zero,
              viewHeight: 1,
            ),
          ],
        ),
      );
      final [sheet, window] = _paper(back).whereType<CadViewport>().toList();
      expect((sheet.width, sheet.viewHeight), (1.0, 1.0));
      expect(window.width, greaterThan(1));
      expect(_paper(back).whereType<CadInsert>(), isEmpty);
    });

    test('a viewport keeps the name it was given', () {
      const named = CadViewport(
        _p,
        center: CadVec3.zero,
        width: 1,
        height: 1,
        viewCenter: CadVec3.zero,
        viewHeight: 1,
        style: CadViewStyle.xRay,
        name: 'Détail 東 ',
      );
      final back = _resave(_sheet(const [], more: const [named, named]));
      final views = _paper(back).whereType<CadViewport>();
      expect(views.map((v) => v.name.trim()), everyElement('Détail 東'));
      expect(views.last.style, CadViewStyle.xRay);
    });

    test('a layout without a block is left alone', () {
      final d = _sheet(const []);
      d.layouts.add(const CadLayout('Lost', block: 'none', tabOrder: 2));
      expect(_resave(d).layouts, isNotEmpty);
    });
  });

  group('clipped references', () {
    test('keep their boundary through a save', () {
      final insert = CadInsert(
        _p,
        block: 'B',
        position: const CadVec3(100, 50),
        scale: const CadVec3(2, -3, 1),
        rotation: 0.7,
        clip: const [CadVec3(90, 40), CadVec3(120, 45), CadVec3(100, 70)],
      );
      final flat = CadInsert(
        _p,
        block: 'B',
        position: CadVec3.zero,
        scale: const CadVec3(0, 1, 1),
        clip: _triangle,
      );
      final back = _resave(
        CadDrawing(
          modelSpace: [insert, flat],
          blocks: {
            'B': CadBlock(
              'B',
              basePoint: const CadVec3(1, 2),
              entities: [_line(0, 0, 9, 9)],
            ),
          },
        ),
      );
      final [a as CadInsert, b as CadInsert] = back.modelSpace;
      _expectPoints(a.clip, insert.clip);
      expect(b.clip, isEmpty, reason: 'no block coordinates to keep it in');
      expect(back.omitted, isEmpty);
    });

    // AutoCAD keeps the points where they were picked, and the matrix that
    // took them back to the block then; the block has moved since.
    String file({
      String filter = '70 2\n10 10\n20 0\n10 30\n20 10',
      String flags = '71 1\n72 0\n73 0',
      String matrix =
          '40 0.5\n40 0\n40 0\n40 -5\n40 0\n40 0.5\n40 0\n40 0\n'
          '40 0\n40 0\n40 0.5\n40 0',
      String entry = '3 SPATIAL\n360 13',
      String owner = '10',
    }) =>
        '''
0 SECTION
2 BLOCKS
0 BLOCK
2 B
10 1
20 1
0 LINE
10 0
20 0
11 9
21 9
0 ENDBLK
0 ENDSEC
0 SECTION
2 ENTITIES
0 INSERT
5 10
102 {ACAD_XDICTIONARY
360 11
102 }
8 0
2 b
10 100
20 100
41 3
42 3
0 ENDSEC
0 SECTION
2 OBJECTS
0 DICTIONARY
5 11
330 $owner
3 ACAD_FILTER
360 12
0 DICTIONARY
5 12
330 11
$entry
0 SPATIAL_FILTER
5 13
102 {ACAD_REACTORS
330 99
102 }
330 12
100 AcDbFilter
100 AcDbSpatialFilter
$filter
$flags
$matrix
0 ENDSEC
0 EOF
''';

    test('are read where the block is now', () {
      final d = readDxf(dxf(file()));
      // Block (0,0)-(10,5), its base (1,1) at (100,100), three times.
      _expectPoints(
        (d.modelSpace.single as CadInsert).clip,
        _box(97, 97, 127, 112),
      );
      expect(d.omitted, isEmpty);
    });

    for (final (why, text) in [
      ('turned off', file(flags: '71 0')),
      ('cut in front', file(flags: '71 1\n72 1\n40 5\n73 0')),
      ('cut behind', file(flags: '71 1\n72 0\n73 1\n41 5')),
      (
        'inverted',
        file(entry: '3 ACAD_INVERTEDCLIP_ROUNDTRIP\n360 14\n3 SPATIAL\n360 13'),
      ),
      ('of nothing known', file(owner: 'FF')),
      ('without an owner', file().replaceFirst('330 12\n', '')),
      ('with one point', file(filter: '70 1\n10 1\n20 1')),
      ('without a matrix', file(matrix: '')),
    ]) {
      test('are counted as left out when $why', () {
        final d = readDxf(dxf(text));
        expect((d.modelSpace.single as CadInsert).clip, isEmpty);
        expect(d.omitted, {'SPATIAL_FILTER': 1});
      });
    }
  });
}
