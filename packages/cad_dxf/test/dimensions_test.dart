import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'snippet.dart';

const _props = CadEntityProps(layer: 'DIMS');
const _style = CadDimStyle('Site', {
  CadDimVar.post: '<> mm',
  CadDimVar.scale: 1.0,
  CadDimVar.arrowSize: 2.5,
  CadDimVar.textHeight: 2.5,
  CadDimVar.gap: 0.6,
  CadDimVar.textAbove: 1,
  CadDimVar.decimals: 1,
  CadDimVar.textColor: CadIndexColor(1),
  CadDimVar.textStyle: 'Notes',
  CadDimVar.block: 'Tick',
});

const _points = {
  CadDimensionKind.linear: [CadVec3(0, 0), CadVec3(100, 20), CadVec3(100, 50)],
  CadDimensionKind.aligned: [CadVec3(0, 0), CadVec3(30, 40), CadVec3(20, 50)],
  CadDimensionKind.angularLines: [
    CadVec3(10, 0),
    CadVec3(50, 0),
    CadVec3(0, 10),
    CadVec3(0, 50),
    CadVec3(30, 30),
  ],
  CadDimensionKind.diameter: [CadVec3(-20, 0), CadVec3(20, 0)],
  CadDimensionKind.radius: [CadVec3(1, 1), CadVec3(1, 21)],
  CadDimensionKind.angularPoints: [
    CadVec3(0, 0),
    CadVec3(50, 0),
    CadVec3(0, 50),
    CadVec3(30, 30),
  ],
  CadDimensionKind.ordinate: [CadVec3(0, 0), CadVec3(5, 7), CadVec3(5, 30)],
};

CadDrawing _drawing(List<CadEntity> entities) => CadDrawing(
  dimStyles: {'Site': _style},
  textStyles: {'Notes': const CadTextStyle('Notes', font: 'arial.ttf')},
  blocks: {'Tick': CadBlock('Tick')},
  modelSpace: entities,
);

Matcher _near(CadVec3 p) =>
    predicate<CadVec3>((q) => (q - p).length < 1e-9, 'near $p');

void main() {
  test('every kind is saved as a dimension and comes back', () {
    final before = [
      for (final MapEntry(key: kind, value: points) in _points.entries)
        CadDimension(
          _props,
          kind: kind,
          points: points,
          angle: kind == CadDimensionKind.linear ? math.pi / 6 : 0,
          oblique: kind == CadDimensionKind.linear ? 1.5 : 0,
          alongX: kind == CadDimensionKind.ordinate,
          leaderLength: kind == CadDimensionKind.radius ? 7 : 0,
          text: kind == CadDimensionKind.aligned ? r'A <>\PB' : '',
          textRotation: kind == CadDimensionKind.aligned ? 0.5 : 0,
          horizontal: kind == CadDimensionKind.aligned ? 0.25 : 0,
          textMoved: kind == CadDimensionKind.radius,
          textPosition: const CadVec3(3, 4),
          style: _style,
        ).redrawn()!,
    ];
    final text = writeDxf(_drawing(before));
    expect('\nDIMENSION\n'.allMatches(text), hasLength(7));
    final d = readDxf(encodeDxf(_drawing(before)));
    expect([d.omitted, d.simplified, d.diagnostics], everyElement(isEmpty));
    expect(d.blocks.keys.where((k) => k.startsWith('*D')), isEmpty);
    final after = d.modelSpace.cast<CadDimension>();
    expect(after, hasLength(7));
    for (final (i, a) in after.indexed) {
      final b = before[i];
      expect(a.kind, b.kind);
      expect(a.points, [for (final p in b.points) _near(p)]);
      expect(a.angle, closeTo(b.angle, 1e-9));
      expect(a.oblique, closeTo(b.oblique, 1e-9));
      expect(a.textRotation, closeTo(b.textRotation, 1e-9));
      expect(a.horizontal, closeTo(b.horizontal, 1e-9));
      expect(
        (a.text, a.textMoved, a.alongX, a.leaderLength, a.label),
        (b.text, b.textMoved, b.alongX, b.leaderLength, b.label),
      );
      expect(a.textPosition, _near(b.textPosition!));
      expect(a.style.name, 'Site');
      expect(a.style.values, _style.values);
      expect(a.props.layer, 'DIMS');
      expect(a.picture, hasLength(b.picture.length));
    }
  });

  test('only what differs from the style is written with the dimension', () {
    CadDimension own(Map<int, Object> values) => CadDimension(
      _props,
      kind: CadDimensionKind.aligned,
      points: _points[CadDimensionKind.aligned]!,
      style: _style.withValues(values),
    ).redrawn()!;
    expect(writeDxf(_drawing([own(const {})])), isNot(contains('DSTYLE')));
    final changed = own({
      CadDimVar.post: '<> cm',
      CadDimVar.arrowSize: 4.0,
      CadDimVar.decimals: 3,
      CadDimVar.textColor: CadColor.byLayer,
      CadDimVar.textStyle: 'Standard',
      CadDimVar.block: '',
    });
    final text = writeDxf(_drawing([changed]));
    expect(text, contains('1070\n41\n1040\n4.0\n'));
    expect(text, isNot(contains('1070\n140\n')));
    final back = readDxf(encodeDxf(_drawing([changed])));
    final style = (back.modelSpace.single as CadDimension).style;
    expect(style.values, changed.style.values);
    expect(back.dimStyle('Site')!.values, _style.values);
  });

  test('a dimension brings its style when the drawing lacks it', () {
    final e = CadDimension(
      _props,
      kind: CadDimensionKind.aligned,
      points: _points[CadDimensionKind.aligned]!,
      style: const CadDimStyle('Mine', {CadDimVar.textHeight: 9.0}),
    ).redrawn()!;
    // Another of that name that doesn't set the height.
    final plain = e.copyWith(style: const CadDimStyle('Mine')).redrawn()!;
    final d = readDxf(encodeDxf(CadDrawing(modelSpace: [e, plain])));
    expect(d.dimStyle('mine')!.textHeight, 9);
    expect(
      [for (final x in d.modelSpace) (x as CadDimension).style.textHeight],
      [9, 0.18],
    );
  });

  test('in a tilted plane', () {
    const n = CadVec3(0, 0, -1);
    final e = CadDimension(
      _props,
      kind: CadDimensionKind.linear,
      points: const [CadVec3(0, 0), CadVec3(-10, 0), CadVec3(-10, 5)],
      normal: n,
      style: _style,
    ).redrawn()!;
    expect(e.label, '10.0 mm');
    final back =
        readDxf(encodeDxf(_drawing([e]))).modelSpace.single as CadDimension;
    expect(back.normal, n);
    expect(back.points, e.points);
    expect(back.textPosition, _near(e.textPosition!));
  });

  test('a file without the picture is drawn from its points', () {
    final d = readDxf(
      entitiesDxf('''
0 DIMENSION
8 0
10 10
20 5
13 0
23 0
14 10
24 0
70 1
'''),
    );
    final e = d.modelSpace.single as CadDimension;
    expect(e.label, '10.0000');
    expect(e.picture, isNotEmpty);
  });

  test('files from before R2000 say fractions with one number', () {
    for (final (stored, unit) in [(2, 2), (6, 4), (7, 5), (8, 6)]) {
      final d = readDxf(
        dxf('''
0 SECTION
2 TABLES
0 TABLE
2 DIMSTYLE
0 DIMSTYLE
2 Old
270 $stored
41 x
0 ENDTAB
0 ENDSEC
'''),
      );
      expect(d.dimStyle('Old')!.integer(CadDimVar.lengthUnit), unit);
      expect(d.dimStyle('Old')!.arrowSize, 0.18);
    }
  });

  test('a block something else inserts stays', () {
    final body = '''
0 SECTION
2 BLOCKS
0 BLOCK
2 *D7
0 LINE
10 0
20 0
11 5
21 0
0 ENDBLK
0 ENDSEC
0 SECTION
2 ENTITIES
0 DIMENSION
2 *D7
0 INSERT
2 *D7
0 ENDSEC
''';
    final d = readDxf(dxf(body));
    expect(d.block('*D7'), isNotNull);
    expect((d.modelSpace.first as CadDimension).picture, hasLength(1));
    // Its number is taken when dimensions get their blocks on saving.
    final back = readDxf(encodeDxf(d));
    expect(back.block('*D7')!.entities, hasLength(1));
    expect(back.modelSpace, hasLength(2));
  });
}
