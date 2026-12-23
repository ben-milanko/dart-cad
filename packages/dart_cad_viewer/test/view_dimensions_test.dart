// Dimensions on 2D views of 3D parts show the size of the part, whatever the
// scale of the view and what is left out of it.
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

/// A bar 1000 long, 40 deep and 20 high with an end at the origin, and a
/// sheet with a viewport that shows it from above at 1:10.
CadDrawing _bar() => CadDrawing(
  units: CadUnits.millimeters,
  blocks: {
    'BAR': PartSource.solids([
      SolidFeature(
        kind: SolidKind.extrusion,
        sizes: const {SolidSize.height: 20},
        outline: rectangleLoop(0, 0, 1000, 40),
      ),
    ]).block('BAR')!,
    '*Paper_Space': CadBlock(
      '*Paper_Space',
      entities: [
        for (final (x, w) in [(0.0, 1000.0), (100.0, 200.0)])
          CadViewport(
            _p,
            center: CadVec3(x, 0),
            width: w,
            height: 100,
            viewCenter: const CadVec3(500, -200),
            viewHeight: 1000,
          ),
      ],
    ),
  },
  modelSpace: [const CadInsert(_p, block: 'BAR', position: CadVec3.zero)],
  layouts: const [CadLayout('Sheet', block: '*Paper_Space')],
);

CadViewController _ctl() => CadViewController(_bar())
  ..attachViewport(const Size(800, 800))
  ..osnapOn = false
  ..polarOn = false;

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

/// With the bar from the front, its middle at (500, -200).
CadViewController _front() {
  final c = _ctl();
  _type(c, ['VIEWBASE', '', '500,-200', '']);
  return c;
}

CadInsert _view(CadViewController c) =>
    c.entities.whereType<CadInsert>().lastWhere((e) => e.block == 'VIEW1');

List<CadDimension> _dims(List<CadEntity> es) => [...es.whereType()];

/// The text a dimension has.
String _text(CadDimension d) => d.picture
    .map(
      (e) => switch (e) {
        CadText(:final text) => text,
        CadMText(:final text) => text,
        _ => '',
      },
    )
    .join();

String _last(CadViewController c) => _text(_dims(c.entities).last);

/// Leaves out what is from 100 to 900 of the bar.
void _break(CadViewController c) =>
    _type(c, ['VIEWBREAK', '500,-190', '100,-200', '900,-200']);

void main() {
  test('across a break, drawn before and after it', () {
    final c = _front();
    _type(c, ['DIMLINEAR', '0,-210', '1000,-210', '500,-250']);
    expect(_last(c), '1000');
    _break(c);
    // The ends moved in by half of 800 less the gap of 15.
    var d = _dims(c.entities).single;
    expect(d.points[0].x, closeTo(392.5, 1e-6));
    expect(d.points[1].x, closeTo(607.5, 1e-6));
    expect(d.points[2].y, closeTo(-250, 1e-6));
    expect(d.measurement, closeTo(215, 1e-6));
    expect(_text(d), '1000');

    _type(c, ['DIMALIGNED', '392.5,-190', '607.5,-190', '500,-160']);
    expect(_last(c), '1000');
    // On one side of it, and up, nothing is left out.
    _type(c, ['DIMLINEAR', '392.5,-190', '492.5,-190', '450,-170']);
    expect(_last(c), '100');
    _type(c, ['DIMLINEAR', '392.5,-190', '392.5,-210', '380,-200']);
    expect(_last(c), '20');
    // Going on from one across the break.
    _type(c, ['DIMLINEAR', '392.5,-190', '442.5,-190', '420,-140']);
    _type(c, ['DIMCONTINUE', '607.5,-190', '']);
    expect(_last(c), '950');

    // Put back, everything is as long as it says.
    c.select([_view(c)]);
    _type(c, ['VIEWBREAK', 'R']);
    d = _dims(c.entities).first;
    expect(d.points[1].x, closeTo(1000, 1e-6));
    expect(
      [for (final d in _dims(c.entities)) _text(d)],
      [
        '1000', '1000', '100', '20', '50', '950', //
      ],
    );
    for (final d in _dims(c.entities)) {
      expect(d.style.number(CadDimVar.lengthFactor), closeTo(1, 1e-9));
    }
    c.undo();
    expect(_dims(c.entities).first.measurement, closeTo(215, 1e-6));
  });

  test('an end in the gap, and one that is moved over it', () {
    final c = _front();
    _break(c);
    _type(c, ['DIMLINEAR', '392.5,-190', '500,-190', '450,-170']);
    expect(isLost(_dims(c.entities).single), isTrue);
    expect(_last(c), '?');
    expect(c.history.last, contains('red question mark'));

    // Its end goes on to the other end of the bar.
    void drag(double x) {
      final d = _dims(c.entities).last;
      final g = gripsOf(d).firstWhere((g) => g.x == d.points[1].x);
      c.replaceEntity(d, c.withGripAt(d, g, Offset(x, -190)));
    }

    drag(607.5);
    expect(_last(c), '1000');
    drag(492.5);
    expect(_last(c), '100');
    drag(501);
    expect(_last(c), '?');
    // Off the view it is as long as it is.
    drag(492.5);
    drag(792.5);
    expect(_last(c), '400');
    drag(607.5);
    expect(_last(c), '1000');
  });

  test('angles', () {
    final c = _front();
    _type(c, [
      'DIMANGULAR', '', '0,-210', '1000,-190', '1000,-210', '700,-205', //
    ]);
    final before = _last(c);
    expect(before, contains('°'));
    _break(c);
    expect(isLost(_dims(c.entities).single), isTrue);
    _type(c, [
      'DIMANGULAR', '', '392.5,-210', '607.5,-190', '607.5,-210', //
      '560,-205',
    ]);
    expect(isLost(_dims(c.entities).last), isTrue);
    expect(c.history.last, contains('red question mark'));
    // One that is the same on the part.
    _type(c, [
      'DIMANGULAR', '', '392.5,-210', '392.5,-190', '607.5,-210', //
      '420,-190',
    ]);
    expect(_last(c), contains('90'));
    c.select([_view(c)]);
    _type(c, ['VIEWBREAK', 'R']);
    final all = _dims(c.entities);
    expect(all.where(isLost), isEmpty);
    expect(_text(all.first), before);
  });

  test('radius, diameter and angle of what is on a view', () {
    final plate = PartSource.solids([
      SolidFeature(
        kind: SolidKind.extrusion,
        sizes: const {SolidSize.height: 10},
        outline: rectangleLoop(0, 0, 200, 100),
        holes: [circleLoop(50, 50, 15)],
      ),
    ]).block('PLATE')!;
    final d = _bar();
    d.blocks['PLATE'] = plate;
    d.modelSpace[0] = const CadInsert(
      _p,
      block: 'PLATE',
      position: CadVec3(0, 0),
    );
    d.invalidateIndexes();
    final c = CadViewController(d)
      ..attachViewport(const Size(800, 800))
      ..osnapOn = false
      ..polarOn = false;
    // Half as large, the hole is at 475, -200.
    _type(c, ['VIEWBASE', '', 'O', 'T', 'S', '1:2', '500,-200', '']);
    c.zoomExtents();
    _type(c, ['DIMDIAMETER', '482.5,-200', '490,-190']);
    expect(_last(c), 'Ø30');
    _type(c, ['DIMRADIUS', '475,-192.5', '480,-180']);
    expect(_last(c), 'R15');
    _type(c, ['DIMANGULAR', '500,-225', '550,-205', '540,-215']);
    expect(_last(c), '90°');
    // Nowhere near anything.
    _type(c, ['DIMRADIUS', '520,-200']);
    expect(c.commandPrompt, 'Select arc or circle');
    _type(c, ['']);

    // Through a viewport, and after the scale is another.
    c.space = const CadLayoutSpace(CadLayout('Sheet', block: '*Paper_Space'));
    c.zoomExtents();
    final hole = 100 + (475 - 500) / 10;
    _type(c, ['DIMDIAMETER', '${hole + 0.75},0', '105,10']);
    expect(_last(c), 'Ø30');
    c.space = const CadModelSpace();
    c.select([_view(c)]);
    _type(c, ['VIEWEDIT', 'S', '1:1', '']);
    expect(_dims(c.entities).map(_text), ['Ø30', 'R15', '90°']);
    expect(
      _text(_dims(c.drawing.block('*Paper_Space')!.entities).single),
      'Ø30',
    );
    c.session.transform(c.drawing.modelSpace, [
      c.drawing.modelSpace.first,
    ], CadMatrix.translation(5, 0));
    expect(_dims(c.entities).where(isLost), isEmpty);
    expect(_dims(c.entities).map(_text), ['Ø30', 'R15', '90°']);
  });

  test('when the scale of the view changes', () {
    final c = _front();
    _type(c, ['DIMLINEAR', '0,-210', '1000,-210', '500,-250']);
    c.select([_view(c)]);
    _type(c, ['VIEWEDIT', 'S', '1:5', '']);
    final d = _dims(c.entities).single;
    expect(d.measurement, closeTo(200, 1e-6));
    expect(_text(d), '1000');
    // As far below it as before.
    expect(d.points[2].y, closeTo(-202 - 40, 1e-6));
    _type(c, ['DIMLINEAR', '400,-198', '400,-202', '380,-200']);
    expect(_last(c), '20');
    // What isn't on the view has its own size.
    _type(c, ['DIMLINEAR', '0,-500', '70,-500', '30,-520']);
    expect(_last(c), '70');
  });

  test('a detail', () {
    final c = _front();
    _type(c, [
      'VIEWDETAIL', '500,-190', '0,-200', '15', '0,-400', //
    ]);
    // Twice as large, with the end of the bar in the middle.
    _type(c, ['DIMLINEAR', '0,-420', '0,-380', '-40,-400']);
    expect(_last(c), '20');
  });

  test('seen from a corner', () {
    final c = _ctl();
    _type(c, ['VIEWBASE', '', 'O', 'SW', '500,-600', '']);
    final view = _view(c);
    final look = ModelView.decode(c.drawing.block(view.block)!.source)!.look;
    String at(double x, double y, double z) {
      final p = look.local(CadVec3(x, y, z)) + view.position;
      return '${p.x},${p.y}';
    }

    _type(c, ['DIMALIGNED', at(0, 0, 20), at(1000, 0, 20), '500,-900']);
    expect(_last(c), '1000');
    _type(c, ['DIMALIGNED', at(0, 0, 20), at(0, 40, 20), '0,-200']);
    expect(_last(c), '40');
    // Nothing of the part is there.
    _type(c, ['DIMALIGNED', at(500, 12, 20), at(1000, 0, 20), '500,-900']);
    expect(_last(c), '?');
    _type(c, [
      'DIMANGULAR', '', at(0, 0, 20), at(1000, 0, 20), at(0, 40, 20), //
      at(30, 30, 20),
    ]);
    expect(isLost(_dims(c.entities).last), isTrue);
  });

  test('on a sheet, with a scale', () {
    final c = _ctl()
      ..space = const CadLayoutSpace(CadLayout('Sheet', block: '*Paper_Space'));
    _type(c, ['VIEWBASE', 'S', '1:10', '300,300', '']);
    final v = _view(c);
    final k = v.scale.x;
    String at(double x, double y) => '${300 + k * x},${300 + k * y}';
    _type(c, ['DIMLINEAR', at(-500, 10), at(500, 10), at(0, 200)]);
    expect(_last(c), '1000');
    _type(c, ['DIMLINEAR', '0,-700', '30,-700', '10,-720']);
    expect(_last(c), '30');
  });

  test('over a viewport that shows the view', () {
    final c = _front();
    const sheet = CadLayoutSpace(CadLayout('Sheet', block: '*Paper_Space'));
    c.space = sheet;
    // The middle of the window is that of the view, at 1:10.
    _type(c, ['DIMLINEAR', '50,-1', '150,-1', '100,-20']);
    expect(_last(c), '1000');
    c.space = const CadModelSpace();
    _break(c);
    final paper = c.drawing.block('*Paper_Space')!.entities;
    final d = _dims(paper).single;
    expect(d.points[0].x, closeTo(100 - 10.75, 1e-6));
    expect(_text(d), '1000');
    c.space = sheet;
    _type(c, ['DIMLINEAR', '89.25,1', '110.75,1', '100,20']);
    expect(_last(c), '1000');
    c.space = const CadModelSpace();
    c.undo();
    expect(_text(_dims(paper).first), '1000');
  });

  test('on a workshop drawing', () {
    final look = ViewDirection.front;
    final d = _bar();
    final part = PartSource.decode(d.block('BAR')!.source)!;
    PartSource of(ViewDirection v) => PartSource(
      id: PartSource.newId(),
      kind: PlacedView.viewKind,
      units: d.units,
      uses: [part.id],
      data: DrawingView(v).toJson(),
    );
    final mesh = part.mesh()!;
    for (final v in [look, ViewDirection.isoSouthWest]) {
      d.blocks[v.name] = CadBlock(
        v.name,
        entities: DrawingView(v).draw(mesh),
        source: of(v).encode(),
      );
      d.modelSpace.add(
        CadInsert(
          _p,
          block: v.name,
          position: CadVec3(0, v == look ? -500 : -2000),
          scale: const CadVec3(0.1, 0.1, 0.1),
        ),
      );
    }
    d.invalidateIndexes();
    final c = CadViewController(d)
      ..attachViewport(const Size(800, 800))
      ..osnapOn = false
      ..polarOn = false;
    _type(c, ['DIMLINEAR', '0,-500', '100,-500', '50,-520']);
    expect(_last(c), '1000');
    _type(c, ['DIMLINEAR', '10,-2000', '20,-2000', '15,-2100']);
    expect(_last(c), '?');
  });
}
