// PRESSPULL: typed, clicked in the plan, and clicked in the 3D view.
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
  test('is typed: a point of the face, and how far', () {
    final c = _ctl();
    _type(c, ['PRESSPULL']);
    expect(c.command!.prompt, 'Select a flat face of a solid');
    _type(c, ['50,15,10', '5']);
    expect(c.command, isNull);
    expect(_solid(c).volume, closeTo(45 * 30 * 20, 1e-6));
    expect(c.undoLabel, 'Push and pull');
    // Without a height it is the top one, and with one of zero the bottom.
    _type(c, ['PULL', '20,10', '-4']);
    expect(_solid(c).volume, closeTo(45 * 30 * 16, 1e-6));
    _type(c, ['', '20,10,0', '4']);
    expect(_solid(c).volume, closeTo(45 * 30 * 20, 1e-6));
    expect(_solid(c).history, hasLength(4));
    c.undo();
    c.undo();
    c.undo();
    expect(_solid(c).volume, closeTo(24000, 1e-6));
  });

  test('is clicked in the plan', () {
    final c = _ctl();
    _type(c, ['PULL']);
    c.tapAt(c.toScreen(const Offset(30, 15)));
    expect(c.command!.prompt, startsWith('Specify how far'));
    _type(c, ['2.5']);
    expect(_solid(c).volume, closeTo(40 * 30 * 22.5, 1e-6));
  });

  test('says why it can\'t', () {
    final c = _ctl();
    void refuses(String at, String why) {
      _type(c, [if (c.command == null) 'PULL', at]);
      expect(c.history.last, why);
      expect(c.command!.prompt, 'Select a flat face of a solid');
    }

    refuses('210,0,10', 'Only the flat faces of solids can be pulled.');
    refuses('500,500', 'There is no solid at that point.');
    refuses('120,20', 'There is no solid at that point.');
    refuses('320,10', 'There is no solid at that point.');
    refuses('30,15,30', 'There is no solid at that point.');
    _type(c, ['30,15']);
    _type(c, ['-20']);
    expect(c.history.last, startsWith("The solid can't be made"));
    _type(c, ['']);
    expect(c.command, isNull);
    expect(_solid(c).volume, closeTo(24000, 1e-6));
  });

  test('a part that is there twice becomes one of its own', () {
    final c = _ctl(twice: true);
    _type(c, ['PULL', '30,15', '10']);
    expect(_solid(c).volume, closeTo(40 * 30 * 30, 1e-6));
    expect(_solid(c, 1).volume, closeTo(24000, 1e-6));
  });

  test('starts with a face that is held already', () {
    final c = _ctl();
    final part = PlacedDesign.of(c.drawing, c.entities.first as CadInsert)!;
    final (face, _) = PartFace.above([part as PlacedSolids], 30, 15)!;
    var told = 0;
    c.startCommand(PressPullCommand(c, face: face, then: (_) => told++));
    _type(c, ['3']);
    expect(told, 1);
    expect(_solid(c).volume, closeTo(40 * 30 * 23, 1e-6));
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

    testWidgets('a face is pointed out, held and pulled', (t) async {
      await start(t);
      _type(c(), ['PULL']);
      c().hover(scene.project(const CadVec3(30, 0, 10)));
      await t.pump();
      final shown = c().command!.preview(c().pointer.value!.point);
      expect(shown, hasLength(4));
      expect(shown.cast<CadLine>().every((l) => l.start.y == 0), isTrue);
      // Beside everything there is none.
      c().hover(const Offset(2, 2));
      expect(c().command!.preview(Offset.zero), isEmpty);

      await click(t, const CadVec3(30, 0, 10));
      expect(c().command!.prompt, startsWith('Specify how far'));
      c().hover(scene.project(const CadVec3(30, -12, 10)));
      await t.pump();
      final p = c().pointer.value!.point;
      expect(c().command!.readout(p), matches(r'^1[12]\.\d+ mm$'));
      final goes = c().command!.preview(p).cast<CadLine>();
      expect(goes, hasLength(8));
      expect(goes.first.start.y, closeTo(-12, 0.5));
      await click(t, const CadVec3(30, -12, 10));
      expect(c().command, isNull);
      expect(_solid(c()).volume, closeTo(40 * 42 * 20, 400));
    });

    testWidgets('what can\'t be pulled says so', (t) async {
      await start(t);
      _type(c(), ['PULL']);
      await click(t, const CadVec3(120, 20, 2));
      expect(c().history.last, startsWith('Faces of sheet metal parts'));
      await click(t, const CadVec3(320, 10, 20));
      expect(c().history.last, startsWith('That part belongs to another'));
      await click(t, const CadVec3(192.93, -7.07, 10));
      expect(c().history.last, startsWith('Only the flat faces'));
    });
  });
}
