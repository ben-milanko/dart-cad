import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _props = CadEntityProps();

/// Taller than wide, bent along its right side, with a round and a square
/// hole.
SheetMetalPart _bracket({double hole = 20}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 60, 200),
  thickness: 2,
  holes: [circleLoop(hole, 30, 5), rectangleLoop(20, 100, 10, 10)],
  flanges: const [SheetFlange(edge: 1, length: 30)],
);

CadBlock _block(String name, SheetMetalPart part, {CadUnits? units}) =>
    PartSource.sheetMetal(
      part,
      units: units ?? CadUnits.millimeters,
    ).block(name)!;

/// [part] as another program's solid.
CadBlock _solid(String name, SolidFeature part) {
  final m = meshFeature(part, tolerance: 0.02);
  final faces = <int, List<List<int>>>{};
  for (var i = 0; i < m.triangleCount; i++) {
    (faces[m.faces[i]] ??= []).add(m.triangles.sublist(i * 3, i * 3 + 3));
  }
  return CadBlock(
    name,
    readSurfaces: () => [
      for (final f in faces.values)
        CadSurface(_props, points: m.points, faces: f),
    ],
  );
}

CadInsert _insert(
  String block, {
  double x = 0,
  CadVec3 scale = const CadVec3(1, 1, 1),
  double rotation = 0,
  int columns = 1,
  CadEntityProps props = _props,
}) => CadInsert(
  props,
  block: block,
  position: CadVec3(x, 0),
  scale: scale,
  rotation: rotation,
  columns: columns,
  columnSpacing: 500,
);

CadDrawing _drawing(
  List<CadBlock> blocks,
  List<CadEntity> model, {
  CadUnits units = CadUnits.millimeters,
  List<CadLayer> layers = const [],
}) => CadDrawing(
  units: units,
  layers: {for (final l in layers) l.name: l},
  blocks: {for (final b in blocks) b.name: b},
  modelSpace: model,
);

void main() {
  test('a blank lies with its long side across', () {
    final flat = _bracket().flatPattern();
    final p = LasercutPart(flat);
    expect(p.width, closeTo(200, 1e-9));
    expect(p.height, inInclusiveRange(85, 92));
    expect(p.thickness, 2);
    expect(loopArea(p.outline), closeTo(loopArea(flat.outline), 1e-6));
    for (final v in p.outline) {
      expect(v.x, inInclusiveRange(-1e-9, 200 + 1e-9));
      expect(v.y, inInclusiveRange(-1e-9, p.height + 1e-9));
    }
    final (a, b) = p.bends.single;
    expect((a.y - b.y).abs(), lessThan(1e-9));
    expect((a - b).length, closeTo(200, 1e-9));
  });

  test('bend lines run to the edges of a relieved corner', () {
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 80),
      thickness: 2,
      flanges: const [
        SheetFlange(edge: 0, length: 20),
        SheetFlange(edge: 1, length: 20),
        SheetFlange(edge: 2, length: 20, startInset: 10, endInset: 10),
      ],
    );
    final flat = part.flatPattern();
    final p = LasercutPart(flat);
    final edge = flattenLoop(p.outline);
    for (final (i, (a, b)) in p.bends.indexed) {
      expect((b - a).length, greaterThanOrEqualTo(flat.bends[i].length - 1e-6));
      // Just inside is sheet, just outside isn't, and it never runs far.
      final along = (b - a).normalized();
      final inside = a + along * 0.01, outside = a - along * 0.01;
      expect(loopContains(edge, inside.x, inside.y), isTrue);
      expect(loopContains(edge, outside.x, outside.y), isFalse);
      expect((b - a).length, lessThan(flat.bends[i].length + 20));
    }
  });

  test('the file has only lines, arcs and circles, at full size in mm', () {
    final p = LasercutPart(_bracket().flatPattern());
    final d = readDxf(encodeDxf(lasercutDrawing([p])));
    expect(d.units, CadUnits.millimeters);
    expect(
      d.modelSpace.every((e) => e is CadLine || e is CadArc || e is CadCircle),
      isTrue,
    );
    expect(d.modelSpace.map((e) => e.props.layer).toSet(), {'0', 'BENDS'});
    expect(d.layer('BENDS')!.linetype.toUpperCase(), 'DASHDOT');
    expect(d.modelSpace.whereType<CadCircle>().single.radius, closeTo(5, 1e-9));
    // Each edge once.
    final lines = d.modelSpace.whereType<CadLine>();
    expect(
      lines.where((e) => e.props.layer == '0').length,
      p.outline.length + 4,
    );
  });

  test('a stamp has a layer of its own', () {
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 1,
      forms: [SheetStamp(outline: circleLoop(50, 30, 10), depth: 3)],
    );
    final d = lasercutDrawing([LasercutPart(part.flatPattern())]);
    expect(d.layers.keys, ['0', 'FORMS']);
    expect(d.modelSpace.where((e) => e.props.layer == 'FORMS'), isNotEmpty);
  });

  test('copies and parts lie apart', () {
    final flat = _bracket().flatPattern();
    for (final n in [0, 1, 4, 30]) {
      final d = lasercutDrawing([
        LasercutPart(flat, quantity: n),
        LasercutPart(flat, scale: 0.5),
      ]);
      final round = d.modelSpace.whereType<CadCircle>().toList();
      expect(round, hasLength(n + 1));
      for (final (i, a) in round.indexed) {
        for (final b in round.skip(i + 1)) {
          final gap = b.center - a.center;
          expect(
            gap.x.abs() > 100 || gap.y.abs() > 90,
            isTrue,
            reason: '$n $gap',
          );
        }
      }
    }
  });

  group('the parts of a drawing', () {
    test('are counted, through blocks and copies', () {
      final d = _drawing(
        [
          _block('A', _bracket()),
          // The same drawn again, and one with a hole elsewhere.
          _block('B', _bracket()),
          _block('C', _bracket(hole: 25)),
          CadBlock('PAIR', entities: [_insert('A'), _insert('C', x: 300)]),
        ],
        [
          _insert('A'),
          _insert('A', rotation: 1, columns: 2),
          _insert('B'),
          _insert('PAIR'),
          _insert('nothing'),
          const CadLine(_props, start: CadVec3.zero, end: CadVec3(1, 0)),
        ],
      );
      final (:parts, :leftOut) = lasercutParts(d, d.modelSpace);
      expect(parts.map((p) => p.quantity), [5, 1]);
      expect(leftOut, 0);
      expect(lasercutParts(d, [d.modelSpace.last]).parts, isEmpty);
    });

    test('are left alone where they are hidden or only seen', () {
      final d = _drawing(
        [
          _block('A', _bracket()),
          CadBlock(
            'VIEW',
            entities: [_insert('A')],
            source: PartSource(id: 'v', kind: 'view', data: const {}).encode(),
          ),
        ],
        [
          _insert('A', props: const CadEntityProps(layer: 'OFF')),
          _insert('VIEW'),
        ],
        layers: const [CadLayer('OFF', on: false)],
      );
      expect(lasercutParts(d, d.modelSpace).parts, isEmpty);
    });

    test('come out in millimetres, whatever they are drawn in', () {
      SheetMetalPart inches() => SheetMetalPart(
        outline: rectangleLoop(0, 0, 10, 4),
        thickness: 0.0625,
      );
      final inInches = _drawing(
        [_block('A', inches(), units: CadUnits.inches)],
        [_insert('A')],
        units: CadUnits.inches,
      );
      final inMm = _drawing(
        [_block('A', inches(), units: CadUnits.inches)],
        [_insert('A', scale: const CadVec3(25.4, 25.4, 25.4))],
      );
      for (final d in [inInches, inMm]) {
        final p = lasercutParts(d, d.modelSpace).parts.single;
        expect(p.width, closeTo(254, 1e-6));
        expect(p.thickness, closeTo(1.5875, 1e-6));
      }
    });

    test('are found in the solids of other programs', () {
      final plate = SolidFeature(
        kind: SolidKind.extrusion,
        sizes: const {SolidSize.height: 3},
        outline: rectangleLoop(0, 0, 80, 40),
        holes: [circleLoop(20, 20, 4)],
      );
      final flat = CadBlock(
        'ARROW',
        readSurfaces: () => const [
          CadSurface(
            _props,
            points: [CadVec3.zero, CadVec3(5, 1), CadVec3(5, -1)],
            faces: [
              [0, 1, 2],
            ],
          ),
        ],
      );
      final d = _drawing(
        [
          _solid('PLATE', plate),
          _solid(
            'BALL',
            const SolidFeature(
              kind: SolidKind.sphere,
              sizes: {SolidSize.radius: 10},
            ),
          ),
          _block('A', _bracket()),
          CadBlock('DESIGN', source: PartSource.solids([plate]).encode()),
          CadBlock(
            'BROKEN',
            source: const PartSource(
              id: 'x',
              kind: PartSource.sheetMetalKind,
              data: {},
            ).encode(),
          ),
          flat,
        ],
        [
          _insert('PLATE'),
          _insert('DESIGN', x: 100),
          _insert('BALL'),
          _insert('BROKEN'),
          _insert('ARROW'),
          _insert('A', scale: const CadVec3(1, 2, 1)),
        ],
      );
      final (:parts, :leftOut) = lasercutParts(d, d.modelSpace);
      final p = parts.single;
      expect(p.quantity, 2);
      expect([p.width, p.height, p.thickness].map((v) => v.round()), [
        80,
        40,
        3,
      ]);
      expect(p.holes, hasLength(1));
      // The ball, the broken and the stretched one.
      expect(leftOut, 3);
    });
  });

  test('a turned blank is the same, a flipped one is not', () {
    Loop turned(Loop l, double by, {bool flip = false}) {
      final c = math.cos(by), s = math.sin(by);
      final out = [
        for (final v in l)
          if ((flip ? -v.x : v.x, v.y) case (final x, final y))
            CadPolylineVertex(x * c - y * s, x * s + y * c, bulge: v.bulge),
      ];
      return flip ? reverseLoop(out) : out;
    }

    LasercutPart plate(double by, {bool flip = false, double hole = 10}) =>
        LasercutPart(
          SheetMetalPart(
            outline: turned(rectangleLoop(0, 0, 100, 50), by, flip: flip),
            thickness: 2,
            holes: [turned(circleLoop(hole, 10, 3), by, flip: flip)],
          ).flatPattern(),
        );
    final one = plate(0);
    expect(one.sameBlank(plate(math.pi)), isTrue);
    expect(one.sameBlank(plate(math.pi / 2)), isTrue);
    expect(one.sameBlank(plate(0, flip: true)), isFalse);
    expect(one.sameBlank(plate(0, hole: 12)), isFalse);
    expect(one.sameBlank(plate(0).copyWith(quantity: 3)), isTrue);
  });

  test('files are named after the drawing, thickness and material', () {
    expect(
      lasercutFileName('Bracket v2', 2, ''),
      'Bracket v2_Lasercut-2mm.dxf',
    );
    expect(
      lasercutFileName('Bracket v2', 1.6, ' 316 Stainless/Steel '),
      'Bracket v2_Lasercut-1.6mm 316 Stainless Steel.dxf',
    );
    expect(lasercutThickness(10), '10mm');
    expect(lasercutThickness(0.0625 * 25.4), '1.59mm');
  });
}
