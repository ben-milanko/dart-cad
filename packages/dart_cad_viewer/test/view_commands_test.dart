// VIEWBASE, VIEWPROJ and FLATSHOT.
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

/// A block 60 wide, 40 deep and 20 high with a hole through it from above,
/// and a smaller one on top of it.
CadDrawing _model() {
  CadBlock part(
    String name,
    double x,
    double y,
    double z, {
    bool hole = false,
  }) => PartSource.solids([
    SolidFeature(
      kind: SolidKind.extrusion,
      sizes: {SolidSize.height: z},
      outline: rectangleLoop(0, 0, x, y),
      holes: [if (hole) circleLoop(x / 4, y / 2, 5)],
    ),
  ]).block(name)!;
  return CadDrawing(
    layers: {'0': const CadLayer('0'), 'OFF': const CadLayer('OFF', on: false)},
    units: CadUnits.millimeters,
    blocks: {
      'BASE': part('BASE', 60, 40, 20, hole: true),
      'TOP': part('TOP', 20, 20, 10),
    },
    modelSpace: [
      const CadInsert(_p, block: 'BASE', position: CadVec3.zero),
      const CadInsert(_p, block: 'TOP', position: CadVec3(40, 10, 20)),
      const CadInsert(
        CadEntityProps(layer: 'OFF'),
        block: 'BASE',
        position: CadVec3(500, 0),
      ),
    ],
  );
}

CadViewController _ctl([CadDrawing? d]) => CadViewController(d ?? _model())
  ..attachViewport(const Size(800, 800))
  ..osnapOn = false
  ..polarOn = false;

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

List<CadInsert> _views(CadViewController c) => [
  for (final e in c.entities)
    if (e is CadInsert && e.block.startsWith('VIEW')) e,
];

ModelView _view(CadViewController c, CadInsert i) =>
    ModelView.decode(c.drawing.block(i.block)!.source)!;

/// Width and height of what [i] draws, on the drawing.
(double, double) _size(CadViewController c, CadInsert i) {
  final b = CadBounds();
  for (final e in c.drawing.block(i.block)!.entities) {
    switch (e) {
      case CadLine():
        b
          ..add(e.start.x, e.start.y)
          ..add(e.end.x, e.end.y);
      case CadCircle():
        b
          ..add(e.center.x - e.radius, e.center.y - e.radius)
          ..add(e.center.x + e.radius, e.center.y + e.radius);
      default:
    }
  }
  return (b.width * i.scale.x, b.height * i.scale.x);
}

Matcher _is(double w, double h) => predicate<(double, double)>(
  (s) => (s.$1 - w).abs() < 1e-6 && (s.$2 - h).abs() < 1e-6,
  'is $w by $h',
);

int _on(CadViewController c, CadInsert i, String layer) => c.drawing
    .block(i.block)!
    .entities
    .where((e) => e.props.layer == layer)
    .length;

void main() {
  test('the whole model from the front, and the sides round it', () {
    final c = _ctl();
    _type(c, ['VIEWBASE']);
    expect(c.commandPrompt, contains('Enter for the whole model'));
    _type(c, ['', '0,-200']);
    final front = _views(c).single;
    // What is on a layer that is off isn't there.
    expect(_size(c, front), _is(60, 30));
    expect(front.position, const CadVec3(0, -200));
    expect(_on(c, front, DrawingView.hiddenLayer), 2);
    expect(c.drawing.layer(DrawingView.hiddenLayer)!.linetype, 'HIDDEN');

    // Not quite across or above, but put in line.
    _type(c, ['150,-190', '5,-100', '-150,-200', '0,-300', '150,-80', '']);
    expect(c.command, isNull);
    final [_, right, top, left, bottom, iso] = _views(c);
    expect(right.position, const CadVec3(150, -200));
    expect(top.position, const CadVec3(0, -100));
    expect(iso.position, const CadVec3(150, -80));
    expect(_size(c, right), _is(40, 30));
    expect(_size(c, top), _is(60, 40));
    void looks(CadInsert i, CadVec3 z) =>
        expect((_view(c, i).look.z - z).length, lessThan(1e-9));
    looks(right, const CadVec3(1, 0, 0));
    looks(top, CadVec3.unitZ);
    looks(left, const CadVec3(-1, 0, 0));
    looks(bottom, const CadVec3(0, 0, -1));
    looks(iso, const CadVec3(1, -1, 1).normalized());
    // In a view from a corner, hidden lines are in the way.
    expect(_on(c, iso, DrawingView.hiddenLayer), 0);
    // One step to undo each.
    c.undo();
    expect(_views(c), hasLength(5));
  });

  test('some parts, from another side and in the first angle', () {
    final c = _ctl();
    c.select([c.entities[1]]);
    _type(c, ['VIEWBASE', 'O', 'T', 'H', 'S', '2:1', '0,0']);
    final top = _views(c).single;
    expect(_size(c, top), _is(40, 40));
    expect(_view(c, top).shows.single.block, 'TOP');
    expect(_view(c, top).hidden, isFalse);
    _type(c, ['F', '100,0', 'U']);
    expect(_views(c), hasLength(1));
    _type(c, ['100,0', '']);
    expect(c.thirdAngle, isFalse);
    expect(_view(c, _views(c).last).look.z.x, closeTo(-1, 1e-9));
    expect(_size(c, _views(c).last), _is(20, 40));
  });

  test('what is asked can be left as it is, or be wrong', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '', 'O', '', 'S', '', 'S', 'big', 'S', '1:2', 'T']);
    expect(c.commandInput('12'), isFalse);
    _type(c, ['O', 'NW', '0,0', 'U']);
    expect(_views(c), isEmpty);
    _type(c, ['O', 'CURRENT', '10,0', '']);
    final v = _views(c).single;
    expect(v.scale.x, 0.5);
    expect(_view(c, v).look.z, CadVec3.unitZ);
    expect(_view(c, v).tangent, isFalse);
  });

  test('sides of a view that is there already', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '', 'S', '1:2', '0,-200', '']);
    c.clearSelection();
    _type(c, ['VIEWPROJ']);
    expect(c.commandPrompt, 'Select a 2D view');
    c.tapAt(c.toScreen(const Offset(-15, -200)));
    _type(c, ['100,-200', '']);
    final [front, right] = _views(c);
    expect(right.scale.x, 0.5);
    expect(right.position.y, front.position.y);
    expect(_size(c, right), _is(20, 15));

    c.select([right]);
    _type(c, ['VIEWPROJ', '200,-200', '']);
    expect(_view(c, _views(c).last).look.z.y, closeTo(1, 1e-9));
  });

  test('FLATSHOT leaves lines', () {
    final c = _ctl();
    final before = c.entities.length;
    _type(c, ['FLATSHOT', '', '0,-100']);
    expect(c.command, isNull);
    final made = c.entities.skip(before);
    expect(made.whereType<CadInsert>(), isEmpty);
    // The hole seen from above, as everything in the plan is.
    expect(made.whereType<CadCircle>(), hasLength(1));
    expect(made.every((e) => e.props.layer != '0'), isTrue);
  });

  test('on a sheet, at a scale that fits it', () {
    final c = _ctl()..newLayout();
    expect(c.layout, isNotNull);
    _type(c, ['VIEWBASE', '100,100', '200,100', '']);
    final [front, right] = _views(c);
    final u = c.layout!.unitsPerMm ?? 1;
    expect(front.scale.x / u, anyOf(1, 0.5));
    expect(right.position.y, front.position.y);
  });

  test('says so when there is nothing to draw', () {
    final c = _ctl(
      CadDrawing(
        modelSpace: const [
          CadLine(_p, start: CadVec3.zero, end: CadVec3(9, 9)),
        ],
      ),
    );
    _type(c, ['VIEWBASE', '']);
    expect(c.command, isNull);
    c.select(c.entities);
    _type(c, ['VIEWBASE']);
    expect(c.command!.selecting, isTrue);
  });

  test('follows the pointer before it is placed', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '']);
    c.hover(c.toScreen(const Offset(0, -100)));
    final front = c.command!.ghost!;
    expect(front.entities, isNotEmpty);
    expect(c.command!.ghost, same(front));
    _type(c, ['0,-100']);
    c.hover(c.toScreen(const Offset(100, -90)));
    expect(c.command!.ghost, isNot(same(front)));
    final m = c.command!.ghostMatrix(const Offset(100, -90), 0);
    expect(m.map(CadVec3.zero), const CadVec3(100, -100));
    expect(c.command!.readout(const Offset(100, -90)), '1:1');
  });
}
