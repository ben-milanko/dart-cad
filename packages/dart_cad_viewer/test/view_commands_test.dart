// VIEWBASE, VIEWPROJ, VIEWSECTION, VIEWDETAIL, VIEWBREAK,
// VIEWEDIT, VIEWUPDATE and FLATSHOT.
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

  group('VIEWSECTION', () {
    /// The model from above, with its middle at 0, -200.
    CadViewController top() {
      final c = _ctl();
      _type(c, ['VIEWBASE', '', 'O', 'T', '0,-200', '']);
      return c..select([_views(c).single]);
    }

    double hatched(CadViewController c, CadInsert i) => c.drawing
        .block(i.block)!
        .entities
        .whereType<CadHatch>()
        .fold(0, (n, h) => n + h.loops.fold(0, (m, l) => m + loopArea(l)));

    test('right through the hole, seen from below', () {
      final c = top();
      _type(c, ['VIEWSECTION', '-40,-200', '40,-200.5']);
      expect(c.commandPrompt, 'Specify position of the section view');
      _type(c, ['20,-300']);
      expect(c.command, isNull);
      final [_, section, line] = _views(c);
      expect(section.position, const CadVec3(0, -300));
      expect(line.position, const CadVec3(0, -200));
      final v = _view(c, section);
      expect(v.look.z.y, closeTo(-1, 1e-9));
      expect(v.label, 'A');
      expect(v.hidden, isFalse);
      // Both parts are cut, less the hole.
      expect(hatched(c, section), closeTo((60 - 10) * 20 + 20 * 10, 1e-2));
      expect(_size(c, section), _is(60, 30));

      // The next one has another letter, and looks from the side.
      c.select([_views(c).first]);
      _type(c, ['VIEWSECTION', '0,-240', '0,-160', 'F', '100,-190']);
      final next = _views(c)[3];
      expect(next.position, const CadVec3(100, -200));
      expect(_view(c, next).label, 'B');
      expect(_view(c, next).look.z.x, closeTo(-1, 1e-9));
      c.undo();
      expect(_views(c), hasLength(3));
      expect(c.drawing.block('VIEW3'), isNull);
    });

    test('half, and with steps', () {
      final c = top();
      _type(c, ['VIEWSECTION', 'HALF', '-40,-200', '0,-200', '0,-300']);
      final half = _views(c)[1];
      expect(_view(c, half).half, isTrue);
      expect(hatched(c, half), closeTo((30 - 10) * 20, 1e-2));

      c.select([_views(c).first]);
      _type(c, ['VIEWSECTION', 'S', '-40,-200', '0,-200', 'U', '0,-200']);
      // Out of true, and put right.
      _type(c, ['3,-215', '-20,-215', '50,-214', '50,-190', '', '0,-300']);
      final cut = _view(c, _views(c)[3]).cut;
      expect(cut, hasLength(4));
      // The view is round 0, -200 and the parts round 30, 20.
      expect((cut[2] - const CadVec3(30, 5, 15)).length, lessThan(1e-9));
      expect((cut[3] - const CadVec3(80, 5, 15)).length, lessThan(1e-9));
      // The upper part is behind the second half of the cut.
      expect(hatched(c, _views(c)[3]), closeTo((60 - 10) * 20, 1e-2));
    });

    test('at a slant', () {
      final c = top();
      _type(c, ['VIEWSECTION', '-30,-230', '30,-170', '200,-300']);
      final v = _views(c)[1];
      expect(v.position, const CadVec3(200, -300));
      expect(_view(c, v).look.y, CadVec3.unitZ);
      expect(hatched(c, v), greaterThan(0));
    });

    test('of a view that is clicked, or of none', () {
      final c = top()..clearSelection();
      _type(c, ['VIEWSECTION']);
      expect(c.commandPrompt, 'Select a 2D view');
      expect(c.command!.keywords, isEmpty);
      expect(c.command!.preview(Offset.zero), isEmpty);
      c.tapAt(c.toScreen(const Offset(-30, -200)));
      expect(c.commandPrompt, 'Specify start of the cutting line');
      _type(c, ['S', '-40,-200']);
      expect(c.command!.base, const Offset(-40, -200));
      expect(c.command!.preview(const Offset(9, -200)), hasLength(1));
      expect(c.command!.ghost, isNull);
      _type(c, ['']);
      expect(c.command, isNull);
      expect(_views(c), hasLength(1));
    });
  });

  group('VIEWDETAIL', () {
    test('a circle on a view at a larger scale', () {
      final c = _ctl();
      _type(c, ['VIEWBASE', '', 'O', 'T', 'S', '1:2', '0,-200', '']);
      c.select([_views(c).single]);
      _type(c, ['VIEWDETAIL']);
      expect(c.commandPrompt, 'Specify center of the detail');
      expect(c.commandInput('5'), isFalse);
      expect(c.command!.preview(Offset.zero), isEmpty);
      // The middle of the hole.
      _type(c, ['-7.5,-200']);
      expect(c.command!.preview(const Offset(-7.5, -190)), hasLength(1));
      expect(c.command!.ghost, isNull);
      expect(c.command!.readout(Offset.zero), isNull);
      _type(c, ['4']);
      expect(c.command!.base, isNull);
      expect(c.command!.readout(Offset.zero), '1:1');
      c.hover(c.toScreen(const Offset(100, -200)));
      expect(c.command!.ghost!.entities, isNotEmpty);
      _type(c, ['S', '', 'S', '5:1', '100,-200']);
      expect(c.command, isNull);
      final [_, detail, mark] = _views(c);
      expect(detail.position, const CadVec3(100, -200));
      expect(detail.scale.x, 5);
      final v = _view(c, detail);
      expect(
        (v.look.origin - const CadVec3(15, 20, 15)).length,
        lessThan(1e-9),
      );
      expect(v.detail, closeTo(8, 1e-9));
      // Only the hole, and the circle round it.
      expect(_size(c, detail), _is(80, 80));
      expect(_on(c, detail, DrawingView.visibleLayer), 1);
      expect(mark.position, const CadVec3(0, -200));
      expect(mark.scale.x, 0.5);
      // Letters are as high on both.
      double letters(CadInsert i) =>
          i.scale.x *
          c.drawing.block(i.block)!.entities.whereType<CadText>().single.height;
      expect(letters(mark), closeTo(letters(detail), 1e-9));
      c.undo();
      expect(_views(c), hasLength(1));
    });

    test('of a section on a sheet, and at another scale later', () {
      final c = _ctl()..newLayout();
      _type(c, ['VIEWBASE', 'O', 'T', 'S', '1:1', '100,100', '']);
      c.select([_views(c).single]);
      _type(c, ['VIEWSECTION', '50,100', '150,100', '100,40']);
      final section = _views(c)[1];
      c.select([section]);
      _type(c, ['VIEWDETAIL', '100,40', '106,40', '200,40']);
      final detail = _views(c)[3];
      expect(detail.scale.x, closeTo(2 * section.scale.x, 1e-9));
      final v = _view(c, detail);
      expect(v.label, 'B');
      expect(v.cut, hasLength(2));
      expect(_on(c, detail, DrawingView.hatchLayer), greaterThan(0));
      String title() => c.drawing
          .block(detail.block)!
          .entities
          .whereType<CadText>()
          .single
          .text;
      expect(title(), 'B (2:1)');
      c.select([detail]);
      _type(c, ['VIEWEDIT', 'S', '5:1', '']);
      expect(title(), 'B (5:1)');
    });

    test('of a view that is clicked, or of none', () {
      final c = _ctl();
      _type(c, ['VIEWBASE', '', '0,-200', '']);
      c.clearSelection();
      _type(c, ['VIEWDETAIL']);
      expect(c.commandPrompt, 'Select a 2D view');
      c.tapAt(c.toScreen(const Offset(-30, -200)));
      _type(c, ['0,-200', '0,-200']);
      expect(c.commandPrompt, 'Specify radius of the detail');
      _type(c, ['']);
      expect(c.command, isNull);
    });
  });

  group('VIEWBREAK', () {
    /// The model from above at half its size, with its middle at 0, -200.
    CadViewController top() {
      final c = _ctl();
      _type(c, ['VIEWBASE', '', 'O', 'T', 'S', '1:2', '0,-200', '']);
      return c..select([_views(c).single]);
    }

    test('leaves out the middle, and puts it back', () {
      final c = top();
      _type(c, ['VIEWBREAK']);
      expect(c.commandPrompt, 'Specify where the break starts');
      expect(c.command!.keywords, isEmpty);
      expect(c.command!.preview(Offset.zero), isEmpty);
      // The model is 60 wide, so this is from 26 to 38 of it.
      _type(c, ['-2,-205']);
      expect(c.command!.preview(const Offset(4, -205)), hasLength(2));
      expect(c.command!.preview(const Offset(-2, -190)), hasLength(2));
      _type(c, ['4,-204']);
      expect(c.command, isNull);
      final view = _view(c, _views(c).single);
      expect(view.breaks.single.from, closeTo(-4, 1e-9));
      expect(view.breaks.single.to, closeTo(8, 1e-9));
      expect(_size(c, _views(c).single).$1, closeTo((60 - 12 + 3) / 2, 1e-6));
      // Points on it are those of the part, wherever they are drawn.
      _type(c, ['VIEWBREAK']);
      expect(c.command!.keywords, ['Restore']);
      expect(c.commandInput('R'), isTrue);
      expect(_view(c, _views(c).single).breaks, isEmpty);
      expect(_size(c, _views(c).single), _is(30, 20));
      c.undo();
      expect(_view(c, _views(c).single).breaks, hasLength(1));
    });

    test('takes sections and details on it along', () {
      final c = top();
      _type(c, ['VIEWSECTION', '-20,-200', '20,-200', '0,-250']);
      c.select([_views(c).first]);
      _type(c, ['VIEWDETAIL', '-7.5,-200', '4', '100,-200']);
      List<double> middle() => [
        for (final i in _views(c))
          if (i.block.endsWith('CUT'))
            for (final e in c.drawing.block(i.block)!.entities)
              if (e is CadCircle)
                e.center.x
              else if (e is CadPolyline && e.vertices.length == 2)
                e.vertices.last.x - e.vertices.first.x,
      ];
      double letters(String block) =>
          c.drawing.block(block)!.entities.whereType<CadText>().first.height;
      final high = [letters('VIEW2 CUT'), letters('VIEW3 CUT')];
      expect(middle()[0], closeTo(80, 1e-9));
      expect(middle()[1], closeTo(-15, 1e-9));
      c.select([_views(c).first]);
      _type(c, ['VIEWBREAK', '-2,-205', '4,-205']);
      expect(middle()[0], closeTo(80 - 9, 1e-9));
      expect(middle()[1], closeTo(-15 + 4.5, 1e-9));
      expect(letters('VIEW2 CUT'), closeTo(high[0], 1e-9));
      expect(letters('VIEW3 CUT'), closeTo(high[1], 1e-9));

      // A detail of what is there now is of the same hole.
      c.select([_views(c).first]);
      _type(c, ['VIEWDETAIL', '-5.25,-200', '4', '100,-100']);
      final again = _views(c).lastWhere((i) => !i.block.endsWith('CUT'));
      expect(_view(c, again).look.origin.x, closeTo(15, 1e-9));
      expect(_view(c, again).breaks, isEmpty);
    });

    test('of a view that is clicked, or too short', () {
      final c = top()..clearSelection();
      _type(c, ['VIEWBREAK']);
      expect(c.commandPrompt, 'Select a 2D view');
      c.tapAt(c.toScreen(const Offset(300, 300)));
      expect(c.commandPrompt, 'Select a 2D view');
      c.tapAt(c.toScreen(const Offset(-15, -200)));
      _type(c, ['0,-200', '0.1,-200']);
      expect(c.commandPrompt, 'Specify where the break ends');
      _type(c, ['0,-194']);
      expect(_view(c, _views(c).single).breaks.single.level, isTrue);
      _type(c, ['VIEWBREAK', '']);
      expect(c.command, isNull);
    });
  });

  group('VIEWEDIT', () {
    test('changes the lines of several views', () {
      final c = _ctl();
      _type(c, ['VIEWBASE', '', '0,-200', '0,-100', '']);
      final [front, top] = _views(c);
      c.select(c.entities);
      _type(c, ['VIEWEDIT']);
      // Only the views among what was selected.
      expect(c.selection, hasLength(2));
      _type(c, ['H']);
      expect(_on(c, front, DrawingView.hiddenLayer), 0);
      expect(c.drawing.layers.keys, isNot(contains(centerLayer)));
      _type(c, ['C']);
      expect(_on(c, top, centerLayer), greaterThan(0));
      // The hole can't be seen from the front without hidden lines.
      expect(_on(c, front, centerLayer), 0);
      _type(c, ['H', 'T', '']);
      expect(_on(c, front, centerLayer), 1);
      expect(_view(c, front).tangent, isFalse);
      expect(c.command, isNull);
      expect(c.drawing.layers.keys, contains(centerLayer));
      expect(c.drawing.linetypes.keys, contains('CENTER'));
      // A view beside it has them too.
      c.select([front]);
      _type(c, ['VIEWPROJ', '150,-200', '']);
      expect(_view(c, _views(c).last).centers, isTrue);
      for (var i = 0; i < 5; i++) {
        c.undo();
      }
      expect(_on(c, front, DrawingView.hiddenLayer), 2);
    });

    test('changes the scale, and that of a cutting line', () {
      final c = _ctl()..newLayout();
      _type(c, ['VIEWBASE', 'O', 'T', 'S', '1:1', '100,100', '']);
      c.select([_views(c).single]);
      _type(c, ['VIEWSECTION', '50,100', '150,100', '100,40']);
      final [top, section, line] = _views(c);
      double letters(CadInsert i) =>
          i.scale.x *
          c.drawing.block(i.block)!.entities.whereType<CadText>().first.height;
      final high = letters(line);
      expect(letters(section), closeTo(high, 1e-9));
      final hatch = _view(c, section).hatch;

      c.select([top]);
      _type(c, ['VIEWEDIT', 'S']);
      expect(c.commandPrompt, contains('<1:1>'));
      _type(c, ['', 'S', 'big', 'S', '1:2', '']);
      expect(_views(c)[0].scale.x, closeTo(top.scale.x / 2, 1e-9));
      expect(_views(c)[0].position, top.position);
      expect(_views(c)[1].scale.x, section.scale.x);
      expect(_views(c)[2].scale.x, closeTo(line.scale.x / 2, 1e-9));
      expect(letters(_views(c)[2]), closeTo(high, 1e-9));

      c.select([section]);
      _type(c, ['VIEWEDIT', 'S', '1:5', '']);
      expect(letters(_views(c)[1]), closeTo(high, 1e-9));
      expect(_view(c, section).hatch, closeTo(5 * hatch, 1e-9));
      expect(letters(_views(c)[2]), closeTo(high, 1e-9));
    });

    test('of nothing, or of parts that are gone', () {
      final c = _ctl();
      c.select([c.entities.first]);
      _type(c, ['VIEWBASE', '0,-200', '']);
      c.select([c.entities[1]]);
      _type(c, ['VIEWEDIT']);
      expect(c.commandPrompt, 'Select 2D views');
      expect(c.command!.keywords, isEmpty);
      c.select([_views(c).single]);
      _type(c, ['', '']);
      expect(c.command, isNull);

      c.select([c.entities.first, c.entities[2]]);
      c.eraseSelection();
      final was = c.drawing.block('VIEW1');
      c.select([_views(c).single]);
      _type(c, ['VIEWEDIT', 'C']);
      expect(c.drawing.block('VIEW1'), same(was));
      c.eraseSelection();
      _type(c, ['H']);
      expect(c.command, isNull);
    });
  });

  group('VIEWUPDATE', () {
    void move(CadViewController c, int i, CadVec3 to) {
      final e = c.entities[i] as CadInsert;
      c.session.change(
        c.entities,
        replace: {e: CadInsert(e.props, block: e.block, position: to)},
      );
    }

    test('draws all views again with the layers that show now', () {
      final c = _ctl();
      _type(c, ['VIEWBASE', '', '0,-200', '']);
      c.select([c.entities[1]]);
      _type(c, ['VIEWBASE', '200,-200', '']);
      c.clearSelection();
      // By themselves they follow what moves.
      move(c, 1, const CadVec3(60, 10, 0));
      expect(_size(c, _views(c)[0]), _is(80, 20));
      expect(
        _view(c, _views(c)[1]).shows.single.position,
        const CadVec3(60, 10, 0),
      );
      c.session.putLayer(const CadLayer('OFF'));
      expect(_size(c, _views(c)[0]), _is(80, 20));
      _type(c, ['VIEWUPDATE']);
      expect(c.commandPrompt, contains('Enter for all'));
      _type(c, ['']);
      expect(c.command, isNull);
      expect(_size(c, _views(c)[0]), _is(560, 20));
      expect(_size(c, _views(c)[1]), _is(20, 10));
      // In one step.
      c.undo();
      expect(_size(c, _views(c)[0]), _is(80, 20));
    });

    test('leaves those of parts that are gone', () {
      final c = _ctl();
      c.select([c.entities[1]]);
      _type(c, ['VIEWBASE', '0,-200', '']);
      c.clearSelection();
      _type(c, ['VIEWBASE', '', '200,-200', '']);
      c.select([c.entities[1]]);
      c.eraseSelection();
      _type(c, ['VIEWUPDATE', '']);
      expect(_size(c, _views(c)[0]), _is(20, 10));
      expect(_size(c, _views(c)[1]), _is(60, 20));
    });

    test('when there are none', () {
      final c = _ctl();
      _type(c, ['VIEWUPDATE', '']);
      expect(c.command, isNull);
    });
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
