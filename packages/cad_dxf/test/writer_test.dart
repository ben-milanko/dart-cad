import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

CadDrawing roundTrip(CadDrawing d) => readDxf(encodeDxf(d));

/// Values of every [code] group following a `0 type` record.
List<String> groups(String dxf, String type, int code) {
  final lines = dxf.split('\n');
  final out = <String>[];
  var inType = false;
  for (var i = 0; i + 1 < lines.length; i += 2) {
    final c = int.parse(lines[i].trim());
    if (c == 0) inType = lines[i + 1] == type;
    if (inType && c == code) out.add(lines[i + 1]);
  }
  return out;
}

void main() {
  test('a viewport and the shape it is cut to name each other', () {
    final lines = writeDxf(richDrawing()).split('\n');
    final pairs = [
      for (var i = 0; i + 1 < lines.length; i += 2)
        (lines[i].trim(), lines[i + 1]),
    ];
    final at = pairs.indexWhere(
      (p) =>
          p.$1 == '340' &&
          p.$2 != '0' &&
          pairs.contains(('5', p.$2)) &&
          pairs[pairs.indexOf(('5', p.$2)) - 1] == ('0', 'CIRCLE'),
    );
    expect(at, greaterThan(0));
    expect(int.parse(pairs[at - 1].$2) & 0x10000, 0x10000);
    final handle = pairs.sublist(0, at).lastWhere((p) => p.$1 == '5').$2;
    final circle = pairs.indexOf(('5', pairs[at].$2));
    expect(pairs[circle + 1], ('102', '{ACAD_REACTORS'));
    expect(pairs[circle + 2], ('330', handle));

    // Without the object, or the flag that says to use it, it is a rectangle.
    CadViewport view(String dxf) =>
        readDxf(utf8.encode(dxf)).blocks['*Paper_Space']!.entities
            .whereType<CadViewport>()
            .last;
    final dxf = writeDxf(richDrawing());
    expect(view(dxf).boundary, isA<CadCircle>());
    final named = '340\n${pairs[at].$2}\n';
    expect(view(dxf.replaceFirst(named, '340\nFFFFF\n')).boundary, isNull);
    expect(
      view(dxf.replaceFirst('${pairs[at - 1].$2}\n$named', '32800\n$named'))
          .boundary,
      isNull,
    );
  });

  test('an empty drawing still has everything AutoCAD needs', () {
    final text = writeDxf(CadDrawing());
    for (final name in [
      'HEADER',
      'CLASSES',
      'TABLES',
      'BLOCKS',
      'ENTITIES',
      'OBJECTS',
    ]) {
      expect(text, contains('SECTION\n  2\n$name\n'));
    }
    expect(groups(text, 'BLOCK_RECORD', 2), ['*Model_Space', '*Paper_Space']);
    expect(groups(text, 'LTYPE', 2), ['ByBlock', 'ByLayer', 'Continuous']);
    expect(groups(text, 'LAYER', 2), ['0']);
    expect(groups(text, 'STYLE', 2), ['Standard']);
    expect(groups(text, 'APPID', 2), ['ACAD']);
    expect(groups(text, 'DIMSTYLE', 2), ['Standard']);
    expect(text.trimRight(), endsWith('EOF'));
    final back = readDxf(encodeDxf(CadDrawing()));
    expect(back.layouts.single.name, 'Layout1');
    expect(back.layouts.single.unitsPerMm, 1);
    expect(back.initialLayout, isNull);
    expect(back.modelSpace, isEmpty);
  });

  test('referenced but undefined tables and blocks are added', () {
    final back = roundTrip(
      CadDrawing(
        modelSpace: [
          const CadLine(
            CadEntityProps(
              layer: 'Ghost',
              linetype: CadLinetypeRef.named('PHANTOM'),
            ),
            start: CadVec3.zero,
            end: CadVec3(1, 1),
          ),
          const CadText(
            CadEntityProps(),
            text: 't',
            position: CadVec3.zero,
            height: 1,
            style: 'Missing',
          ),
          const CadInsert(
            CadEntityProps(),
            block: 'Nowhere',
            position: CadVec3.zero,
          ),
        ],
        layers: {'L': const CadLayer('L', linetype: 'CENTER')},
      ),
    );
    expect(back.layers.keys, containsAll(['0', 'L', 'Ghost']));
    expect(back.linetypes.keys, containsAll(['PHANTOM', 'CENTER']));
    expect(back.linetypes['PHANTOM']!.pattern, isEmpty);
    expect(back.textStyles.keys, contains('Missing'));
    expect(back.blocks['Nowhere']!.entities, isEmpty);
  });

  test('invalid and clashing names are made unique', () {
    final d = CadDrawing(
      layers: {
        'a/b': const CadLayer('a/b'),
        'WALL': const CadLayer('WALL', color: CadIndexColor(1)),
        'Wall': const CadLayer('Wall', color: CadIndexColor(2)),
        '  ': const CadLayer('  '),
      },
      linetypes: {
        'CONTINUOUS': const CadLinetype('CONTINUOUS', pattern: [1, -1]),
        'BYLAYER': const CadLinetype('BYLAYER'),
      },
      modelSpace: [
        const CadPoint(CadEntityProps(layer: 'Wall'), position: CadVec3.zero),
        const CadPoint(
          CadEntityProps(linetype: CadLinetypeRef.named('continuous')),
          position: CadVec3.zero,
        ),
        const CadInsert(
          CadEntityProps(),
          block: '*Model_Space',
          position: CadVec3.zero,
        ),
      ],
      blocks: {
        'x*y': CadBlock('x*y'),
        '*U': CadBlock(
          '*U',
          entities: [const CadPoint(CadEntityProps(), position: CadVec3.zero)],
        ),
      },
    );
    final text = writeDxf(d);
    expect(groups(text, 'LAYER', 2), ['0', 'a_b', 'WALL', 'Wall_2', 'UNNAMED']);
    expect(groups(text, 'LTYPE', 2), ['ByBlock', 'ByLayer', 'Continuous']);
    expect(groups(text, 'POINT', 8), ['0', 'Wall_2', '0']);
    expect(groups(text, 'POINT', 6), ['Continuous']);
    final back = readDxf(encodeDxf(d));
    expect(back.blocks.keys, containsAll(['x_y', '*U']));
    expect(back.linetypes['Continuous']!.pattern, isEmpty);
    expect(groups(text, 'BLOCK', 70), [
      '0',
      '0',
      '0',
      '1',
    ], reason: 'model, paper, x_y, anonymous *U');
  });

  test('layouts: initial layout first, tab orders and names fixed up', () {
    final paper = CadBlock(
      'Sheet',
      entities: [const CadPoint(CadEntityProps(), position: CadVec3(1, 1))],
    );
    final other = CadBlock(
      'Other',
      entities: [const CadPoint(CadEntityProps(), position: CadVec3(2, 2))],
    );
    final d = CadDrawing(
      blocks: {
        'Sheet': paper,
        'Other': other,
        '*Paper_Space7': CadBlock('*Paper_Space7'),
      },
      layouts: [
        const CadLayout('Model', block: 'Sheet', tabOrder: 0),
        const CadLayout('Second', block: 'Other', tabOrder: 0),
      ],
      initialLayout: 'Second',
      modelSpace: [
        const CadInsert(
          CadEntityProps(),
          block: 'Sheet',
          position: CadVec3.zero,
        ),
      ],
    );
    final back = roundTrip(d);
    expect(back.layouts.map((l) => l.name), ['Second', 'Model_2']);
    expect(back.layouts.map((l) => l.tabOrder), [1, 2]);
    expect(back.layouts.map((l) => l.block), ['*Paper_Space', '*Paper_Space0']);
    expect(back.initialLayout, 'Second');
    expect(
      (back.blocks['*Paper_Space']!.entities.single as CadPoint).position,
      const CadVec3(2, 2),
    );
    expect(
      (back.blocks['*Paper_Space0']!.entities.single as CadPoint).position,
      const CadVec3(1, 1),
    );
    expect(back.blocks.keys, isNot(contains('*Paper_Space7')));
    expect((back.modelSpace.single as CadInsert).block, '*Paper_Space0');
  });

  test('a *Paper_Space block without layouts becomes Layout1', () {
    final back = roundTrip(
      CadDrawing(
        blocks: {
          '*PAPER_SPACE': CadBlock(
            '*PAPER_SPACE',
            entities: [
              const CadPoint(CadEntityProps(), position: CadVec3.zero),
            ],
          ),
        },
      ),
    );
    expect(back.layouts.single.name, 'Layout1');
    expect(back.blocks['*Paper_Space']!.entities, hasLength(1));
  });

  test('colours, lineweights and logical values', () {
    final d = CadDrawing(
      layers: {
        'X': const CadLayer('X', color: CadColor.byLayer, lineweight: 33),
      },
      modelSpace: [
        const CadPoint(
          CadEntityProps(color: CadIndexColor(300), lineweight: 1000),
          position: CadVec3.zero,
        ),
        const CadPoint(CadEntityProps(lineweight: -7), position: CadVec3.zero),
        const CadPoint(
          CadEntityProps(lineweight: CadLineweight.byDefault),
          position: CadVec3.zero,
        ),
      ],
    );
    final back = roundTrip(d);
    expect(back.layers['X']!.color, const CadIndexColor(7));
    expect(back.layers['X']!.lineweight, 35);
    final pts = back.modelSpace.cast<CadPoint>().toList();
    expect(pts[0].props.color, const CadIndexColor(255));
    expect(pts[0].props.lineweight, 211);
    expect(pts[1].props.lineweight, CadLineweight.byDefault);
    expect(pts[2].props.lineweight, CadLineweight.byDefault);
    final text = writeDxf(
      CadDrawing(
        modelSpace: [
          const CadPoint(
            CadEntityProps(color: CadTrueColor(0xFF0001)),
            position: CadVec3.zero,
          ),
        ],
      ),
    );
    expect(groups(text, 'POINT', 62), ['1']);
    expect(groups(text, 'POINT', 420), ['16711681']);
  });

  test('ellipses with ratio above 1 swap their axes', () {
    const e = CadEllipse(
      CadEntityProps(),
      center: CadVec3(1, 1),
      majorAxis: CadVec3(2, 0),
      ratio: 2,
      startParam: 0,
      endParam: math.pi,
    );
    final r =
        roundTrip(CadDrawing(modelSpace: [e])).modelSpace.single as CadEllipse;
    expect(r.ratio, 0.5);
    expect(r.majorAxis.x, closeTo(0, 1e-12));
    expect(r.majorAxis.y, closeTo(4, 1e-12));
    expect(r.startParam, closeTo(-math.pi / 2, 1e-12));
    expect(r.endParam, closeTo(math.pi / 2, 1e-12));
  });

  test('degenerate geometry is still written', () {
    final back = roundTrip(
      CadDrawing(
        modelSpace: [
          const CadSolid(CadEntityProps(), corners: [CadVec3(1, 2)]),
          const CadFace(CadEntityProps(), corners: []),
          const CadPolyline(CadEntityProps(), vertices: []),
          const CadSpline(CadEntityProps(), degree: 1),
          const CadHatch(CadEntityProps(), loops: []),
          const CadText(
            CadEntityProps(),
            text: 'line one\nline two',
            position: CadVec3(1, 1),
            height: 1,
            hAlign: CadTextHAlign.right,
          ),
          const CadMText(
            CadEntityProps(),
            text: 'a\r\nb\nc',
            position: CadVec3.zero,
            height: 1,
            attachment: 42,
          ),
          const CadSpline(
            CadEntityProps(),
            degree: 1,
            controlPoints: [CadVec3(0, 0), CadVec3(1, 1)],
            knots: [0, 0, 1, 1],
            weights: [1],
          ),
        ],
      ),
    );
    final m = back.modelSpace;
    expect((m[0] as CadSolid).corners, List.filled(4, const CadVec3(1, 2)));
    expect((m[1] as CadFace).corners, List.filled(4, CadVec3.zero));
    expect((m[2] as CadPolyline).vertices, isEmpty);
    final h = m[4] as CadHatch;
    expect(h.pattern, 'USER');
    final t = m[5] as CadText;
    expect(t.text, 'line one\nline two');
    expect(t.alignPoint, const CadVec3(1, 1), reason: 'needed by AutoCAD');
    expect((m[6] as CadMText).text, r'a\Pb\Pc');
    expect((m[6] as CadMText).attachment, 9);
    expect((m[7] as CadSpline).weights, [1, 1]);
  });

  test('frozen viewport layers survive by handle', () {
    final back = roundTrip(
      CadDrawing(
        blocks: {
          '*Paper_Space': CadBlock(
            '*Paper_Space',
            entities: [
              const CadViewport(
                CadEntityProps(),
                center: CadVec3.zero,
                width: 1,
                height: 1,
                viewCenter: CadVec3.zero,
                viewHeight: 1,
                frozenLayers: ['Not In Table'],
                locked: true,
              ),
            ],
          ),
        },
      ),
    );
    final vp = back.blocks['*Paper_Space']!.entities.single as CadViewport;
    expect(vp.frozenLayers, ['Not In Table']);
    expect((vp.on, vp.locked), (true, true));
    expect(back.layers.keys, contains('Not In Table'));
  });

  test('units map to \$INSUNITS and \$MEASUREMENT', () {
    for (final u in CadUnits.values) {
      final text = writeDxf(CadDrawing(units: u));
      expect(readDxf(encodeDxf(CadDrawing(units: u))).units, u);
      final imperial =
          u == CadUnits.inches || u == CadUnits.feet || u == CadUnits.miles;
      expect(text, contains('\$MEASUREMENT\n 70\n${imperial ? 0 : 1}\n'));
    }
  });

  test('extents cover every entity type', () {
    final text = writeDxf(
      CadDrawing(
        modelSpace: [
          const CadCircle(CadEntityProps(), center: CadVec3(0, 0), radius: 2),
          const CadPoint(CadEntityProps(), position: CadVec3(double.nan, 0)),
          const CadLine(
            CadEntityProps(),
            start: CadVec3(-5, 1),
            end: CadVec3(1, 9, 4),
          ),
        ],
      ),
    );
    final lines = text.split('\n');
    final min = lines.indexOf(r'$EXTMIN');
    final max = lines.indexOf(r'$EXTMAX');
    expect(
      [lines[min + 2], lines[min + 4], lines[min + 6]],
      ['-5.0', '-2.0', '0.0'],
    );
    expect(
      [lines[max + 2], lines[max + 4], lines[max + 6]],
      ['2.0', '9.0', '4.0'],
    );
  });

  test('objects that spell a layer in another case stay on it', () {
    final d = roundTrip(
      CadDrawing(
        layers: {'Walls': const CadLayer('Walls', on: false)},
        modelSpace: [
          const CadPoint(
            CadEntityProps(layer: 'WALLS'),
            position: CadVec3.zero,
          ),
        ],
      ),
    );
    expect(d.layers.keys, ['0', 'Walls']);
    expect(d.layer(d.modelSpace.single.props.layer)!.on, isFalse);
  });
}
