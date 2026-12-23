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
import 'package:dartcad/src/parts.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/sheet_metal_model.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:dartcad/src/sketch_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');
const _share = MethodChannel('dev.fluttercommunity.plus/share');
const _props = CadEntityProps();

CadPolyline _plate({double x = 0, double y = 0}) =>
    CadPolyline(_props, closed: true, vertices: rectangleLoop(x, y, 160, 100));

SheetMetalModel _model() =>
    SheetMetalModel.fromEntities([_plate()], CadUnits.millimeters)!;

/// The faces of [part] as another program's solid has them, flat or round
/// ones by themselves, moved to [at].
List<CadSurface> _solid(SheetMetalPart part, Frame3 at) {
  final mesh = part.mesh(tolerance: 0.05);
  final faces = <Object, List<List<int>>>{};
  final last = <int, CadVec3>{};
  for (var i = 0; i < mesh.triangleCount; i++) {
    final t = mesh.triangles.sublist(i * 3, i * 3 + 3);
    final [a, b, c] = [for (final k in t) mesh.points[k]];
    final n = (b - a).cross(c - a).normalized();
    final face = mesh.faces[i];
    // The walls round a flat piece are one face there.
    final turns = (last[face] ?? n).dot(n) < 0.5;
    final key = turns || faces[(face, null)] == null && last[face] != null
        ? (face, '${n.x.round()} ${n.y.round()} ${n.z.round()}')
        : (face, null);
    (faces[key] ??= []).add(t);
    last[face] ??= n;
  }
  final points = [for (final p in mesh.points) at.movePoint(p)];
  return [
    for (final f in faces.values) CadSurface(_props, points: points, faces: f),
  ];
}

/// A page takes longer to slide away than [settle] waits.
Future<void> leave(WidgetTester t) async {
  await settle(t);
  await settle(t);
}

void main() {
  void mock(MethodChannel ch, Object? Function(MethodCall) reply) {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(ch, (call) async => reply(call));
    addTearDown(() => m.setMockMethodCallHandler(ch, null));
  }

  group('model', () {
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
      final saved = m.part;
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
      expect(m.selectedHole, isNull);
      m.updateHole(x: 1);
      m.deleteHole();
      expect(m.part.flangeAt([0]).holes, hasLength(1));
      m.selected = const [0];
      m.selectedHole = 0;
      m.deleteHole();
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
      m.deleteForm();
      m.deleteForm();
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
      await t.tap(find.byTooltip('Delete'));
      await settle(t);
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

  testWidgets('a part drawn from nothing', (t) async {
    final c = await newDrawing(t);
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
    expect(find.text('80.00 × 50.00'), findsOneWidget);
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
    expect(find.text('30.00 × 20.00'), findsOneWidget);
  });

  testWidgets('from outline to flat pattern in the drawing', (t) async {
    final c = await newDrawing(t, size: const Size(1400, 2400));
    // With nothing selected it is drawn first; leaving that makes nothing.
    c.runCommand('SM');
    await leave(t);
    expect(find.byType(SketchPage), findsOneWidget);
    await t.pageBack();
    await leave(t);
    expect(find.byType(SketchPage), findsNothing);
    expect(find.byType(SheetMetalPage), findsNothing);
    c.addEntities([line(0, 0, 10, 0)], select: true);
    await t.tap(find.byTooltip('3D'));
    await settle(t);
    await t.tap(find.text('Sheet metal (SM)'));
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
    expect(find.text('160.00 × 100.00'), findsOneWidget);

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
    await t.tap(find.byTooltip('Delete hole'));
    await settle(t);
    expect(find.text('Hole 2'), findsNothing);
    await t.tap(find.text('Hole 1'));
    await settle(t);
    expect(find.text('Diameter'), findsOneWidget);
    await t.ensureVisible(find.text('Base'));
    await t.tap(find.text('Base'));
    await settle(t);
    expect(find.text('Hole 1'), findsNothing);
    await t.tap(find.text('Flange 1'));
    await settle(t);
    // Picking an edge that has a flange selects the flange.
    await t.tap(find.byTooltip('Undo'));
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
      ..undo() // the part, which came after it
      ..undo();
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
    await t.tap(find.byTooltip('Delete flange'));
    await settle(t);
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
    final c = await newDrawing(t, size: const Size(1400, 2400));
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

  testWidgets("another program's solid is changed where it stands", (t) async {
    final c = await newDrawing(t, size: const Size(1400, 2400));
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
      readSurfaces: () => _solid(part, at),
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
      await t.tap(find.text('Flange 1'));
      await settle(t);
      await t.tap(find.byTooltip('Delete flange'));
      await settle(t);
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
    expect(find.text('Close corners'), findsNothing);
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
    final c = await newDrawing(t);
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

      await menu(t, 'Save part…'); // cancelled
      expect(m.dirty, isTrue);
      target = '${dir.path}/bracket';
      await menu(t, 'Save part…');
      expect(m.dirty, isFalse);
      expect(find.textContaining('bracket.dcpart'), findsOneWidget);
      await menu(t, 'Export folded part (STL)…');
      final stl = File('${dir.path}/bracket.stl').readAsBytesSync();
      expect(stl.length, greaterThan(84));
      target = '${dir.path}/flat.dxf';
      await menu(t, 'Make lasercut file…');
      await settle(t);
      await t.tap(find.text('Save'));
      await drain(t);
      final flat = readDxf(File(target).readAsBytesSync());
      expect(flat.modelSpace.map((e) => e.props.layer).toSet(), {'0', 'BENDS'});

      target = '${dir.path}/missing/x';
      await menu(t, 'Save part…');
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
      await menu(t, 'Save part…');
      expect(m.dirty, isTrue);
      reply = 'com.example.mail';
      await menu(t, 'Save part…');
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
