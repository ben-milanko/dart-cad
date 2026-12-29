import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/l10n/app_localizations.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/app_language.dart';
import 'package:dartcad/src/notices.dart';
import 'package:dartcad/src/part_widgets.dart';
import 'package:dartcad/src/part_sizes.dart';
import 'package:dartcad/src/parts.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/sheet_history_list.dart';
import 'package:dartcad/src/sheet_metal_model.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:dartcad/src/sheet_metal_panel.dart';
import 'package:dartcad/src/sheet_toolbar.dart';
import 'package:dartcad/src/sketch_page.dart';
import 'package:dartcad/src/sketch_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../packages/cad_solid/test/support/slanted_tray.dart';
import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');
const _share = MethodChannel('dev.fluttercommunity.plus/share');
const _props = CadEntityProps();

CadPolyline _plate({double x = 0, double y = 0}) =>
    CadPolyline(_props, closed: true, vertices: rectangleLoop(x, y, 160, 100));

SheetMetalModel _model() =>
    SheetMetalModel.fromEntities([_plate()], CadUnits.millimeters)!;

/// A page takes longer to slide away than [settle] waits.
Future<void> leave(WidgetTester t) async {
  await settle(t);
  await settle(t);
}

/// Picks [action] from the menu of the feature called [name].
Future<void> feature(WidgetTester t, String name, String action) async {
  final menu = find.byTooltip('Options: $name');
  await t.ensureVisible(menu);
  await t.tap(menu);
  await settle(t);
  await t.tap(find.text(action).last);
  await settle(t);
}

/// Parts have a page of their own where there is no room beside the view.
const _phone = Size(700, 2400);

/// Room for all options of a flange, and what comes after them.
final _tall = Size(_phone.width, _phone.height + 400);

void main() {
  void mock(MethodChannel ch, Object? Function(MethodCall) reply) {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(ch, (call) async => reply(call));
    addTearDown(() => m.setMockMethodCallHandler(ch, null));
  }

  group('model', () {
    test('sheet metal rejects outlines at different heights', () {
      const hole = CadCircle(_props, center: CadVec3(50, 50, 7), radius: 5);
      expect(
        () =>
            SheetMetalModel.fromDrawing([hole, _plate()], CadUnits.millimeters),
        throwsA(
          isA<SheetMetalException>().having(
            (e) => e.message,
            'message',
            contains('same elevation'),
          ),
        ),
      );
    });

    test('finds the outline and its holes, loose lines included', () {
      const hole = CadCircle(_props, center: CadVec3(50, 50), radius: 5);
      const outside = CadCircle(_props, center: CadVec3(500, 50), radius: 5);
      final found = partOutline([hole, outside, _plate()])!;
      expect(loopArea(found.outline), 16000);
      expect(found.holes, hasLength(1));

      // A stray line first, then four that close up.
      final loose = partOutline([
        line(300, 300, 400, 400),
        line(0, 0, 10, 0),
        line(10, 10, 10, 0),
        line(10, 10, 0, 10),
        line(0, 10, 0, 0),
        line(500, 0, 510, 0),
        line(510, 0, 510, 10),
      ])!;
      expect(loopArea(loose.outline).abs(), 100);
      expect(partOutline([line(0, 0, 1, 0)]), isNull);
      expect(
        SheetMetalModel.fromEntities([line(0, 0, 1, 0)], CadUnits.inches),
        isNull,
      );
    });

    test('works in the drawing units, from its own origin', () {
      final m = SheetMetalModel.fromEntities([
        _plate(x: 1e6, y: -1e6),
      ], CadUnits.inches)!;
      expect(m.part.outline.first.x, 0);
      expect(m.part.outline.first.y, 0);
      expect(m.part.thickness, closeTo(2 / 25.4, 1e-12));
      final stl = ByteData.sublistView(m.encodeStlFile());
      // Largest X of any corner, in millimetres.
      var x = 0.0;
      for (var at = 84; at < stl.lengthInBytes; at += 50) {
        for (final v in [12, 24, 36]) {
          final n = stl.getFloat32(at + v, Endian.little);
          if (n > x) x = n;
        }
      }
      expect(x, closeTo(160 * 25.4, 0.01));
      for (final u in CadUnits.values) {
        expect(unitsPerMm(u), greaterThan(0));
      }
    });

    test('undo, redo, refusals and saving', () {
      final m = _model();
      expect(m.dirty, isFalse);
      m.addFlange(const [], 0);
      m.addFlange(const [0], 2);
      expect(m.selected, [0, 0]);
      expect(m.flanges.map((f) => f.$1), [
        [0],
        [0, 0],
      ]);
      expect(m.dirty, isTrue);
      m.updateSelected((f) => f.copyWith(length: 1));
      expect(m.error, contains('too short'));
      expect(m.part.flangeAt([0, 0]).length, 20);
      m.selected = const [0];
      expect(m.error, isNull);

      final back = SheetMetalModel.decode(m.encode());
      expect(back.flat.area, closeTo(m.flat.area, 1e-9));
      expect(back.dirty, isFalse);
      final saved = m.history;
      m.markSaved(saved);
      expect(m.dirty, isFalse);

      m.deleteSelected();
      expect(m.part.flanges, isEmpty);
      m.deleteSelected();
      m.markSaved(saved);
      expect(m.dirty, isTrue, reason: 'edited since');
      m.undo();
      expect(m.flanges, hasLength(2));
      m.redo();
      expect(m.flanges, isEmpty);
      m.redo();
      expect(
        () => SheetMetalModel.decode(Uint8List.fromList('[]'.codeUnits)),
        throwsFormatException,
      );
    });
  });

  group('holes and hems', () {
    test('holes in the base and in a flange', () {
      final m = _model();
      m.addHole(round: true);
      expect(m.selectedHole, 0);
      var h = HoleSize.of(m.holes.single);
      expect((h.x, h.y, h.width, h.round), (80, 50, 10, true));
      m.updateHole(x: 30, width: 20);
      h = HoleSize.of(m.holes.single);
      expect((h.x, h.y, h.width, h.height), (30, 50, 20, 20));
      m.updateHole(width: 0);
      expect(m.error, contains('larger than zero'));

      m.addFlange(const [], 1);
      expect(m.selectedHole, isNull);
      expect(m.holes, isEmpty);
      m.addHole(round: false);
      m.updateHole(y: 9, width: 30, height: 4);
      h = HoleSize.of(m.holes.single);
      expect(h.x, closeTo(50, 1e-9));
      expect((h.y, h.width, h.height), (9, 30, 4));
      expect(h.round, isFalse);
      expect(m.part.holes, hasLength(1));
      expect(m.flat.holes, hasLength(2));
      m.undo();
      expect(m.selectedHole, 0);
      m.selected = const [0];
      expect(m.selectedHole, isNull);
      m.updateHole(x: 1); // nothing to move
      expect(m.part.flangeAt([0]).holes, hasLength(1));
      m.selected = const [0];
      m.selectedHole = 0;
      m.deleteSelected();
      expect(m.holes, isEmpty);
    });

    test('a drawn hole with arcs moves but keeps its shape', () {
      final slot = [
        const CadPolylineVertex(20, 20),
        const CadPolylineVertex(40, 20, bulge: 1),
        const CadPolylineVertex(40, 30),
        const CadPolylineVertex(20, 30, bulge: 1),
      ];
      final m = SheetMetalModel.fromEntities([
        _plate(),
        CadPolyline(_props, closed: true, vertices: slot),
      ], CadUnits.millimeters)!;
      m.selectedHole = 0;
      final h = HoleSize.of(m.holes.single);
      expect(h.resizable, isFalse);
      m.updateHole(x: h.x + 5);
      expect(m.holes.single.first.x, closeTo(25, 1e-9));
      expect(m.holes.single[1].bulge, 1);
    });

    test('a hem lies back over the sheet with a gap', () {
      final m = _model();
      m.addHem(const [], 1);
      expect(m.error, isNull);
      expect(m.selected, [0]);
      final z = m.mesh().points.map((p) => p.z).reduce((a, b) => a > b ? a : b);
      // Two thicknesses and a gap of one.
      expect(z, closeTo(6, 1e-6));
    });

    test('a hole over the rim still draws and is warned about', () {
      final m = _model();
      m.addHole(round: true);
      for (final (x, y) in [(0.0, 50.0), (160.0, 100.0), (400.0, 0.0)]) {
        m.updateHole(x: x, y: y);
        expect(m.error, isNull);
        expect(m.flat.problems, contains(FlatPatternProblem.holeOutside));
        m.mesh();
      }
    });
  });

  group('jogs, stamps and louvres', () {
    test('a jog keeps the size and lifts what is there', () {
      final m = _model();
      m.addHole(round: true);
      m.updateHole(x: 150);
      m.addJog(const [], 1);
      expect(m.error, isNull);
      expect(m.selected, [0]);
      expect(m.holes, hasLength(1));
      expect(m.part.holes, isEmpty);
      final (lo, hi) = m.mesh().bounds;
      expect(hi.x - lo.x, closeTo(160, 1e-6));
      expect(hi.z, closeTo(12, 1e-6));
      m.updateSelected((f) => f.copyWith(jog: 3));
      expect(m.error, contains('6.00'));
      m.undo();
      expect(m.part.holes, hasLength(1));
    });

    test('threads of a hole, and of a group', () {
      final m = _model();
      m.addHole(round: true);
      m.updateHole(x: 150);
      expect(m.thread, isNull);
      m.addThread();
      expect(m.thread!.name, 'M12');
      m.setThread(const ThreadSize(9, 1));
      expect(m.thread!.name, 'M9x1');
      m.addJog(const [], 1);
      expect(m.error, isNull);
      expect(m.part.taps.single.path, [0]);

      final holes = SheetHistory.of(
        SheetMetalPart(
          outline: rectangleLoop(0, 0, 100, 50),
          thickness: 2,
          holes: [circleLoop(20, 20, 5), circleLoop(60, 20, 5)],
        ),
      );
      final json = holes.toJson();
      for (final s in (json['steps']! as List).skip(1)) {
        (s as Map)['group'] = 1;
      }
      final g = SheetMetalModel.of(SheetHistory.fromJson(json));
      selectRun(g, g.history.steps.sublist(1));
      expect(g.canThread, isTrue);
      g.addThread();
      expect(g.part.taps, hasLength(2));
      expect(g.thread!.name, 'M12');
      g.setThread(null);
      expect(g.part.taps, isEmpty);
    });

    test('forms are added, changed, refused and removed', () {
      final m = _model();
      m.addStamp(round: true);
      m.addStamp(round: false);
      expect(m.selectedForm, 1);
      m.addLouvre();
      expect(m.error, isNull);
      expect(m.forms, hasLength(3));
      expect(m.flat.problems, [FlatPatternProblem.formNoRoom]);
      m.selectedForm = 1;
      m.updateForm((f) => (f as SheetStamp).copyWith(depth: 90));
      expect(m.error, contains('no room'));
      expect((m.forms[1] as SheetStamp).depth, 5);
      m.deleteSelected();
      m.deleteSelected();
      m.updateForm((f) => throw StateError('nothing is selected'));
      expect(m.forms, hasLength(2));

      m.addHole(round: false);
      expect(m.selectedForm, isNull);
      m.stampHole(); // too small for its walls
      expect(m.error, contains('no room'));
      m.updateHole(x: 30, width: 24, height: 20);
      m.stampHole();
      expect(m.selectedForm, 2);
      expect(m.error, isNull);
      expect(m.holes, isEmpty);
      m.stampHole();
      expect(SheetMetalModel.decode(m.encode()).forms, hasLength(3));
      m.undo();
      expect(m.selectedForm, isNull);

      // They go in a flange too, and fit a thick sheet.
      m.change((p) => p.copyWith(forms: const [], thickness: 6, radius: 6));
      m.addFlange(const [], 0);
      m.updateSelected((f) => f.copyWith(length: 90));
      m.addLouvre();
      expect(m.error, isNull);
      expect(m.part.flangeAt([0]).forms, hasLength(1));

      // A bead lies along a piece.
      m.selected = const [];
      m.addBead();
      expect(m.error, isNull);
      final bead = m.forms.single as SheetBead;
      final size = HoleSize.of(m.part.outline);
      expect(bead.straight!.rotation, size.width < size.height ? 1.5 : 0);
    });

    test('stiffeners go beside each other in a bend', () {
      final m = _model();
      expect(m.bendToStiffen, isNull);
      m.addStiffener();
      expect(m.history.steps, hasLength(1));

      m.addFlange(const [], 1);
      final wall = m.step.id;
      m.addStiffener();
      expect(m.error, isNull);
      expect(m.step.on, wall);
      m.addStiffener(); // with a stiffener selected: in the same bend
      m.addStiffener();
      expect(m.error, isNull);
      final ribs = m.part.flangeAt([0]).stiffeners;
      expect(ribs, hasLength(3));
      ribs.sort((a, b) => a.position.compareTo(b.position));
      for (var i = 1; i < 3; i++) {
        expect(
          ribs[i].position - ribs[i - 1].position,
          greaterThan((ribs[i].width + ribs[i - 1].width) / 2),
        );
      }

      m.updateStiffener((s) => s.copyWith(length: 1));
      expect(m.error, contains('past the bend'));
      m.undo();
      expect(m.part.flangeAt([0]).stiffeners, hasLength(2));

      // The last bend made, when none is selected.
      m.selected = const [];
      m.updateStiffener((s) => throw StateError('none is selected'));
      m.addBend(const [], 3);
      m.selected = const [];
      m.addStiffener();
      expect(m.error, isNull);
      expect(m.part.folds.single.stiffeners, hasLength(1));
      expect(
        SheetMetalModel.decode(m.encode()).part.folds.single.stiffeners,
        hasLength(1),
      );
      m.deleteSelected();
      expect(m.part.folds.single.stiffeners, isEmpty);
    });

    testWidgets('a stiffener on the page', (t) async {
      setWindow(t, const Size(1280, 1800));
      final m = _model();
      await t.pumpWidget(
        MaterialApp(
          home: SheetMetalPage(
            model: m,
            name: 'bracket',
            onOpen: (_) {},
            onPlace: (_) {},
            onDraw: (_, _) {},
          ),
        ),
      );
      await settle(t);
      await t.tap(find.text('Stiffener'), warnIfMissed: false);
      await settle(t);
      expect(m.history.steps, hasLength(1));

      m.addFlange(const [], 1);
      await settle(t);
      await t.tap(find.text('Stiffener'));
      await settle(t);
      expect(find.text('Stiffener 1'), findsWidgets);
      for (final (label, value) in [
        ('Distance along bend', '40'),
        ('Width', '12'),
        ('Length of each side', '10'),
      ]) {
        final row = find.ancestor(
          of: find.text(label).last,
          matching: find.byType(Row),
        );
        await t.enterText(
          find.descendant(of: row, matching: find.byType(TextField)).first,
          value,
        );
        await t.testTextInput.receiveAction(TextInputAction.done);
        await settle(t);
        expect(m.error, isNull, reason: label);
      }
      final s = m.part.flangeAt([0]).stiffeners.single;
      expect((s.position, s.width, s.length), (40, 12, 10));
      expect(find.text('12.00 × 10.00'), findsOneWidget);
      await feature(t, 'Stiffener 1', 'Delete');
      expect(m.part.flangeAt([0]).stiffeners, isEmpty);
    });

    testWidgets('on the page', (t) async {
      setWindow(t, const Size(1280, 1800));
      final m = _model();
      await t.pumpWidget(
        MaterialApp(
          home: SheetMetalPage(
            model: m,
            name: 'vent',
            onOpen: (_) {},
            onPlace: (_) {},
            onDraw: (_, _) {},
          ),
        ),
      );
      await settle(t);
      Future<void> tap(String text) async {
        await t.tap(find.text(text).last);
        await settle(t);
      }

      Future<void> enter(String label, String value) async {
        final row = find.ancestor(
          of: find.text(label).last,
          matching: find.byType(Row),
        );
        await t.enterText(
          find.descendant(of: row, matching: find.byType(TextField)).first,
          value,
        );
        await t.testTextInput.receiveAction(TextInputAction.done);
        await settle(t);
        expect(m.error, isNull, reason: label);
      }

      await tap('Louvre');
      for (final (label, value) in [
        ('X', '50'),
        ('Y', '40'),
        ('Rotation', '90'),
        ('Length', '44'),
        ('Width', '18'),
        ('Depth', '6'),
        ('Angle', '70'),
        ('Bend radius', '1'),
        ('Corner radius', '9'),
      ]) {
        await enter(label, value);
      }
      await tap('Up');
      await tap('Down');
      final louvre = m.forms.single as SheetLouvre;
      expect(
        (louvre.x, louvre.y, louvre.length, louvre.width, louvre.depth),
        (50, 40, 44, 18, 6),
      );
      expect((louvre.radius, louvre.cornerRadius, louvre.down), (1, 9, true));
      expect(louvre.rotation, closeTo(1.5708, 1e-4));

      await tap('Bead');
      expect(find.text('Angle'), findsNothing);
      await tap('Round');
      await tap('Flat bottom');
      for (final (label, value) in [
        ('Length', '50'),
        ('Width', '20'),
        ('Depth', '4'),
        ('Angle', '50'),
        ('Bend radius', '1'),
        ('X', '45'),
        ('Y', '15'),
        ('Rotation', '10'),
      ]) {
        await enter(label, value);
      }
      expect(find.text('Corner radius'), findsNothing);
      await tap('Up');
      await tap('Down');
      final bead = m.forms.last as SheetBead;
      final at = bead.straight!;
      expect((at.x, at.y), (45, 15));
      expect(at.length, closeTo(50, 1e-9));
      expect(at.rotation, closeTo(0.1745, 1e-4));
      expect(
        (bead.section, bead.width, bead.depth, bead.radius, bead.down),
        (BeadSection.flat, 20, 4, 1, true),
      );
      expect(find.text('50.00 × 20.00'), findsOneWidget);
      await feature(t, 'Bead 1', 'Delete');

      await tap('Rectangular stamp');
      for (final (label, value) in [
        ('X', '110'),
        ('Y', '50'),
        ('Width', '40'),
        ('Height', '30'),
        ('Depth', '7'),
        ('Angle', '80'),
        ('Bend radius', '1.5'),
        ('Corner radius', '10'),
      ]) {
        await enter(label, value);
      }
      await tap('Up');
      await tap('Down');
      await t.tap(find.byType(Switch));
      await settle(t);
      final stamp = m.forms.last as SheetStamp;
      final size = HoleSize.of(stamp.outline);
      expect((size.x, size.y, size.width, size.height), (110, 50, 40, 30));
      expect((stamp.depth, stamp.open, stamp.down), (7, true, true));
      expect(m.flat.problems, isEmpty);

      await tap('Round stamp');
      await enter('Diameter', '25');
      expect(find.text('Corner radius'), findsNothing);
      expect(find.textContaining('too close to an edge'), findsOneWidget);
      await feature(t, 'Stamp 2', 'Delete');
      await tap('Louvre 1');
      expect(m.selectedForm, 0);

      await tap('Round hole');
      await enter('Y', '80');
      await enter('Diameter', '14');
      await tap('Make it a stamp');
      expect(m.forms, hasLength(3));

      final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
      view.selected = view.edges[1];
      await settle(t);
      await tap('Add jog');
      expect(find.text('Jog 1'), findsOneWidget);
      await enter('Height', '9');
      await tap('Keeps size');
      await tap('Adds size');
      final jog = m.part.flanges.single;
      expect((jog.jog, jog.position), (9, FlangePosition.bendOutside));
      await tap('Adds size');
      await tap('Keeps size');
      expect(m.part.flanges.single.position, FlangePosition.materialInside);
      expect(find.text('Start miter'), findsNothing);
    });
  });

  group('bends across a piece', () {
    test('turn up the end, and take flanges on what is left of a side', () {
      final m = _model();
      m.addBend(const [], 1);
      expect(m.error, isNull);
      expect(m.step.shape, isA<FoldShape>());
      expect(m.outlineOfStep(), hasLength(2));
      final edges = [
        for (final e in m.edges())
          if (e.edge == 0) e,
      ]..sort((a, b) => a.from.compareTo(b.from));
      expect(edges, hasLength(2));
      final flat = HoleSize.of(m.flat.outline);
      expect((flat.width, flat.height), (160, 100));

      m.addFlange(const [], 0, along: edges.first);
      expect(m.error, isNull);
      final f = m.part.flanges.single;
      expect(f.startInset, 0);
      expect(
        160 - f.endInset,
        closeTo((edges.first.end - edges.first.start).length, 1e-9),
      );
      m.addHem(const [], 0, along: edges.last);
      expect(m.error, isNull);
      expect(m.part.flanges.last.startInset, closeTo(edges.last.from, 1e-9));
      expect(m.part.flanges.last.endInset, 0);
      expect(m.flat.problems, isEmpty);
      // One line each in the bend table.
      expect([
        for (final b in m.flat.bends) m.stepOfBend(b).shape.runtimeType,
      ], unorderedEquals([FoldShape, FlangeShape, FlangeShape]));
      m.mesh();
    });

    testWidgets('are added from the toolbar and changed in the list', (
      t,
    ) async {
      setWindow(t, const Size(1280, 1400));
      final m = _model();
      await t.pumpWidget(
        MaterialApp(
          home: SheetMetalPage(
            model: m,
            name: 'tray',
            onOpen: (_) {},
            onPlace: (_) {},
            onDraw: (_, _) {},
          ),
        ),
      );
      await settle(t);
      // The part and the bend table have some of the same names.
      Finder inList(Finder of) =>
          find.descendant(of: find.byType(SheetHistoryList), matching: of);
      Future<void> enter(String label, String value) async {
        final row = find.ancestor(
          of: inList(find.text(label)),
          matching: find.byType(Row),
        );
        await t.enterText(
          find.descendant(of: row, matching: find.byType(TextField)).first,
          value,
        );
        await t.testTextInput.receiveAction(TextInputAction.done);
        await settle(t);
        expect(m.error, isNull, reason: label);
      }

      await t.tap(find.text('Add bend'));
      await settle(t);
      final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
      view.selected = view.edges[1];
      await settle(t);
      // In the list and in the bend table.
      expect(find.text('Bend 1'), findsNWidgets(2));
      await enter('Distance from edge', '40');
      await enter('Rotation', '10');
      await enter('Angle', '60');
      await enter('Bend radius', '3');
      await t.tap(find.text('Up'));
      await settle(t);
      await t.tap(find.text('Down').last);
      await settle(t);
      await t.tap(find.byType(Switch));
      await settle(t);
      final f = m.part.folds.single;
      expect((f.edge, f.distance, f.radius), (1, 40, 3));
      expect(f.rotation, closeTo(0.17453, 1e-5));
      expect(f.angle, closeTo(1.04720, 1e-5));
      expect((f.down, f.unbent), (true, true));
      await feature(t, 'Bend 1', 'Delete');
      expect(m.part.folds, isEmpty);
    });
  });

  group('history', () {
    /// Base, wall, a hole in the base and a lip on the wall.
    SheetMetalModel tray() => _model()
      ..addFlange(const [], 1)
      ..selected = const []
      ..addHole(round: true)
      ..addFlange(const [0], 2);

    List<int> order(SheetMetalModel m) => [
      for (final s in m.history.steps) s.id,
    ];

    test('features are left out, moved, named and removed', () {
      final m = tray();
      expect(order(m), [0, 1, 2, 3]);
      expect(m.step.id, 3);
      expect(m.outlineOfStep(), hasLength(2));
      m.suppress(1, true);
      expect(m.part.flanges, isEmpty);
      expect(m.contains(m.step), isFalse);
      expect(m.outlineOfStep(), isEmpty);
      // Changed while it is out.
      m.updateSelected((f) => f.copyWith(length: 25));
      expect(m.error, isNull);
      m.suppress(1, false);
      expect(m.part.flangeAt(const [0, 0]).length, 25);
      m.move(2, 3);
      expect(order(m), [0, 1, 3, 2]);
      m.rename(1, 'Wall');
      expect(m.history.step(1).name, 'Wall');
      m.remove(1);
      expect(order(m), [0, 2]);
      expect(m.step.id, 0, reason: 'the selected one went too');
      for (var i = 0; i < 6; i++) {
        m.undo();
      }
      expect(order(m), [0, 1, 2, 3]);
      expect(m.part.flangeAt(const [0, 0]).length, 20);
    });

    test('goes to other programs as an exact solid, in millimetres', () {
      final m = SheetMetalModel.fromEntities([_plate()], CadUnits.inches)!
        ..addFlange(const [], 1);
      final step = utf8.decode(m.encodeStepFile('tray'));
      expect(step, startsWith('ISO-10303-21;'));
      expect(step, contains("'tray'"));
      expect(step, contains('MANIFOLD_SOLID_BREP'));
      // The two sides of the bend.
      expect('CYLINDRICAL_SURFACE'.allMatches(step), hasLength(2));
      expect(step, contains('2540.'));
    });

    test('rolls back, and adds there', () {
      final m = tray();
      final whole = m.source;
      expect(m.source, same(whole), reason: 'nothing changed');
      m.rollBack(1);
      expect(m.end, 2);
      expect(m.part.holes, isEmpty);
      // The drawing shows it so too, and still has all of it.
      expect(m.source.id, whole.id);
      expect(m.source.sheetMetal!.holes, isEmpty);
      final again = SheetMetalModel.from(m.source);
      expect(again.end, 2);
      expect(again.history.steps, hasLength(4));
      m.selected = const [0];
      m.addHole(round: true);
      expect(order(m), [0, 1, 4, 2, 3]);
      expect(m.end, 3);
      expect(m.part.flangeAt(const [0]).flanges, isEmpty);
      m.undo();
      expect(m.end, 2);
      m.rollBack(3);
      expect(m.end, isNull);
      expect(m.source.data, whole.data);
      expect(m.part.holes, hasLength(1));
    });

    test('says what no longer fits, and mends it', () {
      final m = tray();
      m.change((p) => p.copyWith(thickness: 19));
      expect(m.error, isNull);
      expect(m.problems.keys, [1]);
      expect(m.part.flanges, isEmpty);
      // Changing a broken one is no reason to refuse.
      m.step = m.history.step(1);
      m.updateSelected((f) => f.copyWith(length: 16));
      expect(m.error, isNull);
      m.updateSelected((f) => f.copyWith(length: 60));
      expect(m.problems.keys, [3]);
      m.change((p) => p.copyWith(thickness: 2));
      expect(m.problems, isEmpty);
    });

    test('only looking at a part keeps it as the drawing has it', () {
      final old = PartSource.sheetMetal(tray().part);
      final m = SheetMetalModel.from(old);
      expect(m.source.encode(), old.encode());
      m.rename(1, 'Wall');
      expect(m.source.id, old.id);
      expect(m.source.sheetHistory!.step(1).name, 'Wall');
    });

    testWidgets('a pattern shows as one, and opens up', (t) async {
      setWindow(t, const Size(1280, 1800));
      final m = SheetMetalModel.of(
        SheetHistory([
          ...SheetHistory.of(_model().part).steps,
          for (var i = 1; i < 5; i++)
            SheetStep(
              id: i,
              on: 0,
              group: 1,
              name: 'Vents',
              shape: HoleShape(circleLoop(30.0 * i, 40, 5)),
              sizes: [if (i == 1) const SheetSize('Pitch', 30)],
            ),
          SheetStep(id: 5, on: 0, shape: HoleShape(circleLoop(30, 70, 5))),
        ]),
      );
      await t.pumpWidget(
        MaterialApp(
          home: SheetMetalPage(
            model: m,
            name: 'vent',
            onOpen: (_) {},
            onPlace: (_) {},
            onDraw: (_, _) {},
          ),
        ),
      );
      await settle(t);
      await t.tap(find.text('Vents ×4'));
      await settle(t);
      expect(m.outlineOfStep(), hasLength(8));
      expect(find.text('Pitch'), findsOneWidget);
      // The size they share, to change them all.
      expect(find.text('Diameter'), findsOneWidget);
      await feature(t, 'Vents', 'Roll back to here');
      expect(m.part.holes, hasLength(4));
      await t.tap(find.text('Show the whole part'));
      await settle(t);
      await feature(t, 'Vents', 'Suppress');
      expect(m.part.holes, hasLength(1));
      await feature(t, 'Vents', 'Unsuppress');

      await t.tap(find.byIcon(Icons.expand_more));
      await settle(t);
      await t.tap(find.text('Hole 2'));
      await settle(t);
      expect(m.outlineOfStep(), hasLength(2));
      expect(find.text('Diameter'), findsOneWidget);
      await feature(t, 'Hole 2', 'Delete');
      expect(m.part.holes, hasLength(4));
      await feature(t, 'Hole 2', 'Roll back to here');
      expect(m.part.holes, hasLength(2));
      await t.tap(find.text('Show the whole part'));
      await settle(t);
      await t.tap(find.byIcon(Icons.expand_less));
      await settle(t);
      await feature(t, 'Vents', 'Delete');
      expect(m.part.holes, hasLength(1));
    });

    testWidgets('unfolds the part with a step', (t) async {
      final m = SheetMetalModel.of(
        SheetHistory([
          ...tray().history.steps,
          const SheetStep(id: 9, on: 0, shape: UnfoldShape()),
        ]),
      );
      double height() {
        final (lo, hi) = m.part.mesh().bounds;
        return hi.z - lo.z;
      }

      setWindow(t, const Size(1280, 1800));
      await t.pumpWidget(
        MaterialApp(
          home: SheetMetalPage(
            model: m,
            name: 'tray',
            onOpen: (_) {},
            onPlace: (_) {},
            onDraw: (_, _) {},
          ),
        ),
      );
      await settle(t);
      expect(height(), closeTo(m.part.thickness, 1e-6));
      expect(m.contains(m.history.steps.last), isTrue);
      await t.tap(find.byIcon(Icons.unfold_more));
      await settle(t);
      expect(m.outlineOfStep(), isEmpty);
      expect(find.byTooltip("Can't be changed here"), findsNothing);
      await feature(t, 'Flat', 'Suppress');
      expect(height(), greaterThan(5));
      await feature(t, 'Flat', 'Unsuppress');
      expect(height(), closeTo(m.part.thickness, 1e-6));
    });

    testWidgets('on the page', (t) async {
      setWindow(t, const Size(1280, 1800));
      final m = SheetMetalModel.of(
        SheetHistory([
          ...tray().history.steps,
          const SheetStep(
            id: 9,
            on: 0,
            name: 'Rib',
            shape: OtherShape('stiffener'),
            sizes: [
              SheetSize('Reach', 12, expression: 'L/2'),
              SheetSize('Turn', 4),
            ],
          ),
        ]),
      );
      await t.pumpWidget(
        MaterialApp(
          home: SheetMetalPage(
            model: m,
            name: 'tray',
            onOpen: (_) {},
            onPlace: (_) {},
            onDraw: (_, _) {},
            tool: SheetTool.hem,
          ),
        ),
      );
      await settle(t);
      // The tool it was opened with waits for an edge.
      expect(find.text('Click an edge of the part.'), findsOneWidget);
      final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
      view.selected = view.edges[3];
      await settle(t);
      expect(find.text('Click an edge of the part.'), findsNothing);
      expect(m.part.flanges.last.angle, closeTo(3.14159, 1e-4));
      m.undo();
      // And can be put away again.
      await t.tap(find.text('Add flange'));
      await settle(t);
      expect(find.text('Click an edge of the part.'), findsOneWidget);
      await t.tap(find.text('Add flange'));
      await settle(t);
      expect(find.text('Click an edge of the part.'), findsNothing);

      await t.tap(find.text('Rib'));
      await settle(t);
      expect(find.text('12.00 (L/2)'), findsOneWidget);
      expect(find.text('4.00'), findsOneWidget);
      expect(find.byTooltip("Can't be changed here"), findsOneWidget);

      await feature(t, 'Flange 1', 'Rename');
      await t.enterText(find.byType(TextField).last, 'Wall');
      await t.tap(find.text('OK'));
      await settle(t);
      expect(m.history.step(1).name, 'Wall');
      await t.tap(find.text('Wall'));
      await settle(t);
      expect(view.highlight, hasLength(2));

      await feature(t, 'Wall', 'Suppress');
      expect(m.part.flanges, isEmpty);
      await feature(t, 'Wall', 'Unsuppress');
      expect(m.part.flanges, hasLength(1));
      await feature(t, 'Wall', 'Roll back to here');
      expect(m.part.holes, isEmpty);
      await t.tap(find.text('Show the whole part'));
      await settle(t);
      expect(m.part.holes, hasLength(1));

      // The hole goes above the wall.
      await t.timedDrag(
        find.byIcon(Icons.drag_indicator).at(1),
        const Offset(0, -900),
        const Duration(milliseconds: 400),
      );
      await settle(t);
      expect(m.history.steps[1].shape, isA<HoleShape>());

      m.change((p) => p.copyWith(thickness: 19));
      await settle(t);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.textContaining('too short'), findsOneWidget);
    });
  });

  testWidgets('a ruled shell has its sizes on the page', (t) async {
    setWindow(t, const Size(1280, 1800));
    final shell = RuledShell(
      bottom: rectangleLoop(-100, -100, 200, 200),
      top: circleLoop(0, 0, 60),
      height: 150,
    );
    final m = SheetMetalModel.from(
      PartSource.sheetHistory(
        SheetHistory.of(
          SheetMetalPart(outline: shell.bottom, thickness: 2, shell: shell),
        ),
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: SheetMetalPage(
          model: m,
          name: 'duct',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    expect(find.text('Ruled shell'), findsOneWidget);
    // Its bends are the base's own, and its blank isn't drawn.
    expect(m.stepOfBend(m.flat.bends.last).id, m.history.steps.first.id);
    m.step = m.history.steps.first;
    await settle(t);
    expect(find.text('Edit sketch'), findsOneWidget);
    await t.tap(find.text('Edit sketch'));
    await settle(t);
    expect(m.error, contains('comes from its two outlines'));

    Future<void> size(String label, String value) async {
      final row = find.ancestor(
        of: find.text(label),
        matching: find.byType(PanelNumber),
      );
      await t.enterText(
        find.descendant(of: row, matching: find.byType(EditableText)).first,
        value,
      );
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
      expect(m.error, isNull);
    }

    await size('Height', '90');
    await size('Turn per bend in arcs (°)', '15');
    await size('Gap', '3');
    await size('Seam faces (°)', '90');
    await t.tap(find.text('Outlines are the outer side'));
    await settle(t);
    final now = m.part.shell!;
    expect((now.height, now.gap, now.outside), (90, 3, true));
    expect(now.step, closeTo(math.pi / 12, 1e-9));
    expect(now.seam, closeTo(math.pi / 2, 1e-9));
    expect(m.flat.bends, hasLength(24));
    // It still stands on its bottom outline.
    final (lo, hi) = m.source.mesh()!.bounds;
    expect(lo.z, closeTo(0, 2));
    expect(hi.z, closeTo(90, 1));
    m.refuse('');
    expect(m.canSketch(), isFalse);
  });

  testWidgets('a solid cut out of a part is a step to change', (t) async {
    setWindow(t, const Size(1280, 1800));
    final m = SheetMetalModel(
      SheetMetalPart(
        outline: rectangleLoop(0, 0, 160, 100),
        thickness: 2,
        flanges: const [SheetFlange(edge: 1, length: 30)],
        cuts: const [
          SheetCut(
            SolidFeature(
              kind: SolidKind.cylinder,
              sizes: {SolidSize.radius: 10, SolidSize.height: 20},
              position: CadVec3(50, 50, -5),
            ),
          ),
        ],
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: SheetMetalPage(
          model: m,
          name: 'plate',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    expect(find.text('Cylinder'), findsOneWidget);
    await t.tap(find.text('Cut 1'));
    await settle(t);
    final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    expect(view.highlight, hasLength(2));

    Future<void> set(String label, String value) async {
      final field = find.descendant(
        of: find.widgetWithText(PanelNumber, label).last,
        matching: find.byType(TextField),
      );
      await t.enterText(field, value);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
    }

    await set('X', '60');
    expect(m.part.cuts.single.solid.position.x, 60);
    // Off the part.
    await set('X', '600');
    expect(m.part.cuts.single.solid.position.x, 60);
    expect(m.error, contains('through the sheet'));
    await feature(t, 'Cut 1', 'Suppress');
    expect(m.flat.holes, isEmpty);
    await feature(t, 'Cut 1', 'Unsuppress');
    expect(m.flat.holes, hasLength(1));
    await feature(t, 'Cut 1', 'Delete');
    expect(m.history.steps, hasLength(2));
  });

  testWidgets('the main window has the tools', (t) async {
    final c = await newDrawing(t, size: const Size(1400, 1800));
    SheetMetalModel model() =>
        t.widget<SheetMetalPanel>(find.byType(SheetMetalPanel)).m;
    Future<void> finish() async {
      await t.tap(find.text('Finish'));
      await leave(t);
      expect(find.byType(SheetMetalPanel), findsNothing);
    }

    c.addEntities([_plate()], select: true);
    await ribbonTab(t, 'Sheet metal');
    await t.tap(find.text('New part'));
    await leave(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    final first = model();
    expect(partIn(c.drawing, c.entities)!.id, first.source.id);
    await finish();

    // On the part that is selected, also as a command.
    c.select([c.entities.last]);
    c.runCommand('SMHOLE');
    await leave(t);
    expect(model().part.holes, hasLength(1));
    await t.tap(find.text('Export'));
    await settle(t);
    expect(find.text('Export STEP…'), findsOneWidget);
    await t.tapAt(const Offset(5, 5));
    await settle(t);
    await finish();
    expect(partsOf(c.drawing).single.$2.sheetMetal!.holes, hasLength(1));

    // Lasercut files come from the drawing, without opening the part.
    await t.tap(find.byTooltip(RegExp('^Lasercut file')));
    await settle(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    expect(find.text('Quantity'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);

    // A new one, with a part selected, is drawn from nothing.
    await t.tap(find.text('New part'));
    await leave(t);
    expect(find.byType(SketchView), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await leave(t);
    expect(find.byType(SketchView), findsNothing);
    expect(partsOf(c.drawing), hasLength(1));
  });

  testWidgets('a part drawn from nothing', (t) async {
    final c = await newDrawing(t, size: _phone);
    c.runCommand('SM');
    await leave(t);
    await t.tap(find.text('Finish'));
    await settle(t);
    expect(find.textContaining('no closed outline'), findsOneWidget);
    t.widget<SketchPage>(find.byType(SketchPage)).model
      ..tap(0, 0, 1)
      ..tap(80, 50, 1);
    await t.tap(find.text('Finish'));
    await leave(t);
    expect(find.text('80.00 × 50.00'), findsNWidgets(2));
    final m = t.widget<SheetMetalPage>(find.byType(SheetMetalPage)).model;
    expect(m.dirty, isTrue);

    // SKETCH starts another; the first is kept in the drawing.
    await t.pageBack();
    await leave(t);
    c.runCommand('SKETCH');
    await leave(t);
    expect(find.byType(SketchPage), findsOneWidget);
    // Leaving it empty keeps the first.
    await t.pageBack();
    await leave(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    c.runCommand('SKETCH');
    await leave(t);
    t.widget<SketchPage>(find.byType(SketchPage)).model
      ..tap(0, 0, 1)
      ..tap(30, 20, 1);
    await t.tap(find.text('Finish'));
    await leave(t);
    expect(find.text('30.00 × 20.00'), findsNWidgets(2));
  });

  testWidgets('from outline to flat pattern in the drawing', (t) async {
    final c = await newDrawing(t, size: _tall);
    // With nothing selected it is drawn first; leaving that makes nothing.
    c.runCommand('SM');
    await leave(t);
    expect(find.byType(SketchPage), findsOneWidget);
    await t.pageBack();
    await leave(t);
    expect(find.byType(SketchPage), findsNothing);
    expect(find.byType(SheetMetalPage), findsNothing);
    c.addEntities([line(0, 0, 10, 0)], select: true);
    c.runCommand('SM');
    await settle(t);
    expect(find.textContaining('Select a closed outline'), findsOneWidget);
    expect(find.byType(SheetMetalPage), findsNothing);
    c.eraseSelection();
    c.addEntities([
      const CadPolyline(
        _props,
        closed: true,
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 10),
          CadPolylineVertex(10, 0),
          CadPolylineVertex(0, 5),
        ],
      ),
    ], select: true);
    c.runCommand('SHEETMETAL');
    await settle(t);
    expect(find.textContaining('crosses itself'), findsOneWidget);
    c.eraseSelection();

    c.addEntities([_plate()], select: true);
    c.runCommand('SM');
    await settle(t);
    expect(find.byType(SheetMetalPage), findsOneWidget);
    final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    expect(find.text('160.00 × 100.00'), findsNWidgets(2));

    view.selected = view.edges[1];
    await settle(t);
    await t.tap(find.text('Add flange'));
    await settle(t);
    expect(view.selected, isNull);
    expect(find.text('Flange 1'), findsOneWidget);
    expect(find.text('Bend table'), findsOneWidget);
    expect(find.text('180.40 × 100.00'), findsOneWidget);

    Future<void> enter(String label, String value) async {
      final field = find.descendant(
        of: find.ancestor(of: find.text(label), matching: find.byType(Row)),
        matching: find.byType(TextField),
      );
      await t.enterText(field.first, value);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
    }

    await enter('Thickness', '3');
    await enter('Bend radius', '4');
    await enter('K-factor', '0.5');
    await enter('Start inset', '10');
    await enter('End inset', '10');
    await enter('Angle', '270');
    expect(find.textContaining("can't be made"), findsOneWidget);
    await enter('Angle', '-');
    await enter('Angle', '60');
    expect(find.textContaining("can't be made"), findsNothing);
    // The list above shows it too, as do the bend's own fields.
    expect(find.textContaining('60°'), findsWidgets);

    Future<void> choose(String from, String to) async {
      await t.ensureVisible(find.text(from).first);
      await t.tap(find.text(from).first);
      await settle(t);
      await t.tap(find.text(to).last);
      await settle(t);
    }

    await choose('Outside faces', 'End of bend');
    await enter('Start miter', '95');
    expect(find.textContaining('less than 90'), findsOneWidget);
    await enter('Start miter', '20');
    await enter('End miter', '10');
    await enter('Relief width', '5');
    await enter('Relief depth', '6');
    await choose('Up', 'Down');
    await choose('Bend outside', 'Material inside');
    await choose('Rectangular', 'Rounded');
    await t.tap(find.byType(Switch));
    await settle(t);
    await t.ensureVisible(find.text('Round hole'));
    await t.tap(find.text('Round hole'));
    await settle(t);
    await enter('X', '40');
    await enter('Y', '14');
    await enter('Diameter', '6');
    await t.tap(find.text('Rectangular hole'));
    await settle(t);
    await enter('Width', '12');
    await enter('Height', '5');
    expect(find.text('12.00 × 5.00'), findsOneWidget);
    await feature(t, 'Hole 2', 'Delete');
    expect(find.text('Hole 2'), findsNothing);
    await t.tap(find.text('Hole 1'));
    await settle(t);
    expect(find.text('Diameter'), findsOneWidget);
    await t.ensureVisible(find.text('Base'));
    await t.tap(find.text('Base'));
    await settle(t);
    expect(find.text('Diameter'), findsNothing);
    await t.tap(find.text('Flange 1'));
    await settle(t);
    // Picking an edge that has a flange selects the flange.
    await t.tap(find.byTooltip('Undo'));
    await settle(t);
    await t.tap(find.text('Base'));
    await settle(t);
    expect(find.text('Direction'), findsNothing);
    await t.tap(find.byTooltip('Redo'));
    await settle(t);
    view.selected = view.edges[1];
    await settle(t);
    expect(find.text('Direction'), findsOneWidget);
    await t.drag(find.byType(Slider), const Offset(-300, 0));
    await settle(t);
    for (final v in ['Top', 'Front', 'Right', '3D']) {
      await t.tap(find.text(v));
      await settle(t);
    }

    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Place flat pattern in drawing'));
    await leave(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    expect(c.selection, hasLength(3));
    final placed = c.selection.whereType<CadPolyline>().first;
    expect(
      placed.vertices.map((v) => v.x).reduce((a, b) => a < b ? a : b),
      greaterThan(160),
    );
    expect(c.drawing.layer('BEND_DOWN')!.linetype, 'DASHED');
    expect(c.drawing.linetypes, contains('DASHED'));
    expect(c.drawing.layer('HOLES'), isNotNull);
    c
      ..undo() // edits made on the part page
      ..undo(); // placed flat pattern
    expect(c.entities.single, isA<CadInsert>());
    c.undo(); // replacing the sketch with the part
    expect(c.entities.single, isA<CadPolyline>());
    expect(c.drawing.layer('BEND_DOWN'), isNull);
    expect(partsOf(c.drawing), isEmpty);

    // With nothing selected the same part comes back, and leaving puts it in
    // the drawing.
    c.clearSelection();
    c.runCommand('SM');
    await settle(t);
    expect(find.text('Flange 1'), findsOneWidget);
    await t.tap(find.text('Flange 1'));
    await settle(t);
    await feature(t, 'Flange 1', 'Delete');
    expect(find.text('Flange 1'), findsNothing);
    await t.pageBack();
    await leave(t);
    final insert = c.selection.single as CadInsert;
    expect(insert.position.x, greaterThan(160));
    expect(partsOf(c.drawing).single.$2.sheetMetal!.flanges, isEmpty);

    // Another outline starts another part.
    c.select([c.entities.whereType<CadPolyline>().single]);
    c.runCommand('SM');
    await settle(t);
    await t.pageBack();
    await leave(t);
    expect(partsOf(c.drawing), hasLength(2));
    expect(partsOf(c.drawing).map((p) => p.$1.name), ['PART1', 'PART2']);
  });

  testWidgets('a part in the drawing is changed where it stands', (t) async {
    final c = await newDrawing(t, size: _phone);
    final part = PartSource.sheetMetal(
      SheetMetalPart(outline: rectangleLoop(0, 0, 100, 60), thickness: 2),
    );
    keepPart(c, part, label: 'Part');
    final first = c.selection.single as CadInsert;
    expect(first.position, CadVec3.zero);
    c.addEntities([
      const CadInsert(_props, block: 'PART1', position: CadVec3(0, 200)),
    ]);
    keepPart(c, part, label: 'Part'); // as it was: not a step
    expect(c.session.undoLabel, isNot('Part'));

    // Through a file and back.
    final d = readDxf(encodeDxf(c.drawing));
    expect(partIn(d, d.modelSpace)!.encode(), part.encode());
    expect(partIn(d, const []), isNull);

    c
      ..clearSelection()
      ..select([first]);
    c.runCommand('SM');
    await settle(t);
    final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    view.selected = view.edges[1];
    await settle(t);
    await t.tap(find.text('Add flange'));
    await settle(t);
    await t.pageBack();
    await leave(t);
    expect(c.entities.whereType<CadInsert>(), hasLength(2));
    final (block, now) = partsOf(c.drawing).single;
    expect(block.name, 'PART1');
    expect(now.id, part.id);
    expect(now.sheetMetal!.flanges, hasLength(1));

    // Undone in the drawing, so undone on the page as well.
    c.undo();
    expect(partsOf(c.drawing).single.$2.encode(), part.encode());
    c.clearSelection();
    c.runCommand('SM');
    await settle(t);
    expect(find.text('Flange 1'), findsNothing);
    await t.pageBack();
    await leave(t);

    // One that can't be made says why.
    c.session.redefine([
      CadBlock('PART1', source: part.copyWith(data: {}).encode()),
    ]);
    c.select([first]);
    c.runCommand('SM');
    await settle(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    expect(find.textContaining("can't be made"), findsOneWidget);
    // One of a kind that isn't edited here is no part to this page.
    c.session.redefine([
      CadBlock(
        'PART1',
        source: const PartSource(id: 'a', kind: 'view', data: {}).encode(),
      ),
    ]);
    c.select([first]);
    c.runCommand('SM');
    await settle(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    keepPart(
      c,
      const PartSource(id: 'b', kind: 'view', data: {}),
      label: 'Part',
    );
    expect(partsOf(c.drawing), hasLength(1));
    expect(keepsParts(c.drawing), isTrue);
    expect(keepsParts(CadDrawing(format: CadFormat.dgnV8)), isFalse);
  });

  test('a group is changed as one', () {
    SheetMetalModel group(List<SheetShape> shapes) => SheetMetalModel.of(
      SheetHistory([
        SheetStep(
          id: 0,
          shape: BaseShape(
            SheetMetalPart(outline: rectangleLoop(0, 0, 100, 60), thickness: 2),
          ),
        ),
        for (final (i, s) in shapes.indexed)
          SheetStep(id: i + 1, on: 0, group: 1, shape: s),
      ]),
    );
    final m = group([
      for (final edge in [0, 2])
        FlangeShape(SheetFlange(edge: edge, length: 20, angle: math.pi / 2)),
    ]);
    m.selectGroup(m.history.steps.last);
    SheetShape length(SheetShape s, double v) =>
        FlangeShape((s as FlangeShape).flange.withLength(v));
    m.updateGroup((s) => length(s, 35));
    expect([for (final f in m.part.flanges) f.length], [35, 35]);
    expect(m.wholeGroup, isTrue);
    // Too short for its bend: refused, and nothing is half done.
    m.updateGroup((s) => length(s, 1));
    expect(m.error, contains('too short'));
    m.updateGroup(
      (_) => throw SheetMetalException('A hole must be larger than zero'),
    );
    expect(m.error, contains('larger than zero'));
    expect([for (final f in m.part.flanges) f.length], [35, 35]);
    m.undo();
    expect([for (final f in m.part.flanges) f.length], [20, 20]);
  });

  testWidgets('flanges and round holes of one step', (t) async {
    final c = await newDrawing(t, size: _tall);
    final base = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
    );
    SheetStep step(int id, int group, SheetShape shape) =>
        SheetStep(id: id, on: 0, group: group, name: 'S$group', shape: shape);
    SheetFlange flange(int edge, double length) =>
        SheetFlange(edge: edge, length: length, angle: math.pi / 2);
    keepPart(
      c,
      PartSource.sheetHistory(
        SheetHistory([
          SheetStep(id: 0, shape: BaseShape(base)),
          step(1, 1, FlangeShape(flange(0, 20))),
          step(2, 1, FlangeShape(flange(2, 30))),
          step(3, 3, HoleShape(circleLoop(20, 30, 4))),
          step(4, 3, HoleShape(circleLoop(80, 30, 4))),
        ]),
      ),
      label: 'Part',
    );
    c.runCommand('SM');
    await settle(t);
    final m = t.widget<SheetMetalPage>(find.byType(SheetMetalPage)).model;
    Future<void> enter(String label, String value) async {
      final field = find.descendant(
        of: find.ancestor(
          of: find.text(label).first,
          matching: find.byType(Row),
        ),
        matching: find.byType(TextField),
      );
      await t.enterText(field.first, value);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
    }

    await t.tap(find.text('S1 ×2'));
    await settle(t);
    await enter('Angle', '60');
    await enter('Radius', '4');
    expect(m.error, isNull);
    for (final f in m.part.flanges) {
      expect(f.angle, closeTo(math.pi / 3, 1e-9));
      expect(f.radius, 4);
    }
    // They have lengths of their own.
    expect([for (final f in m.part.flanges) f.length], [20, 30]);

    await t.tap(find.text('S3 ×2'));
    await settle(t);
    await enter('Diameter', '6');
    expect([for (final h in m.part.holes) HoleSize.of(h).width], [6, 6]);
  });

  testWidgets("another program's steps are changed one by one", (t) async {
    final c = await newDrawing(t, size: _phone);
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      holes: [rectangleLoop(20, 20, 10, 10), rectangleLoop(60, 20, 10, 10)],
      flanges: const [SheetFlange(edge: 1, length: 20, angle: math.pi / 2)],
    );
    CadLine side(double x) =>
        CadLine(_props, start: CadVec3(x, 20, 2), end: CadVec3(x + 10, 20, 2));
    final solid = CadBlock(
      '*U1',
      readSurfaces: () => surfacesLike(part, Frame3.world),
      readHistory: () => [
        const CadFeature(name: 'Sheet metal', kind: CadFeatureKind.sheet),
        CadFeature(
          name: 'Cutout (7)',
          kind: CadFeatureKind.cutout,
          edges: [side(20), side(60)],
        ),
        const CadFeature(
          name: 'Bend by edge (2)',
          kind: CadFeatureKind.bend,
          sizes: [CadFeatureSize('Radius', 2, expression: 't')],
        ),
        const CadFeature(name: 'Fillet', kind: CadFeatureKind.fillet),
      ],
    );
    const insert = CadInsert(_props, block: '*U1', position: CadVec3(5, 6, 7));
    c.session.redefine([solid]);
    c.addEntities([insert]);
    c.select([insert]);
    c.runCommand('SM');
    await settle(t);
    final tops = [
      for (final name in [
        'Sheet metal',
        'Cutout (7) ×2',
        'Bend by edge (2)',
        'Fillet',
      ])
        t.getTopLeft(find.text(name).last).dy,
    ];
    expect(tops, [...tops]..sort());

    // Both holes at once, as nanoCAD does, and one step to undo.
    await t.tap(find.text('Cutout (7) ×2'));
    await settle(t);
    final m = t.widget<SheetMetalPage>(find.byType(SheetMetalPage)).model;
    await t.enterText(
      find
          .descendant(
            of: find.ancestor(
              of: find.text('Width'),
              matching: find.byType(Row),
            ),
            matching: find.byType(TextField),
          )
          .first,
      '12',
    );
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(
      [for (final h in m.part.holes) HoleSize.of(h).width],
      [closeTo(12, 1e-9), closeTo(12, 1e-9)],
    );
    m.undo();
    await settle(t);
    expect(HoleSize.of(m.part.holes.last).width, closeTo(10, 1e-9));

    await feature(t, 'Cutout (7)', 'Suppress');
    await t.pageBack();
    await leave(t);
    final made = partsOf(c.drawing).single.$2;
    expect(made.sheetMetal!.holes, isEmpty);
    expect(made.sheetMetal!.flanges, hasLength(1));
    // It is all still there when the part is opened again.
    c.runCommand('SM');
    await settle(t);
    await feature(t, 'Cutout (7)', 'Unsuppress');
    await t.pageBack();
    await leave(t);
    final again = partsOf(c.drawing).single.$2;
    expect(again.sheetMetal!.holes, hasLength(2));
    expect(
      [for (final s in again.sheetHistory!.steps) s.name],
      ['Sheet metal', 'Cutout (7)', 'Cutout (7)', 'Bend by edge (2)', 'Fillet'],
    );
  });

  testWidgets("another program's solid is changed where it stands", (t) async {
    final c = await newDrawing(t, size: _phone);
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      flanges: const [SheetFlange(edge: 1, length: 20, angle: math.pi / 2)],
    );
    // Standing up and away from the block's origin.
    final at = frameAt(
      const CadVec3(1000, 500, 30),
      const CadVec3(0, -1, 0),
      const CadVec3(1, 0, 0),
    );
    final solid = CadBlock(
      '*U1',
      entities: [line(0, 0, 1, 0, 'STEEL')],
      readSurfaces: () => surfacesLike(part, at),
    );
    final lump = CadBlock(
      '*U2',
      readSurfaces: () => [
        const CadSurface(
          _props,
          points: [CadVec3.zero, CadVec3(1, 0), CadVec3(0, 1)],
          faces: [
            [0, 1, 2],
          ],
        ),
      ],
    );
    const layer = CadEntityProps(layer: 'BRACKETS');
    const insert = CadInsert(
      layer,
      block: '*U1',
      position: CadVec3(5, 6, 7),
      rotation: 1,
    );
    const other = CadInsert(_props, block: '*U2', position: CadVec3.zero);
    c.session.redefine([solid, lump]);
    c.addEntities([insert, other]);

    // What isn't sheet metal says why.
    c.select([other]);
    c.runCommand('SM');
    await settle(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    expect(find.textContaining('gaps between its faces'), findsOneWidget);

    // Looking at it changes nothing.
    c.addEntities([line(0, 0, 1, 0)]);
    final before = c.session.undoLabel;
    c.select([insert]);
    c.runCommand('SM');
    await settle(t);
    expect(find.text('Flange 1'), findsOneWidget);
    await t.pageBack();
    await leave(t);
    expect(c.session.undoLabel, before);
    expect(c.selection, [insert]);
    expect(c.drawing.block('*U1'), same(solid));

    Future<void> removeFlange() async {
      await feature(t, 'Flange 1', 'Delete');
      await t.pageBack();
      await leave(t);
    }

    c.runCommand('SM');
    await settle(t);
    await removeFlange();
    final now = c.drawing.block('*U1')!;
    expect(c.entities.whereType<CadInsert>(), [insert, other]);
    expect(now.hasSurfaces, isFalse);
    expect(now.entities, everyElement(isA<CadFace>()));
    expect(now.entities.first.props.layer, 'STEEL');
    final made = partsOf(c.drawing).single.$2;
    expect(made.sheetMetal!.flanges, isEmpty);
    // The plate is where the solid's was.
    final edges = CadBounds();
    for (final f in now.entities.cast<CadFace>()) {
      for (final p in f.corners) {
        edges.add(p.y, p.z);
      }
    }
    expect(edges.minX, closeTo(498, 0.01));
    expect(edges.maxX, closeTo(500, 0.01));
    expect(edges.height, closeTo(60, 0.01));

    // One step to undo, after which the page has the solid's shape again.
    c.undo();
    expect(c.session.undoLabel, before);
    expect(c.drawing.block('*U1'), same(solid));
    c.clearSelection();
    c.runCommand('SM');
    await settle(t);
    await removeFlange();
    expect(c.drawing.block('*U1')!.source, isNotNull);
    expect(partsOf(c.drawing), hasLength(1));
  });

  testWidgets('says when it cut the walls of a solid square', (t) async {
    final c = await newDrawing(t, size: const Size(1400, 2400));
    c.session.redefine([CadBlock('*U1', readSurfaces: slantedTray)]);
    const insert = CadInsert(_props, block: '*U1', position: CadVec3.zero);
    c.addEntities([insert]);
    c.select([insert]);
    c.runCommand('SM');
    await settle(t);
    expect(find.text('Flange 4'), findsOneWidget);
    expect(find.textContaining('they are cut square'), findsOneWidget);
  });

  testWidgets('stretches a flange with a shape of its own', (t) async {
    final m = _model()
      ..change(
        (p) => p.addFlange(
          SheetFlange(
            edge: 1,
            length: 30,
            measure: FlangeLength.tangent,
            outline: [
              const CadPolylineVertex(0, 0),
              const CadPolylineVertex(100, 0),
              const CadPolylineVertex(100, 20),
              const CadPolylineVertex(90, 30),
              const CadPolylineVertex(0, 30),
            ],
          ),
        ),
      )
      ..selected = const [0];
    setWindow(t, const Size(1280, 1800));
    await t.pumpWidget(
      MaterialApp(
        home: SheetMetalPage(
          model: m,
          name: 'part',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    expect(find.text('Start miter'), findsNothing);
    expect(find.text('Length from'), findsNothing);
    final row = find.ancestor(
      of: find.text('Length').first,
      matching: find.byType(Row),
    );
    await t.enterText(
      find.descendant(of: row, matching: find.byType(TextField)).first,
      '45',
    );
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(m.part.flanges.single.length, 45);
    expect(m.part.outlineAt(const [0])[2].y, 35);
  });

  testWidgets('closes corners between flanges', (t) async {
    setWindow(t, const Size(1280, 1400));
    final m = _model();
    for (var i = 0; i < 3; i++) {
      m.addFlange(const [], i);
    }
    m.selected = const [1];
    await t.pumpWidget(
      MaterialApp(
        home: SheetMetalPage(
          model: m,
          name: 'tray',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    expect(find.text('Start corner'), findsOneWidget);
    expect(find.text('End corner'), findsOneWidget);
    expect(find.text('Start miter'), findsOneWidget);
    await t.tap(find.text('Close corners'));
    await settle(t);
    expect(t.widget<SheetToolbar>(find.byType(SheetToolbar)).disabled, {
      SheetTool.corners,
    });
    expect(find.text('Start miter'), findsNothing);
    expect(find.text('Gap'), findsNWidgets(2));
    expect(m.part.corners.map((c) => c.joint.style), [
      CornerStyle.meet,
      CornerStyle.meet,
    ]);

    // The flange is the second at its start and the first at its end.
    Future<void> choose(int i, String to) async {
      await t.tap(find.text('Edges meet').at(i));
      await settle(t);
      await t.tap(find.text(to).last);
      await settle(t);
    }

    await choose(0, 'Covers the other');
    expect(m.part.corners.first.joint.style, CornerStyle.secondOver);
    await choose(0, 'Covers the other');
    expect(m.part.corners.last.joint.style, CornerStyle.firstOver);
    expect(m.part.corners.last.joint.gap, 0.2);
    await t.enterText(
      find
          .descendant(
            of: find.ancestor(
              of: find.text('Gap').last,
              matching: find.byType(Row),
            ),
            matching: find.byType(TextField),
          )
          .first,
      '0.5',
    );
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(m.part.corners.last.joint.gap, 0.5);
    m.undo();
    m.undo();
    m.undo();
    m.undo();
    await settle(t);
    expect(find.text('Close corners'), findsOneWidget);
  });

  testWidgets('warns about what the flat pattern gets wrong', (t) async {
    setWindow(t, const Size(1280, 1800));
    // An L whose two inner edges both get a flange, a hole beside one of
    // the bends and another over the rim.
    final m = SheetMetalModel.fromEntities([
      CadPolyline(
        _props,
        closed: true,
        vertices: [
          for (final (x, y) in [
            (0.0, 0.0),
            (200.0, 0.0),
            (200.0, 100.0),
            (100.0, 100.0),
            (100.0, 200.0),
            (0.0, 200.0),
          ])
            CadPolylineVertex(x, y),
        ],
      ),
      const CadCircle(_props, center: CadVec3(150, 94), radius: 5),
    ], CadUnits.millimeters)!;
    m.addFlange(const [], 2);
    m.updateSelected((f) => f.copyWith(length: 60));
    m.addFlange(const [], 3);
    m.updateSelected((f) => f.copyWith(length: 60));
    m.change((p) => p.copyWith(holes: [...p.holes, circleLoop(0, 50, 5)]));
    await t.pumpWidget(
      MaterialApp(
        home: SheetMetalPage(
          model: m,
          name: 'l',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    expect(find.textContaining('Flanges overlap'), findsOneWidget);
    expect(find.text('A hole reaches past the edge.'), findsOneWidget);
    expect(find.textContaining('enough to a bend'), findsOneWidget);
  });

  testWidgets('an empty drawing gets the flat pattern at its origin', (
    t,
  ) async {
    final c = await newDrawing(t, size: _phone);
    c.addEntities([_plate(x: 50)], select: true);
    c.runCommand('SM');
    await settle(t);
    c.eraseSelection();
    c.session.change(c.entities, remove: [...c.entities]);
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Place flat pattern in drawing'));
    await leave(t);
    final placed = c.selection.single as CadPolyline;
    expect(placed.vertices.first.x, closeTo(0, 1e-9));
  });

  group('files', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('dartcad_part'));
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      dir.deleteSync(recursive: true);
    });

    Future<SheetMetalModel> page(
      WidgetTester t,
      SheetMetalModel m, {
      ValueChanged<SheetMetalModel>? onOpen,
    }) async {
      setWindow(t, const Size(1280, 800));
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => NoticeScope(child: child!),
          home: SheetMetalPage(
            model: m,
            name: 'bracket',
            onOpen: onOpen ?? (_) {},
            onPlace: (_) {},
            onDraw: (_, _) {},
          ),
        ),
      );
      await settle(t);
      return m;
    }

    Future<void> menu(WidgetTester t, String item) async {
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text(item));
      await drain(t);
    }

    testWidgets('lasercut files from the parts in a drawing', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final names = <String>[];
      var cancel = false;
      mock(_fileSelector, (call) {
        final name = (call.arguments as Map)['suggestedName'] as String;
        names.add(name);
        return cancel ? null : '${dir.path}/$name';
      });
      final c = await newDrawing(t);
      c.runCommand('LASERCUT');
      await settle(t);
      expect(find.textContaining('no sheet metal part'), findsOneWidget);

      SheetMetalPart plate(double thickness, {List<Loop> holes = const []}) =>
          SheetMetalPart(
            outline: rectangleLoop(0, 0, 100, 60),
            thickness: thickness,
            holes: holes,
          );
      for (final part in [
        plate(2),
        plate(2, holes: [circleLoop(99, 30, 5)]),
        plate(1.6),
      ]) {
        c.clearSelection();
        keepPart(c, PartSource.sheetMetal(part), label: 'Part');
      }
      c
        ..clearSelection()
        ..addEntities([
          const CadInsert(_props, block: 'PART3', position: CadVec3(0, 500)),
          const CadInsert(
            _props,
            block: 'PART1',
            position: CadVec3(0, 900),
            scale: CadVec3(1, 2, 1),
          ),
        ])
        ..clearSelection();
      Future<void> save() async {
        await t.tap(find.text('Save'));
        await drain(t);
      }

      int outlines(String name) =>
          readDxf(File('${dir.path}/$name').readAsBytesSync()).modelSpace
              .whereType<CadLine>()
              .length;

      c.runCommand('LC');
      await settle(t);
      expect(find.textContaining('1 solid is left out'), findsOneWidget);
      expect(find.textContaining('A hole reaches past'), findsOneWidget);
      final material = find.widgetWithText(TextFormField, 'Material, 2mm');
      await t.enterText(material, 'Stainless Steel');
      final quantity = find.widgetWithText(TextFormField, 'Quantity');
      expect(quantity, findsNWidgets(3));
      await t.enterText(quantity.at(0), '3');
      await t.enterText(quantity.at(1), '');
      await settle(t);
      await save();
      expect(names, hasLength(2));
      expect(names[0], endsWith('_Lasercut-2mm Stainless Steel.dxf'));
      expect(names[1], endsWith('_Lasercut-1.6mm.dxf'));
      expect(outlines(names[0]), 12);
      expect(outlines(names[1]), 8);

      // Only what is selected, with the material typed last.
      names.clear();
      cancel = true;
      c
        ..select([
          c.entities.whereType<CadInsert>().firstWhere(
            (e) => e.block == 'PART1',
          ),
        ])
        ..runCommand('LC');
      await settle(t);
      expect(quantity, findsOneWidget);
      await save();
      expect(names.single, endsWith('-2mm Stainless Steel.dxf'));
      c.runCommand('LC');
      await settle(t);
      await t.enterText(quantity, '0');
      await settle(t);
      await save(); // nothing to save
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(names, hasLength(1));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('save, export and open on desktop', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      String? target;
      mock(_fileSelector, (call) => target);
      final m = await page(t, _model());
      m.addFlange(const [], 1);
      await settle(t);

      await menu(t, 'Save to a part file…'); // cancelled
      expect(m.dirty, isTrue);
      target = '${dir.path}/bracket';
      await menu(t, 'Save to a part file…');
      await waitUntil(t, () => !m.dirty);
      expect(find.textContaining('bracket.dcpart'), findsOneWidget);
      await menu(t, 'Export folded part (STL)…');
      final file = File('${dir.path}/bracket.stl');
      await waitUntil(t, () => file.existsSync() && file.lengthSync() > 0);
      final stl = file.readAsBytesSync();
      expect(stl.length, greaterThan(84));
      target = '${dir.path}/flat.dxf';
      await menu(t, 'Make lasercut file…');
      await settle(t);
      await t.tap(find.text('Save'));
      await drain(t);
      final flat = readDxf(File(target).readAsBytesSync());
      expect(flat.modelSpace.map((e) => e.props.layer).toSet(), {'0', 'BENDS'});

      target = '${dir.path}/missing/x';
      await menu(t, 'Save to a part file…');
      expect(find.textContaining('Could not save'), findsOneWidget);

      // Opening: refused files, then the saved part.
      SheetMetalModel? opened;
      await page(t, m, onOpen: (n) => opened = n);
      m.addFlange(const [], 2);
      await settle(t);
      Object? pick = <String>['${dir.path}/flat.dxf'];
      mock(_fileSelector, (call) => pick);
      await menu(t, 'Open part…');
      await t.tap(find.text('Cancel'));
      await drain(t);
      expect(opened, isNull);
      Future<void> open() async {
        await menu(t, 'Open part…');
        if (find.text('Discard').evaluate().isNotEmpty) {
          await t.tap(find.text('Discard'));
        }
        await drain(t);
      }

      await open();
      expect(opened, isNull);
      expect(find.textContaining('flat.dxf'), findsOneWidget);
      pick = null;
      await open();
      expect(opened, isNull);
      pick = <String>['${dir.path}/bracket.dcpart'];
      await open();
      expect(opened!.flanges, hasLength(1));
      expect(find.text('Flange 2'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('shares on phones', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      var reply = '';
      mock(_share, (call) => reply);
      mock(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) => dir.path,
      );
      final m = await page(t, _model());
      m.addFlange(const [], 1);
      await settle(t);
      await menu(t, 'Save to a part file…');
      expect(m.dirty, isTrue);
      reply = 'com.example.mail';
      await menu(t, 'Save to a part file…');
      expect(m.dirty, isFalse);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  for (final (locale, size) in [
    for (final l in appSupportedLocales) ...[
      (l, const Size(390, 844)),
      (l, const Size(760, 900)),
    ],
  ]) {
    testWidgets('$locale at ${size.width} lays out', (t) async {
      setWindow(t, size);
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
      c.addEntities([_plate()], select: true);
      c.runCommand('SM');
      await settle(t);
      if (size.width >= 720) {
        // Beside the drawing.
        expect(find.text(l.partEditing('PART1')), findsOneWidget);
        final m = t.widget<SheetMetalPanel>(find.byType(SheetMetalPanel)).m
          ..addJog(const [], 1);
        await settle(t);
        m.addLouvre();
        await settle(t);
        m.addHole(round: true);
        await settle(t);
        return;
      }
      final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
      view.selected = view.edges[1];
      await settle(t);
      await t.tap(find.text(l.sheetAddJog));
      await settle(t);
      await t.dragUntilVisible(
        find.text(l.sheetAddLouvre),
        find.byType(ListView),
        const Offset(0, -100),
      );
      await t.ensureVisible(find.text(l.sheetAddLouvre));
      await t.pump();
      await t.tap(find.text(l.sheetAddLouvre));
      await settle(t);
      await t.dragUntilVisible(
        find.text(l.sheetBendTable),
        find.byType(ListView),
        const Offset(0, -200),
      );
      await t.tap(find.byTooltip(l.fileMenu).last);
      await settle(t);
      expect(find.text(l.sheetExportStl), findsOneWidget);
    });
  }
}
