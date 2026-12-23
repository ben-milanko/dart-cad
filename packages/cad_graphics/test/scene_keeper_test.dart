import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadLine _line(double x, double y, double z) =>
    CadLine(_p, start: CadVec3(x, y), end: CadVec3(x + 5, y, z));

CadInsert _insert(String block, double x, {List<CadVec3> clip = const []}) =>
    CadInsert(_p, block: block, position: CadVec3(x, 0), clip: clip);

/// A plate with an edge, [s] wide.
CadBlock _plate(String name, double s, {CadScan? scan}) => CadBlock(
  name,
  entities: [_line(0, 0, s), _line(s, 0, 0)],
  scan: scan,
  readSurfaces: () => [
    CadSurface(
      _p,
      points: [CadVec3.zero, CadVec3(s, 0), CadVec3(s, s), CadVec3(0, s, 1)],
      faces: const [
        [0, 1, 2, 3],
      ],
    ),
  ],
);

CadDrawing _drawing() => CadDrawing(
  layers: {'0': const CadLayer('0'), 'A': const CadLayer('A')},
  blocks: {
    'P': _plate('P', 10),
    'Q': _plate('Q', 20),
    'RACK': CadBlock('RACK', entities: [_insert('P', 0), _insert('Q', 50)]),
    'ARROW': CadBlock('ARROW', entities: [_line(0, 0, 0)]),
  },
  modelSpace: [
    _line(0, 0, 0),
    _insert('P', 0),
    _insert('P', 100),
    _insert('RACK', 200),
    _insert(
      'RACK',
      300,
      clip: const [
        CadVec3(0, -5),
        CadVec3(12, -5),
        CadVec3(12, 5),
        CadVec3(0, 5),
      ],
    ),
    const CadRay(_p, start: CadVec3(1, 2, 3), direction: CadVec3(1, 0)),
    const CadText(
      CadEntityProps(layer: 'A'),
      text: 'note',
      position: CadVec3(5, 5, 5),
      height: 2,
    ),
    const CadHatch(
      _p,
      solid: true,
      loops: [
        [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(9, 0),
          CadPolylineVertex(9, 9),
        ],
      ],
    ),
    const CadLeader(
      _p,
      vertices: [CadVec3(0, 0), CadVec3(9, 9)],
      arrowBlock: 'ARROW',
      arrowSize: 2,
    ),
    _insert('Q', 400),
  ],
);

/// That [a] is what gathering everything gives.
void _expectSame(CadScene a, CadScene b) {
  expect(a.layers, b.layers);
  expect(a.texts, b.texts);
  expect(a.faces, b.faces);
  expect(a.normals, b.normals);
  expect(a.rings, b.rings);
  // They may measure from another point.
  final to = a.origin - b.origin;
  void near(List<double> a, List<double> b) {
    expect(a, hasLength(b.length));
    for (var i = 0; i < a.length; i++) {
      final by = [to.x, to.y, to.z][i % 3];
      // An endless line is as long as the rest is large.
      expect(a[i] + by, closeTo(b[i], 1e-6 * math.max(1, b[i].abs())));
    }
  }

  near(a.corners, b.corners);
  near(a.lines, b.lines);
  expect(a.items, hasLength(b.items.length));
  for (final (i, x) in a.items.indexed) {
    final y = b.items[i];
    expect(
      (x.source, x.ofPart, x.corners, x.faces, x.lines, x.rings, x.moved),
      (y.source, y.ofPart, y.corners, y.faces, y.lines, y.rings, y.moved),
    );
    // A leader makes its arrow anew each time.
    expect(
      [...?x.place?.path.map((i) => i.block)],
      [...?y.place?.path.map((i) => i.block)],
    );
    expect(
      x.place?.matrix.map(const CadVec3(1, 2, 3)),
      y.place?.matrix.map(const CadVec3(1, 2, 3)),
    );
    expect(x.isEmpty, y.isEmpty);
    if (x.isEmpty) continue;
    expect((x.low + to - y.low).length, lessThan(1e-9));
    expect((x.high + to - y.high).length, lessThan(1e-9));
  }
}

void main() {
  late CadDrawing d;
  late CadSceneKeeper keeper;
  late CadScene before;
  setUp(() {
    d = _drawing();
    keeper = CadSceneKeeper();
    before = keeper.of(d);
    _expectSame(before, CadScene.of(d));
  });

  /// The primitives of [e] in the scene after an edit are those it had.
  void expectKept(CadScene after, CadEntity e, bool kept) => expect(
    identical(
      after.itemsOf(e).first.primitive,
      before.itemsOf(e).first.primitive,
    ),
    kept,
  );

  test('gathers only what an edit changed', () {
    final es = d.modelSpace;
    es[2] = _insert('P', 130);
    es.add(_line(1, 1, 1));
    es.removeAt(0);
    final after = keeper.of(d);
    _expectSame(after, CadScene.of(d));
    for (final e in [es[0], es[2], es[4], es[5], es[6], es[7], es[8]]) {
      expectKept(after, e, true);
    }
    // And once more, in another order.
    es.insert(0, es.removeLast());
    _expectSame(keeper.of(d), CadScene.of(d));
  });

  test('a scene that was moved in gives one that is not', () {
    before.move(before.itemsOf(d.modelSpace[1]), CadMatrix.translation(5, 0));
    expect(before.itemsOf(d.modelSpace[1]).first.moved, isNotNull);
    _expectSame(keeper.of(d), CadScene.of(d));
  });

  test('a changed block changes what shows it, however deep', () {
    d.blocks['P'] = _plate('P', 15);
    d.invalidateIndexes();
    final after = keeper.of(d), es = d.modelSpace;
    _expectSame(after, CadScene.of(d));
    expectKept(after, es[1], false);
    expectKept(after, es[3], false);
    expectKept(after, es[9], true);
    before = after;
    // Editing a block swaps what is in its list.
    d.block('Q')!.entities[0] = _line(3, 3, 3);
    final then = keeper.of(d);
    _expectSame(then, CadScene.of(d));
    expectKept(then, es[1], true);
    expectKept(then, es[3], false);
    before = then;
    d.block('ARROW')!.entities.add(_line(3, 3, 3));
    final last = keeper.of(d);
    _expectSame(last, CadScene.of(d));
    expectKept(last, es[8], false);
    expectKept(last, es[9], true);
    d.blocks.remove('Q');
    d.invalidateIndexes();
    _expectSame(keeper.of(d), CadScene.of(d));
  });

  test('hiding leaves out, and layers change everything', () {
    final es = d.modelSpace, hidden = {es[1], es[6]};
    _expectSame(keeper.of(d, hidden: hidden), CadScene.of(d, hidden: hidden));
    _expectSame(keeper.of(d), CadScene.of(d));
    before = keeper.of(d);
    d.layers['0'] = const CadLayer('0', color: CadIndexColor(3));
    d.invalidateIndexes();
    final after = keeper.of(d);
    _expectSame(after, CadScene.of(d));
    expectKept(after, es[9], false);
    expect(after.itemsOf(es[9]).first.primitive.color, isNot(0xFFFFFF));
    before = after;
    d.layers['B'] = const CadLayer('B');
    expectKept(keeper.of(d), es[9], false);
  });

  test('a viewport that shows layers its own way gathers all again', () {
    CadViewport seen({
      List<String> frozen = const [],
      Map<String, CadLayerLook> looks = const {},
    }) => CadViewport(
      _p,
      center: CadVec3.zero,
      width: 10,
      height: 10,
      viewCenter: CadVec3.zero,
      viewHeight: 10,
      frozenLayers: frozen,
      layerLooks: looks,
    );
    const red = CadLayerLook(color: CadIndexColor(1));
    for (final v in [
      seen(frozen: ['A']),
      seen(frozen: ['A'], looks: {'0': red}),
      seen(looks: {'A': red}),
      null,
    ]) {
      final after = keeper.of(d, through: v), all = CadScene.of(d, through: v);
      _expectSame(after, all);
      expect(
        [for (final i in after.items) i.primitive.color],
        [for (final i in all.items) i.primitive.color],
      );
    }
    before = keeper.of(d, through: seen());
    expectKept(keeper.of(d, through: seen()), d.modelSpace[9], true);
  });

  test('starts from another point when everything went far away', () {
    d.modelSpace
      ..clear()
      ..add(_insert('P', 5e7));
    final after = keeper.of(d);
    _expectSame(after, CadScene.of(d));
    expect(after.origin.x, 5e7);
  });

  test('another drawing takes nothing over', () {
    final other = _drawing();
    _expectSame(keeper.of(other), CadScene.of(other));
  });
}
