// Layer changes are edits to the drawing: saved, undoable, and unsaved
// until then.
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CadLine _line(String layer, double y) => CadLine(
  CadEntityProps(layer: layer),
  start: CadVec3(0, y),
  end: CadVec3(10, y),
);

CadDrawing _drawing() => CadDrawing(
  layers: {
    for (final l in ['0', 'A', 'B', 'Empty']) l: CadLayer(l),
    'Cold': const CadLayer('Cold', frozen: true),
  },
  modelSpace: [_line('A', 0), _line('B', 1), _line('Cold', 2), _line('a', 3)],
);

CadDrawing _saved(CadViewController c) => readDxf(encodeDxf(c.drawing));

Future<CadViewController> _pump(WidgetTester t) async {
  final c = CadViewController(_drawing());
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 320,
          height: 600,
          child: CadLayerList(controller: c),
        ),
      ),
    ),
  );
  return c;
}

/// Opens the menu of the [row]th layer.
Future<void> _menu(WidgetTester t, int row) async {
  await t.tap(find.byTooltip('Layer options').at(row));
  await t.pumpAndSettle();
}

MenuItemButton _item(WidgetTester t, String text) =>
    t.widget(find.widgetWithText(MenuItemButton, text));

void main() {
  test('hiding a layer is an unsaved change that saving keeps', () {
    final c = CadViewController(_drawing());
    final list = c.displayList;
    final version = c.contentVersion;
    c.setLayerVisible('A', false);
    expect(c.session.dirty, isTrue);
    expect(c.session.undoLabel, 'Layer visibility');
    // Objects on `a` are on `A`.
    expect(c.isLayerVisible('a'), isFalse);
    // Only repainted: large drawings take a while to rebuild.
    expect(c.displayList, same(list));
    expect(c.contentVersion, greaterThan(version));

    final d = _saved(c);
    expect(d.layer('A')!.on, isFalse);
    expect(d.layer('B')!.on, isTrue);
    expect(d.layers, hasLength(5));
    final again = CadViewController(d)..selectAll();
    expect(again.selection.single.props.layer, 'B');

    c.setLayerVisible('A', false);
    c.undo();
    expect(c.isLayerVisible('A'), isTrue);
    expect(c.session.dirty, isFalse);
  });

  test('solo and show none are one step each; showing thaws', () {
    final c = CadViewController(_drawing());
    c.soloLayer('A');
    expect(
      [for (final l in c.layers) c.isLayerVisible(l)],
      [true, false, false, true],
    );
    c.setAllLayersVisible(false);
    expect(c.visibleLayerCount, 0);
    c.setAllLayersVisible(true);
    expect(c.visibleLayerCount, 4);
    expect(c.isLayerFrozen('Cold'), isFalse);
    for (var i = 0; i < 3; i++) {
      c.undo();
    }
    expect(c.session.dirty, isFalse);
    expect(c.isLayerVisible('B'), isTrue);
    expect(c.isLayerVisible('Cold'), isFalse);
  });

  test('a viewer that cannot edit leaves the drawing alone', () {
    final c = CadViewController(_drawing(), editable: false);
    c.setLayerVisible('A', false);
    c.setLayerVisible('Cold', true);
    expect(c.isLayerVisible('A'), isFalse);
    expect(c.isLayerVisible('Cold'), isTrue);
    expect(c.drawing.layer('A')!.on, isTrue);
    expect(c.drawing.layer('Cold')!.frozen, isTrue);
    expect(c.session.dirty, isFalse);
  });

  test('freeze and thaw', () {
    final c = CadViewController(_drawing());
    expect(c.setLayerFrozen('0', true), isFalse);
    expect(c.setLayerFrozen('B', true), isTrue);
    expect(c.isLayerVisible('B'), isFalse);
    expect(c.session.undoLabel, 'Freeze layer');
    expect(_saved(c).layer('B')!.frozen, isTrue);
    final revision = c.session.revision;
    expect(c.setLayerFrozen('B', true), isTrue);
    expect(c.session.revision, revision);
    c.setLayerFrozen('B', false);
    expect(c.isLayerVisible('B'), isTrue);
    expect(c.session.undoLabel, 'Thaw layer');
  });

  test('rename keeps the selection and the current layer', () {
    final c = CadViewController(_drawing());
    c.currentLayer = 'A';
    c.select([c.drawing.modelSpace.first]);
    c.runCommand('LINE');
    expect(c.renameLayer('A', ' Walls '), isTrue);
    expect(c.command, isNull);
    expect(c.currentLayer, 'Walls');
    expect(c.selection.single, same(c.drawing.modelSpace.first));
    expect(c.selection.single.props.layer, 'Walls');
    final d = _saved(c);
    expect(d.layer('A'), isNull);
    expect(d.modelSpace.map((e) => e.props.layer), [
      'Walls',
      'B',
      'Cold',
      'Walls',
    ]);
    c.undo();
    expect(c.currentLayer, 'A');
    expect(c.selection.single, same(c.drawing.modelSpace.first));

    expect(c.renameLayer('A', 'b'), isFalse);
    expect(c.renameLayer('A', ' '), isFalse);
    expect(c.renameLayer('0', 'Zero'), isFalse);
    expect(c.renameLayer('site|A', 'X'), isFalse);
    expect(c.session.dirty, isFalse);
    expect(c.renameLayer('A', 'A'), isTrue);
    expect(c.session.dirty, isFalse);
    expect(c.renameLayer('B', 'b'), isTrue);
    expect(c.drawing.layers.keys, contains('b'));
  });

  test('only an unused layer can be deleted', () {
    final c = CadViewController(_drawing());
    for (final l in ['0', 'A', 'Cold', 'nowhere']) {
      expect(c.deleteLayer(l), isFalse, reason: l);
    }
    c.currentLayer = 'Empty';
    expect(c.canDeleteLayer('Empty'), isFalse);
    c.currentLayer = '0';
    expect(c.deleteLayer('Empty'), isTrue);
    expect(c.listedLayers, isNot(contains('Empty')));
    expect(_saved(c).layer('Empty'), isNull);
    c.undo();
    expect(c.listedLayers, contains('Empty'));
    // Erasing what is on it frees a layer.
    c.select([c.drawing.modelSpace[1]]);
    c.eraseSelection();
    expect(c.canDeleteLayer('B'), isTrue);
  });

  testWidgets('layer menu: freeze, rename and delete', (t) async {
    // Rows: 0, A, a (one layer, as objects spell it), B, Cold, Empty.
    final c = await _pump(t);
    final rows = c.listedLayers;
    expect(find.byIcon(Icons.ac_unit), findsOneWidget);

    await _menu(t, rows.indexOf('0'));
    expect(_item(t, 'Freeze').onPressed, isNull);
    expect(_item(t, 'Rename').onPressed, isNull);
    expect(_item(t, 'Delete').onPressed, isNull);
    expect(
      find.byTooltip(
        "Layer 0, the current layer and layers in use can't be deleted",
      ),
      findsOneWidget,
    );
    await _menu(t, rows.indexOf('0'));

    await _menu(t, rows.indexOf('B'));
    await t.tap(find.text('Freeze'));
    await t.pumpAndSettle();
    expect(c.isLayerFrozen('B'), isTrue);
    await _menu(t, rows.indexOf('B'));
    await t.tap(find.text('Thaw'));
    await t.pumpAndSettle();
    expect(c.isLayerFrozen('B'), isFalse);

    await _menu(t, rows.indexOf('B'));
    await t.tap(find.text('Rename'));
    await t.pumpAndSettle();
    expect(find.text('Rename layer'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'A');
    await t.tap(find.widgetWithText(FilledButton, 'Rename'));
    await t.pump();
    expect(find.text('A layer with that name exists'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Beams');
    await t.tap(find.widgetWithText(FilledButton, 'Rename'));
    await t.pumpAndSettle();
    expect(find.text('Beams'), findsOneWidget);
    expect(find.text('B'), findsNothing);

    await _menu(t, c.listedLayers.indexOf('Empty'));
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(find.text('Empty'), findsNothing);
    expect(c.drawing.layer('Empty'), isNull);
  });
}
