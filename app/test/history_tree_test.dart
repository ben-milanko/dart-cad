import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/l10n/app_localizations.dart';
import 'package:dartcad/l10n/app_localizations_en.dart';
import 'package:dartcad/src/flange_options.dart';
import 'package:dartcad/src/history_tree.dart';
import 'package:dartcad/src/part_sizes.dart';
import 'package:dartcad/src/sheet_metal_model.dart';
import 'package:dartcad/src/sheet_toolbar.dart';
import 'package:dartcad/src/parts.dart';
import 'package:dartcad/src/sheet_metal_panel.dart';
import 'package:dartcad/src/solid_editing_bar.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// A plate of 100 by 60 with a hole of 10 at (30, 30) and a wall of 25 on
/// its right side.
SheetHistory _bracket() => SheetHistory.of(
  SheetMetalPart(
    outline: [
      for (final (x, y) in [
        (0.0, 0.0),
        (100.0, 0.0),
        (100.0, 60.0),
        (0.0, 60.0),
      ])
        CadPolylineVertex(x, y),
    ],
    thickness: 2,
    radius: 2,
    holes: [
      [
        const CadPolylineVertex(25, 30, bulge: 1),
        const CadPolylineVertex(35, 30, bulge: 1),
      ],
    ],
    flanges: const [SheetFlange(edge: 1, length: 25)],
  ),
);

CadInsert _place(String block, [double x = 0]) =>
    CadInsert(const CadEntityProps(), block: block, position: CadVec3(x, 0));

CadDrawing _drawing({
  required List<CadBlock> blocks,
  required List<CadEntity> entities,
}) {
  final d = CadDrawing(format: CadFormat.dxf, units: CadUnits.millimeters);
  for (final b in blocks) {
    d.blocks[b.name.toUpperCase()] = b;
  }
  d.modelSpace.addAll(entities);
  return d;
}

Future<CadViewController> _show(
  WidgetTester t,
  CadDrawing d, {
  void Function(List<CadInsert>, int?, [SheetTool?])? onEdit,
}) async {
  setWindow(t, const Size(1000, 800));
  final c = CadViewController(d);
  addTearDown(c.dispose);
  await t.pumpWidget(
    MaterialApp(
      theme: CadDensity.desktop.applyTo(ThemeData()),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 280,
              child: HistoryTree(controller: c, onEdit: onEdit),
            ),
            Expanded(child: CadView(controller: c)),
          ],
        ),
      ),
    ),
  );
  await settle(t);
  return c;
}

SheetHistory _historyOf(CadViewController c, [String block = 'B']) =>
    PartSource.decode(c.drawing.block(block)!.source)!.sheetHistory!;

Future<void> _open(WidgetTester t, String row) async {
  final label = find.text(row).first;
  final box = t.getRect(label);
  final arrow = find
      .byWidgetPredicate(
        (w) => w.key is ValueKey && '${w.key}'.contains('open '),
      )
      .evaluate()
      .map((e) => t.getRect(find.byWidget(e.widget)))
      .firstWhere((r) => (r.center.dy - box.center.dy).abs() < 3);
  await t.tapAt(arrow.center);
  await settle(t);
}

Future<void> _menu(WidgetTester t, String row, String item) async {
  await t.tap(find.text(row).first, buttons: kSecondaryButton);
  await settle(t);
  await t.tap(find.text(item).last);
  await settle(t);
}

/// Types [value] in the size called [label].
Future<void> _type(
  WidgetTester t,
  String label,
  String value, {
  bool last = false,
}) async {
  final named = find.text(label);
  final y = t.getCenter(last ? named.last : named.first).dy;
  final field = find
      .byType(EditableText)
      .evaluate()
      .firstWhere(
        (e) => (t.getCenter(find.byWidget(e.widget)).dy - y).abs() < 6,
      );
  await t.enterText(find.byWidget(field.widget), value);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await settle(t);
}

void main() {
  CadDrawing one() => _drawing(
    blocks: [PartSource.sheetHistory(_bracket()).block('B')!],
    entities: [_place('B')],
  );

  testWidgets('a part is selected at once, and opens on a double click', (
    t,
  ) async {
    final c = await _show(
      t,
      _drawing(
        blocks: [PartSource.sheetHistory(_bracket()).block('B')!],
        entities: [_place('B')],
      ),
    );
    int rows() => find.byType(InkWell).evaluate().length;
    final closed = rows();
    await t.tap(find.text('B'));
    // Without waiting to see if another click comes.
    await t.pump();
    expect(c.selection, hasLength(1));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('B'));
    await t.pump();
    expect(rows(), greaterThan(closed));
    // Two clicks far apart open nothing and close nothing.
    final open = rows();
    for (var i = 0; i < 2; i++) {
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('B'));
      await t.pump();
    }
    expect(rows(), open);
  });

  testWidgets('lists the parts, their steps and the sizes of those', (t) async {
    final c = await _show(t, one());
    expect(HistoryTree.hasParts(c), isTrue);
    expect(find.text('B'), findsOneWidget);
    expect(find.text('Base'), findsNothing);
    await _open(t, 'B');
    expect(find.text('Base'), findsOneWidget);
    expect(find.text('Hole 1'), findsOneWidget);
    expect(find.text('⌀10.00'), findsOneWidget);
    await _open(t, 'Flange 1');
    expect(find.text('Length'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
  });

  testWidgets('changes a size, which undo takes back', (t) async {
    final c = await _show(t, one());
    await _open(t, 'B');
    await _open(t, 'Flange 1');
    await _type(t, 'Length', '40');
    SheetFlange flange() =>
        _historyOf(c).steps
            .map((s) => s.shape)
            .whereType<FlangeShape>()
            .single
            .flange;
    expect(flange().length, 40);
    expect(find.text('90° · 40.00'), findsOneWidget);
    c.undo();
    await settle(t);
    expect(flange().length, 25);
    expect(find.text('90° · 25.00'), findsOneWidget);
  });

  testWidgets('says why a size can\'t be', (t) async {
    final c = await _show(t, one());
    await _open(t, 'B');
    await _open(t, 'Flange 1');
    await _type(t, 'Length', '0');
    expect(find.textContaining("That can't be made"), findsOneWidget);
    expect(c.session.canUndo, isFalse);
    await t.tap(find.byTooltip('Dismiss'));
    await settle(t);
    expect(find.textContaining("That can't be made"), findsNothing);
  });

  testWidgets('sketches and their dimensions', (t) async {
    final sketch = Sketch.fromLoops([
      [
        for (final (x, y) in [
          (0.0, 0.0),
          (80.0, 0.0),
          (80.0, 50.0),
          (0.0, 50.0),
        ])
          CadPolylineVertex(x, y),
      ],
    ]);
    final (wide, _) = sketch.constrain(SketchRule.distance, [
      sketch.curves.first.id,
    ], value: 80)!;
    final part = _bracket()
        .build()
        .part
        .copyWith(holes: const [], flanges: const [])
        .withSketch(wide);
    final c = await _show(
      t,
      _drawing(
        blocks: [PartSource.sheetHistory(SheetHistory.of(part)).block('B')!],
        entities: [_place('B')],
      ),
    );
    await _open(t, 'B');
    await _open(t, 'Base');
    await _open(t, 'Sketch');
    await _type(t, 'Length', '120');
    expect(find.text('120.00 × 50.00'), findsOneWidget);
    expect(c.session.canUndo, isTrue);
  });

  testWidgets('suppresses, rolls back, renames and deletes steps', (t) async {
    final c = await _show(t, one());
    await _open(t, 'B');
    await _menu(t, 'Hole 1', 'Suppress');
    expect(_historyOf(c).steps[1].suppressed, isTrue);
    await _menu(t, 'Hole 1', 'Unsuppress');
    expect(_historyOf(c).steps[1].suppressed, isFalse);
    await _menu(t, 'Hole 1', 'Roll back to here');
    PartSource source() => PartSource.decode(c.drawing.block('B')!.source)!;
    expect(source().sheetEnd, 2);
    expect(source().sheetMetal!.flanges, isEmpty);
    await _menu(t, 'B', 'Show the whole part');
    expect(source().sheetEnd, isNull);
    await _menu(t, 'Hole 1', 'Rename');
    await t.enterText(find.byType(TextField).last, 'Cable');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    if (find.text('OK').evaluate().isNotEmpty) {
      await t.tap(find.text('OK'));
      await settle(t);
    }
    expect(_historyOf(c).steps[1].name, 'Cable');
    await _menu(t, 'Cable', 'Delete');
    expect(_historyOf(c).steps, hasLength(2));
  });

  testWidgets('drags a step to another place', (t) async {
    final c = await _show(t, one());
    await _open(t, 'B');
    final from = t.getCenter(find.text('Flange 1'));
    final to = t.getCenter(find.text('Hole 1'));
    final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(0, -10));
    await t.pump();
    await g.moveTo(to);
    await t.pump();
    await g.up();
    await settle(t);
    expect(_historyOf(c).steps[1].shape, isA<FlangeShape>());
  });

  testWidgets('hides, renames and deletes parts', (t) async {
    final c = await _show(t, one());
    await t.tap(find.byTooltip('Hide'));
    await settle(t);
    expect(c.hiddenObjects, hasLength(1));
    await _menu(t, 'B', 'Show');
    expect(c.hiddenObjects, isEmpty);
    await _menu(t, 'B', 'Rename');
    await t.enterText(find.byType(TextField).last, 'Bracket');
    await t.tap(find.text('OK'));
    await settle(t);
    expect(find.text('Bracket'), findsOneWidget);
    await _menu(t, 'Bracket', 'Delete');
    expect(c.drawing.modelSpace, isEmpty);
    expect(find.text('This drawing has no 3D parts.'), findsOneWidget);
    expect(HistoryTree.hasParts(c), isFalse);
  });

  group('renames', () {
    Future<void> name(WidgetTester t, String row, String to) async {
      await t.tap(find.text(row).first);
      await settle(t);
      await t.tap(find.byTooltip('Rename'));
      await settle(t);
      await t.enterText(find.byType(TextField).last, to);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
    }

    testWidgets("another program's part, which stays as it is", (t) async {
      final surfaces = surfacesLike(_bracket().build().part, Frame3.world);
      final c = await _show(
        t,
        _drawing(
          blocks: [
            CadBlock(
              '*U1',
              entities: [line(0, 0, 100, 60)],
              readSurfaces: () => surfaces,
            ),
          ],
          entities: [_place('*U1'), _place('*U1', 200)],
        ),
      );
      expect(find.text('Part 1'), findsOneWidget);
      await name(t, 'Part 1', ' Side ');
      expect(find.text('Side'), findsOneWidget);
      expect(find.text('Side (2)'), findsOneWidget);
      final block = c.drawing.block('*U1')!;
      expect(isForeignSolid(block), isTrue);
      expect(surfacesOf(block), surfaces);
      expect(c.selection, [c.entities.first]);
      final saved = readDxf(encodeDxf(c.drawing));
      expect(nameOfPart(saved.block('*U1')!), 'Side');

      // The part it becomes when it is changed has the name.
      await _open(t, 'Side');
      await _open(t, 'Flange 1');
      await _type(t, 'Length', '30');
      final source = PartSource.decode(c.drawing.block('*U1')!.source)!;
      expect(source.kind, PartSource.sheetMetalKind);
      expect(source.name, 'Side');

      c.undo();
      c.undo();
      await settle(t);
      expect(find.text('Part 1'), findsOneWidget);
      expect(c.session.canUndo, isFalse);
    });

    testWidgets('a block with parts in it', (t) async {
      final c = await _show(
        t,
        _drawing(
          blocks: [
            PartSource.sheetHistory(_bracket()).block('B')!,
            CadBlock('RACK', entities: [_place('B')]),
          ],
          entities: [_place('RACK'), _place('RACK', 1000)],
        ),
      );
      await name(t, 'RACK', 'b');
      expect(
        find.textContaining('There is already a block with that name.'),
        findsOneWidget,
      );
      await name(t, 'RACK', 'a*b');
      expect(find.textContaining('contain any of'), findsOneWidget);
      expect(c.session.canUndo, isFalse);

      // Not with the number of the copy in it.
      await _open(t, 'RACK (2)');
      expect(find.text('B (2)'), findsOneWidget);
      await t.tap(find.text('RACK (2)'));
      await settle(t);
      await t.tap(find.byTooltip('Rename'));
      await settle(t);
      expect(find.widgetWithText(TextField, 'RACK'), findsOneWidget);
      await t.enterText(find.byType(TextField).last, 'Frame');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
      expect(find.text('Frame (2)'), findsOneWidget);
      // Still open, and still chosen.
      expect(find.text('B (2)'), findsOneWidget);
      expect(find.byTooltip('Rename'), findsOneWidget);
      expect(find.textContaining('contain any of'), findsNothing);
      expect(c.drawing.block('RACK'), isNull);
      expect(c.selection, [c.entities.last]);
      c.undo();
      await settle(t);
      expect(find.text('RACK (2)'), findsOneWidget);
    });
  });

  testWidgets('filters by part, step and size', (t) async {
    await _show(
      t,
      _drawing(
        blocks: [
          PartSource.sheetHistory(_bracket()).block('B')!,
          PartSource.solids([
            const SolidFeature(
              kind: SolidKind.cylinder,
              sizes: {SolidSize.radius: 5, SolidSize.height: 20},
            ),
          ]).block('PIN')!,
        ],
        entities: [_place('B'), _place('PIN', 200)],
      ),
    );
    Future<void> filter(String text) async {
      await t.enterText(find.byType(TextField).first, text);
      await settle(t);
    }

    await filter('hol');
    expect(find.text('Hole 1'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    expect(find.text('PIN'), findsNothing);
    expect(find.text('Flange 1'), findsNothing);
    await filter('height');
    expect(find.text('Cylinder 1'), findsOneWidget);
    expect(find.text('Height'), findsOneWidget);
    await filter('nothing like it');
    expect(find.text('No part or step matches.'), findsOneWidget);
    await t.tap(find.byTooltip('Clear'));
    await settle(t);
    expect(find.text('PIN'), findsOneWidget);
  });

  testWidgets('changes the sizes of a solid', (t) async {
    final c = await _show(
      t,
      _drawing(
        blocks: [
          PartSource.solids([
            const SolidFeature(
              kind: SolidKind.cylinder,
              sizes: {SolidSize.radius: 5, SolidSize.height: 20},
            ),
          ]).block('PIN')!,
        ],
        entities: [_place('PIN')],
      ),
    );
    await _open(t, 'PIN');
    await _open(t, 'Cylinder 1');
    await _type(t, 'Height', '30');
    final s = PartSource.decode(c.drawing.block('PIN')!.source)!.solids!.single;
    expect(s.sizes[SolidSize.height], 30);
  });

  testWidgets('gives a chamfer a second distance', (t) async {
    const block = SolidFeature(
      kind: SolidKind.box,
      sizes: {SolidSize.length: 50, SolidSize.width: 20, SolidSize.height: 10},
    );
    final solid = block.build();
    final c = await _show(
      t,
      _drawing(
        blocks: [
          PartSource.solids([
            SolidFeature(
              kind: SolidKind.chamfer,
              sizes: const {SolidSize.distance: 2},
              parts: const [block],
              edges: [EdgeMark.of(solid, solid.edges.first)],
            ),
          ]).block('P')!,
        ],
        entities: [_place('P')],
      ),
    );
    SolidFeature chamfer() =>
        PartSource.decode(c.drawing.block('P')!.source)!.solids!.single;
    await _open(t, 'P');
    await _menu(t, 'Chamfer 2', 'Two distances');
    expect(chamfer().extra, SolidSize.secondDistance);
    await _open(t, 'Chamfer 2');
    await _type(t, 'Second distance', '3');
    expect(chamfer().sizes[SolidSize.secondDistance], 3);
    final side = chamfer().edges.single.side!;
    await _menu(t, 'Chamfer 2', 'Swap sides');
    expect(side.dot(chamfer().edges.single.side!), closeTo(0, 1e-9));
    await _menu(t, 'Chamfer 2', 'Equal distances');
    expect(chamfer().sizes, {SolidSize.distance: 2});
    c.undo();
    await settle(t);
    expect(chamfer().sizes[SolidSize.secondDistance], 3);
  });

  testWidgets('shows and changes the size of a thread', (t) async {
    const bar = SolidFeature(
      kind: SolidKind.cylinder,
      sizes: {SolidSize.radius: 5, SolidSize.height: 30},
    );
    final solid = bar.build();
    final rim = solid.edges.firstWhere((e) => e.curve is EllipseCurve);
    final c = await _show(
      t,
      _drawing(
        blocks: [
          PartSource.solids([
            SolidFeature(
              kind: SolidKind.thread,
              sizes: const {SolidSize.diameter: 10, SolidSize.pitch: 1.5},
              parts: const [bar],
              edges: [EdgeMark.of(solid, rim)],
            ),
          ]).block('P')!,
        ],
        entities: [_place('P')],
      ),
    );
    SolidFeature thread() =>
        PartSource.decode(c.drawing.block('P')!.source)!.solids!.single;
    await _open(t, 'P');
    expect(find.text('M10'), findsOneWidget);
    await _menu(t, 'Thread 2', 'M10x1');
    expect(thread().numbers, containsPair('pitch', 1));
    expect(find.text('M10x1'), findsOneWidget);
    await _menu(t, 'Thread 2', 'Whole length');
    expect(thread().numbers, containsPair('length', 20));
    await _open(t, 'Thread 2');
    await _type(t, 'Pitch', '1.25');
    expect(find.text('M10x1.25'), findsOneWidget);
  });

  testWidgets('lists and changes the steps of a solid', (t) async {
    SolidFeature drill(double x) => SolidFeature(
      kind: SolidKind.cylinder,
      sizes: const {SolidSize.radius: 3, SolidSize.height: 40},
      position: CadVec3(x, 10, -5),
    );
    const block = SolidFeature(
      kind: SolidKind.box,
      sizes: {SolidSize.length: 50, SolidSize.width: 20, SolidSize.height: 10},
    );
    final edge = block.build().edges.first;
    final c = await _show(
      t,
      _drawing(
        blocks: [
          PartSource.solids([
            SolidFeature(
              kind: SolidKind.subtraction,
              sizes: const {},
              parts: [
                SolidFeature(
                  kind: SolidKind.fillet,
                  sizes: const {SolidSize.radius: 2},
                  parts: const [block],
                  edges: [EdgeMark.of(block.build(), edge)],
                ),
                drill(15),
                drill(35),
              ],
            ),
          ]).block('P')!,
        ],
        entities: [_place('P')],
      ),
    );
    PartSource source() => PartSource.decode(c.drawing.block('P')!.source)!;
    List<SolidStep> steps() => source().solids!.single.history;
    await _open(t, 'P');
    expect(find.text('Box 1'), findsOneWidget);
    expect(find.text('Fillet 2'), findsOneWidget);
    expect(find.text('Cylinder 3'), findsOneWidget);
    expect(find.text('Subtraction'), findsNWidgets(2));

    // What a step takes away is outlined where it is.
    await t.tap(find.text('Cylinder 4'));
    await settle(t);
    final xs = [
      for (final line in c.outlines)
        for (final p in line) p.x,
    ];
    expect(xs.reduce(math.min), closeTo(32, 0.1));
    expect(xs.reduce(math.max), closeTo(38, 0.1));
    await t.tap(find.text('Fillet 2'));
    await settle(t);
    expect(c.outlines, isEmpty);

    // Its size, but not where it is: that is the whole solid's.
    await _open(t, 'Fillet 2');
    expect(find.text('X'), findsNothing);
    await _type(t, 'Radius', '3');
    expect(steps()[1].feature.sizes[SolidSize.radius], 3);
    await _open(t, 'Fillet 2');
    await _open(t, 'Position');
    await _type(t, 'X', '7');
    expect(source().solids!.single.position.x, 7);
    await _open(t, 'Position');

    await _menu(t, 'Cylinder 3', 'Rename');
    await t.enterText(find.byType(TextField).last, 'Drain');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(steps()[2].name, 'Drain');

    // Dragged to where the other hole is.
    await t.timedDrag(
      find.text('Cylinder 4'),
      t.getCenter(find.text('Drain')) - t.getCenter(find.text('Cylinder 4')),
      const Duration(milliseconds: 300),
    );
    await settle(t);
    expect([for (final s in steps()) s.name], ['', '', '', 'Drain']);

    await _menu(t, 'Drain', 'Suppress');
    expect(steps()[3].suppressed, isTrue);
    await _menu(t, 'Drain', 'Unsuppress');
    expect(steps()[3].suppressed, isFalse);
    await _menu(t, 'Fillet 2', 'Roll back to here');
    expect(source().rolled, (0, 2));
    await _menu(t, 'Fillet 2', 'Show the whole part');
    expect(source().rolled, isNull);
    await _menu(t, 'Drain', 'Delete');
    expect(steps(), hasLength(3));
    c.undo();
    await settle(t);
    expect(steps(), hasLength(4));
  });

  testWidgets('parts in a block are under it, copies are numbered', (t) async {
    CadInsert? edited;
    await _show(
      t,
      _drawing(
        blocks: [
          PartSource.sheetHistory(_bracket()).block('B')!,
          CadBlock('RACK', entities: [_place('B'), _place('B', 300)]),
        ],
        entities: [_place('RACK'), _place('RACK', 1000), line(0, 0, 5, 5)],
      ),
      onEdit: (path, _, [_]) => edited = path.last,
    );
    expect(find.text('RACK'), findsOneWidget);
    expect(find.text('RACK (2)'), findsOneWidget);
    await _open(t, 'RACK');
    expect(find.text('B'), findsOneWidget);
    expect(find.text('B (2)'), findsOneWidget);
    await _menu(t, 'B (2)', 'Edit part');
    expect(edited?.position.x, 300);
  });

  group('pointing at a row lights up', () {
    late TestGesture mouse;

    Future<CadHighlight?> over(
      WidgetTester t,
      CadViewController c,
      String row,
    ) async {
      await mouse.moveTo(t.getCenter(find.text(row).first));
      await settle(t);
      return c.highlight.value;
    }

    (CadVec3, CadVec3) box(Iterable<CadVec3> points) => (
      points.reduce(
        (a, b) =>
            CadVec3(math.min(a.x, b.x), math.min(a.y, b.y), math.min(a.z, b.z)),
      ),
      points.reduce(
        (a, b) =>
            CadVec3(math.max(a.x, b.x), math.max(a.y, b.y), math.max(a.z, b.z)),
      ),
    );

    Future<void> hover(WidgetTester t) async {
      mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(900, 700));
      addTearDown(mouse.removePointer);
    }

    testWidgets('the part, or the step', (t) async {
      final c = await _show(
        t,
        _drawing(
          blocks: [PartSource.sheetHistory(_bracket()).block('B')!],
          entities: [_place('B', 1000)],
        ),
      );
      await hover(t);
      final whole = await over(t, c, 'B');
      var (low, high) = box(whole!.triangles);
      expect(low.x, closeTo(1000, 0.1));
      expect(high.z, closeTo(25, 2.1));
      expect(whole.lines, isNotEmpty);
      // Nothing is chosen by it.
      expect(c.selection, isEmpty);
      expect(c.outlines, isEmpty);

      await _open(t, 'B');
      final hole = await over(t, c, 'Hole 1');
      expect(hole!.areas, hasLength(2));
      (low, high) = box(hole.areas.expand((a) => a));
      expect(low.x, closeTo(1025, 0.1));
      expect(high.x, closeTo(1035, 0.1));
      // Its sides too, and nothing of the plate.
      (low, high) = box(hole.triangles);
      expect(low.x, closeTo(1025, 0.1));
      expect(high.x, closeTo(1035, 0.1));

      final wall = await over(t, c, 'Flange 1');
      (low, high) = box(wall!.triangles);
      expect(low.x, greaterThan(1090));
      expect(high.z, greaterThan(20));
      final plate = await over(t, c, 'Base');
      (low, high) = box(plate!.triangles);
      expect(low.x, closeTo(1000, 0.1));
      expect(high.z, closeTo(2, 0.1));

      // A size is of its step.
      await _open(t, 'Flange 1');
      final size = await over(t, c, 'Length');
      expect(size!.triangles, hasLength(wall.triangles.length));

      // A part that is hidden isn't there, and lights up when it is back.
      c.hideObjects(c.drawing.modelSpace);
      await settle(t);
      expect(c.highlight.value, isNull);
      c.showObjects(c.drawing.modelSpace);
      await settle(t);
      expect(c.highlight.value, isNotNull);

      await mouse.moveTo(const Offset(900, 700));
      await settle(t);
      expect(c.highlight.value, isNull);

      // The list closed under the mouse.
      await over(t, c, 'B');
      expect(c.highlight.value, isNotNull);
      await t.pumpWidget(const SizedBox());
      expect(c.highlight.value, isNull);
    });

    testWidgets('all steps of a group, or one, as they change', (t) async {
      final h = _bracket();
      final base = h.steps.first.id;
      SheetStep hole(int id, double x) => SheetStep(
        id: id,
        on: base,
        group: 7,
        shape: HoleShape([
          CadPolylineVertex(x - 2, 10, bulge: 1),
          CadPolylineVertex(x + 2, 10, bulge: 1),
        ]),
      );
      final c = await _show(
        t,
        _drawing(
          blocks: [
            PartSource.sheetHistory(
              SheetHistory([...h.steps, hole(50, 50), hole(51, 70)]),
            ).block('B')!,
          ],
          entities: [_place('B')],
        ),
      );
      await hover(t);
      await _open(t, 'B');
      final row = find
          .textContaining('Hole')
          .evaluate()
          .map((e) => (e.widget as Text).data!);
      final all = row.last;
      expect((await over(t, c, all))!.areas, hasLength(4));
      await _open(t, all);
      final one = find
          .textContaining('Hole')
          .evaluate()
          .map((e) => (e.widget as Text).data!);
      expect((await over(t, c, one.last))!.areas, hasLength(2));
      // Gone with its row.
      await _menu(t, one.last, 'Suppress');
      expect(c.highlight.value, isNull);
    });

    testWidgets('steps of solids, and blocks with parts', (t) async {
      const solid = SolidFeature(
        kind: SolidKind.box,
        sizes: {
          SolidSize.length: 40,
          SolidSize.width: 30,
          SolidSize.height: 10,
        },
      );
      final built = solid.build();
      final c = await _show(
        t,
        _drawing(
          blocks: [
            PartSource.solids([
              SolidFeature(
                kind: SolidKind.subtraction,
                sizes: const {},
                parts: [
                  SolidFeature(
                    kind: SolidKind.fillet,
                    sizes: const {SolidSize.radius: 2},
                    parts: const [solid],
                    edges: [EdgeMark.of(built, built.edges.first)],
                  ),
                  const SolidFeature(
                    kind: SolidKind.cylinder,
                    sizes: {SolidSize.radius: 3, SolidSize.height: 20},
                    position: CadVec3(30, 15, -5),
                  ),
                ],
              ),
            ]).block('S')!,
            PartSource.sheetHistory(_bracket()).block('B')!,
            CadBlock('RACK', entities: [_place('B'), _place('B', 300)]),
          ],
          entities: [_place('S'), _place('RACK', 1000)],
        ),
      );
      await hover(t);
      await _open(t, 'S');
      final cut = await over(t, c, 'Cylinder 3');
      var (low, high) = box(cut!.triangles);
      expect(low.x, closeTo(27, 0.1));
      expect(high.x, closeTo(33, 0.1));
      final round = await over(t, c, 'Fillet 2');
      (low, high) = box(round!.triangles);
      final size = high - low;
      expect(
        [size.x, size.y, size.z].where((d) => d < 2.1),
        hasLength(2),
        reason: 'only the rounded edge',
      );
      final rack = await over(t, c, 'RACK');
      (low, high) = box(rack!.triangles);
      expect(low.x, closeTo(1000, 0.1));
      expect(high.x, greaterThan(1390));
    });
  });

  testWidgets('choosing goes both ways', (t) async {
    final c = await _show(t, one());
    await _open(t, 'B');
    await t.tap(find.text('Hole 1'));
    await settle(t);
    expect(c.selection, hasLength(1));
    // Both rims of the hole, where it is in the drawing.
    expect(c.outlines, hasLength(2));
    for (final p in c.outlines.first) {
      final r = math.sqrt(math.pow(p.x - 30, 2) + math.pow(p.y - 30, 2));
      expect(r, closeTo(5, 0.1));
    }
    c.clearSelection();
    await settle(t);
    expect(c.outlines, isEmpty);

    // On the wall, seen from above, then beside the part.
    final view = t.getTopLeft(find.byType(CadView));
    final g = await t.createGesture(kind: PointerDeviceKind.mouse);
    await g.addPointer(location: view);
    await g.moveTo(view + c.toScreen(const Offset(103, 59.99)));
    await t.pump();
    c.select(c.drawing.modelSpace);
    await settle(t);
    expect(c.outlines, isNotEmpty);
    final xs = [
      for (final l in c.outlines)
        for (final p in l) p.z,
    ];
    expect(xs.reduce(math.max), greaterThan(20));
  });

  testWidgets('is in the main window while there are parts', (t) async {
    final c = await newDrawing(t);
    expect(find.byType(HistoryTree), findsNothing);
    c.session.change(
      c.entities,
      add: [_place('B')],
      blocks: [PartSource.sheetHistory(_bracket()).block('B')!],
    );
    await settle(t);
    expect(find.text('Parts and history'), findsOneWidget);
    await _menu(t, 'B', 'Edit part');
    expect(find.byType(SheetMetalPanel), findsOneWidget);
    await t.tap(find.text('Finish'));
    await settle(t);
    c.runCommand('3DHISTORY');
    await settle(t);
    expect(find.byType(HistoryTree), findsNothing);
    c.runCommand('3DHISTORY');
    await settle(t);
    expect(find.byType(HistoryTree), findsOneWidget);
    // It goes with the last part.
    c.session.undo();
    await settle(t);
    expect(find.byType(HistoryTree), findsNothing);
  });

  testWidgets('goes along with solids being changed in the view', (t) async {
    final c = await newDrawing(t);
    SolidFeature box(double x) => SolidFeature(
      kind: SolidKind.box,
      sizes: const {
        SolidSize.length: 20,
        SolidSize.width: 20,
        SolidSize.height: 20,
      },
      position: CadVec3(x, 0),
    );
    keepPart(
      c,
      PartSource.solids([box(0), box(50)]).copyWith(name: 'PINS'),
      label: 'Part',
    );
    c.clearSelection();
    await settle(t);
    await _menu(t, 'PINS', 'Edit part');
    final editing = t
        .widget<SolidEditingBar>(find.byType(SolidEditingBar))
        .editing;
    final tree = find.byType(HistoryTree);
    Finder row(String text) =>
        find.descendant(of: tree, matching: find.text(text));

    // Its steps are listed, and choosing one selects it in the view.
    await t.tap(row('Box 2'));
    await settle(t);
    expect(editing.isOpen, isTrue);
    expect(editing.model!.selected, [1]);
    expect(c.selection, isEmpty);

    // A size changed here is changed in what is being edited.
    editing.model!.selected = [0];
    await settle(t);
    await _open(t, 'Box 2');
    final field = find.descendant(
      of: tree,
      matching: find.byType(EditableText),
    );
    final y = t.getCenter(row('Length')).dy;
    final length = field
        .evaluate()
        .map((e) => find.byWidget(e.widget))
        .firstWhere((f) => (t.getCenter(f).dy - y).abs() < 6);
    await t.enterText(length, '35');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(editing.isOpen, isTrue);
    expect(editing.model!.solids[1].sizes[SolidSize.length], 35);
    List<SolidFeature> kept() =>
        partIn(c.drawing, [c.entities.single])!.solids!;
    expect(kept()[1].sizes[SolidSize.length], 35);
    c.undo();
    await settle(t);
    expect(kept()[1].sizes[SolidSize.length], 20);
    expect(editing.model!.solids[1].sizes[SolidSize.length], 20);

    // A step made in the view is listed, and can be left out from here.
    editing.model!.selected = [1];
    editing.model!.blend(SolidKind.fillet, const {0});
    await settle(t);
    await _menu(t, 'Fillet 3', 'Suppress');
    expect(editing.isOpen, isTrue);
    expect(editing.model!.solids[1].history.last.suppressed, isTrue);
    expect(kept()[1].history.last.suppressed, isTrue);
    await t.tap(row('Box 1'));
    await settle(t);
    expect(editing.model!.selected, [0]);

    // Pointing at another lights that up, and the one selected stays so.
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(row('Box 2')));
    addTearDown(mouse.removePointer);
    await settle(t);
    final lit = c.highlight.value!.triangles;
    expect(lit.map((p) => p.x).reduce(math.min), closeTo(50, 0.1));
    expect(editing.isOpen, isTrue);
    expect(editing.model!.selected, [0]);
  });

  testWidgets('a narrow window has it when it is asked for', (t) async {
    final c = await newDrawing(t, size: const Size(800, 900));
    c.session.change(
      c.entities,
      add: [_place('B')],
      blocks: [PartSource.sheetHistory(_bracket()).block('B')!],
    );
    await settle(t);
    expect(find.byType(HistoryTree), findsNothing);
    c.runCommand('3DHISTORY');
    await settle(t);
    expect(find.byType(HistoryTree), findsOneWidget);
    c.runCommand('3DHISTORY');
    await settle(t);
    expect(find.byType(HistoryTree), findsNothing);
  });

  testWidgets('a bend by edge has all options for its edges', (t) async {
    final base = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      radius: 3,
    );
    SheetStep bend(int id, int edge, double length) => SheetStep(
      id: id,
      on: 0,
      group: 1,
      name: 'Bend by edge (7)',
      shape: FlangeShape(
        SheetFlange(edge: edge, length: length, relief: BendRelief.none),
      ),
    );
    final m = SheetMetalModel.of(
      SheetHistory([
        SheetStep(id: 0, shape: BaseShape(base)),
        bend(1, 0, 20),
        bend(2, 1, 20),
        bend(3, 2, 25),
      ]),
    );
    final l = AppLocalizationsEn();
    List<FlangeOption> options() => flangeOptions(l, m, m.history.run(1));
    expect(
      [for (final o in options()) o.label],
      [
        'Length', 'Length from', 'Angle', 'Angle type', 'Radius', //
        'Radius type', 'Unfold by', 'Direction', 'Position', 'Offset',
        'Start inset', 'End inset', 'Start miter', 'Start extension',
        'End corner', 'End miter', 'End extension', 'Corner radius',
        'Bend relief', 'Unbend',
      ],
    );
    FlangeOption at(String label) =>
        options().firstWhere((o) => o.label == label);
    void number(String label, double v) =>
        (at(label) as FlangeNumber).size.set(m, v);
    void pick(String label, String to) {
      final o = at(label) as FlangeChoice;
      o.set(m, o.choices.indexOf(to));
    }

    // They have lengths of their own, until they are given one.
    expect((at('Length') as FlangeNumber).size.value, isNull);
    expect((at('Radius') as FlangeNumber).size.value, 3);
    number('Length', 30);
    pick('Length from', 'Inside faces');
    pick('Position', 'Material inside');
    number('Offset', 2);
    pick('End corner', 'Edges meet');
    number('Gap', 0.5);
    number('Corner radius', 4);
    pick('Bend relief', 'Rounded');
    number('Relief depth', 6);
    expect(m.error, isNull);
    expect((at('End corner') as FlangeChoice).chosen, 1);
    for (final f in m.part.flanges) {
      expect((f.length, f.measure), (30, FlangeLength.inside));
      expect((f.position, f.offset), (FlangePosition.materialInside, 2));
      expect(f.cornerRadius, 4);
      expect((f.relief.shape, f.relief.depth), (ReliefShape.obround, 6));
    }
    expect(
      [for (final c in m.part.corners) (c.joint.style, c.joint.gap)],
      [(CornerStyle.meet, 0.5), (CornerStyle.meet, 0.5)],
    );
    number('Start miter', 95);
    expect(m.error, contains('less than 90'));
    (at('Unbend') as FlangeToggle).set(m, true);
    expect(m.part.flanges.every((f) => f.unbent), isTrue);
    (at('Unbend') as FlangeToggle).set(m, false);

    // Other ways to give the angle and the radius, which change no bend.
    double? value(String label) => (at(label) as FlangeNumber).size.value;
    pick('Angle type', 'Included');
    pick('Radius type', 'Outside');
    expect(value('Angle'), closeTo(90, 1e-9));
    expect(value('Radius'), 5);
    for (final f in m.part.flanges) {
      expect(f.insideRadius(2) ?? m.part.radius, 3);
    }
    number('Angle', 100);
    number('Radius', 6);
    for (final f in m.part.flanges) {
      expect(f.angle * 180 / math.pi, closeTo(80, 1e-9));
      expect(f.insideRadius(2), 4);
    }
    pick('Angle type', 'Bend');
    pick('Radius type', 'Inside');
    expect(value('Angle'), closeTo(80, 1e-9));
    expect(value('Radius'), 4);
    number('Angle', 90);
    // A K-factor of its own starts as the part's.
    pick('Unfold by', 'K-factor');
    expect(value('K-factor'), (m.part.rule as KFactorRule).k);
    number('K-factor', 0.3);
    expect(m.part.flanges.map((f) => f.kFactor), everyElement(0.3));
    number('K-factor', 3);
    expect(m.error, contains('between 0 and 1'));
    pick('Unfold by', 'As the part');
    expect(m.part.flanges.map((f) => f.kFactor), everyElement(isNull));
    pick('Position', 'Tangent');
    pick('End corner', 'Open');
    number('Start extension', 3);
    number('End extension', 2);
    expect(m.error, isNull);
    for (final f in m.part.flanges) {
      expect(f.position, FlangePosition.tangent);
      expect((f.startExtension, f.endExtension), (3, 2));
    }
    // One worked out from an angle goes on being that one.
    m.setFormula('angle', '45 * 2');
    expect(m.error, isNull);
    pick('Angle type', 'Included');
    expect(m.part.flanges.first.angle * 180 / math.pi, closeTo(90, 1e-9));
    pick('Angle type', 'Bend');
    pick('Position', 'Material inside');
    number('Radius', 3);

    // The same in the tree, where a part from nanoCAD is mostly changed.
    (List<CadInsert>, int?, SheetTool?)? opened;
    final c = await _show(
      t,
      _drawing(
        blocks: [PartSource.sheetHistory(m.history).block('B')!],
        entities: [_place('B')],
      ),
      onEdit: (path, step, [tool]) => opened = (path, step, tool),
    );
    await _open(t, 'B');
    await _open(t, 'Bend by edge (7) ×3');
    expect(find.text('Offset'), findsNothing);
    await _open(t, 'Edge options');
    await _type(t, 'Offset', '-1.5');
    await t.tap(find.text('Material inside'));
    await settle(t);
    await t.tap(find.text('Bend outside').last);
    await settle(t);
    await t.tap(find.byType(Checkbox));
    await settle(t);
    final part = _historyOf(c).build().part;
    expect(part.flanges, hasLength(3));
    for (final f in part.flanges) {
      expect((f.position, f.offset), (FlangePosition.bendOutside, -1.5));
      expect(f.unbent, isTrue);
      expect(f.length, 30);
    }
    // One of them may be another way.
    await _open(t, 'Edge options');
    await _open(t, 'Flange 2');
    await _type(t, 'Radius', '4', last: true);
    expect(
      [for (final f in _historyOf(c).build().part.flanges) f.radius],
      [3, 4, 3],
    );
    await _menu(t, 'Bend by edge (7) ×3', 'Bend another edge');
    expect(opened!.$2, 1);
    expect(opened!.$3, SheetTool.addEdge);
  });

  testWidgets('a bead has its sizes', (t) async {
    final m = SheetMetalModel.of(_bracket())..addBead();
    final bead = (m.step.shape as FormShape).form as SheetBead;
    final sizes = sheetSizes(AppLocalizationsEn(), m, [m.step]);
    expect(
      [for (final s in sizes) s.label],
      ['X', 'Y', 'Rotation', 'Length', 'Width', 'Depth', 'Bend radius'],
    );
    sizes[3].set(m, bead.length - 2);
    sizes[5].set(m, 1.5);
    final after = (m.step.shape as FormShape).form as SheetBead;
    expect(after.length, closeTo(bead.length - 2, 1e-9));
    expect(after.depth, 1.5);
    expect(after.width, bead.width);
  });

  testWidgets('a hole in sheet metal shows its thread', (t) async {
    final c = await _show(t, one());
    HoleShape hole() => _historyOf(c).steps[1].shape as HoleShape;
    await _open(t, 'B');
    await _menu(t, 'Hole 1', 'Thread');
    expect(hole().thread, (diameter: 12.0, pitch: 1.75));
    expect(find.text('M12'), findsOneWidget);
    await _open(t, 'Hole 1');
    await _type(t, 'Pitch', '1.5');
    expect(find.text('M12x1.5'), findsOneWidget);
    await _type(t, 'Thread', '10');
    expect(hole().thread, (diameter: 10.0, pitch: 1.5));
    await _menu(t, 'Hole 1', 'Remove thread');
    expect(hole().thread, isNull);
    expect(HoleSize.of(hole().outline).width, closeTo(8.5, 1e-9));
  });

  testWidgets('a solid joined to sheet metal is a step', (t) async {
    final part = _bracket().build().part;
    final joined = SheetHistory.of(
      part.copyWith(
        bodies: [
          part.bodyFrom(
            const SolidFeature(
              kind: SolidKind.cylinder,
              sizes: {SolidSize.radius: 4, SolidSize.height: 15},
              position: CadVec3(60, 30, 2),
            ),
          ),
        ],
      ),
    );
    final c = await _show(
      t,
      _drawing(
        blocks: [PartSource.sheetHistory(joined).block('B')!],
        entities: [_place('B')],
      ),
    );
    await _open(t, 'B');
    expect(find.text('Cylinder'), findsOneWidget);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(t.getCenter(find.text('Joined solid 1')));
    await settle(t);
    final lit = c.highlight.value!;
    expect(lit.lines, isNotEmpty);
    expect(lit.triangles, isNotEmpty);
    for (final p in lit.triangles) {
      expect(p.x, inInclusiveRange(55.9, 64.1));
      expect(p.z, inInclusiveRange(1.9, 17.1));
    }
    await _open(t, 'Joined solid 1');
    await _type(t, 'Height', '20');
    SheetBody body() => _historyOf(c).build().part.bodies.single;
    expect(body().solid.numbers['height'], 20);
    expect(body().at.x, closeTo(60, 4));

    final m = SheetMetalModel.of(joined)..step = joined.steps.last;
    m.updateSolid(body().solid);
    expect(m.error, isNull);
    expect(m.part.bodies.single.solid.numbers['height'], 20);
  });

  testWidgets('a stiffener has its sizes', (t) async {
    final m = SheetMetalModel.of(
      SheetHistory.of(
        SheetMetalPart(
          outline: rectangleLoop(0, 0, 100, 60),
          thickness: 2,
          flanges: const [SheetFlange(edge: 1, length: 25, angle: math.pi / 2)],
        ),
      ),
    );
    m
      ..step = m.history.steps.last
      ..addStiffener();
    expect(m.error, isNull);
    final sizes = sheetSizes(AppLocalizationsEn(), m, [m.step]);
    for (final (i, v) in [25.0, 11.0, 12.0].indexed) {
      sizes[i].set(m, v);
    }
    expect(m.error, isNull);
    final s = (m.step.shape as StiffenerShape).stiffener;
    expect((s.position, s.width, s.length), (25, 11, 12));
  });

  testWidgets("another program's solid lists its steps to read", (t) async {
    final c = await _show(
      t,
      _drawing(
        blocks: [
          CadBlock(
            '*U1',
            readSurfaces: () => const [],
            readHistory: () => const [
              CadFeature(
                name: 'McRectangularPatternFeature (3)',
                kind: CadFeatureKind.other,
                sizes: [CadFeatureSize('Step', 12, expression: '3*t')],
              ),
            ],
          ),
        ],
        entities: [_place('*U1')],
      ),
    );
    await _open(t, 'Part 1');
    await _open(t, 'Rectangular pattern (3)');
    expect(find.text('Step'), findsOneWidget);
    expect(find.text('12.00 (3*t)'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(c.session.canUndo, isFalse);
  });

  testWidgets("another program's solid keeps its steps and name in a saved "
      'file', (t) async {
    final bracket = CadBlock(
      '*U1',
      entities: const [
        CadLine(CadEntityProps(), start: CadVec3.zero, end: CadVec3(100, 0)),
      ],
      source: PartSource.imported(
        name: 'Bracket',
        from: 'DWG',
        faces: const [],
      ).encode(),
      readSurfaces: () => const [
        CadSurface(
          CadEntityProps(),
          points: [CadVec3.zero, CadVec3(100, 0), CadVec3(0, 60)],
          faces: [
            [0, 1, 2],
          ],
        ),
      ],
      readHistory: () => const [
        CadFeature(
          name: 'McRectangularPatternFeature (3)',
          kind: CadFeatureKind.other,
          sizes: [CadFeatureSize('Step', 12, expression: '3*t')],
        ),
      ],
    );
    final d = readDxf(
      encodeDxf(_drawing(blocks: [bracket], entities: [_place('*U1')])),
    );
    expect(isForeignSolid(d.block('*U1')!), isTrue);
    expect(surfacesOf(d.block('*U1')!), hasLength(1));
    await _show(t, d);
    await _open(t, 'Bracket');
    await _open(t, 'Rectangular pattern (3)');
    expect(find.text('12.00 (3*t)'), findsOneWidget);
  });
}
