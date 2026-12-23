// Pasting: objects follow the pointer until a click places them, in the plan
// and turned in space, and 3D parts stay parts.
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

SolidFeature _box(double x, double y, double z) => SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: x, SolidSize.width: y, SolidSize.height: z},
);

final _part = PartSource.solids([_box(100, 50, 20)]);

/// A part 200 up, and a shelf 80 up beside it.
CadDrawing _drawing() => CadDrawing(
  layers: {'0': const CadLayer('0')},
  blocks: {'PART1': _part.block('PART1')!},
  modelSpace: [
    const CadInsert(_p, block: 'PART1', position: CadVec3(0, 0, 200)),
    const CadFace(
      _p,
      corners: [
        CadVec3(300, 0, 80),
        CadVec3(500, 0, 80),
        CadVec3(500, 200, 80),
        CadVec3(300, 200, 80),
      ],
    ),
  ],
);

late CadSceneController scene;
CadViewController get c => scene.drawing;
CadInsert get pasted => c.selection.single as CadInsert;

final _boundary = GlobalKey();

Future<void> _show(WidgetTester t, {bool turned = true}) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() async {
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: RepaintBoundary(
              key: _boundary,
              child: Stack(
                children: [
                  if (turned) CadSceneView(controller: scene, autofocus: false),
                  CadView(controller: c, turnable: true),
                ],
              ),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    await t.pump(const Duration(milliseconds: 200));
  }
  if (turned) c.lens = scene;
}

Future<void> _start(WidgetTester t, {bool turned = true}) async {
  scene = CadSceneController(CadViewController(_drawing()));
  addTearDown(() {
    scene.dispose();
    c.dispose();
  });
  await _show(t, turned: turned);
  if (turned) {
    scene.fit(CadSceneController.southWest);
    c.zoomBy(0.5);
    await _show(t);
  } else {
    c.zoomExtents();
    c.zoomBy(0.5);
    await t.pump();
  }
}

/// The pixel of what is on the screen at [at].
Future<Color> _pixel(WidgetTester t, Offset at) async {
  late Color color;
  await t.runAsync(() async {
    final box =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await box.toImage();
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final i = (at.dy.round() * image.width + at.dx.round()) * 4;
    color = Color.fromARGB(
      255,
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    );
    image.dispose();
  });
  return color;
}

Future<TestPointer> _move(WidgetTester t, Offset to) async {
  final mouse = TestPointer(9, PointerDeviceKind.mouse);
  await t.sendEventToBinding(mouse.hover(to));
  // The picture of what follows it is made in the background.
  for (var i = 0; i < 6; i++) {
    await t.pump();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
  }
  await t.pump();
  return mouse;
}

void main() {
  testWidgets('in the plan it follows the pointer until a click', (t) async {
    await _start(t, turned: false);
    c.select([c.entities.first]);
    c.runCommand('COPYCLIP');
    expect(c.command, isNull);
    final at = c.toScreen(const Offset(-200, 100));
    final inside = c.toScreen(const Offset(-200, 125));
    final before = await _pixel(t, inside);
    await _move(t, at);
    c.runCommand('PASTECLIP');
    await t.pump();
    expect(c.entities, hasLength(2), reason: 'only shown');
    expect(await _pixel(t, inside), isNot(before));
    // Zooming records it again.
    c.zoomBy(0.7);
    await t.pump();
    await t.tapAt(c.toScreen(const Offset(-200, 100)));
    await t.pump();
    expect(c.command, isNull);
    expect(pasted.position.x, closeTo(-200, 1));
    expect(pasted.position.y, closeTo(100, 1));
    expect(pasted.position.z, 200, reason: 'as high as it was');
    c.undo();
    expect(c.entities, hasLength(2));
  });

  testWidgets('turned in space it is seen as a part', (t) async {
    await _start(t);
    c.select([c.entities.first]);
    c.runCommand('COPYCLIP');
    c.clearSelection();
    c.osnapOn = false;
    // Over nothing it stays at its height, with its corner at the pointer.
    final spot = scene.project(const CadVec3(-150, -100, 200));
    final top = scene.project(const CadVec3(-100, -75, 220));
    await _move(t, spot);
    final before = await _pixel(t, top);
    c.runCommand('PASTECLIP');
    await _move(t, spot);
    final face = await _pixel(t, top);
    expect(face, isNot(before));
    expect(face.r, greaterThan(0.4), reason: 'a shaded face, not an outline');
    // The same picture serves all along the way, and another style another.
    await _move(t, spot + const Offset(20, 0));
    expect(await _pixel(t, top + const Offset(20, 0)), face);
    scene.style = CadViewStyle.wireframe;
    await _show(t);
    await _move(t, spot);
    expect(await _pixel(t, top + const Offset(3, 2)), before);
    await t.tapAt(spot);
    await t.pump();
    expect(pasted.position.x, closeTo(-150, 2));
    expect(pasted.position.y, closeTo(-100, 2));
    expect(pasted.position.z, 200);
  });

  testWidgets('in perspective, and when larger than the view', (t) async {
    await _start(t);
    c.select([c.entities.first]);
    c.runCommand('COPYCLIP');
    c.osnapOn = false;
    scene.perspective = true;
    await _show(t);
    c.runCommand('PASTECLIP');
    final spot = scene.project(const CadVec3(-150, -100, 200));
    final top = scene.project(const CadVec3(-100, -75, 220));
    final before = await _pixel(t, top);
    await _move(t, spot);
    expect(await _pixel(t, top), isNot(before));
    scene.perspective = false;
    c.zoomBy(40);
    await _show(t);
    final middle = t.getCenter(find.byType(CadView));
    final empty = await _pixel(t, middle);
    await _move(t, middle - const Offset(0, -100));
    expect(await _pixel(t, middle), isNot(empty));
    c.cancel();
    await t.pump();
    expect(c.entities, hasLength(2));
  });

  testWidgets('it goes on top of what is under the pointer', (t) async {
    await _start(t);
    c.select([c.entities.first]);
    c.runCommand('COPYCLIP');
    c.runCommand('PASTECLIP');
    final shelf = scene.project(const CadVec3(400, 100, 80));
    await _move(t, shelf);
    await t.tapAt(shelf);
    await t.pump();
    expect(pasted.position.z, closeTo(80, 1e-6));
    expect(pasted.position.x, closeTo(400, 2));
  });

  testWidgets('by a base point, with a corner on a corner', (t) async {
    await _start(t);
    final corner = scene.project(const CadVec3(0, 0, 200));
    await t.tapAt(corner + const Offset(0, -8));
    await t.pump();
    c.select([c.entities.first]);
    c.runCommand('COPYBASE');
    expect(c.command!.prompt, 'Specify base point');
    final top = scene.project(const CadVec3(100, 0, 220));
    await _move(t, top);
    await t.tapAt(top);
    await t.pump();
    expect(c.command, isNull);
    final base = c.clipboard.value!.base!;
    expect((base - const CadVec3(100, 0, 220)).length, lessThan(1e-6));
    c.runCommand('PASTECLIP');
    final to = scene.project(const CadVec3(300, 0, 80));
    await _move(t, to);
    await t.tapAt(to);
    await t.pump();
    expect(
      (pasted.position - const CadVec3(200, 0, 60)).length,
      lessThan(1e-6),
    );
  });

  group('typed', () {
    late CadViewController c;
    setUp(() {
      c = CadViewController(_drawing());
      c.select([c.entities.first]);
      c.runCommand('COPYCLIP');
    });
    tearDown(() => c.dispose());
    CadInsert last() => c.selection.single as CadInsert;

    test('coordinates, with or without a height', () {
      c.runCommand('PASTECLIP');
      c.commandInput('10,20');
      expect(last().position, const CadVec3(10, 20, 200));
      c.runCommand('PASTECLIP');
      c.commandInput('10,20,-30');
      expect(last().position, const CadVec3(10, 20, -30));
      expect(c.height, 0);
    });

    test('a turn about its corner', () {
      c.runCommand('PASTECLIP');
      expect(c.command!.keywords, ['Rotate', 'Original']);
      c.commandInput('r');
      expect(c.command!.keywords, isEmpty);
      c.command!.point(Offset.zero);
      c.commandInput('');
      c.commandInput('45x');
      expect(c.commandInput('5'), isFalse, reason: 'no turn asked for');
      c.commandInput('r');
      c.commandInput('90');
      c.commandInput('10,20');
      expect(last().rotation, closeTo(1.5708, 1e-4));
      expect(last().position.x, closeTo(10, 1e-9));
      c.runCommand('PASTECLIP');
      c.enter();
      expect(c.command, isNull);
    });

    test('at its original place', () {
      c.runCommand('PASTEORIG');
      expect(last().position, const CadVec3(0, 0, 200));
      c.runCommand('PASTECLIP');
      c.commandInput('o');
      expect(last().position, const CadVec3(0, 0, 200));
      expect(c.entities, hasLength(4));
    });

    test('a pasted part is changed on its own', () {
      c.runCommand('PASTEORIG');
      expect(last().block, 'PART2');
      final own = PartSource.decode(c.drawing.block('PART2')!.source)!;
      expect(own.id, isNot(_part.id));
      expect(own.data, PartSource.decode(_part.encode())!.data);
      final change = changePart(
        c.drawing,
        own.copyWith(data: PartSource.solids([_box(10, 10, 10)]).data),
      );
      expect([for (final b in change.blocks) b.name], ['PART2']);
    });

    test('cut and pasted it is the same part', () {
      c.runCommand('CUTCLIP');
      expect(c.entities, hasLength(1));
      expect(c.undoLabel, 'Cut');
      c.runCommand('PASTEORIG');
      expect(last().block, 'PART1');
    });

    test('into another drawing, with its design', () {
      final other = CadViewController(CadDrawing())..clipboard = c.clipboard;
      addTearDown(other.dispose);
      other.runCommand('PASTECLIP');
      other.commandInput('0,0');
      final e = other.entities.single as CadInsert;
      expect(e.position.z, 200);
      expect(other.drawing.block(e.block)!.source, _part.encode());
    });

    test('nothing copied says so', () {
      final other = CadViewController(CadDrawing());
      addTearDown(other.dispose);
      other.runCommand('PASTECLIP');
      expect(other.command, isNull);
      expect(other.history.last, 'Nothing has been copied');
    });
  });
}
