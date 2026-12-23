import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadLine _line(double x0, double y0, double x1, double y1, [double z = 0]) =>
    CadLine(_p, start: CadVec3(x0, y0, z), end: CadVec3(x1, y1, z));

List<CadEntity> _box(double long, double wide, {CadEntityProps props = _p}) => [
  for (final (a, b) in [
    (CadVec3.zero, CadVec3(long, 0)),
    (CadVec3(long, 0), CadVec3(long, wide)),
    (CadVec3(long, wide), CadVec3(0, wide)),
    (CadVec3(0, wide), CadVec3.zero),
  ])
    CadLine(props, start: a, end: b),
];

CadBlock _block(
  String name,
  List<CadEntity> entities, {
  CadVec3 base = CadVec3.zero,
}) => CadBlock(name, basePoint: base, entities: entities);

/// A part of which nothing but the edges is known, as another program draws
/// it.
CadBlock _part(String name, List<CadEntity> entities) =>
    CadBlock(name, entities: entities, readSurfaces: () => const []);

CadInsert _insert(
  String block, {
  CadVec3 at = CadVec3.zero,
  int columns = 1,
  double step = 0,
}) => CadInsert(
  _p,
  block: block,
  position: at,
  columns: columns,
  columnSpacing: step,
);

CadViewport _view({
  double x = 0,
  double size = 200,
  double viewHeight = 200,
  CadVec3 direction = CadVec3.unitZ,
  List<String> frozen = const [],
}) => CadViewport(
  _p,
  center: CadVec3(x, 0),
  width: size,
  height: size,
  viewCenter: CadVec3.zero,
  viewHeight: viewHeight,
  viewDirection: direction,
  frozenLayers: frozen,
);

CadDimension _dim(
  double x0,
  double y0,
  double x1,
  double y1, {
  String text = '',
  CadDimensionKind kind = CadDimensionKind.aligned,
}) => CadDimension(
  _p,
  kind: kind,
  text: text,
  points: [
    CadVec3(x0, y0),
    CadVec3(x1, y1),
    if (kind.pointCount > 2) CadVec3(x0, y0 - 10),
  ],
).redrawn()!;

class _Sheet {
  _Sheet(
    List<CadEntity> model,
    List<CadBlock> blocks,
    List<CadEntity> dims, {
    List<CadViewport>? views,
  }) : drawing = CadDrawing(
         modelSpace: model,
         blocks: {
           for (final b in blocks) b.name: b,
           '*Paper_Space': CadBlock(
             '*Paper_Space',
             entities: [
               _view(),
               ...views ?? [_view()],
               ...dims,
             ],
           ),
         },
         layouts: const [CadLayout('A', block: '*Paper_Space')],
       );

  final CadDrawing drawing;
  late final s = CadEditSession(drawing);
  List<CadEntity> get model => drawing.modelSpace;
  List<CadEntity> get paper => drawing.block('*Paper_Space')!.entities;
  CadDimension get dim => paper.whereType<CadDimension>().last;
  CadViewport get view => paper.whereType<CadViewport>().last;
  double get size =>
      dim.measurement! * dim.style.number(CadDimVar.lengthFactor);

  void redefine(CadBlock b) => s.redefine([b]);
}

void main() {
  test('a part that another block of its name replaces', () {
    final t = _Sheet([_insert('P')], [_part('P', _box(50, 20))], [
      _dim(0, 0, 50, 0),
    ]);
    t.redefine(_part('P', _box(80, 20)));
    expect(t.size, closeTo(80, 1e-9));
    expect(t.s.lastLost, 0);
    t.s.undo();
    expect(t.size, closeTo(50, 1e-9));
    t.s.redo();
    expect(t.size, closeTo(80, 1e-9));
    // Edited from the inside.
    final list = t.drawing.block('P')!.entities;
    final next = _box(90, 20);
    t.s.change(list, replace: {for (var i = 0; i < 4; i++) list[i]: next[i]});
    expect(t.size, closeTo(90, 1e-9));
    // What isn't on it stays, and so does a part nothing is on.
    final before = t.dim;
    t.s.change(t.model, add: [_insert('P', at: const CadVec3(0, 60))]);
    expect(t.dim, same(before));
  });

  test('erased, moved, exploded', () {
    final part = _insert('P');
    final t = _Sheet([part], [_part('P', _box(50, 20))], [_dim(0, 0, 50, 0)]);
    t.s.transform(t.model, [part], CadMatrix.translation(5, 7));
    expect(t.dim.points[1], const CadVec3(55, 7));
    expect(t.size, closeTo(50, 1e-9));
    t.s.undo();
    t.s.change(t.model, remove: [part]);
    expect(t.s.lastLost, 1);
    expect(isLost(t.dim), isTrue);
    expect(t.dim.picture.whereType<CadMText>().single.text, '?');
    // Marked once.
    expect(markLost(t.dim), same(t.dim));
    t.s.undo();
    expect(isLost(t.dim), isFalse);
    // Its lines are still in the same place.
    t.s.change(t.model, remove: [part], add: _box(50, 20));
    expect(isLost(t.dim), isFalse);
  });

  test('inside other blocks, and in an array', () {
    final inner = _insert('P', at: const CadVec3(10, 0));
    final t = _Sheet(
      [_insert('RACK', columns: 2, step: 70)],
      [
        _part('P', _box(50, 20)),
        _block('RACK', [inner], base: const CadVec3(10, 0)),
      ],
      [_dim(70, 0, 120, 0)],
    );
    t.redefine(_part('P', _box(60, 20)));
    expect(t.dim.points[1], const CadVec3(130, 0));
    // The part moves in the rack, then is another of the same block.
    final rack = t.drawing.block('RACK')!.entities;
    t.s.transform(rack, [inner], CadMatrix.translation(0, 5));
    expect(t.dim.points[0], const CadVec3(70, 5));
    t.redefine(
      _block('RACK', [
        _insert('P', at: const CadVec3(12, 5)),
        _line(0, 0, 1, 1),
      ], base: const CadVec3(10, 0)),
    );
    expect(t.dim.points[0].x, closeTo(72, 1e-9));
    // One that stays while something else comes.
    t.s.change(t.drawing.block('RACK')!.entities, add: [_line(0, 0, 2, 2)]);
    expect(t.dim.points[0].x, closeTo(72, 1e-9));
    // Fewer copies.
    t.s.change(t.model, replace: {t.model.single: _insert('RACK')});
    expect(isLost(t.dim), isTrue);
    t.s.undo();
    t.redefine(_block('RACK', [_line(0, 0, 1, 1)]));
    expect(isLost(t.dim), isTrue);
  });

  test('blocks of a drawing in two dimensions', () {
    final t = _Sheet([_insert('B')], [_block('B', _box(50, 20))], [
      _dim(0, 0, 50, 0),
    ]);
    t.s.transform(t.model, t.model.toList(), CadMatrix.translation(3, 0));
    expect(t.dim.points[0], const CadVec3(3, 0));
    t.redefine(_block('B', [..._box(50, 20), _line(0, 0, 5, 5)]));
    expect(isLost(t.dim), isFalse);
    t.redefine(_block('B', [_line(0, 0, 5, 5)]));
    expect(isLost(t.dim), isTrue);
  });

  test('a point in a block of lines', () {
    final was = _block('B', [_line(0, 0, 10, 0), _line(10, 0, 10, 10)]);
    CadBlock now(List<CadEntity> e) => _block('B', e);
    const end = CadVec3(10, 0), on = CadVec3(4, 0);
    expect(followInBlock(was, now([was.entities.first]), end), end);
    final longer = now([_line(0, 0, 20, 0), _line(20, 0, 20, 10)]);
    expect(followInBlock(was, longer, end), const CadVec3(20, 0));
    expect(followInBlock(was, longer, on), const CadVec3(8, 0));
    expect(followInBlock(was, longer, const CadVec3(5, 5)), isNull);
    expect(followInBlock(was, now([_line(10, 0, 11, 0)]), end), end);
    expect(followInBlock(was, now(const []), end), isNull);
  });

  test('a viewport that changes takes them along', () {
    final t = _Sheet(
      [_insert('P')],
      [_part('P', _box(50, 20))],
      // One of them is of nothing that shows.
      [_dim(-60, -60, -20, -60), _dim(0, 0, 50, 0)],
    );
    final still = t.paper.whereType<CadDimension>().first;
    t.s.adjust(t.paper, t.view, copyViewport(t.view, viewHeight: 100));
    expect(t.dim.points[1], const CadVec3(100, 0));
    expect(t.size, closeTo(50, 1e-9));
    expect(t.paper.whereType<CadDimension>().first, same(still));
    t.s.change(
      t.paper,
      replace: {
        t.view: copyViewport(t.view, viewCenter: const CadVec3(-500, 0)),
      },
    );
    expect(t.dim.points[0].x, closeTo(1000, 1e-9));
    // Out of the window it still belongs to the part.
    t.redefine(_part('P', _box(60, 20)));
    expect(t.size, closeTo(60, 1e-9));
    t.s.adjust(
      t.paper,
      t.view,
      copyViewport(t.view, viewCenter: CadVec3.zero, viewHeight: 200),
    );
    expect(t.dim.points[1].x, closeTo(60, 1e-9));
    expect(t.dim.points[0].x, closeTo(0, 1e-9));
  });

  test('views from a corner and from the side', () {
    const corner = CadVec3(1, -1, 1);
    final view = _view(direction: corner);
    CadVec3 at(double x, double y) => view.toSheet(CadVec3(x, y));
    final a = at(0, 0), b = at(50, 0);
    final t = _Sheet(
      [_insert('P')],
      [_part('P', _box(50, 20))],
      [
        showingLength(
          _dim(a.x, a.y, b.x, b.y),
          CadVec3.zero,
          const CadVec3(50, 0),
        ),
      ],
      views: [view],
    );
    expect(t.size, closeTo(50, 1e-9));
    t.redefine(_part('P', _box(80, 20)));
    expect(t.size, closeTo(80, 1e-9));
    // From the end of it, it has no length.
    t.s.adjust(
      t.paper,
      t.view,
      copyViewport(t.view, viewDirection: const CadVec3(1, 0)),
    );
    expect(isLost(t.dim), isTrue);

    // An edge seen end on is a point.
    final side = _Sheet(
      [_insert('P')],
      [_part('P', _box(50, 20))],
      [_dim(0, 0, 50, 0)],
      views: [_view(direction: const CadVec3(0, -1))],
    );
    side.redefine(_part('P', _box(70, 20)));
    expect(side.size, closeTo(70, 1e-9));
  });

  test('holes: from the middle, and their size', () {
    List<CadEntity> plate(double r, [double x = 0]) => [
      ..._box(50, 20),
      for (var i = 0; i < 36; i++)
        _line(
          x + r * math.cos(i * math.pi / 18),
          r * math.sin(i * math.pi / 18),
          x + r * math.cos((i + 1) * math.pi / 18),
          r * math.sin((i + 1) * math.pi / 18),
        ),
    ];
    // Knows the hole, as whoever knows about parts does.
    CadVec3? follow(CadBlock was, CadBlock now, CadVec3 p) {
      (CadVec3, double) hole(CadBlock b) {
        final l = [for (final e in b.entities.skip(4)) (e as CadLine).start];
        final c = l.reduce((a, b) => a + b) * (1 / l.length);
        return (c, (l.first - c).length);
      }

      final (c, r) = hole(was);
      final (d, s) = hole(now);
      return (p - c).length < r * 1.01 ? d + (p - c) * (s / r) : p;
    }

    final radius = _dim(0, 0, 5, 0, kind: CadDimensionKind.radius);
    final across = _dim(-5, 0, 5, 0, kind: CadDimensionKind.diameter);
    final off = _dim(0, 0, 9, 0, kind: CadDimensionKind.radius);
    final t = _Sheet([_insert('P')], [_part('P', plate(5))], [
      off,
      radius,
      across,
      _dim(0, 0, 50, 20),
    ])..s.followPoint = follow;
    t.redefine(_part('P', plate(8, 4)));
    final [o, r, d, far] = t.paper.whereType<CadDimension>().toList();
    expect(r.measurement, closeTo(8, 1e-6));
    expect(r.points[0].x, closeTo(4, 1e-6));
    expect(d.measurement, closeTo(16, 1e-6));
    expect(far.points[0].x, closeTo(4, 1e-6));
    expect(isLost(o), isTrue, reason: 'over a hole of another size');
    t.s.adjust(t.paper, t.view, copyViewport(t.view, viewHeight: 100));
    final again = t.paper.whereType<CadDimension>().elementAt(1);
    expect(again.measurement, closeTo(16, 1e-6));
    expect(
      again.style.number(CadDimVar.lengthFactor) * again.measurement!,
      closeTo(8, 1e-6),
    );
    // As part of something else, the middle is still there.
    t.s.change(
      t.model,
      remove: t.model.toList(),
      add: [_insert('Q')],
      blocks: [_part('Q', plate(8, 4))],
    );
    expect(isLost(t.dim), isFalse);
  });

  test('on the outline of something round there is no edge', () {
    final t = _Sheet([_insert('P')], [_part('P', _box(50, 20))], [
      _dim(10, 5, 30, 15),
    ]);
    t.redefine(_part('P', [..._box(50, 20)]));
    expect(isLost(t.dim), isFalse);
    t.redefine(_part('P', _box(50, 30)));
    expect(isLost(t.dim), isTrue);
    t.s.undo();
    t.s.change(t.model, remove: t.model.toList());
    expect(isLost(t.dim), isTrue);
  });

  test('one end that is known is not enough', () {
    final t = _Sheet([_insert('P')], [_part('P', _box(50, 20))], [
      _dim(50, 0, 20, 8),
    ]);
    t.redefine(_part('P', _box(60, 20)));
    expect(isLost(t.dim), isTrue);
    t.s.undo();
    t.s.adjust(t.paper, t.view, copyViewport(t.view, viewHeight: 100));
    expect(t.dim.points[1], const CadVec3(40, 16));
    expect(isLost(t.dim), isFalse);
  });

  test('with one end on an object of the model', () {
    final line = _line(0, -40, 0, 40);
    final t = _Sheet([line, _insert('P')], [_part('P', _box(50, 20))], [
      _dim(0, -40, 50, 0),
    ]);
    t.paper.last = attachThroughViewport(t.dim, t.view, [line]);
    expect(t.dim.links[0], isNotNull);
    t.s.adjust(t.paper, t.view, copyViewport(t.view, viewHeight: 100));
    expect(t.dim.points[0], const CadVec3(0, -80));
    expect(t.dim.points[1], const CadVec3(100, 0));
    t.s.change(t.model, replace: {line: _line(-5, -40, -5, 40)});
    expect(t.dim.points[0], const CadVec3(-10, -80));
    t.redefine(_part('P', _box(60, 20)));
    expect(t.dim.points[1], const CadVec3(120, 0));
    expect(isLost(t.dim), isFalse);
  });

  test('places along an edge, and edits by the list they are in', () {
    final t = _Sheet([_insert('P')], [_part('P', _box(50, 20))], [
      _dim(25, 0, 25, 20),
    ]);
    t.drawing.layers['0'] = const CadLayer('0');
    final list = t.drawing.block('P')!.entities, next = _box(50, 30);
    t.s.redefine(
      const [],
      replace: {
        list: {for (var i = 0; i < 4; i++) list[i]: next[i]},
      },
    );
    expect(t.size, closeTo(30, 1e-9));
    t.s.change(
      t.model,
      remove: t.model.toList(),
      add: [_insert('Q')],
      blocks: [_part('Q', _box(60, 30))],
    );
    expect(isLost(t.dim), isFalse);
  });

  test('typed sizes are marked when the size is another', () {
    for (final (text, marked, plain) in [
      ('50', '50 ?', '50'),
      ('<> long', '80.0000 long', '<> long'),
    ]) {
      final t = _Sheet([_insert('P')], [_part('P', _box(50, 20))], [
        _dim(0, 0, 50, 0, text: text),
      ]);
      t.redefine(_part('P', _box(80, 20)));
      expect(t.dim.picture.whereType<CadMText>().single.text, marked);
      final d = markLost(t.dim);
      expect(isLost(d), isTrue);
      final again = unmarkLost(d, null);
      expect(again.text, plain);
      expect(isLost(again), isFalse);
      expect(unmarkLost(again, null), same(again));
    }
    const red = CadDimStyle('S', {CadDimVar.textColor: CadIndexColor(3)});
    expect(
      unmarkLost(
        markLost(_dim(0, 0, 5, 0)),
        red,
      ).style.color(CadDimVar.textColor),
      const CadIndexColor(3),
    );
  });

  test('what is hidden is not what was measured', () {
    const layer = CadEntityProps(layer: 'Hidden');
    final t = _Sheet(
      [_insert('P')],
      [_part('P', _box(50, 20, props: layer))],
      [_dim(0, 0, 50, 0)],
      views: [
        _view(frozen: ['HIDDEN']),
      ],
    );
    t.redefine(_part('P', _box(80, 20, props: layer)));
    expect(t.size, closeTo(50, 1e-9));
    expect(isLost(t.dim), isFalse);
  });

  test('a block that holds itself', () {
    final t = _Sheet(
      [_insert('P'), _insert('LOOP')],
      [
        _part('P', _box(50, 20)),
        _block('LOOP', [_insert('LOOP')]),
      ],
      [_dim(0, 0, 50, 0)],
    );
    t.redefine(_part('P', _box(80, 20)));
    expect(t.size, closeTo(80, 1e-9));
  });
}
