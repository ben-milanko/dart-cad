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
import 'package:dartcad/src/outlines.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/solid_model.dart';
import 'package:dartcad/src/solids_page.dart';
import 'package:flutter/foundation.dart';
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
      SolidKind.values.where((k) => !k.hasOutline).forEach(m.add);
      expect(m.error, isNull);
      expect(m.solids, hasLength(6));
      expect(m.selected, 5);
      for (var i = 1; i < 6; i++) {
        final before = m.meshOf(m.solids[i - 1]).bounds.$2.x;
        final after = m.meshOf(m.solids[i]).bounds.$1.x;
        expect(after - before, closeTo(10 / 25.4, 1e-6));
      }
      expect(m.mesh.isClosed, isTrue);

      m.update((s) => s.copyWith(sizes: {...s.sizes, SolidSize.tube: 100}));
      expect(m.error, contains('tube radius'));
      m.selected = 0;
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

  testWidgets('commands, the menu and the page', (t) async {
    final c = await newDrawing(t, size: const Size(1400, 1600));
    c.runCommand('EXTRUDE');
    await settle(t);
    expect(find.text('Select a closed outline first.'), findsOneWidget);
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
    c.runCommand('REV');
    await _leave(t);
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

    // They count as unsaved work, and are there to come back to.
    c.eraseSelection();
    await t.tap(find.byTooltip('3D'));
    await settle(t);
    await t.tap(find.text('Solids (3D)'));
    await _leave(t);
    expect(find.text('Box 1'), findsOneWidget);
    expect(find.text('Extrude outline'), findsNothing);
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
          home: SolidsPage(model: m, name: 'jig', onOpen: (n) => opened = n),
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
      await menu('Save solids…'); // cancelled
      expect(m.dirty, isTrue);
      reply = '${dir.path}/jig';
      await menu('Save solids…');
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
