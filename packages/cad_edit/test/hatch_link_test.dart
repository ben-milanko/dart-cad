import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadLine line(double x0, double y0, double x1, double y1) =>
    CadLine(_p, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

CadCircle circle(double x, double y, double r) =>
    CadCircle(_p, center: CadVec3(x, y), radius: r);

CadPolyline rect(double x0, double y0, double x1, double y1) => CadPolyline(
  _p,
  vertices: [
    CadPolylineVertex(x0, y0),
    CadPolylineVertex(x1, y0),
    CadPolylineVertex(x1, y1),
    CadPolylineVertex(x0, y1),
  ],
  closed: true,
);

/// A session on [es] and, last, the hatch around (x, y).
CadEditSession hatched(List<CadEntity> es, double x, double y) {
  final d = CadDrawing(
    layers: {'0': const CadLayer('0'), 'W': const CadLayer('W')},
    modelSpace: es,
  );
  final f = CadRegionFinder(es, d);
  final r = f.at(x, y)!;
  es.add(
    hatchFor(
      _p,
      r.outer,
      CadHatchPattern.lines,
      1,
      holes: r.holes,
      boundary: [for (final i in f.entitiesOf(r)) es[i]],
      seed: CadVec3(x, y),
    ),
  );
  return CadEditSession(d);
}

extension on CadEditSession {
  List<CadEntity> get es => drawing.modelSpace;
  CadHatch get hatch => es.whereType<CadHatch>().first;
  double get area => areaOf(hatch)!.area;
  void swap(CadEntity a, CadEntity b) => change(es, replace: {a: b});

  /// Whether the hatch follows objects that are in the drawing.
  bool get follows =>
      hatch.boundary.isNotEmpty &&
      hatch.boundary.every((b) => es.any((e) => identical(e, b)));
}

void main() {
  test('follows a boundary that is reshaped, and undo puts it back', () {
    final s = hatched([rect(0, 0, 40, 20), circle(10, 10, 2)], 30, 10);
    final before = s.hatch;
    expect(s.area, closeTo(800 - 4 * math.pi, 1e-6));
    s.swap(s.es[0], rect(0, 0, 50, 20));
    expect(s.area, closeTo(1000 - 4 * math.pi, 1e-6));
    expect(s.hatch.patternLines, before.patternLines);
    expect(s.follows, isTrue);
    expect(s.lastFollowed[before], same(s.hatch));
    s.undo();
    expect(s.hatch, same(before));
    expect(s.lastFollowed, isEmpty);
    s.redo();
    expect(s.area, closeTo(1000 - 4 * math.pi, 1e-6));
  });

  test('an island can move over the point picked, out, and back', () {
    final s = hatched([rect(0, 0, 40, 20), circle(10, 10, 5)], 30, 10);
    s.swap(s.es[1], circle(30, 10, 5));
    expect(s.area, closeTo(800 - 25 * math.pi, 1e-6));
    expect(s.hatch.seed, isNot(const CadVec3(30, 10)));
    s.swap(s.es[1], circle(100, 10, 5));
    expect(s.area, closeTo(800, 1e-6));
    s.swap(s.es[1], circle(20, 10, 5));
    expect(s.area, closeTo(800 - 25 * math.pi, 1e-6));
    // Over the edge, it takes a bite.
    s.swap(s.es[1], circle(40, 10, 5));
    expect(s.area, closeTo(800 - 12.5 * math.pi, 1e-6));
    s.swap(s.es[1], circle(20, 10, 5));
    s.change(s.es, remove: [s.es[1]]);
    expect(s.area, closeTo(800, 1e-6));
    expect(s.follows, isTrue);
  });

  test('waits while the ends of its lines are moved one by one', () {
    final s = hatched(
      [line(0, 0, 40, 0), line(40, 0, 20, 30), line(20, 30, 0, 0)],
      20,
      10,
    );
    s.swap(s.es[1], line(40, 0, 20, 60));
    expect(s.area, closeTo(600, 1e-6));
    expect(s.follows, isTrue);
    s.swap(s.es[2], line(20, 60, 0, 0));
    expect(s.area, closeTo(1200, 1e-6));
    expect(s.follows, isTrue);
  });

  test('stays in its own room when a wall moves past the point', () {
    final s = hatched([rect(0, 0, 40, 20), line(20, 0, 20, 20)], 15, 10);
    s.swap(s.es[1], line(10, 0, 10, 20));
    expect(s.area, closeTo(200, 1e-6));
    s.swap(s.es[1], line(30, 0, 30, 20));
    expect(s.area, closeTo(600, 1e-6));
  });

  test('an island left when its room falls open is not the room', () {
    final s = hatched(
      [
        line(0, 0, 40, 0),
        line(40, 0, 40, 20),
        line(40, 20, 0, 20),
        line(0, 20, 0, 0),
        circle(10, 10, 5),
      ],
      30,
      10,
    );
    s.swap(s.es[0], line(0, -50, 40, -50));
    expect(s.area, closeTo(800 - 25 * math.pi, 1e-6));
  });

  group('moving', () {
    List<CadEntity> walls() => [circle(0, 0, 10), line(-20, 0, 20, 0)];

    test('the boundary takes the hatch along', () {
      final s = hatched(walls(), 0, 5);
      final m = CadMatrix.translation(500, 0);
      s.transform(s.es, s.es.sublist(0, 2), m);
      expect(s.hatch.seed, const CadVec3(500, 5));
      expect(s.area, closeTo(50 * math.pi, 1e-6));
      // Mirrored, it is still the same half.
      final flip = CadMatrix.scale(1, -1, 1);
      s.transform(s.es, s.es.sublist(0, 2), flip);
      expect(s.hatch.seed!.y, -5);
      expect(s.area, closeTo(50 * math.pi, 1e-6));
      expect(s.follows, isTrue);
    });

    test('all of it keeps them together', () {
      final s = hatched(walls(), 0, 5);
      final out = s.transform(s.es, [...s.es], CadMatrix.translation(500, 0));
      expect(out.last, same(s.hatch));
      expect(s.follows, isTrue);
      expect(s.area, closeTo(50 * math.pi, 1e-6));
    });

    test('the hatch alone frees it', () {
      final s = hatched(walls(), 0, 5);
      final m = CadMatrix.translation(500, 0);
      final out = s.transform(s.es, [s.hatch], m);
      expect(s.hatch.boundary, isEmpty);
      expect(out.single, same(s.hatch));
      s.swap(s.es[0], circle(0, 0, 20));
      expect(s.area, closeTo(50 * math.pi, 1e-6));
    });
  });

  test('copies follow the copies of their boundary', () {
    final s = hatched([rect(0, 0, 10, 10)], 5, 5);
    final m = CadMatrix.translation(100, 0);
    final both = s.transform(s.es, [...s.es], m, copy: true);
    expect((both[1] as CadHatch).boundary.single, same(both[0]));
    expect((both[1] as CadHatch).seed, const CadVec3(105, 5));
    final lone = s.transform(s.es, [s.hatch], m, copy: true);
    expect((lone.single as CadHatch).boundary, isEmpty);

    final all = [s.es[0], s.es[1]];
    final grid = rectangularArray(all, 1, 3, 20, 0);
    expect((grid[3] as CadHatch).boundary.single, same(grid[2]));
    final round = polarArray(all, 50, 0, 2, 2 * math.pi);
    expect((round[1] as CadHatch).boundary.single, same(round[0]));

    final (pasted, _) = CadClipboard(s.drawing, all).pasteInto(CadDrawing());
    expect((pasted[1] as CadHatch).boundary.single, same(pasted[0]));
    final (alone, _) = CadClipboard(s.drawing, [
      s.hatch,
    ]).pasteInto(CadDrawing());
    expect((alone.single as CadHatch).boundary, isEmpty);
  });

  group('erasing', () {
    test('a wall frees the hatch, as it is', () {
      final s = hatched([rect(0, 0, 40, 20), line(20, 0, 20, 20)], 5, 5);
      s.change(s.es, remove: [s.es[1]]);
      expect(s.area, closeTo(400, 1e-6));
      expect(s.hatch.boundary, isEmpty);
    });

    test('everything, or a wall of an open room', () {
      final s = hatched([circle(0, 0, 5)], 0, 0);
      s.change(s.es, remove: [s.es[0]]);
      expect(s.hatch.boundary, isEmpty);

      final open = hatched(
        [line(0, 0, 9, 0), line(9, 0, 0, 9), line(0, 9, 0, 0)],
        1,
        1,
      );
      open.swap(open.es[0], line(0, -9, 9, -9));
      open.change(open.es, remove: [open.es[1]]);
      expect(open.hatch.boundary, isEmpty);
      open.change(open.es, remove: [open.hatch]);
      expect(open.es, hasLength(2));
    });
  });

  test('follows the pieces when its boundary is exploded or joined', () {
    final s = hatched([rect(0, 0, 40, 20)], 5, 5);
    final parts = explodeEntity(s.es[0], s.drawing)!;
    s.change(s.es, replace: {s.es[0]: parts.first}, add: parts.skip(1));
    expect(s.follows, isTrue);
    expect(s.hatch.boundary, hasLength(4));
    final (pl, used) = joinEntities([...s.hatch.boundary])!;
    s.change(s.es, replace: {used.first: pl}, remove: used.skip(1));
    expect(s.hatch.boundary, [same(pl)]);
    expect(s.area, closeTo(800, 1e-6));

    // A trimmed line that no longer closes it, with a stray piece added.
    final t = hatched([rect(0, 0, 40, 20), line(20, 0, 20, 20)], 5, 5);
    t.change(t.es, remove: [t.es[0]], add: [line(90, 0, 91, 0)]);
    expect(t.hatch.boundary, isEmpty);
    expect(t.area, closeTo(400, 1e-6));
  });

  test('keeps following through colour and layer changes', () {
    final s = hatched([rect(0, 0, 40, 20)], 5, 5);
    s.setProps(s.es, [...s.es], (p) => p.copyWith(layer: 'W'));
    expect(s.hatch.props.layer, 'W');
    expect(s.follows, isTrue);
    s.renameLayer('W', 'X');
    expect(s.hatch.props.layer, 'X');
    expect(s.follows, isTrue);
    s.setProps(s.es, [s.hatch], (p) => p.copyWith(layer: '0'));
    s.renameLayer('X', 'Y');
    expect(s.follows, isTrue);
    s.swap(s.es[0], rect(0, 0, 10, 20));
    expect(s.area, closeTo(200, 1e-6));
    s
      ..undo()
      ..undo();
    expect(s.follows, isTrue);
  });

  test('follows whatever point its file gives as inside', () {
    // None, on a corner, in the island, and where the hatch used to be.
    for (final seed in [
      null,
      CadVec3.zero,
      const CadVec3(10, 10),
      const CadVec3(900, 900),
    ]) {
      final box = rect(0, 0, 40, 20), island = circle(10, 10, 2);
      final s = CadEditSession(
        CadDrawing(
          modelSpace: [
            box,
            island,
            CadHatch(
              _p,
              loops: [hatchLoopOf(box)!, hatchLoopOf(island)!],
              boundary: [box, island],
              seed: seed,
            ),
          ],
        ),
      );
      s.swap(box, rect(0, 0, 50, 20));
      expect(s.area, closeTo(1000 - 4 * math.pi, 1e-6), reason: '$seed');
      expect(s.follows, isTrue);
      expect(pointInHatch(s.hatch), s.hatch.seed);
    }
  });

  test('a hatch of nothing follows nothing', () {
    final box = rect(0, 0, 40, 20);
    for (final loops in [
      <List<CadPolylineVertex>>[],
      [
        [const CadPolylineVertex(0, 0), const CadPolylineVertex(9, 0)],
      ],
    ]) {
      final h = CadHatch(_p, loops: loops, boundary: [box]);
      expect(pointInHatch(h), isNull);
      final s = CadEditSession(CadDrawing(modelSpace: [box, h]));
      s.swap(box, rect(0, 0, 50, 20));
      expect(s.hatch.boundary, isEmpty);
      expect(s.hatch.loops, loops);
    }
  });

  test('leaves alone a hatch that is not of what its boundary shows', () {
    final box = rect(0, 0, 40, 20);
    CadEditSession with_(CadVec3? seed) => CadEditSession(
      CadDrawing(
        modelSpace: [
          box,
          CadHatch(
            _p,
            loops: [hatchLoopOf(rect(0, 0, 9, 9))!],
            boundary: [box],
            seed: seed,
          ),
        ],
      ),
    );
    for (final seed in [null, const CadVec3(5, 5)]) {
      final s = with_(seed);
      s.swap(box, rect(0, 0, 50, 50));
      expect(s.area, closeTo(81, 1e-6));
      expect(s.hatch.boundary, isEmpty);
      s.undo();
      expect(s.hatch.boundary, isNotEmpty);
      // Replaced by something that isn't a hatch.
      s.change(
        s.es,
        replace: {s.hatch: line(0, 0, 1, 1), box: circle(0, 0, 1)},
      );
      expect(s.es.whereType<CadHatch>(), isEmpty);
    }
    // Swapped for another hatch of the same boundary.
    final s = with_(const CadVec3(5, 5));
    s.swap(
      s.hatch,
      hatchWithBoundary(s.hatch, [box], loops: [hatchLoopOf(box)!]),
    );
    expect(s.area, closeTo(800, 1e-6));
  });
}
