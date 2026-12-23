// What a list lights up in the drawing: whole layers and every copy of a
// block, in the plan, in space and on a sheet, and the rows that do it.
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _on0 = CadEntityProps(layer: '0'), _onA = CadEntityProps(layer: 'A');

CadLine _line(CadEntityProps p, double x, double y) =>
    CadLine(p, start: CadVec3(x, y), end: CadVec3(x + 10, y + 5));

/// Lines on 0 and A, and a block on 0 with a line on A in it.
CadDrawing _drawing() => CadDrawing(
  layers: {
    for (final n in ['0', 'A', 'Empty']) n: CadLayer(n),
  },
  blocks: {
    'B': CadBlock('B', entities: [_line(_onA, 0, 0), _line(_on0, 0, 9)]),
  },
  modelSpace: [
    _line(_on0, 0, 0),
    _line(_onA, 50, 0),
    const CadInsert(_on0, block: 'B', position: CadVec3(100, 0)),
  ],
);

Future<void> _show(WidgetTester t, Widget child) => t.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Row(children: [SizedBox(width: 200, child: child)]),
    ),
  ),
);

void main() {
  test('a layer reaches into blocks, and objects are taken whole', () {
    final c = CadViewController(_drawing());
    final all = c.displayList.primitives;
    expect(primitivesMatching(all, matchLayer('a')), hasLength(2));
    expect(primitivesMatching(all, matchLayer('Empty')), isEmpty);
    expect(
      primitivesMatching(all, matchObjects([c.entities.last])),
      hasLength(2),
    );
  });

  test('a clipped reference is taken whole, or for what is in it', () {
    final d = _drawing();
    final clipped = const CadInsert(
      _on0,
      block: 'B',
      position: CadVec3.zero,
      clip: [CadVec3(0, 0), CadVec3(20, 0), CadVec3(20, 20), CadVec3(0, 20)],
    );
    d.modelSpace
      ..clear()
      ..add(clipped);
    final all = CadViewController(d).displayList.primitives;
    final group = all.whereType<CadClipGroup>().single;
    expect(primitivesMatching(all, matchObjects([clipped])), contains(group));
    final part = primitivesMatching(all, matchLayer('A')).single;
    expect((part as CadClipGroup).children, hasLength(1));
    expect(part.clip, group.clip);
    expect(primitivesMatching(all, matchLayer('Empty')), isEmpty);
  });

  testWidgets('lights up in the plan, on a hidden layer too', (t) async {
    final c = CadViewController(_drawing());
    await t.pumpWidget(MaterialApp(home: CadView(controller: c)));
    var told = 0;
    c.addListener(() => told++);
    final view = find.byType(CadView);
    // The drawing, and what is lit over it.
    int pictures() {
      var n = 0;
      expect(
        view,
        paints..everything((name, _) {
          if (name == #drawPicture) n++;
          return true;
        }),
      );
      return n;
    }

    final before = pictures();
    c.highlight.value = CadHighlight(matching: matchLayer('A'));
    await t.pump();
    expect(pictures(), before + 1);
    expect(told, 0);
    c.setLayerVisible('A', false);
    await t.pump();
    expect(pictures(), before + 1);
    c.highlight.value = null;
    await t.pump();
    expect(pictures(), before);
  });

  testWidgets('lights up in space, as boxes when it is a lot', (t) async {
    final scene = CadSceneController(CadViewController(_drawing()));
    await t.pumpWidget(MaterialApp(home: CadSceneView(controller: scene)));
    await t.pump();
    // Two lines, two ends of two numbers each.
    expect(scene.edgesMatching(matchLayer('A')), hasLength(8));
    expect(scene.edgesMatching(matchLayer('Empty')), isEmpty);
    scene.mostEdges = 1;
    expect(scene.edgesMatching(matchLayer('A')), hasLength(2 * 12 * 4));
  });

  testWidgets('a row lights up while the mouse is on it', (t) async {
    final c = CadViewController(_drawing());
    var asked = 0;
    Widget rows(int n) => ListenableBuilder(
      listenable: c,
      builder: (_, _) => Column(
        children: [
          for (var i = 0; i < n; i++)
            CadHighlightRegion(
              key: ValueKey(i),
              controller: c,
              highlight: () {
                asked++;
                return CadHighlight(objects: [c.entities[i]]);
              },
              child: SizedBox(height: 40, width: 200, child: Text('$i')),
            ),
        ],
      ),
    );
    await _show(t, rows(2));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(700, 500));
    addTearDown(mouse.removePointer);
    // Passing over the first.
    await mouse.moveTo(t.getCenter(find.text('0')));
    await t.pump(const Duration(milliseconds: 10));
    await mouse.moveTo(t.getCenter(find.text('1')));
    await t.pump(CadHighlightRegion.delay * 2);
    expect(asked, 1);
    expect(c.highlight.value!.objects.single, same(c.entities[1]));

    // Only a change of the drawing asks again.
    c.select([c.entities.first]);
    await t.pump();
    expect(asked, 1);
    c.addEntities([_line(_on0, 0, 50)]);
    await t.pump();
    expect(asked, 2);

    // The row goes from under the mouse.
    await _show(t, rows(1));
    expect(c.highlight.value, isNull);

    await mouse.moveTo(t.getCenter(find.text('0')));
    await t.pump(CadHighlightRegion.delay * 2);
    expect(c.highlight.value, isNotNull);
    // Another took its place: that one stays.
    const other = CadHighlight();
    c.highlight.value = other;
    await mouse.moveTo(const Offset(700, 500));
    await t.pump();
    expect(c.highlight.value, same(other));
  });

  testWidgets('a row given another drawing lets go of the first', (t) async {
    final a = CadViewController(_drawing()), b = CadViewController(_drawing());
    Widget row(CadViewController c) => CadHighlightRegion(
      controller: c,
      highlight: () => CadHighlight(objects: c.entities),
      child: const SizedBox(height: 40, width: 200, child: Text('row')),
    );
    await _show(t, row(a));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(find.text('row')));
    addTearDown(mouse.removePointer);
    await t.pump(CadHighlightRegion.delay * 2);
    expect(a.highlight.value, isNotNull);
    await _show(t, row(b));
    expect(a.highlight.value, isNull);
  });

  test('a second click counts on the same thing only', () {
    final twice = SecondClick();
    expect(twice(1), isFalse);
    expect(twice(2), isFalse);
    expect(twice(2), isTrue);
    // A third is a first again.
    expect(twice(2), isFalse);
  });

  test('selecting and zooming to a layer', () {
    final c = CadViewController(_drawing())
      ..attachViewport(const Size(800, 600));
    c.selectLayer('a');
    expect(c.selection.single, same(c.entities[1]));
    c.zoomExtents();
    final scale = c.scale;
    c.zoomToLayer('A');
    // The line, and the block with another in it.
    expect(c.center.dx, closeTo(80, 1));
    expect(c.scale, greaterThan(scale));

    final lines = c.history.length;
    c.zoomToLayer('Empty');
    expect(c.history.last, contains('Empty'));
    c.setLayerLocked('A', true);
    c.selectLayer('A');
    expect(c.selection, isEmpty);
    c.setLayerVisible('A', false);
    c.zoomToLayer('A');
    expect(c.history, hasLength(lines + 3));
  });
}
