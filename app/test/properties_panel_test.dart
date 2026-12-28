import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/filter_dropdown.dart';
import 'package:dartcad/src/properties_panel.dart';
import 'package:dartcad/src/shx_fonts.dart';
import 'package:dartcad/src/system_fonts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _p = CadEntityProps();

CadDrawing _drawing() => CadDrawing(
  units: CadUnits.millimeters,
  layers: {
    '0': const CadLayer('0'),
    'A': const CadLayer('A', color: CadIndexColor(1)),
    'b': const CadLayer('b', color: CadTrueColor(0x00FF00)),
  },
  linetypes: {
    'ByLayer': const CadLinetype('ByLayer'),
    'DASHED': const CadLinetype('DASHED', pattern: [1, -1]),
  },
  blocks: {
    'BOX': CadBlock('BOX', entities: [line(0, 0, 1, 1)]),
  },
  modelSpace: [
    line(0, 0, 100, 0),
    const CadCircle(_p, center: CadVec3(50, 50), radius: 10),
    const CadArc(
      _p,
      center: CadVec3(0, 50),
      radius: 5,
      startAngle: math.pi / 2,
      endAngle: 0,
    ),
    const CadPolyline(
      _p,
      vertices: [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(10, 0),
        CadPolylineVertex(10, 10),
      ],
    ),
    const CadText(
      _p,
      text: 'Label',
      position: CadVec3(20, 20),
      height: 2.5,
      rotation: -0.5,
    ),
    const CadMText(_p, text: 'Para', position: CadVec3(30, 30), height: 3),
    const CadInsert(
      _p,
      block: 'BOX',
      position: CadVec3(5, 5),
      attributes: [
        CadText(_p, text: 'TAG1', position: CadVec3(5, 5), height: 1),
      ],
    ),
    const CadPoint(_p, position: CadVec3(7, 8)),
    const CadEllipse(
      _p,
      center: CadVec3(80, 80),
      majorAxis: CadVec3(10, 0),
      ratio: 0.5,
    ),
    const CadLine(
      CadEntityProps(
        layer: 'A',
        color: CadTrueColor(0x123456),
        linetype: CadLinetypeRef.named('Odd'),
        lineweight: 33,
      ),
      start: CadVec3(0, 0),
      end: CadVec3(0, 10),
    ),
  ],
);

Future<CadViewController> _pump(
  WidgetTester t, {
  CadDrawing? drawing,
  bool editable = true,
}) async {
  setWindow(t, const Size(700, 1000));
  final c = CadViewController(drawing ?? _drawing(), editable: editable);
  addTearDown(c.dispose);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 440,
              child: PropertiesPanel(
                controller: c,
                fonts: SystemFonts(ShxFonts(), folders: const []),
              ),
            ),
            const Expanded(child: TextField(key: Key('elsewhere'))),
          ],
        ),
      ),
    ),
  );
  return c;
}

T _first<T>(CadViewController c) => c.entities.whereType<T>().first;

Finder _field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
  matching: find.byType(TextField),
);

Future<void> _submit(WidgetTester t, String label, String v) async {
  await t.tap(_field(label));
  await t.pump();
  await t.enterText(_field(label), v);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await t.pump();
}

Future<void> _blur(WidgetTester t, String label, String v) async {
  await t.tap(_field(label));
  await t.pump();
  await t.enterText(_field(label), v);
  await t.tap(find.byKey(const Key('elsewhere')));
  await t.pump();
}

Future<void> _pick(WidgetTester t, String label, String item) async {
  final dd = find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
    matching: find.byWidgetPredicate((w) => w is FilterDropdown),
  );
  await t.tap(dd);
  await t.pumpAndSettle();
  // Long lists only build what is in sight.
  await t.enterText(_field(label), item);
  await t.pumpAndSettle();
  await t.sendKeyEvent(LogicalKeyboardKey.enter);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('parts are made of something, and weigh what that makes', (
    t,
  ) async {
    PartSource box(double height) => PartSource.solids([
      SolidFeature(
        kind: SolidKind.box,
        sizes: {
          SolidSize.length: 100,
          SolidSize.width: 100,
          SolidSize.height: height,
        },
      ),
    ]);
    final d = CadDrawing(
      units: CadUnits.millimeters,
      layers: const {'0': CadLayer('0')},
      blocks: {'A': box(10).block('A')!, 'B': box(20).block('B')!},
      modelSpace: const [
        CadInsert(_p, block: 'A', position: CadVec3.zero),
        CadInsert(_p, block: 'B', position: CadVec3(200, 0)),
        CadLine(_p, start: CadVec3.zero, end: CadVec3(1, 1)),
      ],
    );
    final c = await _pump(t, drawing: d);
    PartSource part(String block) =>
        PartSource.decode(c.drawing.block(block)!.source)!;
    // The heading has the same word.
    Future<void> make(String item) async {
      final dd = find.byType(FilterDropdown<String>).last;
      await t.ensureVisible(dd);
      await t.tap(dd);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, item);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
    }

    final a = c.entities[0], b = c.entities[1];
    c.select([a, c.entities[2]]);
    await t.pump();
    expect(find.text('Finish'), findsNothing);

    c.select([a]);
    await t.pump();
    expect(find.text('Weight (kg)'), findsNothing);
    await make('Aluminum');
    expect(part('A').material, 'Aluminum');
    expect(part('A').density, 2.7);
    expect(find.text('0.27'), findsOneWidget);
    await _submit(t, 'Density (g/cm³)', '2.8');
    expect(find.text('0.28'), findsOneWidget);
    await _submit(t, 'Density (g/cm³)', '-1');
    expect(part('A').density, 2.8);
    await _pick(t, 'Finish', 'Glossy');
    expect(part('A').look!.finish, CadFinish.glossy);

    // Two that differ, made of one that isn't in the list.
    c.select([a, b]);
    await t.pump();
    expect(find.text('Density (g/cm³)'), findsNothing);
    await make('Zinc');
    expect(part('A').material, 'Zinc');
    expect(part('B').material, 'Zinc');
    expect(part('A').density, 2.8);
    expect(part('B').density, isNull);
    c.select([a]);
    await t.pump();
    expect(find.text('Zinc'), findsOneWidget);
    await make('None');
    expect(part('A').material, isEmpty);
  });

  testWidgets('no selection sets the current layer', (t) async {
    final c = await _pump(t);
    expect(find.text('No selection'), findsOneWidget);
    expect(find.textContaining('Select objects'), findsOneWidget);
    await _pick(t, 'Current layer', 'A');
    expect(c.currentLayer, 'A');
  });

  testWidgets('read-only drawings omit the selection hint', (t) async {
    await _pump(t, editable: false);
    expect(find.textContaining('Select objects'), findsNothing);
  });

  testWidgets('line geometry edits by Enter and by leaving the field', (
    t,
  ) async {
    final c = await _pump(t);
    c.select([_first<CadLine>(c)]);
    await t.pump();
    expect(find.text('Line'), findsOneWidget);
    expect(find.text('Length'), findsOneWidget);
    expect(find.text('0.00°'), findsOneWidget);

    await _submit(t, 'Start X', '5');
    expect(_first<CadLine>(c).start.x, 5);
    await _blur(t, 'Start Y', '6');
    expect(_first<CadLine>(c).start.y, 6);
    await _submit(t, 'End X', '50');
    expect(_first<CadLine>(c).end.x, 50);
    await _submit(t, 'End Y', '-20');
    expect(_first<CadLine>(c).end.y, -20);

    // Unparseable and unchanged values don't edit.
    final before = c.session.undoLabel;
    final n = c.entities.length;
    await _submit(t, 'End Y', '1e');
    await _submit(t, 'End Y', '-20');
    expect(c.entities.length, n);
    expect(c.session.undoLabel, before);
  });

  testWidgets('general properties: layer, colour, linetype, lineweight', (
    t,
  ) async {
    final c = await _pump(t);
    c.select([_first<CadLine>(c)]);
    await t.pump();
    await _pick(t, 'Layer', 'b');
    expect(_first<CadLine>(c).props.layer, 'b');
    c.select([
      c.entities.whereType<CadLine>().firstWhere((e) => e.props.layer == 'b'),
    ]);
    await t.pump();
    await _pick(t, 'Color', 'Red');
    var l = c.selection.single as CadLine;
    expect(l.props.color, const CadIndexColor(1));
    await _pick(t, 'Linetype', 'DASHED');
    l = c.selection.single as CadLine;
    expect('${l.props.linetype}', 'DASHED');
    await _pick(t, 'Linetype', 'ByBlock');
    await _pick(t, 'Linetype', 'ByLayer');
    l = c.selection.single as CadLine;
    expect('${l.props.linetype}', '${CadLinetypeRef.byLayer}');
    await _pick(t, 'Lineweight', '0.25 mm');
    l = c.selection.single as CadLine;
    expect(l.props.lineweight, 25);
  });

  testWidgets('unlisted colour, linetype and lineweight still show', (t) async {
    final c = await _pump(t);
    c.select([c.entities.whereType<CadLine>().last]);
    await t.pump();
    expect(find.text('Odd'), findsOneWidget);
    expect(find.text('0.33 mm'), findsOneWidget);
  });

  testWidgets('several objects: count by type and *VARIES*', (t) async {
    final c = await _pump(t);
    final lines = c.entities.whereType<CadLine>().toList();
    c.select(lines);
    await t.pump();
    expect(find.text('Line (2)'), findsOneWidget);
    expect(find.text('*VARIES*'), findsNWidgets(4));
    c.select([lines.first, _first<CadCircle>(c)]);
    await t.pump();
    expect(find.text('All (2)'), findsOneWidget);
    expect(find.text('Line 1 · Circle 1'), findsOneWidget);
    expect(find.text('Geometry'), findsNothing);
  });

  testWidgets('circle', (t) async {
    final c = await _pump(t);
    c.select([_first<CadCircle>(c)]);
    await t.pump();
    expect(find.text('Circumference'), findsOneWidget);
    await _submit(t, 'Center X', '1');
    await _submit(t, 'Center Y', '2');
    await _submit(t, 'Radius', '-3');
    expect(_first<CadCircle>(c).radius, 3);
    expect(_first<CadCircle>(c).center, const CadVec3(1, 2));
    await _submit(t, 'Diameter', '10');
    expect(_first<CadCircle>(c).radius, 5);
  });

  testWidgets('arc', (t) async {
    final c = await _pump(t);
    c.select([_first<CadArc>(c)]);
    await t.pump();
    expect(find.text('Arc length'), findsOneWidget);
    await _submit(t, 'Center X', '1');
    await _submit(t, 'Center Y', '2');
    await _submit(t, 'Radius', '4');
    await _submit(t, 'Start angle', '180');
    await _submit(t, 'End angle', '270');
    final a = _first<CadArc>(c);
    expect(a.radius, 4);
    expect(a.startAngle, closeTo(math.pi, 1e-9));
    expect(a.endAngle, closeTo(1.5 * math.pi, 1e-9));
  });

  testWidgets('polyline: closed switch and width', (t) async {
    final c = await _pump(t);
    c.select([_first<CadPolyline>(c)]);
    await t.pump();
    expect(find.text('Vertices'), findsOneWidget);
    expect(find.text('Area'), findsNothing);
    await t.tap(find.byType(Switch));
    await t.pump();
    expect(_first<CadPolyline>(c).closed, isTrue);
    c.select([_first<CadPolyline>(c)]);
    await t.pump();
    expect(find.text('Area'), findsOneWidget);
    expect(find.textContaining('50.00 mm²'), findsOneWidget);
    await _submit(t, 'Global width', '-2');
    expect(_first<CadPolyline>(c).constantWidth, 2);
  });

  testWidgets('text: contents, height and rotation', (t) async {
    final c = await _pump(t);
    c.select([_first<CadText>(c)]);
    await t.pump();
    expect(find.text('Text style'), findsOneWidget);
    expect(find.text('Font'), findsOneWidget);
    await _submit(t, 'Contents', 'New');
    expect(_first<CadText>(c).text, 'New');
    // Unchanged submit does nothing; blur with a change commits.
    await _submit(t, 'Contents', 'New');
    await _blur(t, 'Contents', 'Newer');
    expect(_first<CadText>(c).text, 'Newer');
    await _submit(t, 'Height', '5');
    expect(_first<CadText>(c).height, 5);
    await _submit(t, 'Rotation', '90');
    expect(_first<CadText>(c).rotation, closeTo(math.pi / 2, 1e-9));
  });

  testWidgets('mtext contents commit on leaving the field', (t) async {
    final c = await _pump(t);
    c.select([_first<CadMText>(c)]);
    await t.pump();
    await _blur(t, 'Contents', 'Para 2');
    expect(_first<CadMText>(c).text, 'Para 2');
  });

  testWidgets('dimension: typed text, and back to the measurement', (t) async {
    CadDimension dimension(CadDimensionKind kind, List<CadVec3> points) =>
        CadDimension(
          _p,
          kind: kind,
          points: points,
          style: const CadDimStyle('Site', {CadDimVar.decimals: 0}),
        ).redrawn()!;
    final c = await _pump(
      t,
      drawing: CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [
          dimension(CadDimensionKind.aligned, const [
            CadVec3.zero,
            CadVec3(40, 0),
            CadVec3(40, 10),
          ]),
          dimension(CadDimensionKind.angularPoints, const [
            CadVec3.zero,
            CadVec3(40, 0),
            CadVec3(0, 40),
            CadVec3(20, 20),
          ]),
        ],
      ),
    );
    String shown() =>
        _first<CadDimension>(c).picture.whereType<CadMText>().single.text;
    c.select([c.entities.first]);
    await t.pump();
    expect(find.text('Site'), findsOneWidget);
    expect(find.text('Length'), findsOneWidget);
    await _submit(t, 'Contents', '<> TYP');
    expect(shown(), '40 TYP');
    await _submit(t, 'Contents', 'TBC');
    expect(shown(), 'TBC');
    await _submit(t, 'Contents', '<>');
    expect(_first<CadDimension>(c).text, '');
    expect(shown(), '40');
    c.select([c.entities.last]);
    await t.pump();
    expect(find.textContaining('90.00'), findsOneWidget);
  });

  testWidgets('insert, point and other entities', (t) async {
    final c = await _pump(t);
    c.select([_first<CadInsert>(c)]);
    await t.pump();
    expect(find.text('BOX'), findsOneWidget);
    expect(find.text('TAG1'), findsOneWidget);
    await _submit(t, 'X', '15');
    await _submit(t, 'Y', '25');
    await _submit(t, 'Rotation', '90');
    await _submit(t, 'Scale X', '2');
    await _submit(t, 'Scale Y', '3');
    await _submit(t, 'Attribute', 'A-12');
    final e = c.selection.single as CadInsert;
    expect(e.position, const CadVec3(15, 25));
    expect(e.rotation, closeTo(math.pi / 2, 1e-9));
    expect(e.scale, const CadVec3(2, 3, 1));
    expect(e.attributes.single.text, 'A-12');
    expect(e.attributes.single.position.x, closeTo(15, 1e-9));
    expect(c.session.undoLabel, 'Edit attributes');

    c.select([_first<CadPoint>(c)]);
    await t.pump();
    await _submit(t, 'X', '1');
    await _submit(t, 'Y', '2');
    expect(_first<CadPoint>(c).position, const CadVec3(1, 2));

    c.select([_first<CadEllipse>(c)]);
    await t.pump();
    expect(find.text('Extents min'), findsOneWidget);
    expect(find.text('Extents max'), findsOneWidget);
  });

  testWidgets('a dimension block shows its placement read-only', (t) async {
    final c = await _pump(
      t,
      drawing: CadDrawing(
        blocks: {
          '*D1': CadBlock('*D1', entities: [line(0, 0, 1, 1)]),
        },
        modelSpace: [const CadInsert(_p, block: '*D1', position: CadVec3.zero)],
      ),
    );
    c.select(c.entities);
    await t.pump();
    expect(find.text('Scale'), findsOneWidget);
    expect(find.text('Scale X'), findsNothing);
    expect(find.text('Attributes'), findsNothing);
  });

  group('block attributes', () {
    CadAttribute tag(String name, String text, {bool constant = false}) =>
        CadAttribute(
          _p,
          tag: name,
          text: text,
          constant: constant,
          position: CadVec3.zero,
          height: 1,
        );
    CadDrawing drawing() => CadDrawing(
      blocks: {
        'DOOR': CadBlock(
          'DOOR',
          entities: [
            line(0, 0, 1, 1),
            CadAttributeDefinition.of(tag('NO', ''), prompt: 'Door number?'),
            CadAttributeDefinition.of(tag('MAKER', ''), prompt: 'maker'),
          ],
        ),
      },
      modelSpace: [
        CadInsert(
          _p,
          block: 'DOOR',
          position: CadVec3.zero,
          attributes: [
            tag('NO', '12'),
            tag('TYPE', 'fixed', constant: true),
            tag('MAKER', 'Acme'),
          ],
        ),
      ],
    );

    testWidgets('the dialog edits them in one step', (t) async {
      final c = await _pump(t, drawing: drawing());
      final ctx = t.element(find.byType(PropertiesPanel));
      final rev = c.session.revision;

      var done = editEntityDialog(ctx, c, c.entities.single);
      await t.pumpAndSettle();
      expect(find.text('Edit attributes: DOOR'), findsOneWidget);
      expect(find.text('Door number?'), findsOneWidget);
      // A prompt that repeats the tag says nothing new.
      expect(find.text('maker'), findsNothing);
      await t.enterText(find.widgetWithText(TextField, 'NO'), '14');
      await t.enterText(find.widgetWithText(TextField, 'MAKER'), 'Best');
      expect(
        t.widget<TextField>(find.widgetWithText(TextField, 'TYPE')).enabled,
        isFalse,
      );
      // Enter in the last field accepts.
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      await done;
      List<String> values() => [
        for (final a in _first<CadInsert>(c).attributes) a.text,
      ];
      expect(values(), ['14', 'fixed', 'Best']);
      c.undo();
      expect(values(), ['12', 'fixed', 'Acme']);
      expect(c.session.revision, rev);

      // Neither OK without a change nor Cancel makes a step.
      for (final button in ['OK', 'Cancel']) {
        done = editEntityDialog(ctx, c, c.entities.single);
        await t.pumpAndSettle();
        if (button == 'Cancel') {
          await t.enterText(find.widgetWithText(TextField, 'NO'), '99');
        }
        await t.tap(find.text(button));
        await t.pumpAndSettle();
        await done;
        expect(c.session.revision, rev);
      }
    });

    testWidgets('the panel leaves a constant one alone', (t) async {
      final c = await _pump(t, drawing: drawing());
      c.select(c.entities);
      await t.pump();
      expect(find.text('Attributes'), findsOneWidget);
      expect(_field('TYPE'), findsNothing);
      await _submit(t, 'MAKER', 'Best');
      expect(_first<CadInsert>(c).attributes.last.text, 'Best');
    });

    testWidgets('a block without any opens no dialog', (t) async {
      final c = await _pump(t);
      final ctx = t.element(find.byType(PropertiesPanel));
      await editAttributesDialog(
        ctx,
        c,
        const CadInsert(_p, block: 'BOX', position: CadVec3.zero),
      );
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  testWidgets('an attribute definition', (t) async {
    final c = await _pump(
      t,
      drawing: CadDrawing(
        modelSpace: [
          const CadAttributeDefinition(
            _p,
            tag: 'NO',
            text: '1',
            prompt: 'Number?',
            position: CadVec3.zero,
            height: 1,
          ),
        ],
      ),
    );
    CadAttributeDefinition now() => _first<CadAttributeDefinition>(c);
    c.select(c.entities);
    await t.pump();
    expect(find.text('Attribute Definition'), findsOneWidget);
    await _submit(t, 'Tag', 'door no');
    await _submit(t, 'Prompt', 'Which?');
    await _submit(t, 'Default', '2');
    expect((now().tag, now().prompt, now().text), ('DOOR_NO', 'Which?', '2'));
    // It has to be called something.
    await _submit(t, 'Tag', ' ');
    expect(now().tag, 'DOOR_NO');
    await t.tap(find.byType(Switch).first);
    await t.pump();
    await t.tap(find.byType(Switch).last);
    await t.pump();
    expect((now().hidden, now().constant), (true, true));

    final ctx = t.element(find.byType(PropertiesPanel));
    for (final button in ['Cancel', 'OK']) {
      final done = editEntityDialog(ctx, c, now());
      await t.pumpAndSettle();
      expect(find.text('Edit attribute definition'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextField, 'Tag').last, 'id');
      await t.enterText(find.widgetWithText(TextField, 'Prompt').last, '');
      await t.tap(find.text(button));
      await t.pumpAndSettle();
      await done;
      expect(now().tag, button == 'OK' ? 'ID' : 'DOOR_NO');
    }
    expect((now().prompt, now().text, now().hidden), ('', '2', true));
  });

  testWidgets('editTextDialog edits text and mtext, ignores others', (t) async {
    final c = await _pump(t);
    final ctx = t.element(find.byType(PropertiesPanel));

    // Not text: nothing happens.
    await editTextDialog(ctx, c, _first<CadPoint>(c));

    var done = editTextDialog(ctx, c, _first<CadMText>(c));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'Changed');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    await done;
    expect(_first<CadMText>(c).text, 'Changed');

    // Cancel and unchanged leave the drawing alone.
    final label = c.session.undoLabel;
    done = editTextDialog(ctx, c, _first<CadText>(c));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    await done;
    done = editTextDialog(ctx, c, _first<CadText>(c));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    await done;
    expect(c.session.undoLabel, label);
  });

  testWidgets('a viewport: scale, lock, switch and size', (t) async {
    const v = CadViewport(
      _p,
      center: CadVec3(100, 50),
      width: 200,
      height: 100,
      viewCenter: CadVec3.zero,
      viewHeight: 5,
      frozenLayers: ['A', 'b'],
    );
    final c = await _pump(
      t,
      drawing: CadDrawing(
        units: CadUnits.meters,
        blocks: {
          'S': CadBlock('S', entities: [v, v, line(0, 0, 9, 0)]),
        },
        layouts: [const CadLayout('S', block: 'S', unitsPerMm: 1)],
        initialLayout: 'S',
      ),
    );
    CadViewport now() => c.entities[1] as CadViewport;
    c.select([now()]);
    await t.pump();
    expect(find.text('A, b'), findsOneWidget);
    // 20 mm of paper to a metre.
    expect(find.text('1:50'), findsOneWidget);
    await t.tap(find.byTooltip('Scale'));
    await t.pumpAndSettle();
    await _submit(t, 'Scale', '1/100');
    expect(now().scale, closeTo(10, 1e-9));
    expect(c.session.undoLabel, 'Scale');
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Scale'));
    await t.pumpAndSettle();
    await _submit(t, 'Scale', 'big');
    expect(now().scale, closeTo(10, 1e-9));
    await t.enterText(_field('Scale'), '1:2');
    await t.pumpAndSettle();
    await t.tap(find.text('1:20'));
    await t.pumpAndSettle();
    expect(now().scale, closeTo(50, 1e-9));

    await _submit(t, 'Center X', '110');
    await _submit(t, 'Center Y', '60');
    expect(now().center, const CadVec3(110, 60));
    // The top left corner stays, and so does the scale.
    await _submit(t, 'Width', '100');
    await _submit(t, 'Height', '50');
    expect((now().width, now().height), (100.0, 50.0));
    expect(now().center, const CadVec3(60, 85));
    expect(now().scale, closeTo(50, 1e-9));

    await t.tap(find.byType(Switch).last);
    await t.pump();
    expect(now().on, isFalse);
    await t.tap(find.byType(Switch).first);
    await t.pump();
    expect(now().locked, isTrue);
    expect(find.byTooltip('Scale'), findsNothing, reason: 'locked');
    expect(find.text('1:20'), findsOneWidget);
  });
}
