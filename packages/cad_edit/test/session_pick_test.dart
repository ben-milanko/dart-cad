import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

CadLine line(
  double x0,
  double y0,
  double x1,
  double y1, [
  String layer = '0',
]) => CadLine(
  p0.copyWith(layer: layer),
  start: CadVec3(x0, y0),
  end: CadVec3(x1, y1),
);

void main() {
  group('CadEditSession', () {
    late CadDrawing d;
    late CadEditSession s;
    late List<CadEntity> ms;
    late CadLine a, b, c;
    var changes = 0;

    setUp(() {
      a = line(0, 0, 1, 0);
      b = line(0, 1, 1, 1);
      c = line(0, 2, 1, 2);
      d = CadDrawing(modelSpace: [a, b, c]);
      s = CadEditSession(d)..addListener(() => changes++);
      ms = s.entitiesOf(null);
      changes = 0;
    });

    test('replace keeps draw order; undo and redo restore it', () {
      final n = s.transform(ms, [b], CadTransforms.move(5, 0)).single;
      expect(ms, [a, n, c]);
      expect(s.dirty, isTrue);
      expect(s.undoLabel, 'Move');
      expect(s.undo(), isTrue);
      expect(ms, [a, b, c]);
      expect(s.dirty, isFalse);
      expect(s.redoLabel, 'Move');
      expect(s.redo(), isTrue);
      expect(ms, [a, n, c]);
      expect(changes, 3);
      expect(s.redo(), isFalse);
    });

    test('mixed remove, replace and add in one step', () {
      final a2 = line(9, 9, 8, 8);
      final e = line(5, 5, 6, 6);
      s.change(ms, remove: [b], replace: {c: a2}, add: [e], label: 'Mix');
      expect(ms, [a, a2, e]);
      s.undo();
      expect(ms, [a, b, c]);
      s.redo();
      expect(ms, [a, a2, e]);
    });

    test('adding behind something', () {
      final d = line(1, 1, 2, 2), e = line(5, 5, 6, 6);
      final b2 = line(9, 9, 8, 8);
      s.change(ms, remove: [a], replace: {b: b2}, add: [d, e], behind: [c, b]);
      expect(ms, [d, e, b2, c]);
      s.undo();
      expect(ms, [a, b, c]);
      s.redo();
      expect(ms, [d, e, b2, c]);
      // What isn't there has nothing behind it.
      s.change(ms, add: [a], behind: [b]);
      expect(ms, [d, e, b2, c, a]);
    });

    test('removing first and last, undone in any order', () {
      s.change(ms, remove: [a, c]);
      expect(ms, [b]);
      s.change(ms, add: [a]);
      expect(ms, [b, a]);
      s.undo();
      s.undo();
      expect(ms, [a, b, c]);
      expect(s.canUndo, isFalse);
      expect(s.undo(), isFalse);
    });

    test('copy adds transformed copies and a new edit clears redo', () {
      final copies = s.transform(
        ms,
        [a, c],
        CadTransforms.move(0, 10),
        copy: true,
      );
      expect(ms, [a, b, c, ...copies]);
      expect((copies.first as CadLine).start.y, 10);
      s.undo();
      expect(s.canRedo, isTrue);
      s.setProps(ms, [a], (p) => p.copyWith(layer: 'L'));
      expect(s.canRedo, isFalse);
      expect(ms.first.props.layer, 'L');
    });

    test('large mixed steps match editing one entity at a time', () {
      final random = math.Random(7);
      for (var round = 0; round < 40; round++) {
        final size = random.nextInt(60), extra = random.nextInt(5);
        final list = <CadEntity>[
          for (var i = 0; i < size; i++) line(i * 1.0, 0, 1, 1),
        ];
        final before = [...list];
        final remove = <CadEntity>[], add = <CadEntity>[];
        final replace = Map<CadEntity, CadEntity>.identity();
        final want = <CadEntity>[];
        for (final e in before) {
          switch (random.nextInt(3)) {
            case 0:
              remove.add(e);
            case 1:
              want.add(replace[e] = line(0, 0, 2, 2));
            default:
              want.add(e);
          }
        }
        for (var i = 0; i < extra; i++) {
          add.add(line(3, 3, 4, 4));
        }
        want.addAll(add);
        final session = CadEditSession(CadDrawing(modelSpace: list));
        final space = session.entitiesOf(null);
        session.change(space, remove: remove, replace: replace, add: add);
        void check(List<CadEntity> expected) {
          expect(space, hasLength(expected.length));
          for (var i = 0; i < expected.length; i++) {
            expect(space[i], same(expected[i]));
          }
        }

        check(want);
        if (!session.canUndo) continue;
        session.undo();
        check(before);
        session.redo();
        check(want);
      }
    });

    test('no-op changes are not recorded', () {
      s.change(ms);
      expect(s.canUndo, isFalse);
      expect(changes, 0);
    });

    test('markSaved tracks dirty across undo', () {
      s.change(ms, remove: [a]);
      s.markSaved();
      expect(s.dirty, isFalse);
      s.undo();
      expect(s.dirty, isTrue);
      s.redo();
      expect(s.dirty, isFalse);
    });

    test('an edit after undoing past the save is dirty', () {
      s.change(ms, remove: [a]);
      s.markSaved();
      s.undo();
      s.change(ms, remove: [b]);
      expect(s.dirty, isTrue);
      // The saved state is gone from the history, so nothing gets back to it.
      s.undo();
      expect(s.dirty, isTrue);
      s.redo();
      expect(s.dirty, isTrue);
      s.markSaved();
      expect(s.dirty, isFalse);
    });

    test('dirty survives the undo limit', () {
      final s = CadEditSession(d, maxUndo: 1);
      s.change(ms, remove: [a]);
      s.markSaved();
      s.change(ms, remove: [b]);
      s.change(ms, remove: [c]);
      s.undo();
      expect(s.canUndo, isFalse);
      expect(s.dirty, isTrue);
    });

    test('putLayer is undoable and lookups see it', () {
      s.putLayer(const CadLayer('Walls', color: CadIndexColor(1)));
      expect(d.layer('WALLS')?.name, 'Walls');
      s.putLayer(const CadLayer('Walls', color: CadIndexColor(2)));
      expect(d.layer('walls')?.color, const CadIndexColor(2));
      s.undo();
      expect(d.layer('walls')?.color, const CadIndexColor(1));
      s.undo();
      expect(d.layer('walls'), isNull);
    });

    test('layout spaces edit their block', () {
      final blk = CadBlock('*Paper_Space', entities: [a]);
      final d2 = CadDrawing(
        blocks: {'*Paper_Space': blk},
        layouts: [const CadLayout('Layout1', block: '*Paper_Space')],
      );
      final s2 = CadEditSession(d2);
      final list = s2.entitiesOf(d2.layouts.first);
      s2.change(list, remove: [a]);
      expect(blk.entities, isEmpty);
      expect(
        () => s2.entitiesOf(const CadLayout('x', block: 'missing')),
        throwsStateError,
      );
    });

    test('edits reach what stands in for a text in a view', () {
      CadText text(double x, double height, {CadVec3? align}) => CadText(
        const CadEntityProps(),
        text: 'T',
        position: CadVec3(x, 0),
        height: height,
        alignPoint: align,
      );
      final note = text(10, 2), large = text(15, 4);
      final model = <CadEntity>[a, note];
      final view = CadBlock(
        'view',
        entities: [a, large],
        viewOf: 'model',
        standIns: Map.identity()..[note] = large,
      );
      final s2 = CadEditSession(
        CadDrawing(
          modelSpace: model,
          blocks: {
            'model': CadBlock('model', entities: model),
            'view': view,
          },
        ),
      );
      CadText seen() => view.entities.last as CadText;

      // As far from the text, and as much larger, as it was.
      final moved = text(20, 3, align: const CadVec3(21, 1));
      s2.change(model, replace: {note: moved});
      expect(seen().position, const CadVec3(25, 0));
      expect(seen().alignPoint, const CadVec3(26, 1));
      expect(seen().height, 6);
      final again = text(30, 1);
      s2.change(model, replace: {moved: again});
      expect(seen().position, const CadVec3(35, 0));
      expect(seen().height, 2);
      s2.change(model, remove: [again]);
      expect(view.entities, [same(a)]);
      while (s2.undo()) {}
      expect(view.entities, [same(a), same(large)]);
      // Something else in its place is shown as it is.
      s2.change(model, replace: {note: b});
      expect(view.entities, [same(a), same(b)]);
    });

    test('edits reach views of the space, less their hidden layers', () {
      final frame = line(0, 3, 1, 3, 'FRAME');
      final model = <CadEntity>[a, frame, b];
      final view = CadBlock(
        'view',
        entities: [a, b],
        viewOf: 'model',
        hiddenLayers: {'Frame'},
      );
      final d2 = CadDrawing(
        modelSpace: model,
        blocks: {
          'model': CadBlock('model', entities: model),
          'view': view,
          'other': CadBlock('other', entities: [a], viewOf: 'missing'),
        },
      );
      final s2 = CadEditSession(d2);
      final a2 = line(5, 0, 6, 0);
      s2.change(
        model,
        replace: {a: a2},
        remove: [b],
        add: [c, line(0, 4, 1, 4, 'Frame')],
      );
      expect(model, hasLength(4));
      expect(view.entities, [same(a2), same(c)]);

      // Onto a hidden layer, and off one.
      final hidden = line(5, 0, 6, 0, 'Frame'), shown = line(0, 3, 1, 3);
      s2.change(model, replace: {a2: hidden, frame: shown});
      expect(view.entities, [same(c), same(shown)]);
      // Nothing the view shows.
      s2.change(model, remove: [hidden]);
      expect(view.entities, [same(c), same(shown)]);

      while (s2.undo()) {}
      expect(model, [same(a), same(frame), same(b)]);
      expect(view.entities, [same(a), same(b)]);
      while (s2.redo()) {}
      expect(view.entities, [same(c), same(shown)]);
      expect(d2.block('other')!.entities, [same(a)]);
    });

    test('undo history is capped', () {
      final s3 = CadEditSession(d, maxUndo: 2);
      for (var i = 0; i < 4; i++) {
        s3.change(ms, add: [line(0, 0, i + 1, 0)]);
      }
      expect(s3.undo(), isTrue);
      expect(s3.undo(), isTrue);
      expect(s3.undo(), isFalse);
    });
  });

  group('CadPickIndex', () {
    final l1 = line(0, 0, 10, 0, 'A');
    final l2 = line(0, 5, 10, 5, 'B');
    final circle = CadCircle(p0, center: const CadVec3(20, 0), radius: 2);
    final fill = CadHatch(
      p0,
      solid: true,
      loops: const [
        [
          CadPolylineVertex(30, 0),
          CadPolylineVertex(40, 0),
          CadPolylineVertex(40, 10),
          CadPolylineVertex(30, 10),
        ],
      ],
    );
    final text = CadText(
      p0,
      text: 'Hello',
      position: const CadVec3(0, 20),
      height: 2,
    );
    final ins = CadInsert(p0, block: 'B', position: const CadVec3(50, 0));
    final d = CadDrawing(
      modelSpace: [l1, l2, circle, fill, text, ins],
      blocks: {
        'B': CadBlock('B', entities: [line(0, 0, 0, 5)]),
      },
    );
    final pick = CadPickIndex(CadDisplayListBuilder(d).buildModel());

    test('picks the nearest entity within tolerance', () {
      expect(pick.length, 6);
      expect(pick.pick(5, 0.3, 1), same(l1));
      expect(pick.pick(5, 4.5, 1), same(l2));
      expect(pick.pick(5, 2.5, 1), isNull);
      expect(pick.pick(22.1, 0, 0.5), same(circle));
      expect(pick.pick(20, 0, 0.5), isNull, reason: 'circle centre is empty');
      expect(pick.pick(35, 5, 0.1), same(fill), reason: 'inside a fill');
      expect(pick.pick(1, 21, 0.1), same(text));
      expect(pick.pick(50.2, 2, 0.5), same(ins), reason: 'block content');
      expect(pick.pick(1000, 1000, 1), isNull);
    });

    test('layer filter', () {
      expect(pick.pick(5, 0.3, 1, include: (l) => l != 'A'), isNull);
    });

    test('entity filter and visibility', () {
      expect(pick.pick(5, 0.3, 1, where: (e) => e != l1), isNull);
      expect(pick.select(-1, -1, 11, 6, where: (e) => e != l1), [l2]);
      expect(pick.shows(l1, (l) => l == 'A'), isTrue);
      expect(pick.shows(l1, (l) => l != 'A'), isFalse);
      expect(pick.shows(line(0, 0, 1, 1), (_) => true), isFalse);
    });

    test('window and crossing selection', () {
      expect(pick.select(-1, -1, 11, 6), [l1, l2]);
      expect(pick.select(-1, -1, 11, 2), [l1]);
      // A crossing box touching only the middle of the lines.
      expect(pick.select(4, -1, 6, 6, crossing: true), [l1, l2]);
      expect(pick.select(4, -1, 6, 6), isEmpty);
      // Inside the circle's box but touching nothing.
      expect(pick.select(19.5, -0.5, 20.5, 0.5, crossing: true), isEmpty);
      // A box wholly inside the fill crosses it.
      expect(pick.select(34, 4, 36, 6, crossing: true), [fill]);
      expect(pick.select(11, 4, -1, -1), [l1], reason: 'corners in any order');
      expect(pick.select(-1, -1, 11, 6, include: (l) => l == 'B'), [l2]);
    });

    test('fence and polygon selection', () {
      // Across both lines; between them; and through the fill and circle.
      expect(pick.selectFence([(4, -1), (4, 6)]), [l1, l2]);
      expect(pick.selectFence([(-5, 2), (11, 2)]), isEmpty);
      expect(pick.selectFence([(4, -1), (4, 2), (6, 2), (6, -1)]), [l1]);
      expect(pick.selectFence([(20, 0), (35, 5)]), contains(circle));
      expect(pick.selectFence([(34, 4), (36, 6)]), [fill], reason: 'inside');
      expect(pick.selectFence([(1, 15), (1, 25)]), [text]);
      expect(pick.selectFence([(4, -1)]), isEmpty);
      expect(pick.selectFence(const []), isEmpty);
      expect(pick.selectFence([(4, -1), (4, 6)], include: (l) => l == 'B'), [
        l2,
      ]);
      expect(pick.selectFence([(4, -1), (4, 6)], where: (e) => e != l2), [l1]);

      const triangle = [(-5.0, -2.0), (30.0, -2.0), (-5.0, 8.0)];
      expect(pick.selectPolygon(triangle), [l1]);
      expect(
        pick.selectPolygon(triangle, crossing: true),
        containsAll([l1, l2, circle]),
      );
      expect(pick.selectPolygon([(-5, -2), (30, -2)]), isEmpty);
      const all = [(-99.0, -99.0), (99.0, -99.0), (99.0, 99.0), (-99.0, 99.0)];
      for (final crossing in [false, true]) {
        expect(
          pick.selectPolygon(all, crossing: crossing),
          containsAll([l1, l2, circle, fill, text, ins]),
        );
      }
      // Wholly inside the fill: crossed, not contained.
      const small = [(34.0, 4.0), (36.0, 4.0), (35.0, 6.0)];
      expect(pick.selectPolygon(small), isEmpty);
      expect(pick.selectPolygon(small, crossing: true), [fill]);
    });

    test('bounds and primitives per entity', () {
      expect(pick.primitivesOf(l1), hasLength(1));
      expect(pick.primitivesOf(line(0, 0, 1, 1)), isEmpty);
      expect(pick.boundsOf(l1)!.width, 10);
      expect(pick.boundsOf(line(0, 0, 1, 1)), isNull);
      final b = pick.boundsOfAll([l1, l2]);
      expect(b.height, 5);
      expect(pick.near(-1, -1, 1, 1), contains(l1));
    });

    test('one entity far away changes nothing for the rest', () {
      final near = [
        for (var i = 0; i < 900; i++)
          line(i % 30 * 10, i ~/ 30 * 10, i % 30 * 10 + 8, i ~/ 30 * 10 + 5),
        line(-50, 142, 350, 142), // crosses the lot
      ];
      final stray = line(1e8, 1e8, 1e8 + 1, 1e8);
      CadPickIndex index(List<CadEntity> es) => CadPickIndex(
        CadDisplayListBuilder(CadDrawing(modelSpace: es)).buildModel(),
      );
      final plain = index(near), strayed = index([...near, stray]);
      final random = math.Random(11);
      for (var i = 0; i < 300; i++) {
        final x = random.nextDouble() * 320 - 10;
        final y = random.nextDouble() * 320 - 10;
        expect(strayed.pick(x, y, 2), same(plain.pick(x, y, 2)));
        final w = random.nextDouble() * 60, h = random.nextDouble() * 60;
        expect(
          strayed.select(x, y, x + w, y + h, crossing: true),
          plain.select(x, y, x + w, y + h, crossing: true),
        );
      }
      expect(strayed.pick(1e8 + 0.5, 1e8, 2), same(stray));
      expect(strayed.select(-1e3, -1e3, 1e9, 1e9), hasLength(902));
    });

    test('many entities use the grid', () {
      final many = [
        for (var i = 0; i < 2000; i++) line(i * 2.0, 0, i * 2.0 + 1, 0),
        line(-100, -100, 5000, 100), // one huge entity
      ];
      final p = CadPickIndex(
        CadDisplayListBuilder(CadDrawing(modelSpace: many)).buildModel(),
      );
      expect(p.pick(1000.5, 0.1, 0.2), same(many[500]));
      expect(p.select(999, -1, 1004, 1), [many[500], many[501]]);
      expect(p.pick(-100, -100, 0.5), same(many.last));
    });
  });

  group('grips', () {
    test('line grips stretch ends and move from the middle', () {
      final l = line(0, 0, 10, 0);
      final g = gripsOf(l);
      expect(g.map((x) => x.kind), [
        CadGripKind.stretch,
        CadGripKind.move,
        CadGripKind.stretch,
      ]);
      final e = moveGrip(l, g[2], 10, 10) as CadLine;
      expect(e.end, const CadVec3(10, 10));
      expect(e.start, CadVec3.zero);
      final s = moveGrip(l, g[0], -1, 0) as CadLine;
      expect(s.start, const CadVec3(-1, 0));
      final m = moveGrip(l, g[1], 5, 3) as CadLine;
      expect(m.start, const CadVec3(0, 3));
    });

    test('circle quadrant sets the radius', () {
      const c = CadCircle(p0, center: CadVec3(1, 1), radius: 1);
      final g = gripsOf(c);
      expect(g, hasLength(5));
      final r = moveGrip(c, g[1], 4, 5) as CadCircle;
      expect(r.radius, 5);
      final m = moveGrip(c, g[0], 0, 0) as CadCircle;
      expect(m.center, CadVec3.zero);
    });

    test('arc ends change angles, middle the radius', () {
      const a = CadArc(
        p0,
        center: CadVec3.zero,
        radius: 2,
        startAngle: 0,
        endAngle: math.pi / 2,
      );
      final g = gripsOf(a);
      expect(g[2].x, closeTo(math.sqrt2, 1e-9));
      final e = moveGrip(a, g[3], -1, 0) as CadArc;
      expect(e.endAngle, closeTo(math.pi, 1e-9));
      final s = moveGrip(a, g[1], 0, -3) as CadArc;
      expect(s.startAngle, closeTo(-math.pi / 2, 1e-9));
      expect(s.radius, 2);
      final r = moveGrip(a, g[2], 3, 4) as CadArc;
      expect(r.radius, 5);
      // Sweep through zero.
      const wrap = CadArc(
        p0,
        center: CadVec3.zero,
        radius: 1,
        startAngle: 3,
        endAngle: 1,
      );
      expect(gripsOf(wrap), hasLength(4));
    });

    test('polyline, solid, face, spline and ellipse grips', () {
      const pl = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, bulge: 0.2),
          CadPolylineVertex(1, 0),
        ],
      );
      final g = gripsOf(pl);
      final e = moveGrip(pl, g[1], 3, 3) as CadPolyline;
      expect(e.vertices[1].x, 3);
      expect(e.vertices[0].bulge, 0.2);

      const pl3 = CadPolyline(
        p0,
        vertices: [CadPolylineVertex(0, 0, z: 4), CadPolylineVertex(1, 0)],
        is3d: true,
      );
      final e3 = moveGrip(pl3, gripsOf(pl3)[0], 2, 2) as CadPolyline;
      expect(e3.vertices[0].z, 4);

      const so = CadSolid(
        p0,
        corners: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(0, 1), CadVec3(0, 1)],
        normal: CadVec3(0, 0, -1),
      );
      final gs = gripsOf(so);
      expect(gs[1].x, -1, reason: '-Z OCS mirrors x');
      final es = moveGrip(so, gs[1], -2, 0) as CadSolid;
      expect(es.corners[1].x, closeTo(2, 1e-9));

      const f = CadFace(
        p0,
        corners: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(1, 1), CadVec3(0, 1)],
      );
      expect((moveGrip(f, gripsOf(f)[2], 5, 5) as CadFace).corners[2].x, 5);

      const sp = CadSpline(
        p0,
        degree: 2,
        fitPoints: [CadVec3(0, 0), CadVec3(1, 1)],
      );
      final esp = moveGrip(sp, gripsOf(sp)[1], 2, 2) as CadSpline;
      expect(esp.fitPoints[1], const CadVec3(2, 2));
      const sc = CadSpline(
        p0,
        degree: 1,
        controlPoints: [CadVec3(0, 0), CadVec3(1, 1)],
      );
      expect(
        (moveGrip(sc, gripsOf(sc)[0], -1, 0) as CadSpline).controlPoints[0],
        const CadVec3(-1, 0),
      );

      const el = CadEllipse(
        p0,
        center: CadVec3.zero,
        majorAxis: CadVec3(4, 0),
        ratio: 0.5,
      );
      final ee = moveGrip(el, gripsOf(el)[1], 8, 0) as CadEllipse;
      expect(ee.majorAxis.x, 8);
      expect(ee.ratio, 0.25, reason: 'minor axis keeps its length');
    });

    test('move-only grips for the rest', () {
      final others = <CadEntity>[
        const CadPoint(p0, position: CadVec3(1, 1)),
        const CadText(p0, text: 't', position: CadVec3(1, 1), height: 1),
        const CadMText(p0, text: 't', position: CadVec3(1, 1), height: 1),
        const CadInsert(p0, block: 'B', position: CadVec3(1, 1)),
      ];
      for (final e in others) {
        final g = gripsOf(e).single;
        expect(g.kind, CadGripKind.move);
        expect((g.x, g.y), (1.0, 1.0));
        final moved = moveGrip(e, g, 3, 1);
        expect(gripsOf(moved).single.x, closeTo(3, 1e-9), reason: '$e');
      }
      expect(gripsOf(const CadHatch(p0, loops: [])), isEmpty);
    });
  });

  group('CadOsnap', () {
    final l1 = line(0, 0, 10, 0);
    final l2 = line(7, -5, 7, 3);
    const c = CadCircle(p0, center: CadVec3(20, 0), radius: 2);
    const a = CadArc(
      p0,
      center: CadVec3(30, 0),
      radius: 2,
      startAngle: 0,
      endAngle: math.pi,
    );
    const pt = CadPoint(p0, position: CadVec3(40, 0));
    const tx = CadText(p0, text: 'T', position: CadVec3(50, 0), height: 1);
    const pl = CadPolyline(
      p0,
      vertices: [CadPolylineVertex(60, 0, bulge: 1), CadPolylineVertex(64, 0)],
    );
    final ins = CadInsert(p0, block: 'B', position: const CadVec3(70, 0));
    const el = CadEllipse(
      p0,
      center: CadVec3(80, 0),
      majorAxis: CadVec3(2, 0),
      ratio: 0.5,
    );
    const sp = CadSpline(
      p0,
      degree: 1,
      knots: [0, 0, 1, 1],
      controlPoints: [CadVec3(90, 0), CadVec3(92, 2)],
    );
    final d = CadDrawing(
      modelSpace: [l1, l2, c, a, pt, tx, pl, ins, el, sp],
      blocks: {
        'B': CadBlock('B', entities: [line(0, 0, 4, 0)]),
      },
    );
    final snap = CadOsnap(CadPickIndex(CadDisplayListBuilder(d).buildModel()));

    CadOsnapHit? at(
      double x,
      double y, {
      Set<CadOsnapMode> modes = CadOsnapMode.defaults,
      (double, double)? from,
    }) => snap.find(x, y, 0.6, modes: modes, from: from);

    test('exact points', () {
      expect(at(0.2, 0.1)!.mode, CadOsnapMode.endpoint);
      expect(at(2.6, 0.1)?.mode, isNull);
      expect(at(7.3, 0.4)!.mode, CadOsnapMode.intersection);
      expect(at(20.1, 0.1)!.mode, CadOsnapMode.center);
      expect(at(20.1, 1.9)!.mode, CadOsnapMode.quadrant);
      expect(at(28.1, 0.1)!.x, closeTo(28, 1e-9));
      final mid = at(30.1, 1.8)!;
      expect(mid.mode, CadOsnapMode.quadrant, reason: 'arc top is both');
      expect(at(40.1, 0)!.mode, CadOsnapMode.node);
      expect(at(50.1, 0)!.mode, CadOsnapMode.insertion);
      final pm = at(62, -2.1)!;
      expect(pm.mode, CadOsnapMode.midpoint);
      expect(pm.y, closeTo(-2, 1e-9), reason: 'bulge 1 arcs right of a->b');
      expect(at(70.1, 0)!.x, 70);
      expect(at(74, 0.1)!.mode, CadOsnapMode.endpoint, reason: 'block content');
      expect(at(72, 0.1)!.mode, CadOsnapMode.midpoint, reason: 'block content');
      expect(at(80, 0.9)!.mode, CadOsnapMode.quadrant);
      expect(at(92, 2)!.mode, CadOsnapMode.endpoint);
    });

    test('midpoint of a line', () {
      final h = at(4.7, 0.2, modes: {CadOsnapMode.midpoint})!;
      expect((h.x, h.y), (5.0, 0.0));
      expect(h.entity, same(l1));
    });

    test('nearest and perpendicular', () {
      final n = at(2.6, 0.3, modes: {CadOsnapMode.nearest})!;
      expect((n.x, n.y.abs()), (2.6, 0.0));
      final p = at(
        2.6,
        0.3,
        modes: {CadOsnapMode.perpendicular},
        from: (3, 8),
      )!;
      expect(p.x, closeTo(3, 1e-9));
      expect(p.mode, CadOsnapMode.perpendicular);
      expect(at(2.6, 0.3, modes: {}), isNull);
      expect(at(500, 500), isNull);
    });
  });

  group('clipped references', () {
    List<CadVec3> box(double x0, double y0, double x1, double y1) => [
      CadVec3(x0, y0),
      CadVec3(x1, y0),
      CadVec3(x1, y1),
      CadVec3(x0, y1),
    ];
    final ref = CadInsert(
      p0,
      block: 'M',
      position: CadVec3.zero,
      clip: box(0, 0, 50, 50),
    );
    final note = line(0, 60, 50, 60);
    final sheet = CadViewport(
      p0,
      center: const CadVec3(200, 0),
      width: 10,
      height: 10,
      viewCenter: CadVec3.zero,
      viewHeight: 10,
    );
    final window = CadViewport(
      p0,
      center: const CadVec3(200, 0),
      width: 10,
      height: 10,
      viewCenter: CadVec3.zero,
      viewHeight: 10,
    );
    final d = CadDrawing(
      modelSpace: [line(-5, 0, 5, 0)],
      layouts: [const CadLayout('S', block: 'S')],
      blocks: {
        'M': CadBlock(
          'M',
          entities: [
            line(10, 10, 90, 10, 'A'),
            line(10, 20, 90, 20, 'B'),
            CadInsert(
              p0,
              block: 'N',
              position: CadVec3.zero,
              clip: box(0, 30, 20, 45),
            ),
          ],
        ),
        'N': CadBlock('N', entities: [line(0, 40, 90, 40, 'A')]),
        'S': CadBlock('S', entities: [sheet, ref, note, window]),
      },
    );
    final pick = CadPickIndex(
      CadDisplayListBuilder(d).buildLayout(d.layouts.first),
    );

    test('are picked by what shows inside the boundary', () {
      expect(pick.pick(30, 10.2, 0.5), same(ref));
      expect(pick.pick(70, 10.2, 0.5), isNull, reason: 'clipped off');
      expect(pick.pick(30, 15, 0.5), isNull, reason: 'empty');
      expect(pick.pick(10, 40.2, 0.5), same(ref), reason: 'nested');
      expect(pick.pick(30, 40, 0.5), isNull, reason: 'nested clip');
      expect(pick.pick(30, 60, 0.5), same(note));
      expect(pick.pick(30, 10, 0.5, include: (l) => l != 'A'), isNull);
      expect(pick.pick(30, 20, 0.5, include: (l) => l != 'A'), same(ref));
      expect(pick.pick(10, 40, 0.5, include: (l) => l != 'A'), isNull);
    });

    test('are fenced where they show something', () {
      expect(pick.selectFence([(30, 5), (30, 12)]), [ref]);
      expect(pick.selectFence([(70, 5), (70, 12)]), isEmpty);
      expect(
        pick.selectFence([(30, 5), (30, 12)], include: (l) => l != 'A'),
        isEmpty,
      );
      expect(
        pick.selectPolygon([
          (-999, -999),
          (999, -999),
          (999, 999),
          (-999, 999),
        ]),
        contains(ref),
      );
    });

    test('are crossed where they show something', () {
      List<CadEntity> cross(
        double x0,
        double y0,
        double x1,
        double y1, [
        bool Function(String)? include,
      ]) => pick.select(x0, y0, x1, y1, crossing: true, include: include);
      expect(cross(30, 5, 35, 12), [same(ref)]);
      expect(cross(30, 12, 35, 18), isEmpty);
      expect(cross(48, 5, 70, 12), [same(ref)]);
      expect(cross(51, 5, 70, 12), isEmpty);
      expect(cross(5, 35, 8, 42), [same(ref)]);
      expect(cross(25, 35, 30, 42), isEmpty);
      expect(cross(30, 5, 35, 12, (l) => l != 'A'), isEmpty);
      expect(cross(30, 5, 35, 12, (l) => l == 'none'), isEmpty);
      expect(pick.select(-1, -1, 51, 51), [same(ref)]);
    });

    test('viewports are not picked through', () {
      expect(pick.pick(200, 0, 0.5), isNull);
      expect(pick.select(199, -1, 201, 1, crossing: true), isEmpty);
    });
  });

  test('blocks on a frozen layer are neither picked nor snapped to', () {
    CadLine line(String layer, double y) => CadLine(
      CadEntityProps(layer: layer),
      start: CadVec3(0, y),
      end: CadVec3(10, y),
    );
    CadInsert insert(
      String layer,
      String block,
      double y, [
      bool clip = false,
    ]) => CadInsert(
      CadEntityProps(layer: layer),
      block: block,
      position: CadVec3(0, y),
      clip: clip
          ? [CadVec3(-1, y - 1), CadVec3(11, y - 1), CadVec3(-1, y + 9)]
          : const [],
    );
    final d = CadDrawing(
      layers: {
        'A': const CadLayer('A'),
        'ICE': const CadLayer('ICE', frozen: true),
      },
      blocks: {
        'L': CadBlock('L', entities: [line('A', 0)]),
        'NEST': CadBlock(
          'NEST',
          entities: [insert('ICE', 'L', 5), line('A', 0)],
        ),
      },
      modelSpace: [
        insert('ICE', 'L', 0),
        insert('A', 'NEST', 100),
        insert('ICE', 'L', 200, true),
        insert('A', 'L', 300, true),
      ],
    );
    final index = CadPickIndex(CadDisplayListBuilder(d).buildModel());
    final snap = CadOsnap(index);
    bool visible(String l) => d.layer(l)?.visible ?? true;

    expect(index.pick(5, 0, 1), same(d.modelSpace[0]));
    expect(index.pick(5, 0, 1, include: visible), isNull);
    expect(index.select(-1, -1, 11, 1, include: visible), isEmpty);
    expect(snap.find(0, 0, 1), isNotNull);
    expect(snap.find(0, 0, 1, include: visible), isNull);
    // Nested: the shown line answers, the frozen one doesn't.
    expect(index.pick(5, 100, 1, include: visible), same(d.modelSpace[1]));
    expect(index.pick(5, 105, 1, include: visible), isNull);
    expect(snap.find(0, 100, 1, include: visible), isNotNull);
    expect(snap.find(0, 105, 1, include: visible), isNull);
    // Clipped.
    expect(snap.find(0, 200, 1, include: visible), isNull);
    expect(snap.find(0, 300, 1, include: visible), isNotNull);
  });

  test('edited and copied entities lead back to the original', () {
    final line = CadLine(
      const CadEntityProps(),
      start: CadVec3.zero,
      end: const CadVec3(1, 0),
    );
    final d = CadDrawing(
      layers: {'0': const CadLayer('0')},
      modelSpace: [line],
    );
    final session = CadEditSession(d);
    final copy = session
        .transform(
          d.modelSpace,
          [line],
          CadMatrix.translation(5, 0),
          copy: true,
        )
        .single;
    expect(originalEntity(copy), same(line));
    session.setProps(d.modelSpace, [line], (p) => p.copyWith(lineweight: 50));
    expect(originalEntity(d.modelSpace.first), same(line));
    session.renameLayer('0', 'A');
    expect(originalEntity(d.modelSpace.first), same(line));
    expect(originalEntity(d.modelSpace.last), same(line));
  });

  group('CadPickIndex.apply', () {
    Map<CadEntity, List<CadPrimitive>> groupsOf(
      CadDrawing d,
      List<CadEntity> added,
    ) {
      final list = CadDisplayListBuilder(d).buildEntities(added);
      final map = Map<CadEntity, List<CadPrimitive>>.identity();
      for (final p in list.primitives) {
        (map[p.source!] ??= []).add(p);
      }
      return map;
    }

    test('matches a full rebuild across move, erase, add, and undo/redo', () {
      final d = CadDrawing(
        layers: {'0': const CadLayer('0'), 'A': const CadLayer('A')},
        modelSpace: [
          for (var i = 0; i < 40; i++)
            line(i * 2.0, 0, i * 2.0 + 1.5, 4, i.isEven ? '0' : 'A'),
        ],
      );
      final s = CadEditSession(d);
      var pick = CadPickIndex(CadDisplayListBuilder(d).buildModel());

      void verifyMatchesFresh(String step) {
        final fresh = CadPickIndex(CadDisplayListBuilder(d).buildModel());
        expect(pick.length, fresh.length, reason: step);
        for (final e in d.modelSpace) {
          expect(pick.boundsOf(e), isNotNull, reason: '$step bounds');
          expect(
            pick.primitivesOf(e).length,
            fresh.primitivesOf(e).length,
            reason: '$step prims',
          );
        }
        // Window and crossing selections must return exact draw order.
        expect(
          pick.select(-5, -5, 100, 20),
          fresh.select(-5, -5, 100, 20),
          reason: '$step window all',
        );
        expect(
          pick.select(10, -1, 35, 3, crossing: true),
          fresh.select(10, -1, 35, 3, crossing: true),
          reason: '$step crossing',
        );
        // Overlapping pick ties go to the entity drawn last.
        for (var x = 0.0; x < 80; x += 5) {
          expect(
            pick.pick(x, 2, 3),
            same(fresh.pick(x, 2, 3)),
            reason: '$step pick at $x',
          );
        }
      }

      void sync(String label) {
        final change = s.lastChange!;
        final applied = pick.apply(change, groupsOf(d, change.added));
        expect(applied, isTrue, reason: '$label should apply incrementally');
        verifyMatchesFresh(label);
      }

      // In-place move of a single entity.
      s.transform(d.modelSpace, [d.modelSpace[5]], CadTransforms.move(0, 1));
      sync('move one');
      s.undo();
      sync('undo move one');
      s.redo();
      sync('redo move one');

      // Append new entity overlapping an earlier one (must win ties).
      final top = line(10, 0, 11.5, 4);
      s.change(d.modelSpace, add: [top]);
      sync('append');
      expect(pick.pick(10.75, 2, 1), same(top));

      // Erase in the middle and undo (middle insertion with addedAt).
      final victim = d.modelSpace[12];
      s.change(d.modelSpace, remove: [victim]);
      sync('erase one');
      expect(pick.boundsOf(victim), isNull);
      s.undo();
      sync('undo erase one');

      // Insert behind an earlier entity.
      final behind = line(10, 0, 11.5, 4);
      s.change(d.modelSpace, add: [behind], behind: [d.modelSpace[2]]);
      sync('add behind');
      // Overlapping entity added earlier in draw order loses tie to top.
      expect(pick.pick(10.75, 2, 1), same(top));
      s.undo();
      sync('undo add behind');
    });

    test('falls back cleanly on large edits or solid behind hatches', () {
      final d = CadDrawing(
        layers: {'0': const CadLayer('0')},
        modelSpace: [for (var i = 0; i < 20; i++) line(i * 1.0, 0, i * 1.0, 5)],
      );
      final s = CadEditSession(d);
      final pick = CadPickIndex(CadDisplayListBuilder(d).buildModel());
      final hatch = CadHatch(
        p0,
        solid: true,
        loops: const [
          [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(2, 0),
            CadPolylineVertex(2, 2),
            CadPolylineVertex(0, 2),
          ],
        ],
      );
      s.change(d.modelSpace, add: [hatch]);
      expect(
        pick.apply(s.lastChange!, groupsOf(d, s.lastChange!.added)),
        isFalse,
      );
      // Original index must remain untouched when apply returns false.
      expect(pick.length, 20);
      expect(pick.boundsOf(hatch), isNull);
    });
  });
}
