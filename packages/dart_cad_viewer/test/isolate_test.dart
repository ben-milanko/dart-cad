// Hiding and isolating objects, SELECTSIMILAR and the layer commands that
// work by picking objects.
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CadLine _line(double y, {String layer = '0', CadColor? color}) => CadLine(
  CadEntityProps(layer: layer, color: color ?? CadColor.byLayer),
  start: CadVec3(0, y),
  end: CadVec3(100, y),
);

CadInsert _insert(double x, String block, {String layer = 'B'}) => CadInsert(
  CadEntityProps(layer: layer),
  block: block,
  position: CadVec3(x, 0),
);

/// Lines on A, A (red) and B, two DOOR blocks and a WINDOW on B. A block's
/// circle is on C.
CadDrawing _drawing() => CadDrawing(
  layers: {
    for (final n in ['0', 'A', 'B', 'C']) n: CadLayer(n),
  },
  blocks: {
    for (final n in ['DOOR', 'WINDOW'])
      n: CadBlock(
        n,
        entities: const [
          CadCircle(
            CadEntityProps(layer: 'C'),
            center: CadVec3(0, 0),
            radius: 1,
          ),
        ],
      ),
    'PAPER': CadBlock(
      'PAPER',
      entities: [
        const CadViewport(
          CadEntityProps(),
          center: CadVec3(50, 50),
          width: 100,
          height: 100,
          viewCenter: CadVec3(50, 50),
          viewHeight: 100,
        ),
        const CadViewport(
          CadEntityProps(),
          center: CadVec3(50, 50),
          width: 90,
          height: 90,
          viewCenter: CadVec3(50, 50),
          viewHeight: 90,
        ),
        CadPoint(CadEntityProps(), position: CadVec3(5, 5)),
      ],
    ),
  },
  layouts: [const CadLayout('Sheet', block: 'PAPER')],
  modelSpace: [
    _line(10, layer: 'A'),
    _line(20, layer: 'A', color: const CadIndexColor(1)),
    _line(30, layer: 'B'),
    _insert(10, 'DOOR'),
    _insert(20, 'door', layer: 'B'),
    _insert(30, 'WINDOW'),
  ],
);

CadViewController _ctl([CadDrawing? d]) => CadViewController(d ?? _drawing())
  ..attachViewport(const Size(400, 300))
  ..osnapOn = false
  ..polarOn = false;

void _type(CadViewController c, String words) {
  for (final w in words.split(' ')) {
    expect(c.commandInput(w), isTrue, reason: w);
  }
}

Set<int> _shown(CadViewController c) => {
  for (final p in c.displayList.primitives) c.entities.indexOf(p.source!),
};

List<int> _selected(CadViewController c) =>
    [for (final e in c.selection) c.entities.indexOf(e)]..sort();

void main() {
  group('hiding', () {
    test('hidden objects are neither drawn nor selected', () {
      final c = _ctl();
      c.select([c.entities[0], c.entities[2]]);
      _type(c, 'HIDEOBJECTS');
      expect(c.command, isNull);
      expect(c.selection, isEmpty);
      expect(_shown(c), {1, 3, 4, 5});
      expect(c.hiddenCount, 2);
      c.selectAll();
      expect(_selected(c), [1, 3, 4, 5]);
      expect(c.entityAt(const Offset(50, 10)), isNull);
      c.select([c.entities[0]]);
      expect(c.selection, isEmpty);
      expect(c.session.dirty, isFalse);

      _type(c, 'UNISOLATE');
      expect(_shown(c), {0, 1, 2, 3, 4, 5});
      expect(c.hiddenCount, 0);
      _type(c, 'UNISOLATEOBJECTS');
      expect(c.history.last, 'No objects are hidden');
    });

    test('isolating asks for objects when nothing is selected', () {
      final c = _ctl();
      _type(c, 'ISOLATE');
      expect(c.command!.selecting, isTrue);
      c.select([c.entities[1]]);
      c.commandInput('');
      expect(c.command, isNull);
      expect(_shown(c), {1});
      // Isolating again narrows it down no further than nothing.
      c.select([c.entities[1]]);
      _type(c, 'HIDEOBJECTS');
      expect(_shown(c), isEmpty);
      expect(c.hiddenCount, 6);
    });

    test('undo takes back hiding in its place among the edits', () {
      final c = _ctl();
      expect(c.canUndo, isFalse);
      c.hideObjects([c.entities[0]]);
      expect(c.canUndo, isTrue);
      expect(c.undoLabel, 'Hide objects');
      c.select([c.entities[1]]);
      _type(c, 'ERASE');
      expect(c.entities, hasLength(5));
      expect(c.undoLabel, isNot('Hide objects'));
      expect(c.undo(), isTrue);
      expect(c.entities, hasLength(6));
      expect(_shown(c), {1, 2, 3, 4, 5});
      _type(c, 'U');
      expect(_shown(c), {0, 1, 2, 3, 4, 5});
      expect(c.history.last, contains('Hide objects'));
      expect(c.canUndo, isFalse);

      c
        ..hideObjects([c.entities[0]])
        ..showHiddenObjects();
      expect(c.undoLabel, 'Show hidden objects');
      expect(c.undo(), isTrue);
      expect(c.hiddenCount, 1);
      // Hiding what is hidden is no step.
      c.hideObjects([c.entities[0]]);
      expect(c.undo(), isTrue);
      expect(c.canUndo, isFalse);
    });

    test('edits leave hidden objects hidden', () {
      final c = _ctl();
      c.hideObjects([c.entities[0]]);
      c.select([c.entities[1]]);
      _type(c, 'ERASE');
      expect(_shown(c), {1, 2, 3, 4});
      // Renaming a layer replaces the objects on it.
      expect(c.renameLayer('A', 'Walls'), isTrue);
      expect(c.entities[0].props.layer, 'Walls');
      expect(_shown(c), {1, 2, 3, 4});
      expect(c.hiddenCount, 1);
      c.undo();
      expect(c.hiddenCount, 1);
      expect(_shown(c), {1, 2, 3, 4});
    });

    test('a sheet leaves out what is hidden in the model', () {
      final c = _ctl();
      c.hideObjects([c.entities[0]]);
      final group = () {
        c.space = c.spaces.whereType<CadLayoutSpace>().first;
        return c.displayList.primitives.whereType<CadClipGroup>().single;
      }();
      expect(group.children, hasLength(5));
      expect(c.hiddenCount, 0);

      // The sheet's own viewport draws nothing, so it isn't counted.
      c.isolateObjects([c.entities[2]]);
      expect(c.hiddenCount, 1);
      expect(_shown(c), {2});
      // Showing starts with this space.
      expect(c.showHiddenObjects(), isTrue);
      expect(c.hiddenCount, 0);
      expect(c.hiddenObjects, hasLength(1));
      expect(c.showHiddenObjects(), isTrue);
      expect(c.hiddenObjects, isEmpty);
      expect(c.showHiddenObjects(), isFalse);
    });

    testWidgets('undoing a hide works from the view', (t) async {
      final c = CadViewController(_drawing());
      await t.pumpWidget(MaterialApp(home: CadView(controller: c)));
      c.hideObjects([c.entities[0]]);
      await t.pump();
      c.undo();
      await t.pump();
      expect(c.hiddenCount, 0);
    });
  });

  group('SELECTSIMILAR', () {
    test('matches type, layer and block name', () {
      final c = _ctl();
      c.select([c.entities[0]]);
      _type(c, 'SELECTSIMILAR');
      expect(c.command, isNull);
      expect(_selected(c), [0, 1]);
      c.select([c.entities[3]]);
      _type(c, 'SELECTSIMILAR');
      expect(_selected(c), [3, 4]);
      // More than one pattern takes what is like any of them.
      c.select([c.entities[0], c.entities[5]]);
      _type(c, 'SELECTSIMILAR');
      expect(_selected(c), [0, 1, 5]);
    });

    test('settings choose what to compare', () {
      final c = _ctl();
      _type(c, 'SELECTSIMILAR S');
      expect(c.command!.selecting, isFalse);
      expect(c.command!.prompt, 'Same type and: Layer, Name');
      _type(c, 'L N C T W');
      expect(c.command!.prompt, 'Same type and: Color, Linetype, Lineweight');
      _type(c, 'T W X');
      expect(c.command!.selecting, isTrue);
      c.select([c.entities[0]]);
      c.commandInput('');
      expect(_selected(c), [0, 2]);

      c.clearSelection();
      _type(c, 'SELECTSIMILAR S COLOR');
      expect(c.command!.prompt, 'Same type and: -');
      // Enter leaves the settings, not the command.
      c.commandInput('');
      expect(c.command!.selecting, isTrue);
      c.select([c.entities[3]]);
      c.commandInput('');
      expect(_selected(c), [3, 4, 5]);
    });

    test('leaves out what is hidden or locked', () {
      final c = _ctl();
      c.hideObjects([c.entities[1]]);
      c.setLayerLocked('B', true);
      c.similarBy = {};
      c.selectSimilar([c.entities[0]]);
      expect(_selected(c), [0]);
    });
  });

  group('layers by object', () {
    test('LAYISO turns the others off and LAYUNISO brings them back', () {
      final c = _ctl();
      c.setLayerVisible('0', false);
      c.currentLayer = 'C';
      c.select([c.entities[0]]);
      _type(c, 'LAYISO');
      expect(c.command, isNull);
      expect(c.visibleLayerCount, 1);
      expect(c.isLayerVisible('A'), isTrue);
      expect(c.isLayerVisible('B'), isFalse);
      expect(c.currentLayer, 'A');
      _type(c, 'LAYUNISO');
      expect(c.isLayerVisible('B'), isTrue);
      expect(c.isLayerVisible('C'), isTrue);
      // It was off before.
      expect(c.isLayerVisible('0'), isFalse);
      _type(c, 'LAYUNISO');
      expect(c.history.last, 'No layers to bring back');
    });

    test('LAYISO keeps the layers a block draws on, and undoes at once', () {
      final c = _ctl();
      c.select([c.entities[3]]);
      _type(c, 'LAYISO');
      expect(c.isLayerVisible('B'), isTrue);
      expect(c.isLayerVisible('C'), isTrue);
      expect(c.isLayerVisible('A'), isFalse);
      c.undo();
      expect(c.isLayerVisible('A'), isTrue);
      _type(c, 'LAYUNISO');
      expect(c.history.last, 'No layers to bring back');
    });

    test('LAYISO can lock instead', () {
      final c = _ctl();
      _type(c, 'LAYISO S');
      expect(c.command!.prompt, 'Other layers');
      expect(c.command!.selecting, isFalse);
      _type(c, 'L');
      c.select([c.entities[0]]);
      c.commandInput('');
      expect(c.isLayerVisible('B'), isTrue);
      expect(c.isLayerLocked('B'), isTrue);
      expect(c.isLayerLocked('A'), isFalse);
      _type(c, 'LAYUNISO');
      expect(c.isLayerLocked('B'), isFalse);
      // Enter keeps the setting.
      _type(c, 'LAYISO S');
      c.commandInput('');
      expect(c.command!.selecting, isTrue);
      expect(c.isolateByLocking, isTrue);
    });

    test('LAYOFF turns off the layers of what is picked', () {
      final c = _ctl();
      c.select([c.entities[0]]);
      _type(c, 'LAYOFF');
      expect(c.isLayerVisible('A'), isFalse);
      expect(c.isLayerVisible('B'), isTrue);
      expect(c.selection, isEmpty);
    });
  });

  group('layer commands', () {
    CadViewController ctl() {
      final c = _ctl()..attachViewport(const Size(800, 800));
      c.zoomExtents();
      return c;
    }

    void click(CadViewController c, Offset world) => c.tapAt(c.toScreen(world));

    test('LAYMCUR takes the layer of a clicked or selected object', () {
      final c = ctl();
      final e = c.entities.firstWhere((e) => e.props.layer == 'A') as CadLine;
      final at = Offset(50, e.start.y);
      c.setLayerLocked('A', true);
      _type(c, 'LAYMCUR');
      expect(c.command!.prompt, 'Select an object on the layer');
      click(c, at);
      expect(c.command, isNull);
      expect(c.currentLayer, 'A');
      expect(c.history.last, 'Current layer: A');
      c.select([c.entities.firstWhere((e) => e.props.layer == 'B')]);
      _type(c, 'LAYMCUR');
      expect(c.currentLayer, 'B');
    });

    test('LAYLCK locks and LAYULK unlocks by a click', () {
      final c = ctl();
      final e = c.entities.firstWhere((e) => e.props.layer == 'A') as CadLine;
      c.select([e]);
      _type(c, 'LAYLCK');
      expect(c.isLayerLocked('A'), isTrue);
      expect(c.isLayerLocked('B'), isFalse);
      expect(c.selection, isEmpty);
      _type(c, 'LAYULK');
      click(c, Offset(50, e.start.y));
      expect(c.isLayerLocked('A'), isFalse);
      c.undo();
      expect(c.isLayerLocked('A'), isTrue);
    });

    test('LAYFRZ and LAYTHW, but not the current layer', () {
      final c = ctl()..currentLayer = 'B';
      c.select(c.entities);
      _type(c, 'LAYFRZ');
      expect(c.isLayerFrozen('A'), isTrue);
      expect(c.isLayerFrozen('B'), isFalse);
      expect(c.history.last, "The current layer can't be frozen");
      // Turning all on doesn't thaw.
      c.setLayersVisible(['B'], false);
      _type(c, 'LAYON');
      expect(c.isLayerVisible('B'), isTrue);
      expect(c.isLayerFrozen('A'), isTrue);
      _type(c, 'LAYTHW');
      expect(c.isLayerFrozen('A'), isFalse);
      _type(c, 'LAYTHW');
      expect(c.history.last, 'No layers to bring back');
      _type(c, 'LAYON');
      expect(c.history.last, 'No layers to bring back');
    });

    test('LAYFRZ in a viewport freezes there only', () {
      final c = ctl();
      c.space = CadLayoutSpace(c.drawing.layouts.first);
      _type(c, 'MS');
      expect(c.activeViewport, isNotNull);
      c.select([c.entities.firstWhere((e) => e.props.layer == 'A')]);
      _type(c, 'LAYFRZ');
      expect(c.isFrozenInViewport('A'), isTrue);
      expect(c.isLayerFrozen('A'), isFalse);
      c.undo();
      expect(c.isFrozenInViewport('A'), isFalse);
    });

    test('LAYCUR moves objects to the current layer in one step', () {
      final c = ctl()..currentLayer = 'C';
      final n = c.entities.length;
      c.select(c.entities);
      _type(c, 'LAYCUR');
      expect(c.entities.map((e) => e.props.layer), everyElement('C'));
      expect(c.entities, hasLength(n));
      c.undo();
      expect(c.entities.any((e) => e.props.layer == 'A'), isTrue);
    });
  });

  test('shows single objects again', () {
    final c = CadViewController(
      CadDrawing(format: CadFormat.dxf)
        ..modelSpace.addAll([
          for (var i = 0; i < 3; i++)
            CadLine(
              const CadEntityProps(),
              start: CadVec3(0, i * 1.0),
              end: CadVec3(10, i * 1.0),
            ),
        ]),
    );
    addTearDown(c.dispose);
    c
      ..hideObjects(c.entities.take(2))
      ..showObjects([c.entities[0]]);
    expect(c.hiddenObjects, [c.entities[1]]);
    c.undo();
    expect(c.hiddenObjects, hasLength(2));
  });

  test('stays fitted when the view changes size, until it is moved', () {
    final c = CadViewController(
      CadDrawing(format: CadFormat.dxf)
        ..modelSpace.add(
          const CadLine(
            CadEntityProps(),
            start: CadVec3(0, 0),
            end: CadVec3(100, 0),
          ),
        ),
    )..attachViewport(const Size(1000, 500));
    addTearDown(c.dispose);
    c.attachViewport(const Size(500, 500));
    expect(c.scale, closeTo(4.6, 1e-9));
    c
      ..panBy(const Offset(10, 0))
      ..attachViewport(const Size(1000, 500));
    expect(c.scale, closeTo(4.6, 1e-9));
  });
}
