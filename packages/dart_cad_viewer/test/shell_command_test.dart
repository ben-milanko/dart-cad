// SHELL: typed, clicked in the plan, and clicked in the 3D view.
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

const _box = SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: 40, SolidSize.width: 30, SolidSize.height: 20},
);

CadDrawing _drawing({bool twice = false}) => CadDrawing(
  layers: const {'0': CadLayer('0')},
  units: CadUnits.millimeters,
  blocks: {
    'A': PartSource.solids(const [_box]).block('A')!,
    'S': PartSource.sheetMetal(
      SheetMetalPart(outline: rectangleLoop(0, 0, 50, 50), thickness: 2),
    ).block('S')!,
    'C': PartSource.solids(const [
      SolidFeature(
        kind: SolidKind.cylinder,
        sizes: {SolidSize.radius: 10, SolidSize.height: 20},
      ),
    ]).block('C')!,
    'X': CadBlock(
      'X',
      fromXref: true,
      entities: PartSource.solids(const [_box]).block('X')!.entities,
      source: PartSource.solids(const [_box]).encode(),
    ),
  },
  modelSpace: [
    const CadInsert(_p, block: 'A', position: CadVec3(10, 0)),
    if (twice) const CadInsert(_p, block: 'A', position: CadVec3(10, 100)),
    const CadInsert(_p, block: 'S', position: CadVec3(100, 0)),
    const CadInsert(_p, block: 'C', position: CadVec3(200, 0)),
    const CadInsert(_p, block: 'X', position: CadVec3(300, 0)),
  ],
);

CadViewController _ctl({bool twice = false}) =>
    CadViewController(_drawing(twice: twice))
      ..attachViewport(const Size(800, 600))
      ..osnapOn = false
      ..polarOn = false;

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

SolidFeature _solid(CadViewController c, [int i = 0]) => PartSource.decode(
  c.drawing.block((c.entities[i] as CadInsert).block)!.source,
)!.solids!.single;

void main() {
  test('is typed: a point of each face, and the walls', () {
    final c = _ctl();
    _type(c, ['SHELL']);
    expect(c.command!.prompt, 'Click the faces of a solid to leave open');
    expect(c.command!.keywords, isEmpty);
    expect(c.commandInput('3'), isFalse);
    _type(c, ['30,15']);
    expect(c.command!.prompt, endsWith('<2.000 mm>'));
    _type(c, ['50,15,10', '3']);
    expect(c.command, isNull);
    // Open at the top and at one end.
    expect(_solid(c).volume, closeTo(24000 - 37 * 24 * 17, 1));
    expect(_solid(c).kind, SolidKind.shell);
    expect(_solid(c).edges, hasLength(2));
    expect(c.undoLabel, 'Hollow out');
    c.undo();
    expect(_solid(c).volume, closeTo(24000, 1e-6));
    // The same walls again with Enter, and a face given twice is closed.
    _type(c, ['HOLLOW', '30,15', '30,15', '30,15,0', '']);
    expect(_solid(c).volume, closeTo(24000 - 34 * 24 * 17, 1));
    expect(_solid(c).edges.single.middle.z, closeTo(0, 1e-9));
    c.undo();
    _type(c, ['SHELL', '30,15', 'C', '-1']);
    expect(_solid(c).volume, closeTo(42 * 32 * 22 - 24000, 1));
  });

  test('is clicked in the plan, both halves of a round face at once', () {
    final c = _ctl();
    _type(c, ['SHELL']);
    c.tapAt(c.toScreen(const Offset(205, 3)));
    _type(c, ['210,0,10', '1']);
    // Without its side there is a plate at the bottom.
    expect(_solid(c, 2).edges, hasLength(3));
    expect(_solid(c, 2).volume, closeTo(100 * 3.14159, 1));
  });

  test('says why it can\'t', () {
    final c = _ctl();
    _type(c, ['SHELL', '120,20']);
    expect(c.history.last, 'There is no solid at that point.');
    _type(c, ['30,15', '205,3']);
    expect(c.history.last, 'All of the faces have to be on one solid.');
    _type(c, ['15']);
    expect(c.history.last, startsWith("The solid can't be made"));
    expect(c.command, isNotNull);
    expect(c.commandInput('XYZ'), isFalse);
    _type(c, ['2']);
    expect(c.command, isNull);
    _type(c, ['SHELL', '']);
    expect(c.command, isNull);
  });

  test('a part that is there twice becomes one of its own', () {
    final c = _ctl(twice: true);
    _type(c, ['SHELL', '30,15', '2']);
    expect(_solid(c).kind, SolidKind.shell);
    expect(_solid(c, 1).kind, SolidKind.box);
  });

  test('starts with a face that is held already', () {
    final c = _ctl();
    final part = PlacedDesign.of(c.drawing, c.entities.first as CadInsert)!;
    final (face, _) = PartFace.above([part as PlacedSolids], 30, 15)!;
    var told = 0;
    c.startCommand(ShellCommand(c, face: face, then: (_) => told++));
    _type(c, ['3']);
    expect(told, 1);
    expect(_solid(c).edges, hasLength(1));
  });

  group('in space', () {
    late CadSceneController scene;
    CadViewController c() => scene.drawing;

    Future<void> show(WidgetTester t) async {
      for (var i = 0; i < 4; i++) {
        await t.runAsync(() async {
          await t.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: const MediaQueryData(),
                child: Stack(
                  children: [
                    CadSceneView(controller: scene, autofocus: false),
                    CadView(controller: c(), turnable: true),
                  ],
                ),
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 60));
        });
        await t.pump(const Duration(milliseconds: 200));
      }
      c().lens = scene;
    }

    Future<void> start(WidgetTester t) async {
      scene = CadSceneController(CadViewController(_drawing()));
      c()
        ..osnapOn = false
        ..polarOn = false;
      await show(t);
      scene.fit(CadSceneController.southWest);
      c().zoomBy(0.8);
      await show(t);
    }

    Future<void> click(WidgetTester t, CadVec3 p) async {
      final at = scene.project(p);
      c().hover(at);
      await t.pump();
      await t.tapAt(at, kind: PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 400));
    }

    testWidgets('faces are pointed out and left open', (t) async {
      await start(t);
      _type(c(), ['SHELL']);
      c().hover(scene.project(const CadVec3(30, 0, 10)));
      await t.pump();
      List<CadEntity> shown() => c().command!.preview(c().pointer.value!.point);
      expect(shown(), hasLength(4));
      await click(t, const CadVec3(30, 0, 10));
      c().hover(scene.project(const CadVec3(30, 15, 20)));
      expect(shown(), hasLength(8));
      await click(t, const CadVec3(30, 15, 20));
      _type(c(), ['2']);
      expect(_solid(c()).volume, closeTo(24000 - 36 * 28 * 18, 1));
    });

    testWidgets('what can\'t be hollowed out says so', (t) async {
      await start(t);
      _type(c(), ['SHELL']);
      await click(t, const CadVec3(120, 20, 2));
      expect(c().history.last, startsWith('Sheet metal parts'));
      await click(t, const CadVec3(320, 10, 20));
      expect(c().history.last, startsWith('That part belongs to another'));
    });
  });
}
