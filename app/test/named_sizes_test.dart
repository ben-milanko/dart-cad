import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dartcad/l10n/app_localizations.dart';
import 'package:dartcad/src/named_sizes.dart';
import 'package:dartcad/src/sheet_metal_model.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:dartcad/src/sketch_model.dart';
import 'package:dartcad/src/solid_model.dart';
import 'package:dartcad/src/solids_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// A 160 by 100 plate with a flange along each short side.
SheetMetalModel _tray() {
  final m = SheetMetalModel(
    SheetMetalPart(outline: rectangleLoop(0, 0, 160, 100), thickness: 2),
  );
  for (final e in [1, 3]) {
    m.change(
      (p) => p.copyWith(
        flanges: [
          ...p.flanges,
          SheetFlange(edge: e, length: 25),
        ],
      ),
    );
  }
  return m;
}

/// A rectangle with its width as a dimension, and the id of that.
(Sketch, int) _sketch() {
  final s =
      (SketchModel(Sketch.empty)
            ..tool = SketchTool.rectangle
            ..tap(0, 0, 1)
            ..tap(60, 40, 1))
          .sketch;
  return s.constrain(SketchRule.distance, [s.curves.first.id], value: 60)!;
}

double _volume(SolidFeature f) => meshFeature(f, tolerance: 0.01).volume;

Finder _field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Row)),
  matching: find.byType(TextField),
);

String _text(WidgetTester t, Finder f) =>
    t.widget<TextField>(f).controller!.text;

Future<void> _enter(WidgetTester t, Finder field, String value) async {
  await t.enterText(field.first, value);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await settle(t);
}

Future<void> _pump(WidgetTester t, Widget page) async {
  setWindow(t, const Size(1400, 1800));
  await t.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: page,
    ),
  );
  await settle(t);
}

void main() {
  group('sheet metal', () {
    double length(SheetMetalModel m, int i) => m.part.flanges[i].length;

    test('a name sets sizes of several steps', () {
      final m = _tray();
      final [_, a, b] = m.history.steps;
      m.step = a;
      expect(m.setFormula('length', 'wall = thickness * 10'), isFalse);
      expect(m.error, contains('thickness'));
      expect(m.setFormula('length', 'wall = 60 / 2'), isTrue);
      m.step = b;
      expect(m.setFormula('length', 'wall + 5'), isTrue);
      expect([length(m, 0), length(m, 1)], [30, 35]);

      expect(m.setParameter('wall', '40'), isTrue);
      expect([length(m, 0), length(m, 1)], [40, 45]);
      expect(m.renameParameter('wall', 'side'), isTrue);
      expect(m.history.step(b.id).formulas, {'length': 'side + 5'});
      expect(m.removeParameter('side'), isFalse);
      expect(m.error, isNotNull);
      m
        ..undo()
        ..undo();
      expect([length(m, 0), length(m, 1)], [30, 35]);
      expect(m.parameters.names, ['wall']);

      // A number of its own takes the formula away.
      m.step = b;
      expect(m.setFormula('length', '20'), isTrue);
      expect(m.history.step(b.id).formulas, isEmpty);
      expect(length(m, 1), 20);
      // One that can't be changes nothing.
      expect(m.setFormula('length', 'wall - 100'), isFalse);
      expect(m.setFormula('startMiter', '95'), isFalse);
      expect(m.error, contains('90'));
      expect(length(m, 1), 20);
    });

    test('a sketch brings its names', () {
      final (s, id) = _sketch();
      final sketch = SketchModel(s);
      expect(sketch.setFormula(id, 'width = 2 * 45'), isTrue);
      final m = SheetMetalModel.fromSketch(
        sketch.sketch,
        CadUnits.millimeters,
        parameters: sketch.parameters,
      );
      expect(m.parameters.names, ['width']);
      expect(loopArea(m.part.outline), closeTo(90 * 40, 1e-6));
      expect(m.setParameter('width', '100'), isTrue);
      expect(loopArea(m.part.outline), closeTo(100 * 40, 1e-6));

      final again = SketchModel(m.sketch, parameters: m.parameters);
      expect(again.addParameter('extra', 'width / 4'), isTrue);
      expect(again.setFormula(id, 'width + extra'), isTrue);
      expect(m.applySketch(again.sketch, parameters: again.parameters), isTrue);
      expect(loopArea(m.part.outline), closeTo(125 * 40, 1e-6));
      m.undo();
      expect(m.parameters.names, ['width']);
    });

    testWidgets('on the page', (t) async {
      final m = _tray();
      await _pump(
        t,
        SheetMetalPage(
          model: m,
          name: 'tray',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      );
      m.step = m.history.steps[1];
      await settle(t);
      await _enter(
        t,
        _field('Length'),
        'wall = 60 / 2 + 0 + 0 + 0 + 0 + 0 + 0',
      );
      expect(length(m, 0), 30);
      // Its value is there, and the formula while typing.
      expect(_text(t, _field('Length')), '30');
      expect(t.widget<TextField>(_field('Length')).scrollController!.offset, 0);
      expect(find.byTooltip('wall'), findsOneWidget);
      await t.tap(_field('Length'));
      await t.pump();
      expect(_text(t, _field('Length')), 'wall');
      await _enter(t, _field('Length'), 'wall + 1');
      expect(length(m, 0), 31);
      await _enter(t, _field('Length'), 'nothing');
      expect(length(m, 0), 31);
      expect(find.textContaining('nothing'), findsWidgets);
      expect(_text(t, _field('Length')), '31');

      // The K-factor is beside a choice with the same name.
      final k = find.descendant(
        of: find.byKey(const ValueKey('K-factor')),
        matching: find.byType(TextField),
      );
      await _enter(t, k, 'wall / 100');
      expect((m.part.rule as KFactorRule).k, closeTo(0.3, 1e-9));
      expect(m.history.steps.first.formulas, {'kFactor': 'wall / 100'});
      await _enter(t, k, '0.4');
      expect(m.history.steps.first.formulas, isEmpty);

      await t.tap(find.text('Named sizes'));
      await settle(t);
      final dialog = find.byType(NamedSizesDialog);
      Finder entry(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      );
      await _enter(t, entry('formula wall'), '50');
      expect(length(m, 0), 51);
      await _enter(t, entry('name wall'), 'side');
      expect(m.history.steps[1].formulas, {'length': 'side + 1'});

      await t.enterText(find.byKey(const ValueKey('new name')), 'gap');
      await _enter(
        t,
        find.byKey(const ValueKey('new formula')),
        'side / 2 - 1.5',
      );
      expect(m.parameters.valueOf('gap'), 23.5);
      expect(
        find.descendant(of: dialog, matching: find.text('23.5')), //
        findsOneWidget,
      );
      // Ready for the next one.
      expect(_text(t, find.byKey(const ValueKey('new formula'))), isEmpty);
      await t.tap(find.byTooltip('Delete: side'));
      await settle(t);
      expect(m.parameters.names, ['side', 'gap']);
      expect(
        find.descendant(of: dialog, matching: find.text(m.error!)),
        findsOneWidget,
      );
      await t.tap(find.byTooltip('Delete: gap'));
      await settle(t);
      expect(m.parameters.names, ['side']);
      // A name there is already.
      await t.enterText(find.byKey(const ValueKey('new name')), 'a b');
      await t.enterText(find.byKey(const ValueKey('new formula')), '1');
      await t.tap(find.byTooltip('Add'));
      await settle(t);
      expect(m.parameters.names, ['side']);
      await t.tap(find.text('Close'));
      await settle(t);
      expect(dialog, findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  group('sketches', () {
    test('dimensions from names, undone together', () {
      final (s, id) = _sketch();
      final m = SketchModel(s);
      double width() => m.sketch.constraint(id).value!;
      expect(m.setFormula(id, 'w = 80'), isTrue);
      expect(width(), 80);
      expect(m.setParameter('w', '90'), isTrue);
      expect(width(), 90);
      expect(m.removeParameter('w'), isFalse);
      expect(m.setFormula(id, 'w = 3'), isFalse);
      expect(m.setFormula(id, 'w - 90'), isFalse);
      expect(m.error, isNotNull);
      expect(m.canRename, isFalse);
      expect(() => m.renameParameter('w', 'v'), throwsUnsupportedError);
      m.undo();
      expect((width(), m.parameters.valueOf('w')), (80, 80));
      m.undo();
      expect((width(), m.parameters.isEmpty), (60, true));
      m.redo();
      expect(m.parameters.valueOf('w'), 80);
      m.setFormula(id, '70');
      expect(m.sketch.constraint(id).formula, isNull);
      expect(width(), 70);
    });
  });

  group('solids', () {
    SolidModel box() => SolidModel()
      ..add(SolidKind.box)
      ..selected = [0];

    test('names are kept, undone and saved with them', () {
      final m = box();
      expect(m.setFormula('length', 'w = 50'), isTrue);
      expect(m.setFormula('height', 'w / 2'), isTrue);
      expect(m.setFormula('rotationZ', '9 * w'), isTrue);
      expect(m.mesh.volume, closeTo(50 * 40 * 25, 1e-6));
      expect(m.setParameter('w', '20'), isTrue);
      expect(m.mesh.volume, closeTo(20 * 40 * 10, 1e-6));
      expect(m.setParameter('w', '-1'), isFalse);
      expect(m.setFormula('height', 'q'), isFalse);
      expect(m.setFormula('height', 'w = 1'), isFalse);
      expect(m.renameParameter('w', 'pi'), isFalse);
      expect(m.renameParameter('w', 'v'), isTrue);

      for (final n in [
        SolidModel.decode(m.encode()),
        SolidModel.from(m.source),
      ]) {
        expect(n.setParameter('v', '30'), isTrue);
        expect(n.mesh.volume, closeTo(30 * 40 * 15, 1e-6));
      }
      m
        ..undo()
        ..undo();
      expect(m.parameters.valueOf('w'), 50);
      expect(m.mesh.volume, closeTo(50 * 40 * 25, 1e-6));
      m.selected = null;
      expect(m.setFormula('height', '1'), isFalse);
    });

    test('sketches bring their names', () {
      final (s, id) = _sketch();
      final m = box()..setFormula('height', 'h = 10');
      SketchModel open(Sketch s) => SketchModel(s, parameters: m.parameters);

      var sketch = open(s)..setFormula(id, 'w = h * 5');
      m.addSketch(sketch.sketch, parameters: sketch.parameters);
      expect(m.error, isNull);
      expect(_volume(m.at([1])), closeTo(50 * 40 * 10, 1e-6));

      sketch = open(m.at([1]).sketch!)..setParameter('h', '20');
      expect(
        m.applySketch([1], sketch.sketch, parameters: sketch.parameters),
        isTrue,
      );
      expect(_volume(m.at([0])), closeTo(60 * 40 * 20, 1e-6));
      expect(_volume(m.at([1])), closeTo(100 * 40 * 10, 1e-6));

      final faces = [
        for (final i in m.shown[0].build().faces.indexed)
          (i.$1, m.shown[0].sketchOn(i.$1)!),
      ];
      final (top, on) = faces.firstWhere((f) => f.$2.frame.z.z > 0.9);
      final (point, center) = on.sketch.addPoint(30, 20);
      final (circle, _) = point.addCircle(center, 5);
      sketch = open(circle)..setParameter('h', '30');
      expect(
        m.addOnFace(
          0,
          top,
          on.frame,
          sketch.sketch,
          cut: false,
          parameters: sketch.parameters,
        ),
        isTrue,
      );
      expect(m.parameters.valueOf('h'), 30);
      expect(_volume(m.at([0])), closeTo(60 * 40 * 30 + 250 * math.pi, 5));
    });

    testWidgets('on the page', (t) async {
      final m = box();
      await _pump(
        t,
        SolidsPage(model: m, name: 'x', onOpen: (_) {}, onDraw: (_, _) {}),
      );
      await _enter(t, _field('Height'), 'h = 5 * 2');
      expect(m.mesh.volume, closeTo(60 * 40 * 10, 1e-6));
      expect(find.byTooltip('h'), findsOneWidget);
      // The same number, but its own from now on.
      await _enter(t, _field('Height'), '10');
      expect(m.at([0]).formulas, isEmpty);
      await _enter(t, _field('Height'), '12');
      expect(m.mesh.volume, closeTo(60 * 40 * 12, 1e-6));
      expect(find.text('Named sizes'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
