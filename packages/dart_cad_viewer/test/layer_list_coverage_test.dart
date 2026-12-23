// CadLayerList: show all/none, filter clearing, the new-layer dialog's
// error and cancel paths, row hover, and every layer menu item.
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CadDrawing _drawing({int extra = 0}) => CadDrawing(
  layers: {'0': const CadLayer('0'), 'A': const CadLayer('A')},
  modelSpace: [
    for (final l in ['0', 'A', for (var i = 0; i < extra; i++) 'L$i'])
      CadLine(
        CadEntityProps(layer: l),
        start: CadVec3.zero,
        end: const CadVec3(1, 1),
      ),
  ],
);

Future<CadViewController> _pump(
  WidgetTester t,
  CadDrawing d, {
  bool editable = true,
}) async {
  final c = CadViewController(d, editable: editable);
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

void main() {
  testWidgets('All and None; empty and unmatched lists', (t) async {
    final c = await _pump(t, _drawing(extra: 9));
    await t.tap(find.text('None'));
    await t.pump();
    expect(c.visibleLayerCount, 0);
    await t.tap(find.text('All'));
    await t.pump();
    expect(c.visibleLayerCount, c.layers.length);

    await t.enterText(find.byType(TextField), 'zzz');
    await t.pump();
    expect(find.text('No layers match'), findsOneWidget);
    await t.tap(find.byTooltip('Clear'));
    await t.pump();
    expect(find.text('No layers match'), findsNothing);

    await _pump(t, CadDrawing(), editable: false);
    expect(find.text('No layers'), findsOneWidget);
    expect(find.byTooltip('New layer'), findsNothing);
  });

  testWidgets('new-layer dialog: empty name, cancel', (t) async {
    final c = await _pump(t, _drawing());
    await t.tap(find.byTooltip('New layer'));
    await t.pumpAndSettle();
    expect(find.text('Layer1'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, '  ');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.text('Enter a name'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(c.drawing.layer('Layer1'), isNull);
  });

  testWidgets('with a mouse nothing moves under the pointer', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final c = await _pump(t, _drawing());
    List<Rect> rects() => [
      for (final n in ['0', 'A']) t.getRect(find.text(n)),
      t.getRect(find.byIcon(Icons.lock_open).last),
    ];
    final before = rects();
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    for (final n in ['0', 'A']) {
      await mouse.moveTo(t.getCenter(find.text(n)));
      await t.pump();
      expect(rects(), before);
      expect(find.byTooltip('Layer options'), findsOneWidget);
      // The other row has no tips to build.
      expect(find.byTooltip('Lock'), findsOneWidget);
    }
    await t.tap(find.byTooltip('Show only this layer'));
    await t.pump();
    expect(c.visibleLayerCount, 1);
    expect(c.isLayerVisible('A'), isTrue);
    await mouse.removePointer();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('row hover, tap, solo button, menu items', (t) async {
    final c = await _pump(t, _drawing());
    final row = find.text('A');
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(t.getCenter(row));
    await t.pump();
    await t.tap(find.byTooltip('Show only this layer').at(1));
    await t.pump();
    expect(c.visibleLayerCount, 1);
    await mouse.moveTo(const Offset(1000, 1000));
    await t.pump();
    await mouse.removePointer();

    await t.tap(row);
    await t.pump();
    expect(c.isLayerVisible('A'), isFalse);
    await t.tap(find.byType(Checkbox).at(1));
    await t.pump();
    expect(c.isLayerVisible('A'), isTrue);

    Future<void> menu(String item) async {
      await t.tap(find.byTooltip('Layer options').at(1));
      await t.pumpAndSettle();
      await t.tap(find.text(item).last);
      await t.pumpAndSettle();
    }

    await menu('Make current');
    expect(c.currentLayer, 'A');
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await menu('Lock');
    expect(c.isLayerLocked('A'), isTrue);
    await menu('Unlock');
    expect(c.isLayerLocked('A'), isFalse);
    c.setAllLayersVisible(true);
    await menu('Show only this layer');
    expect(c.visibleLayerCount, 1);

    await t.tap(find.byTooltip('Layer options').at(1));
    await t.pumpAndSettle();
    await t.tap(find.text('Color'));
    await t.pumpAndSettle();
    await t.tap(find.text('Blue'));
    await t.pumpAndSettle();
    expect(c.drawing.layer('A')!.color, const CadIndexColor(5));
    expect(c.drawing.layer('A')!.uiColor, isNot(const Color(0xFFFFFFFF)));

    // The menu button toggles the menu closed again.
    await t.tap(find.byTooltip('Layer options').first);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Layer options').first, warnIfMissed: false);
    await t.pumpAndSettle();
    expect(find.text('Make current'), findsNothing);
  });

  testWidgets('a layer row lights up, selects and zooms', (t) async {
    final c = await _pump(t, _drawing());
    c.attachViewport(const Size(800, 600));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(find.text('A')));
    addTearDown(mouse.removePointer);
    await t.pump(CadHighlightRegion.delay * 2);
    final match = c.highlight.value!.matching!;
    expect(match('A', null), isTrue);
    expect(match('0', null), isFalse);

    Future<void> choose(String item) async {
      await t.tap(find.byTooltip('Layer options').last);
      await t.pumpAndSettle();
      await t.tap(find.text(item));
      await t.pumpAndSettle();
    }

    await choose('Select its objects');
    expect(c.selection.single.props.layer, 'A');
    c.zoomBy(0.1);
    final scale = c.scale;
    await choose('Zoom to layer');
    expect(c.scale, greaterThan(scale));
  });

  testWidgets('layers of one viewport', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    const paper = CadViewport(
      CadEntityProps(),
      center: CadVec3(50, 50),
      width: 100,
      height: 100,
      viewCenter: CadVec3.zero,
      viewHeight: 100,
    );
    final d = _drawing();
    d.blocks['P'] = CadBlock(
      'P',
      entities: [
        paper,
        copyViewport(paper),
        copyViewport(paper, name: 'Plan'),
      ],
    );
    d.layouts.add(const CadLayout('Sheet', block: 'P'));
    final c = await _pump(t, d);
    c.space = CadLayoutSpace(d.layouts.single);
    await t.pump();
    expect(find.byTooltip('Color in this viewport'), findsNothing);
    c.select([c.viewports.first]);
    await t.pump();
    expect(find.text('Only in Viewport 1'), findsOneWidget);
    c.select([c.viewports.last]);
    await t.pump();
    expect(find.text('Only in Plan'), findsOneWidget);

    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(find.text('A')));
    await t.pump();
    await t.tap(find.byTooltip('Freeze in this viewport'));
    // The row waits for a second click.
    await t.pump(kDoubleTapTimeout);
    expect(c.viewports.last.frozenLayers, ['A']);
    expect(c.isLayerFrozen('A'), isFalse);
    await t.tap(find.byTooltip('Thaw in this viewport'));
    await t.pump(kDoubleTapTimeout);
    expect(c.viewports.last.frozenLayers, isEmpty);

    Future<void> color(String name) async {
      await t.tap(find.byTooltip('Color in this viewport').last);
      await t.pump(kDoubleTapTimeout);
      await t.pumpAndSettle();
      await t.tap(find.text(name).last);
      await t.pumpAndSettle();
    }

    await color('Red');
    expect(c.viewports.last.layerLooks['A']!.color, const CadIndexColor(1));
    expect(c.viewports.first.layerLooks, isEmpty);
    await color('Same as the layer');
    expect(c.viewports.last.layerLooks, isEmpty);
    await mouse.removePointer();
    debugDefaultTargetPlatformOverride = null;
  });
}
