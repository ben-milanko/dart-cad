// 2D views are drawn again by themselves when their parts change, and the
// dimensions on them follow.
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/view_keeper.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

PartSource _box(double x, double y, double z) => PartSource.solids([
  SolidFeature(
    kind: SolidKind.extrusion,
    sizes: {SolidSize.height: z},
    outline: rectangleLoop(0, 0, x, y),
  ),
]);

/// Two posts 20 square and 100 high, 200 apart, and a plate 300 by 40 and 10
/// high in front of them, on a layer of its own.
CadDrawing _model() => CadDrawing(
  units: CadUnits.millimeters,
  layers: {'0': const CadLayer('0'), 'PLATE': const CadLayer('PLATE')},
  blocks: {
    'POST': _box(20, 20, 100).block('POST')!,
    'PLATE': _box(300, 40, 10).block('PLATE')!,
    'FLAT': CadBlock(
      'FLAT',
      entities: [CadLine(_p, start: CadVec3.zero, end: CadVec3(5, 5))],
    ),
  },
  modelSpace: [
    const CadInsert(_p, block: 'POST', position: CadVec3.zero),
    const CadInsert(_p, block: 'POST', position: CadVec3(200, 0)),
    const CadInsert(
      CadEntityProps(layer: 'PLATE'),
      block: 'PLATE',
      position: CadVec3(0, -100),
    ),
    const CadInsert(_p, block: 'FLAT', position: CadVec3(900, 900)),
  ],
);

CadViewController _ctl() => CadViewController(_model())
  ..attachViewport(const Size(800, 800))
  ..osnapOn = false
  ..polarOn = false;

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

CadEntity _part(CadViewController c, int i) => c.drawing.modelSpace[i];

/// What the block [name] draws, to a thousandth: from left to right, then
/// from below up.
(double, double, double, double) _box2(CadViewController c, String name) {
  final b = CadBounds();
  for (final e in c.drawing.block(name)!.entities.whereType<CadLine>()) {
    b
      ..add(e.start.x, e.start.y)
      ..add(e.end.x, e.end.y);
  }
  double r(double v) => (v * 1000).round() / 1000;
  return (r(b.minX), r(b.maxX), r(b.minY), r(b.maxY));
}

void _move(CadViewController c, List<int> parts, double x, double y) {
  c.session.transform(c.drawing.modelSpace, [
    for (final i in parts) _part(c, i),
  ], CadMatrix.translation(x, y));
}

List<CadDimension> _dims(CadViewController c) => [...c.entities.whereType()];

String _text(CadDimension d) => d.picture
    .map(
      (e) => switch (e) {
        CadText(:final text) => text,
        CadMText(:final text) => text,
        _ => '',
      },
    )
    .join();

/// Gives the part in the block [name] another shape.
void _change(CadViewController c, String name, PartSource to) {
  final d = c.drawing;
  final id = PartSource.decode(d.block(name)!.source)!.id;
  final next = PartSource(
    id: id,
    kind: to.kind,
    units: to.units,
    data: to.data,
  );
  final change = changePart(d, next);
  c.session.redefine(change.blocks, replace: change.replace);
}

void main() {
  test('when a part moves, is copied or goes, and with undo', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '', '0,-1000', '']);
    // The middle of everything is at 150.
    const front = (-150.0, 150.0, -50.0, 50.0);
    expect(_box2(c, 'VIEW1'), front);
    final first = c.drawing.block('VIEW1');
    final flat = c.entities.length;

    // What isn't a part changes nothing.
    _move(c, [3], 10, 0);
    expect(c.drawing.block('VIEW1'), same(first));

    _move(c, [1], 300, 0);
    expect(_box2(c, 'VIEW1'), (-150.0, 370.0, -50.0, 50.0));
    c.undo();
    expect(_box2(c, 'VIEW1'), front);
    c.redo();
    expect(_box2(c, 'VIEW1').$2, 370);
    c.session.change(c.entities, remove: [_part(c, 1)]);
    expect(_box2(c, 'VIEW1'), front);
    expect(c.entities, hasLength(flat - 1));
    c.undo();
    c.undo();

    // Nothing left to show, it stays as it was.
    c.session.change(
      c.entities,
      remove: [for (var i = 0; i < 3; i++) _part(c, i)],
    );
    expect(_box2(c, 'VIEW1'), front);
    c.undo();
    c.undo();
    c.undo();
    expect(c.session.dirty, isFalse);
  });

  test('a layer that is turned off leaves views as they are', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '', 'O', 'T', '0,-1000', '']);
    final whole = _box2(c, 'VIEW1');
    c.session.putLayer(const CadLayer('PLATE', on: false));
    expect(_box2(c, 'VIEW1'), whole);
    _move(c, [1], 0, 30);
    expect(_box2(c, 'VIEW1'), (whole.$1, whole.$2, whole.$3, whole.$4 + 30));
  });

  test('knows its part among others of the kind', () {
    final c = _ctl()..select([]);
    c.select([_part(c, 1)]);
    _type(c, ['VIEWBASE', '0,-1000', '']);
    const post = (-10.0, 10.0, -50.0, 50.0);
    expect(_box2(c, 'VIEW1'), post);
    // To where the other one is much nearer to where it was.
    _move(c, [0], 190, 0);
    expect(_box2(c, 'VIEW1'), post);
    _move(c, [1], 500, 0);
    expect(_box2(c, 'VIEW1'), (490.0, 510.0, -50.0, 50.0));
    c.undo();
    expect(_box2(c, 'VIEW1'), post);
    c.session.change(c.entities, remove: [_part(c, 1)]);
    expect(_box2(c, 'VIEW1').$1, isNot(500));
  });

  test('large views are drawn in the background', () async {
    ViewKeeper.quick = 0;
    addTearDown(() => ViewKeeper.quick = 2000);
    final c = _ctl();
    _type(c, ['VIEWBASE', '', '0,-1000', '150,-1000', '']);
    final first = _box2(c, 'VIEW1');
    var told = 0;
    c.addListener(() => told++);
    _move(c, [1], 300, 0);
    _move(c, [1], 100, 0);
    expect(_box2(c, 'VIEW1'), first);
    told = 0;
    await c.viewsDrawn;
    expect(_box2(c, 'VIEW1').$2, 470);
    expect(told, greaterThan(0));
    // It is no step.
    c.undo();
    c.undo();
    await c.viewsDrawn;
    expect(_box2(c, 'VIEW1'), first);
    await c.viewsDrawn;
  });

  test('dimensions follow a part that moves or gets another size', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '', '0,-1000', '']);
    // From post to post, one's height, and the length of the plate.
    _type(c, ['DIMLINEAR', '-130,-950', '50,-950', '0,-900']);
    _type(c, ['DIMLINEAR', '-150,-950', '-150,-1050', '-200,-1000']);
    _type(c, ['DIMLINEAR', '-150,-1050', '150,-1050', '0,-1100']);
    expect([..._dims(c).map(_text)], ['180', '100', '300']);

    _move(c, [1], 25, 0);
    expect([..._dims(c).map(_text)], ['205', '100', '300']);
    expect(_dims(c).first.points[1].x, closeTo(75, 1e-6));

    _change(c, 'PLATE', _box(340, 40, 10));
    expect([..._dims(c).map(_text)], ['205', '100', '340']);
    expect(_box2(c, 'VIEW1').$2, 190);
    _change(c, 'POST', _box(20, 20, 120));
    expect(_dims(c).map(_text), contains('120'));
    c.undo();
    c.undo();
    c.undo();
    expect([..._dims(c).map(_text)], ['180', '100', '300']);

    // Its post is gone.
    c.session.change(c.entities, remove: [_part(c, 1)]);
    expect(isLost(_dims(c).first), isTrue);
    expect(isLost(_dims(c).last), isFalse);
    expect(c.history.last, contains('1'));
  });

  test('dimensions on scaled, broken and slanted views follow', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '', 'S', '1:2', '0,-1000', '']);
    _type(c, ['DIMLINEAR', '-65,-975', '25,-975', '0,-900']);
    expect(_text(_dims(c).last), '180');
    // Without what is from 50 to 180 of the model.
    _type(c, ['VIEWBREAK', '-65,-975', '-50,-1000', '15,-1000']);
    expect(_text(_dims(c).last), '180');
    _move(c, [1], 25, 0);
    expect(_text(_dims(c).last), '205');

    final look = ViewDirection.isoSouthWest;
    _type(c, ['VIEWBASE', '', 'O', 'SW', '0,-3000', '']);
    final of = ModelView.decode(c.drawing.block('VIEW2')!.source)!.look;
    expect(of.z.dot(look.frame.z), closeTo(1, 1e-9));
    String at(double x, double y, double z) {
      final p = of.local(CadVec3(x, y, z));
      return '${p.x},${p.y - 3000}';
    }

    _type(c, ['DIMALIGNED', at(0, -100, 10), at(300, -100, 10), '0,-3300']);
    expect(_text(_dims(c).last), '300');
    _change(c, 'PLATE', _box(340, 40, 10));
    expect(_text(_dims(c).last), '340');
  });

  test('angles that change are marked', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '', 'O', 'T', '0,-1000', '']);
    final top = _box2(c, 'VIEW1');
    // From a corner of the plate to one of a post.
    final low = top.$3 - 1000;
    _type(c, [
      'DIMANGULAR', '', '-150,$low', '150,$low', '50,${low + 100}', //
      '-60,${low + 10}',
    ]);
    final was = _text(_dims(c).single);
    _move(c, [1], 0, 50);
    final now = _dims(c).single;
    expect(isLost(now) || _text(now) != was, isTrue);
  });

  group('a view that another program drew', () {
    // As it is after opening: a picture at 500, -1000 with its middle there.
    CadDrawing opened({double x = 1, bool hidden = false}) {
      final d = _model();
      final look = ViewDirection.isoSouthWest;
      final v = ModelView(
        look: Frame3(
          const CadVec3(100, 0, 50),
          look.across,
          look.up,
          look.frame.z,
        ),
        hidden: hidden,
        plain: true,
      );
      final posts = [
        for (final i in [0, 1]) d.modelSpace[i] as CadInsert,
      ];
      const at = CadVec3(500, -1000);
      d.blocks['*U9'] = CadBlock(
        '*U9',
        basePoint: at,
        entities: [
          for (final e in v.draw(modelPieces(posts, d.block)))
            transformEntity(e, CadMatrix.translation(at.x, at.y)),
        ],
        readView: () => CadSolidView(
          origin: v.look.origin,
          x: v.look.x * x,
          y: v.look.y,
          solids: const ['POST'],
        ),
      );
      d.modelSpace.add(const CadInsert(_p, block: '*U9', position: at));
      return d;
    }

    CadViewController open(CadDrawing d) {
      final c = CadViewController(d)
        ..attachViewport(const Size(800, 800))
        ..osnapOn = false
        ..polarOn = false;
      addTearDown(c.dispose);
      return c;
    }

    test('becomes one of ours that looks the same', () async {
      final d = opened();
      final was = d.block('*U9')!;
      final c = open(d);
      expect(d.block('*U9'), same(was));
      await c.viewsDrawn;
      final now = d.block('*U9')!;
      expect(ModelView.decode(now.source)!.shows, hasLength(2));
      expect(now.basePoint, CadVec3.zero);
      expect(now.entities, hasLength(was.entities.length));
      final a = was.entities.whereType<CadLine>().first;
      final b = now.entities.whereType<CadLine>().first;
      expect((a.start - was.basePoint - b.start).length, lessThan(1e-9));
      // Nothing for the person to save or undo.
      expect(c.session.canUndo, isFalse);
    });

    test('shows real sizes and follows its parts', () async {
      final c = open(opened());
      await c.viewsDrawn;
      final look = ViewDirection.isoSouthWest.frame;
      String at(double x, double y, double z) {
        final p = look.local(CadVec3(x - 100, y, z - 50));
        return '${p.x + 500},${p.y - 1000}';
      }

      _type(c, ['DIMALIGNED', at(0, 0, 100), at(200, 0, 100), '500,-800']);
      expect(_text(_dims(c).single), '200');
      final was = c.drawing.block('*U9')!;
      _move(c, [1], 25, 0);
      await c.viewsDrawn;
      final now = c.drawing.block('*U9')!;
      expect(now, isNot(same(was)));
      expect(now.entities.map((e) => e.props.color), {CadColor.byBlock});
      expect(_text(_dims(c).single), '225');
      c.undo();
      expect(_text(_dims(c).single), '200');
    });

    test('is right too when a part moves before it is known', () async {
      final quick = ViewKeeper.quick;
      addTearDown(() => ViewKeeper.quick = quick);
      ViewKeeper.quick = 0;
      final d = opened();
      final was = d.block('*U9')!;
      final c = open(d);
      await Future<void>.delayed(Duration.zero);
      expect(c.drawing.block('*U9')!.source, isNull);
      _move(c, [1], 25, 0);
      await c.viewsDrawn;
      final now = c.drawing.block('*U9')!;
      expect(ModelView.decode(now.source), isNotNull);
      double wide(CadBlock b) {
        final box = CadBounds();
        for (final e in b.entities.whereType<CadLine>()) {
          box
            ..add(e.start.x, e.start.y)
            ..add(e.end.x, e.end.y);
        }
        return box.maxX - box.minX;
      }

      expect(wide(now), greaterThan(wide(was) + 10));
    });

    test('has dashes for its hidden lines', () async {
      final c = open(opened(hidden: true));
      expect(c.drawing.linetypes, isNot(contains('HIDDEN')));
      await c.viewsDrawn;
      final view = ModelView.decode(c.drawing.block('*U9')!.source)!;
      expect(view.hidden, isTrue);
      expect(c.drawing.linetypes['HIDDEN']!.pattern, [3, -1.5]);
    });

    test('in the background when there is much', () async {
      final quick = ViewKeeper.quick;
      addTearDown(() => ViewKeeper.quick = quick);
      ViewKeeper.quick = 0;
      final c = open(opened());
      await c.viewsDrawn;
      expect(ModelView.decode(c.drawing.block('*U9')!.source), isNotNull);
    });

    test('stays a picture when it is not the same or is broken', () async {
      final d = opened(x: -1);
      d.blocks['*U8'] = CadBlock(
        '*U8',
        readView: () => throw const FormatException(),
      );
      final e = opened()..blocks['*U8'] = CadBlock('*U8', readView: () => null);
      final other = opened()..blocks['POST'] = _box(20, 20, 60).block('POST')!;
      for (final (drawing, known) in [(d, false), (e, true), (other, false)]) {
        final c = open(drawing);
        await c.viewsDrawn;
        expect(drawing.block('*U9')!.source, known ? isNotNull : isNull);
      }
    });

    test('marks sizes on it while it is a picture', () async {
      final d = opened(x: -1);
      CadDimension at(double x, double y) => CadDimension(
        _p,
        kind: CadDimensionKind.aligned,
        points: [CadVec3(x, y), CadVec3(x + 20, y), CadVec3(x, y + 9)],
      );
      // On the view, and on nothing.
      d.modelSpace.addAll([at(500, -1000), at(500, 3000)]);
      final c = open(d);
      await c.viewsDrawn;
      // Something else moves.
      _move(c, [2], 50, 0);
      expect(_dims(c).map(isLost), [false, false]);
      // One of its two parts moves, and then both change.
      _move(c, [1], 50, 0);
      expect(_dims(c).map(isLost), [true, false]);
      c.undo();
      expect(_dims(c).map(isLost), [false, false]);
      _change(c, 'POST', _box(20, 20, 120));
      expect(_dims(c).map(isLost), [true, false]);
    });

    test('marks sizes that are on none of its edges', () async {
      final c = open(opened());
      await c.viewsDrawn;
      final box = _box2(c, '*U9');
      // One on the empty middle of it, and one a little beside it.
      final x = box.$2 + 500.2;
      c.session.change(
        c.entities,
        add: [
          for (final (a, b) in [
            (const CadVec3(490, -1001), const CadVec3(512, -1001)),
            (CadVec3(x, -1001), CadVec3(x, -990)),
          ])
            CadDimension(
              _p,
              kind: CadDimensionKind.aligned,
              points: [a, b, a + const CadVec3(9, 9)],
            ),
        ],
      );
      expect(_dims(c), hasLength(2));
      expect(_dims(c).map(isLost), [false, false]);
      _change(c, 'POST', _box(20, 20, 120));
      expect(_dims(c).map(isLost), [true, true]);
    });
  });

  test('dimensions follow when a solid of another program is changed', () {
    // As those come: a skin, and true lines and circles for its edges.
    PartSource plate(double long) => PartSource.sheetMetal(
      SheetMetalPart(
        outline: rectangleLoop(0, 0, long, 60),
        thickness: 2,
        holes: [circleLoop(long - 30, 20, 8)],
      ),
    );
    final mesh = plate(100).mesh()!;
    final edges = partEdges(mesh);
    // Each side by itself, and that of the hole in one.
    final sides = <Object, List<List<int>>>{};
    for (var i = 0; i < mesh.triangleCount; i++) {
      final t = mesh.triangles.sublist(i * 3, i * 3 + 3);
      final n = mesh.normals[i];
      final isHole = t.every((k) {
        final p = mesh.points[k];
        return (CadVec3(p.x - 70, p.y - 20).length - 8).abs() < 1e-6;
      });
      final way = (n.x.round(), n.y.round(), n.z.round());
      (sides[isHole && way.$3 == 0 ? 'hole' : way] ??= []).add(t);
    }
    final d = CadDrawing(
      units: CadUnits.millimeters,
      blocks: {
        'P': CadBlock(
          'P',
          entities: [
            for (final e in edges)
              if (e is RoundEdge)
                CadCircle(_p, center: e.frame.origin, radius: e.radius)
              else
                CadLine(_p, start: e.points.first, end: e.points.last),
          ],
          readSurfaces: () => [
            for (final faces in sides.values)
              CadSurface(_p, points: mesh.points, faces: faces),
          ],
        ),
      },
      modelSpace: [const CadInsert(_p, block: 'P', position: CadVec3.zero)],
    );
    final c = CadViewController(d)
      ..attachViewport(const Size(800, 800))
      ..osnapOn = false
      ..polarOn = false;
    _type(c, ['VIEWBASE', '', 'O', 'T', '0,-1000', '']);
    // From the left side to the middle of the hole, and its length.
    _type(c, ['DIMLINEAR', '-50,-1030', '20,-1010', '0,-1100']);
    _type(c, ['DIMLINEAR', '-50,-1030', '50,-1030', '0,-1150']);
    expect(_dims(c).map(_text), ['70', '100']);
    c.session.redefine([plate(130).block('P')!]);
    expect(_dims(c).map(_text), ['100', '130']);
  });
}
