import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/l10n/app_localizations.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/app_language.dart';
import 'package:dartcad/src/part_widgets.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/sketch_view.dart';
import 'package:dartcad/src/solid_model.dart';
import 'package:dartcad/src/solids_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _props = CadEntityProps();
const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');

CadPolyline _rect(double x, double y, double w, double h) =>
    CadPolyline(_props, closed: true, vertices: rectangleLoop(x, y, w, h));

Future<void> _leave(WidgetTester t) async {
  await settle(t);
  await settle(t);
}

Future<void> _enter(WidgetTester t, String label, String value) async {
  final field = find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(Row)),
    matching: find.byType(TextField),
  );
  await t.enterText(field.first, value);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await settle(t);
}

void main() {
  group('outlines', () {
    test('holes, islands in holes and separate shapes', () {
      final (:outlines, :lines) = findOutlines([
        _rect(20, 20, 10, 10), // an island in the hole
        _rect(0, 0, 100, 100),
        _rect(10, 10, 50, 50), // a hole
        _rect(70, 70, 5, 5), // another
        _rect(200, 0, 30, 30),
        line(-5, 0, -5, 10),
      ]);
      expect(
        [for (final o in outlines) (loopArea(o.outline), o.holes.length)],
        [(10000, 2), (900, 0), (100, 0)],
      );
      expect(lines, hasLength(1));
    });

    test('a sketch keeps its places and finds the axis', () {
      final s = SolidSketch.from([
        _rect(1000, 500, 10, 20),
        _rect(1030, 500, 10, 20),
        line(990, 0, 990, 5),
      ])!;
      expect(s.outlines.map((o) => o.outline.first.x), [0, 30]);
      expect(s.axis.$1.x, -10);
      expect(SolidSketch.from([_rect(5, 5, 1, 1)])!.axis.$1.x, 0);
      expect(SolidSketch.from([line(0, 0, 1, 0)]), isNull);
    });
  });

  group('model', () {
    test('adds beside what is there, edits, undoes and saves', () {
      final m = SolidModel(units: CadUnits.inches);
      expect(m.dirty, isFalse);
      SolidKind.values
          .where((k) => !k.hasOutline && !k.hasParts)
          .forEach(m.add);
      expect(m.error, isNull);
      expect(m.solids, hasLength(6));
      expect(m.selected, [5]);
      for (var i = 1; i < 6; i++) {
        final before = m.meshOf(m.solids[i - 1]).bounds.$2.x;
        final after = m.meshOf(m.solids[i]).bounds.$1.x;
        expect(after - before, closeTo(10 / 25.4, 1e-6));
      }
      expect(m.mesh.isClosed, isTrue);

      m.update((s) => s.copyWith(sizes: {...s.sizes, SolidSize.tube: 100}));
      expect(m.error, contains('tube radius'));
      m.selected = const [0];
      expect(m.error, isNull);
      m.update((s) => s.copyWith(sizes: {...s.sizes, SolidSize.length: 1}));
      expect(m.solids.first.sizes[SolidSize.length], 1);

      final saved = m.solids;
      final back = SolidModel.decode(m.encode());
      expect(back.units, CadUnits.inches);
      expect(back.dirty, isFalse);
      expect(back.mesh.volume, closeTo(m.mesh.volume, 1e-9));
      m.markSaved(saved);
      expect(m.dirty, isFalse);

      m.deleteSelected();
      expect(m.solids, hasLength(5));
      m.deleteSelected();
      m.update((s) => s);
      m.markSaved(saved);
      expect(m.dirty, isTrue);
      m.undo();
      expect(m.solids, hasLength(6));
      m.redo();
      m.redo();
      expect(m.solids, hasLength(5));
      for (final bad in ['[]', '{"version":2}', '{"version":1,"solids":[1]}']) {
        expect(
          () => SolidModel.decode(utf8.encode(bad)),
          throwsFormatException,
        );
      }
    });

    test('extrudes and revolves a sketch', () {
      final m = SolidModel();
      final s = SolidSketch.from([
        _rect(0, 0, 10, 20),
        const CadCircle(_props, center: CadVec3(5, 5), radius: 2),
      ])!;
      m.extrude(s);
      expect(m.mesh.volume, closeTo(2000 - 40 * math.pi, 1));
      m.revolve(s);
      expect(m.solids, hasLength(2));
      expect(
        m.meshOf(m.solids[1]).volume,
        closeTo(2 * math.pi * 5 * (200 - 4 * math.pi), 20),
      );
    });

    test('combines, edits the parts and takes apart', () {
      final m = SolidModel();
      m.pending = SolidKind.union;
      expect(m.pending, isNull); // nothing to combine
      m.add(SolidKind.cylinder);
      m.add(SolidKind.box);
      m.add(SolidKind.cylinder);
      // The box from 0 to 60, with a cylinder in each half.
      for (final (i, x) in [(0, 15.0), (1, 0.0), (2, 45.0)]) {
        m.selected = [i];
        m.update(
          (s) => s.copyWith(
            position: CadVec3(x, i == 1 ? 0 : 20, 0),
            sizes: {
              for (final e in s.sizes.entries)
                e.key: e.key == SolidSize.radius ? 5 : e.value,
            },
          ),
        );
      }
      m.selected = const [1];
      m.pending = SolidKind.subtraction;
      m.combineWith(1); // itself: cancelled
      expect(m.pending, isNull);
      expect(m.solids, hasLength(3));
      m.pending = SolidKind.subtraction;
      m.combineWith(0);
      expect(m.error, isNull);
      expect(m.selected, [0]);
      m.pending = SolidKind.subtraction;
      m.combineWith(1);
      // One list of two holes.
      expect(m.rows.map((r) => r.$1.join('.')), ['0', '0.0', '0.1', '0.2']);
      const left = 96000 - 2 * 25 * math.pi * 40;
      expect(m.solids.single.volume, closeTo(left, 10));

      m.selected = const [0, 1];
      m.pending = SolidKind.union;
      expect(m.pending, isNull); // a part can't be combined again
      m.update((s) => s.copyWith(sizes: {...s.sizes, SolidSize.radius: 8}));
      expect(m.selected, [0, 1]);
      const wider = 96000 - (25 + 64) * math.pi * 40;
      expect(m.solids.single.volume, closeTo(wider, 10));

      final back = SolidModel.decode(m.encode());
      expect(back.mesh.volume, closeTo(m.mesh.volume, 1e-6));
      m.deleteSelected();
      expect(m.rows, hasLength(3));
      m.selected = const [0, 1];
      m.deleteSelected();
      expect(m.solids.single.kind, SolidKind.box);
      m.undo();
      m.undo();
      m.selected = const [0];
      m.separate();
      expect(m.solids, hasLength(3));

      // What would leave nothing is refused.
      m.selected = const [1];
      m.pending = SolidKind.intersection;
      m.combineWith(2);
      expect(m.error, contains('Nothing would be left'));
      expect(m.solids, hasLength(3));
    });

    test('names, leaves out, rolls back and moves steps', () {
      final m = SolidModel()..add(SolidKind.box);
      void onTop(double size, {bool cut = false}) {
        final (solid, face) = () {
          final mesh = m.mesh, high = mesh.bounds.$2.z;
          for (var i = 0; i < mesh.triangles.length; i += 3) {
            final p = [
              for (final t in mesh.triangles.sublist(i, i + 3)) mesh.points[t],
            ];
            if (p.every((p) => (p.z - high).abs() < 1e-6)) {
              return (0, mesh.faces[i ~/ 3]);
            }
          }
          throw StateError('no top');
        }();
        final (:frame, :sketch) = m.shown[solid].sketchOn(face)!;
        var s = sketch;
        final p = <int>[];
        for (final (x, y) in [(0, 0), (1, 0), (1, 1), (0, 1)]) {
          final int id;
          (s, id) = s.addPoint(5 + x * size, 5 + y * size);
          p.add(id);
        }
        for (var i = 0; i < 4; i++) {
          (s, _) = s.addLine(p[i], p[(i + 1) % 4]);
        }
        expect(m.addOnFace(solid, face, frame, s, cut: cut), isTrue);
      }

      double volume() => m.mesh.volume;
      onTop(20);
      onTop(10, cut: true);
      expect(volume(), closeTo(96000 + 4000 - 5000, 1));
      m.rename([0, 0, 1], ' Boss ');
      expect(m.at([0, 0, 1]).name, 'Boss');

      // Without the boss its hole has no face to be on, but stays.
      m.suppress([0, 0, 1], true);
      expect(m.error, isNull);
      expect(m.at([0, 1]).face!.lost, isTrue);
      expect(m.at([0, 1]).problem, isNull);
      expect(volume(), closeTo(96000 - 4000, 1));
      m.undo();
      expect(volume(), closeTo(95000, 1));

      // What is added goes in where it is rolled back to.
      m.rollBack(0, 2);
      expect(m.rolled, (0, 2));
      expect(volume(), closeTo(100000, 1));
      onTop(5);
      expect(m.rolled, (0, 3));
      expect(volume(), closeTo(100250, 1));
      // The drawing shows it that way too.
      expect(m.source.mesh()!.volume, closeTo(100250, 1));
      expect(SolidModel.from(m.source).rolled, (0, 3));
      expect(m.at(m.selected!).sizes[SolidSize.height], 10);
      expect(m.selected, [0, 0, 2]);
      m.rollBack(0, null);
      expect(m.rolled, isNull);
      expect(m.solids.single.history, hasLength(4));
      // It stands on where the hole starts.
      expect(volume(), closeTo(95250, 1));
      m.undo();
      expect(m.rolled, (0, 2));
      m.redo();
      expect(m.rolled, isNull);
      m.rollBack(0, 1);
      m.rollBack(0, 9);
      expect(m.rolled, isNull);

      m
        ..add(SolidKind.box)
        ..selected = [1]
        ..pending = SolidKind.union
        ..combineWith(0);
      expect(m.solids.single.history, hasLength(2));
      m.undo();
      m.rollBack(0, 2);
      m.removeStep(0, 1);
      expect(m.rolled, (0, 1));
      m.rollBack(0, null);
      expect(m.solids.first.history, hasLength(3));
      expect(m.error, isNull);
      // The boss can take the place of the box, but not a cut.
      m.removeStep(0, 0);
      expect(m.error, isNull);
      m.removeStep(0, 0);
      expect(m.error, contains('first one'));
    });

    test('a step that no longer fits is left out', () {
      final m = SolidModel();
      SolidFeature box(double h, [double z = 0]) => SolidFeature(
        kind: SolidKind.box,
        sizes: {SolidSize.length: 20, SolidSize.width: 20, SolidSize.height: h},
        position: CadVec3(0, 0, z),
      );
      m.add(SolidKind.box);
      m.update(
        (_) => SolidFeature(
          kind: SolidKind.subtraction,
          sizes: const {},
          parts: [box(20), box(10)],
        ),
      );
      expect(m.mesh.volume, closeTo(4000, 1e-6));
      // The edited step has to fit.
      m.selected = [0, 1];
      m.update((s) => s.copyWith(sizes: {...s.sizes, SolidSize.height: 20}));
      expect(m.error, contains('Nothing would be left'));
      expect(m.mesh.volume, closeTo(4000, 1e-6));
      // Another one is left out.
      m.selected = [0, 0];
      m.update((s) => s.copyWith(sizes: {...s.sizes, SolidSize.height: 5}));
      expect(m.error, isNull);
      expect(m.at([0, 1]).problem, contains('Nothing would be left'));
      expect(m.mesh.volume, closeTo(2000, 1e-6));
      final again = SolidModel.decode(m.encode());
      expect(again.at([0, 1]).problem, isNotNull);
      m.moveStep(0, 1, 5);
      expect(m.selected, [0, 1]);
      // Nothing at all is left.
      m.suppress([0, 0], true);
      expect(m.mesh.points, isEmpty);
      expect(m.edges, isEmpty);
      m.add(SolidKind.box);
      expect(m.error, isNull);
      expect(m.selected, [1]);
      expect(m.source.mesh()!.volume, closeTo(96000, 1e-6));
    });

    test('files are in millimetres', () {
      final m = SolidModel(units: CadUnits.inches)..add(SolidKind.box);
      m.update((s) => s.copyWith(sizes: {...s.sizes, SolidSize.length: 10}));
      final stl = ByteData.sublistView(m.encodeStlFile());
      var x = 0.0;
      for (var at = 84; at < stl.lengthInBytes; at += 50) {
        for (final v in [12, 24, 36]) {
          x = math.max(x, stl.getFloat32(at + v, Endian.little));
        }
      }
      expect(x, closeTo(254, 1e-3));
      final step = utf8.decode(m.encodeStepFile((i) => 'Box ${i + 1}'));
      expect(step, startsWith('ISO-10303-21;'));
      expect(step, contains('Box 1'));
      expect(step, contains('254.'));
    });
  });

  testWidgets('what the commands made keeps its sizes in the panel', (t) async {
    final c = await newDrawing(t, size: const Size(1400, 1600));
    SolidFeature last() => PartSource.decode(
      c.drawing.block((c.entities.last as CadInsert).block)!.source,
    )!.solids!.single;
    Future<void> make(List<String> typed, String row) async {
      for (final text in typed) {
        expect(c.commandInput(text), isTrue, reason: text);
      }
      expect(c.command, isNull, reason: c.history.last);
      c.select([c.entities.last]);
      c.runCommand('SOLIDS');
      await _leave(t);
      await t.tap(find.text(row).first);
      await settle(t);
    }

    await make([
      ...['CIRCLE', '0,0', '1'],
      ...['HELIX', '50,50', '10', '8', 'P', '5', '10'],
      ...['SWEEP', '1,0', '', '60,50'],
    ], 'Sweep 1');
    await _enter(t, 'Turns', '1.5');
    await _enter(t, 'Top radius', '9');
    await _enter(t, 'Radius', '11');
    await _enter(t, 'Height', '12');
    await t.tap(find.text('Left-hand'));
    await settle(t);
    final coil = last().coil!;
    expect((coil.radius, coil.topRadius), (11, 9));
    expect((coil.height, coil.turns, coil.leftHand), (12, 1.5, true));

    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    await make([
      ...['CIRCLE', '200,0', '20'],
      ...['EXT', '220,0', '', 'D', '0,0', '10,0', '10'],
    ], 'Extrusion 1');
    expect(find.text('45'), findsOneWidget);
    await _enter(t, 'Slant direction', '90');
    expect(last().lean.y, closeTo(1, 1e-9));
    await _enter(t, 'Slant', '0');
    expect(last().lean.length, 0);
    expect(find.text('Slant direction'), findsNothing);

    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    await make([
      ...['CIRCLE', '300,0', '20', 'CIRCLE', '300,0', '10'],
      ...['LOFT', '320,0', '310,0', '', '30'],
    ], 'Loft 1');
    expect(find.text('Square at the top'), findsNothing);
    for (final label in [
      'Smooth sides',
      'Square at the bottom',
      'Square at the top',
    ]) {
      await t.tap(find.text(label));
      await settle(t);
    }
    expect((last().smooth, last().upright), (true, (true, true)));
  });

  test('what is at a point, and where the steps are', () {
    SolidFeature box(double x, double size) => SolidFeature(
      kind: SolidKind.box,
      sizes: {
        SolidSize.length: size,
        SolidSize.width: size,
        SolidSize.height: size,
      },
      position: CadVec3(x, 0),
    );
    final m = SolidModel.from(
      PartSource.solids([
        box(0, 10),
        SolidFeature(
          kind: SolidKind.union,
          sizes: const {},
          parts: [box(0, 10), box(5, 10)],
          position: const CadVec3(100, 0),
        ),
      ]),
    );
    final (solid, face) = m.faceNear(const CadVec3(107, 5, 10.01))!;
    expect(solid, 1);
    expect(m.trianglesOf(solid, face).map((p) => p.z), everyElement(10));
    expect(m.faceNear(const CadVec3(-1, 5, 5))!.$1, 0);
    expect(SolidModel().faceNear(CadVec3.zero), isNull);

    // Parts are in the place that the whole gives them.
    expect(m.frameAt([1, 1]).origin, const CadVec3(105, 0));
    final xs = m.linesAt([1, 1]).expand((l) => l).map((p) => p.x);
    expect(xs.reduce(math.min), closeTo(105, 1e-9));
    expect(xs.reduce(math.max), closeTo(115, 1e-9));

    // After an edit in the drawing what is selected stays if it can.
    m.selected = [1, 1];
    m.adopt(m.source);
    expect(m.selected, [1, 1]);
    expect(m.dirty, isFalse);
    m.adopt(m.source.copyWith(data: PartSource.solids([box(0, 5)]).data));
    expect(m.selected, isNull);
    expect(m.solids, hasLength(1));
  });

  testWidgets('commands, the menu and the page', (t) async {
    final c = await newDrawing(t, size: const Size(700, 4000));
    c.runCommand('BOX');
    await _leave(t);
    expect(find.byType(SolidsPage), findsOneWidget);
    expect(find.text('Box 1'), findsOneWidget);
    expect(find.textContaining('select closed outlines'), findsOneWidget);
    expect(find.text('96,000.00'), findsOneWidget);
    await _enter(t, 'Length', '100');
    await _enter(t, 'Width', '50');
    await _enter(t, 'Height', '10');
    expect(find.text('50,000.00'), findsOneWidget);
    await _enter(t, 'Height', '0');
    expect(find.textContaining('must be above zero'), findsOneWidget);
    for (final (label, value) in [
      ('X', '5'),
      ('Y', '6'),
      ('Z', '7'),
      ('Rotation X', '10'),
      ('Rotation Y', '20'),
      ('Rotation Z', '30'),
    ]) {
      await _enter(t, label, value);
    }
    final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    final (lo, hi) = view.mesh.bounds;
    expect(hi.z, greaterThan(20));
    expect(lo.x, lessThan(5));

    // Clicking away clears the selection, and clicking the solid selects it.
    final corner = t.getTopLeft(find.byType(CadPartView));
    await t.tapAt(corner + const Offset(20, 700));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Length'), findsNothing);
    expect(view.faceColor, isNull);
    await t.tapAt(corner + view.toScreen((lo + hi) * 0.5));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Length'), findsOneWidget);
    expect(view.faceColor!(0), isNotNull);

    await t.tap(find.text('Sphere'));
    await settle(t);
    expect(find.text('Sphere 2'), findsOneWidget);
    expect(view.faceColor!(0), isNull);
    await t.tap(find.byTooltip('Delete solid'));
    await settle(t);
    expect(find.text('Sphere 2'), findsNothing);
    await t.tap(find.byTooltip('Undo'));
    await settle(t);
    expect(find.text('Sphere 2'), findsOneWidget);
    await t.tap(find.byTooltip('Redo'));
    await settle(t);
    await t.pageBack();
    await _leave(t);

    // Selected outlines can be extruded and revolved, beside what is there.
    c.addEntities([_rect(0, 0, 20, 10), line(-5, 0, -5, 10)], select: true);
    c.runCommand('3D');
    await _leave(t);
    await t.tap(find.text('Revolve outline'));
    await settle(t);
    expect(find.text('Revolution 2'), findsOneWidget);
    await _enter(t, 'Angle', '180');
    expect(find.textContaining("can't be made"), findsNothing);
    await t.tap(find.text('Extrude outline'));
    await settle(t);
    expect(find.text('Extrusion 3'), findsOneWidget);
    await t.tap(find.text('Revolve outline'));
    await settle(t);
    expect(find.text('Revolution 4'), findsOneWidget);
    await t.pageBack();
    await _leave(t);

    // They are in the drawing now, and there to come back to.
    c.clearSelection();
    c.runCommand('SOLIDS');
    await _leave(t);
    expect(find.text('Box 1'), findsOneWidget);
    expect(find.text('Extrude outline'), findsNothing);
  });

  testWidgets('solids made in the drawing are changed on the page', (t) async {
    final c = await newDrawing(t, size: const Size(700, 4000));
    void type(List<String> inputs) {
      for (final i in inputs) {
        expect(c.commandInput(i), isTrue, reason: i);
      }
    }

    Future<void> openLast() async {
      c.select([c.entities.last]);
      c.runCommand('3D');
      await _leave(t);
    }

    c.addEntities([_rect(0, 0, 40, 40)]);
    type(['EXTRUDE', 'ALL', '', 'T', '10', '20']);
    await openLast();
    await t.tap(find.text('Extrusion 1'));
    await settle(t);
    await _enter(t, 'Taper', '0');
    expect(find.text('32,000.00'), findsOneWidget);
    await _enter(t, 'Taper', '-5');
    expect(find.textContaining('≈'), findsOneWidget);
    await t.pageBack();
    await _leave(t);
    final taper = partsOf(c.drawing).single.$2.solids!.single;
    expect(taper.sizes[SolidSize.taper], closeTo(-5 * math.pi / 180, 1e-9));

    c.undo(); // the change
    c.undo(); // the part
    type(['LOFT']);
    c.command!.point(const Offset(20, 0));
    type(['P', '20,20', '30']);
    await openLast();
    await t.tap(find.text('Loft 1'));
    await settle(t);
    expect(find.text('≈ 16,000'), findsOneWidget);
    await _enter(t, 'Height 2', '60');
    expect(find.text('≈ 32,000'), findsOneWidget);
    await _enter(t, 'Height 2', '-1');
    expect(find.textContaining("can't be made"), findsOneWidget);
  });

  testWidgets('sketches change solids and are drawn on their faces', (t) async {
    final c = await newDrawing(t, size: const Size(700, 4000));
    c.runCommand('SOLIDS');
    await _leave(t);
    Offset at(double x, double y) =>
        t.getTopLeft(find.byType(SketchView)) +
        t.state<SketchViewState>(find.byType(SketchView)).toScreen(x, y);
    Future<void> click(double x, double y) async {
      await t.tapAt(at(x, y), kind: PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 400));
    }

    Future<void> press(Finder what) async {
      await t.ensureVisible(what);
      await t.tap(what);
      await settle(t);
      await settle(t);
    }

    // A plate from a sketch, which is refused while it is empty.
    await press(find.text('Sketch'));
    expect(find.text('Draw one or more closed outlines.'), findsOneWidget);
    await press(find.text('Finish'));
    expect(find.textContaining('no closed outline'), findsOneWidget);
    await click(0, 0);
    await click(60, 40);
    await press(find.text('Finish'));
    expect(find.text('Extrusion 1'), findsOneWidget);
    expect(find.text('24,000.00'), findsOneWidget);

    // Its sketch opens again.
    await press(find.text('Edit sketch'));
    await press(find.byTooltip('Circle'));
    await click(15, 20);
    await click(20, 20);
    await press(find.text('Finish'));
    expect(find.textContaining('23,214.6'), findsOneWidget);

    // Nothing is picked yet.
    Finder button(String label) => find.widgetWithText(OutlinedButton, label);
    expect(t.widget<OutlinedButton>(button('Add on face')).enabled, isFalse);
    final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    final corner = t.getTopLeft(find.byType(CadPartView));
    await t.tapAt(corner + view.toScreen(const CadVec3(40, 20, 10)));
    await t.pump(const Duration(milliseconds: 400));
    expect(view.faceColor!(1), 0x64b5f6);
    expect(view.faceColor!(0), 0xffb74d);

    await press(button('Cut from face'));
    await press(find.byTooltip('Circle'));
    expect(t.widget<SketchView>(find.byType(SketchView)).ground, hasLength(2));
    await click(45, 20);
    await click(50, 20);
    await press(find.text('Finish'));
    expect(find.text('Subtraction 1'), findsOneWidget);
    expect(find.text('Extrusion 3'), findsOneWidget);
    // The face says where it is.
    expect(find.text('Rotation X'), findsNothing);
    // Right through, until that is switched off.
    expect(find.text('Height'), findsNothing);
    final m = t.widget<SolidsPage>(find.byType(SolidsPage)).model;
    final through = find.widgetWithText(PanelToggle, 'Through all');
    expect(t.widget<PanelToggle>(through).value, isTrue);
    await press(find.text('Extrusion 2'));
    await _enter(t, 'Height', '12');
    expect(
      m.solids.single.parts.last.sizes[SolidSize.height],
      closeTo(-12.1, 0.1),
    );
    await press(find.text('Extrusion 3'));
    await press(through);
    await _enter(t, 'Height', '-4');

    // Thicker: the hole stays 4 mm deep.
    await press(find.text('Extrusion 2'));
    await _enter(t, 'Height', '20');
    expect(m.solids.single.parts.last.position.z, closeTo(20, 1e-9));

    // Another hole through the same face goes in the same list.
    await t.tapAt(corner + view.toScreen(const CadVec3(30, 5, 20)));
    await t.pump(const Duration(milliseconds: 400));
    await press(button('Cut from face'));
    await press(find.byTooltip('Circle'));
    await click(30, 30);
    await click(33, 30);
    await press(find.text('Finish'));
    expect(m.solids.single.parts, hasLength(3));

    // Editing it shows the face behind it.
    await press(find.text('Edit sketch'));
    expect(t.widget<SketchView>(find.byType(SketchView)).ground, isNotEmpty);
    await t.pageBack();
    await settle(t);
    await settle(t);

    // Without what it is on it stays and says so.
    m.selected = [0, 0];
    m.deleteSelected();
    m.selected = [0, 1];
    await settle(t);
    expect(find.textContaining('is gone'), findsOneWidget);
    expect(find.text('Rotation X'), findsOneWidget);
    expect(m.groundUnder([0, 1]), isEmpty);
    m.undo();

    // A curved face can't be drawn on.
    m
      ..selected = [0]
      ..add(SolidKind.sphere);
    await settle(t);
    final (lo, hi) = m.meshOf(m.solids.last).bounds;
    await t.tapAt(corner + view.toScreen((lo + hi) * 0.5));
    await t.pump(const Duration(milliseconds: 400));
    expect(m.selected, [1]);
    expect(t.widget<OutlinedButton>(button('Add on face')).enabled, isFalse);
    expect(find.text('Click a flat face to sketch on it.'), findsOneWidget);
  });

  testWidgets('union, subtract and intersect on the page', (t) async {
    final c = await newDrawing(t, size: const Size(700, 4000));
    c.runCommand('BOX');
    await _leave(t);
    expect(find.text('Subtraction'), findsNothing);
    await t.tap(find.text('Cylinder'));
    await settle(t);
    await _enter(t, 'X', '30');
    await _enter(t, 'Y', '20');
    await _enter(t, 'Radius', '10');
    await t.tap(find.text('Box 1'));
    await settle(t);
    await t.tap(find.text('Subtraction'));
    await settle(t);
    expect(find.text('Click the solid to cut away.'), findsOneWidget);

    // Clicking beside the solids gives up, clicking one combines.
    final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    final corner = t.getTopLeft(find.byType(CadPartView));
    await t.tapAt(corner + const Offset(20, 700));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Click the solid to cut away.'), findsNothing);
    await t.tap(find.text('Subtraction'));
    await settle(t);
    await t.tap(find.text('Cylinder 2'));
    await settle(t);
    expect(find.text('Subtraction 1'), findsOneWidget);
    expect(find.text('Box 2'), findsOneWidget);
    expect(find.text('Cylinder 3'), findsOneWidget);
    expect(find.textContaining('≈ 83,4'), findsOneWidget);
    expect(view.faceColor!(0), isNotNull);

    await t.tap(find.text('Cylinder 3'));
    await settle(t);
    await _enter(t, 'Radius', '5');
    expect(view.mesh.volume, closeTo(96000 - 1000 * 3.1416, 30));
    await t.tap(find.text('Subtraction 1'));
    await settle(t);
    await t.tap(find.text('Separate'));
    await settle(t);
    expect(find.text('Cylinder 2'), findsOneWidget);
    await t.tap(find.text('Box 1'));
    await settle(t);
    await t.pageBack();
    await _leave(t);

    // The other can be clicked in the view too.
    c.runCommand('3D');
    await _leave(t);
    await t.tap(find.text('Box 1'));
    await settle(t);
    await t.tap(find.text('Union'));
    await settle(t);
    expect(find.text('Click the solid to combine it with.'), findsOneWidget);
    final again = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    await t.tapAt(corner + again.toScreen(const CadVec3(30, 20, 40)));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Click the solid to combine it with.'), findsNothing);
    await t.pageBack();
    await _leave(t);
    // All in one part, which opens again when it is selected.
    expect(partsOf(c.drawing).single.$2.solids, hasLength(2));
    expect(c.selection.single, isA<CadInsert>());
    c.runCommand('SM');
    await _leave(t);
    expect(find.text('Box 1'), findsOneWidget);
    await t.pageBack();
    await _leave(t);
    // One that was deleted doesn't come back with the next.
    c.eraseSelection();
    c.runCommand('SPHERE');
    await _leave(t);
    expect(find.text('Box 1'), findsNothing);
    expect(find.text('Sphere 1'), findsOneWidget);
  });

  testWidgets('steps are named, left out and rolled back on the page', (
    t,
  ) async {
    // All of it fits, as scrolling closes menus.
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(700, 4000);
    addTearDown(t.view.reset);
    final m = SolidModel()..add(SolidKind.box);
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: SolidsPage(
          model: m,
          name: 'x',
          onOpen: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    m
      ..add(SolidKind.cylinder)
      ..selected = [0]
      ..pending = SolidKind.union
      ..combineWith(1)
      ..selected = null;
    await settle(t);
    Future<void> menu(String row, String item) async {
      await t.tap(find.text(row), buttons: kSecondaryButton);
      await settle(t);
      await t.tap(find.text(item).last);
      await settle(t);
    }

    await menu('Cylinder 3', 'Rename');
    await t.enterText(find.byType(TextField).last, 'Pin');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _leave(t);
    expect(m.at([0, 1]).name, 'Pin');
    TextStyle style(String s) => t.widget<Text>(find.text(s)).style!;
    expect(style('Pin').decoration, isNull);
    await menu('Pin', 'Suppress');
    expect(style('Pin').decoration, TextDecoration.lineThrough);
    expect(m.mesh.volume, closeTo(96000, 1e-6));
    await menu('Pin', 'Unsuppress');
    await menu('Box 2', 'Roll back to here');
    expect(m.rolled, (0, 1));
    expect(style('Pin').color, isNotNull);
    await t.tap(find.text('Show the whole part'));
    await settle(t);
    expect(m.rolled, isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('fillet and chamfer edges picked in the view', (t) async {
    final c = await newDrawing(t, size: const Size(700, 4000));
    c.runCommand('BOX');
    await _leave(t);
    final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    final corner = t.getTopLeft(find.byType(CadPartView));
    Future<void> pick(CadVec3 p) async {
      await t.tapAt(corner + view.toScreen(p));
      await t.pump(const Duration(milliseconds: 400));
    }

    bool on(String button) => t
        .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, button))
        .enabled;
    expect(view.lines, hasLength(12));
    expect(on('Fillet'), isFalse);
    expect(find.text('Click edges in the view first.'), findsOneWidget);
    await pick(const CadVec3(30, 0, 40));
    expect(on('Fillet'), isTrue);
    expect(find.text('Click edges in the view first.'), findsNothing);
    await t.tap(find.text('Fillet'));
    await settle(t);
    expect(find.text('Fillet 1'), findsOneWidget);
    expect(find.text('Box 2'), findsOneWidget);
    expect(view.picked, isEmpty);
    await _enter(t, 'Radius', '10');
    expect(view.mesh.volume, closeTo(96000 - 100 * 60 * (1 - 0.7854), 20));

    // Too large: refused, and nothing is lost.
    await _enter(t, 'Radius', '50');
    expect(find.textContaining("That can't be made"), findsOneWidget);
    expect(view.mesh.volume, closeTo(94712, 20));

    // The edge moves with the box.
    await t.tap(find.text('Box 2'));
    await settle(t);
    expect(view.lines, isEmpty);
    expect(find.text('Click edges in the view first.'), findsNothing);
    await _enter(t, 'Height', '20');
    expect(view.mesh.volume, closeTo(48000 - 1288, 20));

    await t.tap(find.text('Fillet 1'));
    await settle(t);
    await t.tap(find.text('Restore edges'));
    await settle(t);
    expect(find.text('Box 1'), findsOneWidget);
    await t.tap(find.text('Box 1'));
    await settle(t);
    await pick(const CadVec3(30, 0, 20));
    await t.tap(find.text('Chamfer'));
    await settle(t);
    await _enter(t, 'Distance', '10');
    expect(view.mesh.volume, closeTo(45000, 1e-6));
  });

  test('what is under a fillet stays one solid', () {
    final m = SolidModel()
      ..add(SolidKind.box)
      ..add(SolidKind.box)
      ..add(SolidKind.cylinder);
    m.blend(SolidKind.fillet, {}); // nothing picked
    expect(m.solids, hasLength(3));
    // Only the rims, not the seams down the side.
    expect(m.edges, hasLength(4));
    expect(m.edges.every((e) => m.lineOf(e).length > 5), isTrue);
    m
      ..selected = [0]
      ..pending = SolidKind.union
      ..combineWith(1);
    expect(m.error, isNull);
    m.blend(SolidKind.chamfer, {0});
    expect(m.solids.first.kind, SolidKind.chamfer);
    expect(m.canSeparate, isTrue);
    m.selected = [0, 0];
    expect(m.canSeparate, isFalse);
    m.separate();
    expect(m.solids.first.kind, SolidKind.chamfer);
    m.deleteSelected();
    expect(m.solids.single.kind, SolidKind.cylinder);
    expect((m..selected = null).canSeparate, isFalse);
  });

  group('files', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('dartcad_solids'));
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      dir.deleteSync(recursive: true);
    });

    testWidgets('save, export and open on desktop', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      setWindow(t, const Size(1280, 900));
      Object? reply;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_fileSelector, (_) async => reply);
      addTearDown(
        () => messenger.setMockMethodCallHandler(_fileSelector, null),
      );
      final m = SolidModel();
      SolidModel? opened;
      await t.pumpWidget(
        MaterialApp(
          home: SolidsPage(
            model: m,
            name: 'jig',
            onOpen: (n) => opened = n,
            onDraw: (_, _) {},
          ),
        ),
      );
      await settle(t);
      Future<void> menu(String item) async {
        await t.tap(find.byTooltip('File'));
        await settle(t);
        await t.tap(find.text(item));
        await drain(t);
      }

      await t.tap(find.text('Cylinder'));
      await settle(t);
      await menu('Save to a part file…'); // cancelled
      expect(m.dirty, isTrue);
      reply = '${dir.path}/jig';
      await menu('Save to a part file…');
      expect(m.dirty, isFalse);
      await menu('Export STEP…');
      expect(
        File('${dir.path}/jig.step').readAsStringSync(),
        contains('Cylinder 1'),
      );
      await menu('Export STL…');
      expect(File('${dir.path}/jig.stl').lengthSync(), greaterThan(84));
      reply = '${dir.path}/missing/x';
      await menu('Export STL…');
      expect(find.textContaining('Could not save'), findsOneWidget);

      reply = <String>['${dir.path}/jig.stl'];
      await menu('Open solids…');
      expect(opened, isNull);
      expect(find.textContaining('jig.stl'), findsOneWidget);
      reply = null;
      await menu('Open solids…');
      await t.tap(find.text('Cone'));
      await settle(t);
      reply = <String>['${dir.path}/jig.dcsolid'];
      await menu('Open solids…');
      await t.tap(find.text('Cancel'));
      await drain(t);
      expect(opened, isNull);
      await menu('Open solids…');
      await t.tap(find.text('Discard'));
      await drain(t);
      expect(opened!.solids, hasLength(1));
      expect(find.text('Cylinder 1'), findsOneWidget);
      expect(find.text('Cone 2'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  for (final locale in appSupportedLocales) {
    testWidgets('$locale lays out on a phone', (t) async {
      setWindow(t, const Size(390, 844));
      await t.pumpWidget(
        DartCadApp(
          recents: RecentFiles.memory(),
          language: AppLanguage.memory(locale),
        ),
      );
      await settle(t);
      final l = lookupAppLocalizations(locale);
      await t.tap(find.text(l.newDrawing));
      await settle(t);
      final c = controllerOf(t);
      c.addEntities([_rect(0, 0, 20, 10)], select: true);
      c.runCommand('CONE');
      await _leave(t);
      final box = find.text(l.solidBox);
      await t.ensureVisible(box);
      await t.pump();
      await t.tap(box);
      await settle(t);
      await t.dragUntilVisible(
        find.text(l.solidVolume),
        find.byType(ListView),
        const Offset(0, -100),
      );
      await t.tap(find.byTooltip(l.fileMenu).last);
      await settle(t);
      expect(find.text(l.solidExportStep), findsOneWidget);
    });
  }
}
