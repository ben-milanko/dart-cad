import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_edit/src/affine.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps(layer: 'DIMS', color: CadIndexColor(3));

/// 100 by 20 apart, measured across, with the line at y = 50.
CadDimension across({String text = '', double? direction = 0}) {
  final d = newLinearDimension(
    p0,
    p1: CadVec3.zero,
    p2: const CadVec3(100, 20),
    at: const CadVec3(100, 50),
    direction: direction,
    textHeight: 2.5,
  )!;
  return d.copyWith(text: text).redrawn()!;
}

CadDimension of(
  CadDimensionKind kind,
  List<CadVec3> points, {
  CadVec3? textPosition,
  bool textMoved = false,
  Map<int, Object> style = const {},
  bool alongX = false,
}) => CadDimension(
  p0,
  kind: kind,
  points: points,
  textPosition: textPosition,
  textMoved: textMoved,
  alongX: alongX,
  style: across().style.withValues(style),
).redrawn()!;

CadMText textOf(CadDimension d) => d.picture.whereType<CadMText>().single;
String shown(CadEntity e) => textOf(e as CadDimension).text;

Matcher near(double x, double y) => predicate<CadVec3>(
  (p) => (p.x - x).abs() < 1e-6 && (p.y - y).abs() < 1e-6,
  'near ($x, $y)',
);

void main() {
  test('a new horizontal dimension', () {
    final d = across();
    final lines = d.picture.whereType<CadLine>().toList();
    expect(lines, hasLength(3));
    // Extension lines start a gap off the origins and pass the line.
    expect(lines[0].start.y, closeTo(0.5, 1e-9));
    expect(lines[0].end.y, closeTo(51.25, 1e-9));
    // The line runs between the arrowheads.
    expect(lines[2].start, near(2.5, 50));
    expect(lines[2].end, near(97.5, 50));
    expect(d.picture.whereType<CadSolid>(), hasLength(2));
    expect(shown(d), '100');
    expect(textOf(d).position, near(50, 51.875));
    expect(entityTypeName(d), 'Dimension');
  });

  test('nothing to measure', () {
    expect(
      newLinearDimension(
        p0,
        p1: CadVec3.zero,
        p2: CadVec3.zero,
        at: const CadVec3(0, 5),
        direction: null,
        textHeight: 1,
      ),
      isNull,
    );
  });

  group('the number follows the edit', () {
    test('scaled by 2, with text of the same size', () {
      final d = transformEntity(
        across(),
        CadTransforms.scale(0, 0, 2),
      ) as CadDimension;
      expect(shown(d), '200');
      expect(textOf(d).height, 2.5);
      expect(textOf(d).position, near(100, 101.875));
      expect(d.props, same(p0));
    });

    test('stretched at one end', () {
      final d =
          stretchEntity(across(), 90, 10, 110, 60, 25, 0)! as CadDimension;
      expect(shown(d), '125');
      expect(d.points, [
        CadVec3.zero,
        const CadVec3(125, 20),
        const CadVec3(125, 50),
      ]);
    });

    test('an aligned one keeps its line as far away', () {
      final d = newLinearDimension(
        p0,
        p1: CadVec3.zero,
        p2: const CadVec3(100, 0),
        at: const CadVec3(100, 10),
        direction: null,
        textHeight: 2.5,
      )!;
      final s = stretchEntity(d, 99, -1, 101, 1, -100, 50)! as CadDimension;
      expect(shown(s), '50');
      expect(s.points[1], near(0, 50));
      expect(s.points[2], near(-10, 50));
      expect(stretchEntity(d, 200, 200, 300, 300, 1, 1), isNull);
    });

    test('mirrored text still reads', () {
      for (final m in [
        CadTransforms.mirror(0, 0, 0, 1),
        CadTransforms.mirror(0, 0, 1, 0),
      ]) {
        final d = transformEntity(across(), m) as CadDimension;
        expect(shown(d), '100');
        expect(textOf(d).xAxis, near(1, 0));
        // Above its line, also upside down.
        expect(textOf(d).position.y - d.points[2].y, closeTo(1.875, 1e-6));
      }
    });

    test('turned, it measures along the turned direction', () {
      final d = transformEntity(
        across(),
        CadTransforms.rotate(0, 0, math.pi / 2),
      ) as CadDimension;
      expect(shown(d), '100');
      expect(d.angle, closeTo(math.pi / 2, 1e-9));
      expect(textOf(d).xAxis, near(0, 1));
    });

    test('moved, the picture is the same one', () {
      final marked = across().copyWith(
        picture: [
          CadPoint(p0, position: const CadVec3(1, 2)),
          ...across().picture,
        ],
      );
      final d =
          transformEntity(marked, CadTransforms.move(5, 6)) as CadDimension;
      expect((d.picture.first as CadPoint).position, const CadVec3(6, 8));
      expect(d.picture, hasLength(marked.picture.length));
      expect(d.points.first, const CadVec3(5, 6));
      expect(d.textPosition, near(55, 57.875));
    });

    test('stretched unevenly in a block', () {
      final d =
          transformAffine(across(), CadMatrix.scale(3, 1, 1))!.single
              as CadDimension;
      expect(shown(d), '300');
    });
  });

  test('typed text stays, with the measurement where it says so', () {
    final m = CadTransforms.scale(0, 0, 2);
    expect(shown(transformEntity(across(text: 'VARIES'), m)), 'VARIES');
    expect(shown(transformEntity(across(text: '<> TYP'), m)), '200 TYP');
    final none = transformEntity(across(text: ' '), m) as CadDimension;
    expect(none.picture.whereType<CadMText>(), isEmpty);
    expect(gripsOf(none), hasLength(3));
  });

  test('what cannot be drawn again keeps its picture, transformed', () {
    final line = CadLine(p0, start: CadVec3.zero, end: const CadVec3(1, 0));
    final d = CadDimension(
      p0,
      kind: CadDimensionKind.linear,
      points: const [],
      picture: [line],
    );
    final s = transformEntity(d, CadTransforms.scale(0, 0, 2)) as CadDimension;
    expect((s.picture.single as CadLine).end, const CadVec3(2, 0));
    expect(gripsOf(d), isEmpty);
  });

  group('grips', () {
    CadDimension drag(CadDimension d, int index, double x, double y) {
      final g = gripsOf(d).firstWhere((g) => g.index == index);
      return moveGrip(d, g, x, y) as CadDimension;
    }

    test('of a linear dimension', () {
      expect(gripsOf(across()), hasLength(4));
      expect(shown(drag(across(), 0, -10, 0)), '110');
      expect(drag(across(), 2, 0, 80).textPosition, near(50, 81.875));
      // The text takes the line along.
      final d = drag(across(), 3, 20, 61.875);
      expect(d.textMoved, isTrue);
      expect(d.points[2].y, closeTo(60, 1e-9));
      expect(textOf(d).position, near(20, 61.875));
      // Text that was placed keeps its place along the line.
      expect(drag(d, 2, 0, 70).textPosition, near(20, 71.875));
      final s = stretchEntity(d, -1, -1, 30, 70, -7, 0)! as CadDimension;
      expect(shown(s), '107');
      expect(textOf(s).position, near(13, 61.875));
    });

    test('text on its own, where the style allows it', () {
      final free = across().copyWith(
        style: across().style.withValues({CadDimVar.textMove: 2}),
      );
      expect(drag(free, 3, 20, 70).points[2].y, 50);
    });

    test('an end dragged onto the other changes nothing', () {
      final d = across(direction: null);
      expect(moveGrip(d, gripsOf(d)[1], 0, 0), same(d));
    });

    test('of a radius and a diameter turn them', () {
      final r = of(CadDimensionKind.radius, const [
        CadVec3.zero,
        CadVec3(10, 0),
      ]);
      final turned = drag(r, 1, 0, 25);
      expect(shown(turned), 'R10');
      expect(turned.points[1], near(0, 10));
      expect(drag(r, 1, 0, 0), same(r));
      final d = of(CadDimensionKind.diameter, const [
        CadVec3(-10, 0),
        CadVec3(10, 0),
      ]);
      final up = drag(d, 0, 0, 5);
      expect(up.points, [near(0, 10), near(0, -10)]);
      expect(shown(up), 'Ø20');
      // Moved with the circle, or not at all.
      final moved = stretchEntity(d, -1, -1, 1, 1, 5, 0)! as CadDimension;
      expect(moved.points[0], const CadVec3(-5, 0));
    });
  });

  test('scaled radius, angle and ordinate dimensions', () {
    final m = CadTransforms.scale(0, 0, 3);
    final r = of(CadDimensionKind.radius, const [CadVec3.zero, CadVec3(10, 0)]);
    expect(shown(transformEntity(r, m)), 'R30');
    final a = of(CadDimensionKind.angularPoints, const [
      CadVec3.zero,
      CadVec3(50, 0),
      CadVec3(0, 50),
      CadVec3(30, 30),
    ]);
    expect(shown(transformEntity(a, m)), '90°');
    final o = of(CadDimensionKind.ordinate, const [
      CadVec3.zero,
      CadVec3(12, 5),
      CadVec3(12, 20),
    ], alongX: true);
    expect(shown(o), '12');
    expect(shown(transformEntity(o, m)), '36');
    for (final e in [r, a, o]) {
      expect(
        shown(transformEntity(e, CadTransforms.mirror(0, 0, 0, 1))),
        shown(e),
      );
      expect(shown(transformEntity(e, CadTransforms.move(7, 7))), shown(e));
    }
  });

  test('exploded, the pieces take the properties of the dimension', () {
    final parts = explodeEntity(across(), CadDrawing())!;
    expect(parts, hasLength(6));
    expect({for (final p in parts) p.props.layer}, {'DIMS'});
    expect({for (final p in parts) p.props.color}, {const CadIndexColor(3)});
    expect(
      explodeEntity(across().copyWith(picture: const []), CadDrawing()),
      isNull,
    );
  });

  test('undo brings the old number back', () {
    final d = CadDrawing(modelSpace: [across()]);
    final s = CadEditSession(d);
    s.transform(d.modelSpace, [...d.modelSpace], CadTransforms.scale(0, 0, 2));
    expect(shown(d.modelSpace.single), '200');
    s.undo();
    expect(shown(d.modelSpace.single), '100');
    s.setProps(d.modelSpace, [...d.modelSpace], (p) => p.copyWith(layer: 'X'));
    expect(d.modelSpace.single.props.layer, 'X');
    expect(shown(d.modelSpace.single), '100');
  });

  test('layers of its picture are in use, and renamed', () {
    final d = CadDrawing(
      layers: {'Defpoints': const CadLayer('Defpoints')},
      modelSpace: [
        across().copyWith(
          picture: const [
            CadPoint(
              CadEntityProps(layer: 'Defpoints'),
              position: CadVec3.zero,
            ),
          ],
        ),
      ],
    );
    final s = CadEditSession(d);
    expect(s.layersInUse(), {'DIMS', 'DEFPOINTS'});
    s.renameLayer('Defpoints', 'Points');
    CadEntity part() => (d.modelSpace.single as CadDimension).picture.single;
    expect(part().props.layer, 'Points');
    s.undo();
    expect(part().props.layer, 'Defpoints');
    final before = d.modelSpace.single;
    expect(withLayerRenamed(before, 'Other', 'X'), same(before));
  });

  test('pasted with its style, text style and arrowheads', () {
    final style = const CadDimStyle('Site', {
      CadDimVar.textStyle: 'Notes',
      CadDimVar.block: 'Tick',
      CadDimVar.textHeight: 2.0,
    });
    final source = CadDrawing(
      dimStyles: {'Site': style},
      textStyles: {'Notes': const CadTextStyle('Notes', font: 'arial.ttf')},
      blocks: {'Tick': CadBlock('Tick')},
      modelSpace: [across().copyWith(style: style).redrawn()!],
    );
    final target = CadDrawing();
    final (es, define) = CadClipboard(
      source,
      source.modelSpace,
    ).pasteInto(target);
    final s = CadEditSession(target)
      ..change(target.modelSpace, add: es, define: define);
    expect(target.dimStyle('SITE')!.textHeight, 2);
    expect(target.dimStyle('Other'), isNull);
    expect(target.textStyles.keys, ['Notes']);
    expect(target.blocks.keys, ['Tick']);
    s.undo();
    expect(target.dimStyles, isEmpty);
  });

  test('in a referenced drawing, every name it uses is the reference\'s', () {
    final site = CadDrawing(
      layers: {'DIMS': const CadLayer('DIMS')},
      textStyles: {'Notes': const CadTextStyle('Notes')},
      blocks: {'Tick': CadBlock('Tick')},
      modelSpace: [
        across()
            .copyWith(
              style: const CadDimStyle('Site', {
                CadDimVar.textStyle: 'Notes',
                CadDimVar.block: 'Tick',
                CadDimVar.block1: '',
              }),
            )
            .redrawn()!,
      ],
    );
    final host = CadDrawing(
      blocks: {'S': CadBlock('S', isXref: true, xrefPath: 's.dwg')},
    );
    attachXrefs(host, (_) => site);
    final d = host.block('S')!.entities.single as CadDimension;
    expect(d.props.layer, 'S|DIMS');
    expect(d.style.name, 'S|Site');
    expect(d.style.textStyle, 'S|Notes');
    expect(d.style.arrowBlock(second: false), 'S|Tick');
    expect(textOf(d).style, 'S|Notes');
    expect(d.picture.whereType<CadInsert>().first.block, 'S|Tick');
  });

  test('object snaps on the points and the lines', () {
    final d = CadDrawing(modelSpace: [across()]);
    final list = CadDisplayListBuilder(d).buildModel();
    final snap = CadOsnap(CadPickIndex(list));
    expect(snap.find(0.1, 0.1, 1)!.x, 0);
    expect(snap.find(50, 50.2, 0.5)!.mode, CadOsnapMode.midpoint);
  });
}
