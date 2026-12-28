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

  group('styles', () {
    const site = CadDimStyle('Site', {
      CadDimVar.textHeight: 2.5,
      CadDimVar.arrowSize: 2.5,
      CadDimVar.decimals: 1,
    });
    CadDimension on(
      CadDimStyle style, {
      CadVec3 to = const CadVec3(10.26, 0),
    }) => newLinearDimension(
      p0,
      p1: CadVec3.zero,
      p2: to,
      at: const CadVec3(0, 5),
      direction: 0,
      style: style,
    )!;
    double height(CadEntity e) =>
        (e as CadDimension).picture.whereType<CadMText>().single.height;

    test('a new dimension has the sizes of its style, or fits the text', () {
      final d = on(site);
      expect(d.style, same(site));
      expect(shown(d), '10.3');
      expect(height(d), 2.5);
      final sized = sizedDimStyle(site, 7);
      expect(sized.name, 'Site');
      expect((sized.textHeight, sized.arrowSize), (7, 7));
      expect(sized.differencesFrom(sized), isEmpty);
      expect(sized.differencesFrom(site)[CadDimVar.textHeight], 7);
    });

    test('an edited style redraws what uses it, and undoes in one step', () {
      final own = site.withValues({CadDimVar.post: '<> mm'});
      final other = on(const CadDimStyle('Other', {CadDimVar.decimals: 0}));
      final d = CadDrawing(
        dimStyles: {'Site': site},
        blocks: {
          'B': CadBlock('B', entities: [on(site)]),
        },
        modelSpace: [on(site), on(own), other],
      );
      final before = [...d.modelSpace];
      final s = CadEditSession(d);
      s.setDimStyles([
        site.withValues({CadDimVar.decimals: 2, CadDimVar.textHeight: 4.0}),
      ]);
      expect(d.dimStyles.keys, ['Site']);
      expect(d.dimStyle('site')!.textHeight, 4);
      expect(shown(d.modelSpace[0]), '10.26');
      expect(height(d.modelSpace[0]), 4);
      expect(originalEntity(d.modelSpace[0]), same(originalEntity(before[0])));
      // Its own setting stays.
      expect(shown(d.modelSpace[1]), '10.26 mm');
      expect(d.modelSpace[2], same(other));
      expect(shown(d.blocks['B']!.entities.single), '10.26');

      expect(s.undo(), isNotNull);
      expect(d.dimStyle('Site'), same(site));
      for (final (i, e) in before.indexed) {
        expect(d.modelSpace[i], same(e));
      }
      expect(shown(d.blocks['B']!.entities.single), '10.3');
      expect(s.redo(), isNotNull);
      expect(shown(d.modelSpace[0]), '10.26');
      expect(shown(d.blocks['B']!.entities.single), '10.26');
    });

    test('a new style is added, and one never defined is taken up', () {
      final d = CadDrawing(modelSpace: [on(site)]);
      final s = CadEditSession(d)..setDimStyles(const []);
      expect(s.canUndo, isFalse);
      s.setDimStyles([const CadDimStyle('New')]);
      expect(d.dimStyles.keys, ['New']);
      s.setDimStyles([
        const CadDimStyle('SITE', {CadDimVar.decimals: 3}),
      ]);
      // All it had counts as its own.
      expect(shown(d.modelSpace.single), '10.3');
      s
        ..undo()
        ..undo();
      expect(d.dimStyles, isEmpty);
    });

    test('put in another style, a dimension takes its sizes', () {
      const big = CadDimStyle('Big', {
        CadDimVar.textHeight: 5.0,
        CadDimVar.decimals: 0,
      });
      final d = restyleDimension(on(site), big);
      expect((shown(d), height(d)), ('10', 5.0));
      // Of the same height, or a height for its layout: what it has.
      final seen = on(site).copyWith(
        picture: [
          for (final e in on(site).picture)
            e is CadMText
                ? CadMText(p0, text: e.text, position: e.position, height: 9)
                : e,
        ],
      );
      expect(height(restyleDimension(seen, site)), 9);
      expect(height(restyleDimension(seen, big)), 5);
      // What can't be drawn again keeps its picture.
      final broken = seen.copyWith(points: const []);
      final kept = restyleDimension(broken, big);
      expect(kept.style, same(big));
      expect(kept.picture, broken.picture);
    });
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

  group('new ones', () {
    test('radius and diameter, with the text where it was put', () {
      CadDimension? make(CadVec3 at, {bool diameter = false}) =>
          newRadialDimension(
            p0,
            center: const CadVec3(10, 10),
            radius: 20,
            at: at,
            diameter: diameter,
            textHeight: 2.5,
          );
      final r = make(const CadVec3(50, 10))!;
      expect((shown(r), r.points.last), ('R20', const CadVec3(30, 10)));
      expect(textOf(r).position.x, closeTo(50, 1e-6));
      final d = make(const CadVec3(10, 15), diameter: true)!;
      expect(shown(d), 'Ø40');
      expect(d.points, [near(10, -10), near(10, 30)]);
      expect(make(const CadVec3(10, 10)), isNull);
    });

    test('an angle between two lines or from a vertex', () {
      final lines = newAngularDimension(
        p0,
        sides: const [
          CadVec3(10, 0),
          CadVec3(50, 0),
          CadVec3(0, 10),
          CadVec3(0, 50),
        ],
        at: const CadVec3(20, 20),
        textHeight: 2.5,
      )!;
      expect(shown(lines), '90°');
      final vertex = newAngularDimension(
        p0,
        sides: const [CadVec3.zero, CadVec3(50, 0), CadVec3(50, 50)],
        at: const CadVec3(-20, 0),
        textHeight: 2.5,
      )!;
      expect(shown(vertex), '315°');
      expect(
        newAngularDimension(
          p0,
          sides: const [
            CadVec3.zero,
            CadVec3(5, 0),
            CadVec3(0, 1),
            CadVec3(5, 1),
          ],
          at: const CadVec3(2, 3),
          textHeight: 1,
        ),
        isNull,
      );
    });

    test('ordinates by where the leader goes', () {
      CadDimension make(CadVec3 end, {bool? alongX}) => newOrdinateDimension(
        p0,
        datum: CadVec3.zero,
        feature: const CadVec3(12, 34),
        end: end,
        alongX: alongX,
        textHeight: 2.5,
      )!;
      expect(shown(make(const CadVec3(13, 60))), '12');
      expect(shown(make(const CadVec3(40, 36))), '34');
      expect(shown(make(const CadVec3(40, 36), alongX: true)), '12');
    });
  });

  group('the next one', () {
    CadDimension next(
      CadDimension d,
      CadVec3 to, {
      bool baseline = false,
      bool fromFirst = false,
    }) => nextDimension(d, to, baseline: baseline, fromFirst: fromFirst)!;

    test('continues a linear one on the same line', () {
      final d = across(text: 'typed');
      final n = next(d, const CadVec3(130, 7));
      expect(shown(n), '30');
      expect(n.text, '');
      expect(n.points, [d.points[1], const CadVec3(130, 7), d.points[2]]);
      expect(textOf(n).height, 2.5);
      final back = next(d, const CadVec3(-40, 0), fromFirst: true);
      expect((shown(back), back.points.first), ('40', CadVec3.zero));
    });

    test('measures from the same start, a step further out', () {
      final n = next(across(), const CadVec3(130, 7), baseline: true);
      expect(shown(n), '130');
      expect(n.points.last, near(100, 53.75));
      final below = newLinearDimension(
        p0,
        p1: CadVec3.zero,
        p2: const CadVec3(100, 0),
        at: const CadVec3(100, -20),
        direction: 0,
        textHeight: 2.5,
      )!;
      final b = next(
        below,
        const CadVec3(-10, 0),
        baseline: true,
        fromFirst: true,
      );
      expect(shown(b), '110');
      expect(b.points.last, near(100, -23.75));
    });

    test('carries on along an aligned one', () {
      final d = across(direction: null);
      final n = next(d, const CadVec3(200, 40));
      expect(n.kind, CadDimensionKind.linear);
      expect(n.measurement, closeTo(d.measurement!, 1e-9));
      expect(n.angle, closeTo(math.atan2(20, 100), 1e-9));
    });

    test('goes round from an angle', () {
      for (final (first, second, to, on, base) in const [
        // Either way round, on past the second side.
        (CadVec3(50, 0), CadVec3(50, 50), CadVec3(0, 50), 45, 90),
        (CadVec3(0, 50), CadVec3(50, 50), CadVec3(50, 0), 45, 90),
        // Back over the first one.
        (CadVec3(50, 0), CadVec3(0, 50), CadVec3(50, 50), 45, 45),
      ]) {
        final d = of(CadDimensionKind.angularPoints, [
          CadVec3.zero,
          first,
          second,
          (first + second) * 0.3,
        ]);
        final n = next(d, to);
        expect(shown(n), '$on°');
        expect(n.points[1], second);
        expect(n.corner!.radius, closeTo(d.corner!.radius, 1e-9));
        final b = next(d, to, baseline: true);
        expect((shown(b), b.points[1]), ('$base°', first));
        expect(b.corner!.radius, closeTo(d.corner!.radius + 3.75, 1e-9));
        expect(next(d, to, fromFirst: true).points[1], first);
      }
      final lines = of(CadDimensionKind.angularLines, const [
        CadVec3.zero,
        CadVec3(50, 0),
        CadVec3.zero,
        CadVec3(50, 50),
        CadVec3(30, 10),
      ]);
      expect(shown(next(lines, const CadVec3(-50, 50))), '90°');
      expect(nextDimension(lines, CadVec3.zero, baseline: false), isNull);
      // The arc is in the corner across from the lines' ends.
      final across = of(CadDimensionKind.angularLines, const [
        CadVec3.zero,
        CadVec3(50, 0),
        CadVec3.zero,
        CadVec3(50, 50),
        CadVec3(-30, -10),
      ]);
      expect(shown(next(across, const CadVec3(0, -50))), '45°');
    });

    test('lines up ordinates', () {
      final d = of(CadDimensionKind.ordinate, const [
        CadVec3.zero,
        CadVec3(5, 7),
        CadVec3(6, 40),
      ], alongX: true);
      final n = next(d, const CadVec3(15, 9));
      expect(shown(n), '15');
      expect(n.points, [CadVec3.zero, const CadVec3(15, 9), near(15, 40)]);
      final y = of(CadDimensionKind.ordinate, const [
        CadVec3.zero,
        CadVec3(5, 7),
        CadVec3(40, 7),
      ]);
      expect(next(y, const CadVec3(9, 20)).points.last, near(40, 20));
    });

    test('not from a radius', () {
      final d = of(CadDimensionKind.radius, const [
        CadVec3.zero,
        CadVec3(9, 0),
      ]);
      expect(canContinueDimension(d), isFalse);
      expect(nextDimension(d, const CadVec3(1, 1), baseline: true), isNull);
    });

    test('knows which end is nearer', () {
      final d = across();
      expect(nearFirstExtension(d, const CadVec3(10, 40)), isTrue);
      expect(nearFirstExtension(d, const CadVec3(90, 40)), isFalse);
      final a = of(CadDimensionKind.angularPoints, const [
        CadVec3.zero,
        CadVec3(50, 0),
        CadVec3(0, 50),
        CadVec3(20, 20),
      ]);
      expect(nearFirstExtension(a, const CadVec3(30, 2)), isTrue);
      expect(nearFirstExtension(a, const CadVec3(2, 30)), isFalse);
      final o = of(CadDimensionKind.ordinate, const [
        CadVec3.zero,
        CadVec3(5, 7),
        CadVec3(40, 7),
      ]);
      expect(nearFirstExtension(o, CadVec3.zero), isFalse);
    });
  });

  test('the curve under a pick', () {
    const v = CadPolylineVertex.new;
    final e = CadPolyline(
      p0,
      vertices: [v(0, 0), v(10, 0, bulge: 1), v(10, 10)],
    );
    expect(curveAt(e, (4, 1)), isA<CadSegment>());
    expect(curveAt(e, (15, 5)), isA<CadArcCurve>());
    expect(curveAt(e, (10, 10)), isA<CadArcCurve>());
    expect(
      curveAt(const CadCircle(p0, center: CadVec3.zero, radius: 1), (9, 9)),
      isA<CadArcCurve>(),
    );
    expect(curveAt(const CadPoint(p0, position: CadVec3.zero), (0, 0)), isNull);
  });
}
