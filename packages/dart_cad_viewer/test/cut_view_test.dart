// 3DCLIP: cutting the 3D view open, typed and clicked.
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

SolidFeature _solid(SolidKind kind, Map<SolidSize, double> sizes, CadVec3 at) =>
    SolidFeature(kind: kind, sizes: sizes, position: at);

/// A block of 40 x 30 x 20 with a hole of 10 straight down its middle.
final _part = PartSource.solids([
  SolidFeature(
    kind: SolidKind.subtraction,
    sizes: const {},
    parts: [
      _solid(SolidKind.box, const {
        SolidSize.length: 40,
        SolidSize.width: 30,
        SolidSize.height: 20,
      }, CadVec3.zero),
      _solid(SolidKind.cylinder, const {
        SolidSize.radius: 5,
        SolidSize.height: 30,
      }, const CadVec3(20, 15, -5)),
    ],
  ),
]);

CadDrawing _drawing() => CadDrawing(
  layers: const {'0': CadLayer('0')},
  units: CadUnits.millimeters,
  blocks: {'A': _part.block('A')!},
  modelSpace: const [CadInsert(_p, block: 'A', position: CadVec3(10, 0))],
);

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

/// How large the cut faces are.
double _open(CadSceneController s) {
  final scene = s.shown;
  var sum = 0.0;
  CadVec3 at(int k) {
    final i = scene.faces[k] * 3;
    return CadVec3(
      scene.corners[i],
      scene.corners[i + 1],
      scene.corners[i + 2],
    );
  }

  for (final i in scene.items) {
    if (i.primitive case CadSkin(points: [])) {
      for (var k = i.faces.$1 * 3; k < i.faces.$2 * 3; k += 3) {
        sum += (at(k + 1) - at(k)).cross(at(k + 2) - at(k)).length / 2;
      }
    }
  }
  return sum;
}

void main() {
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
    await show(t);
    scene.fit(CadSceneController.southWest);
    await show(t);
  }

  Future<void> click(WidgetTester t, CadVec3 p) async {
    final at = scene.project(p);
    c().hover(at);
    await t.pump();
    await t.tapAt(at, kind: PointerDeviceKind.mouse);
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets('is typed: level with two axes, and where on the third', (
    t,
  ) async {
    await start(t);
    final whole = scene.camera;
    _type(c(), ['3DCLIP']);
    expect(c().command!.prompt, startsWith('Click a face'));
    _type(c(), ['XY']);
    // Through the middle at first, and what is above goes.
    expect(scene.cut, const CadSceneCut(CadVec3(30, 15, 10), CadVec3.unitZ));
    _type(c(), ['5']);
    expect(c().command, isNull);
    expect(scene.cut!.at.z, 5);
    expect(_open(scene), closeTo(40 * 30 - 78.5, 1));
    expect(c().undoLabel, isNull, reason: 'the drawing is as it was');
    expect(scene.fit, returnsNormally);
    expect((scene.camera.target - whole.target).length, lessThan(1e-9));

    // Seen from the southwest, what is to the south goes, then the rest.
    _type(c(), ['DVIEW', 'ZX', '15']);
    expect(scene.cut!.normal, const CadVec3(0, -1));
    expect(_open(scene), closeTo((40 - 10) * 20, 0.1));
    _type(c(), ['3DCLIP', 'F']);
    expect(scene.cut!.normal, const CadVec3(0, 1));
    expect(c().command, isNull);
    _type(c(), ['3DCLIP', 'YZ', 'F', '12']);
    expect(scene.cut!.normal, const CadVec3(1, 0));
    expect(scene.cut!.at.x, 12);

    // From where it is.
    _type(c(), ['3DCLIP', 'M', '3']);
    expect(scene.cut!.at.x, 15);
    // Escape goes back, also after another was begun.
    _type(c(), ['3DCLIP', 'XY']);
    c().cancel();
    expect(scene.cut!.at.x, 15);
    _type(c(), ['3DCLIP', 'O']);
    expect(scene.cut, isNull);
    expect(scene.shown, same(scene.scene));
    _type(c(), ['3DCLIP']);
    expect(c().command!.keywords, isNot(contains('Off')));
    expect(c().commandInput('7'), isFalse);
    _type(c(), ['V']);
    expect((scene.cut!.normal - scene.towardsViewer).length, lessThan(1e-9));
    c().cancel();
    expect(scene.cut, isNull);
  });

  testWidgets('goes along a face, and to the pointer', (t) async {
    await start(t);
    _type(c(), ['3DCLIP']);
    await click(t, const CadVec3(20, 0, 10));
    expect(scene.cut!.normal.y, closeTo(-1, 1e-6));
    expect(c().command!.prompt, 'Click or type where to cut');
    c().hover(scene.project(const CadVec3(20, 8, 10)));
    await t.pump();
    expect(scene.cut!.at.y, closeTo(8, 0.1));
    final p = c().pointer.value!.point;
    expect(c().command!.readout(p), matches(r'^-(7\.9|8\.0)\d* mm$'));
    final edge = c().command!.preview(p).cast<CadLine>();
    expect(edge, hasLength(4));
    expect(edge.every((l) => (l.start.y - 8).abs() < 0.1), isTrue);
    await click(t, const CadVec3(20, 15, 10));
    expect(c().command, isNull);
    expect(_open(scene), closeTo(30 * 20, 2));

    // What is cut away can't be picked, and the inside can.
    await show(t);
    final hit = scene.pick(scene.project(const CadVec3(14, 15, 10)))!;
    expect(hit.point.y, closeTo(15, 0.1));
    expect(
      scene.entityAt(scene.project(const CadVec3(14, 15, 10)), 1),
      c().entities.single,
    );
    expect(scene.edgesOf(c().entities), isNotEmpty);
    // From the front, its top left corner on the picture is gone.
    scene.fit(CadSceneController.top);
    await show(t);
    expect(scene.pick(scene.project(const CadVec3(12, 5, 0))), isNull);
    expect(
      scene.within([
        for (final (x, y) in [
          (8.0, -2.0),
          (52.0, -2.0),
          (52.0, 10.0),
          (8.0, 10.0),
        ])
          scene.project(CadVec3(x, y, 0)),
      ], crossing: true),
      isEmpty,
    );
    expect(scene.boxOf(c().entities)!.low.y, closeTo(0, 1e-9));
  });

  testWidgets('goes through the middle of a hole', (t) async {
    await start(t);
    // Its far wall, seen from above.
    scene.fit(
      OrbitCamera.facing(
        right: const CadVec3(1, 0),
        back: const CadVec3(0, -0.5, 1).normalized(),
      ),
    );
    await show(t);
    _type(c(), ['3DCLIP']);
    await click(t, const CadVec3(30, 20, 18));
    expect(scene.cut!.at.x, closeTo(30, 1e-6));
    expect(scene.cut!.at.y, closeTo(15, 1e-6));
    expect((scene.cut!.normal - const CadVec3(0, -1)).length, lessThan(1e-6));
    _type(c(), ['']);
    expect(c().command, isNull);
    expect(_open(scene), closeTo(30 * 20, 0.1));

    // Looked at straight down the hole there is no better way than any.
    _type(c(), ['3DCLIP', 'O']);
    c().startCommand(CutViewCommand(c())..started());
    final wall = CadSceneHit(
      item: scene.scene.items.first,
      point: const CadVec3(30, 20, 10),
    );
    scene.camera = CadSceneController.top;
    c().command!.surface(wall);
    expect(scene.cut!.normal.z, closeTo(1, 1e-9));
  });

  testWidgets('follows a part that is moved or shown another way', (t) async {
    await start(t);
    _type(c(), ['3DCLIP', 'XY', '10']);
    final place = scene.scene.items.first.place!;
    scene.movePlace(place, CadMatrix.translation(0, 0, 15));
    await show(t);
    expect(_open(scene), 0);
    scene.movePlace(place, CadMatrix.translation(0, 0, 5));
    expect(_open(scene), closeTo(40 * 30 - 78.5, 1));
    scene.movePlace(place, null);
    // A wall along its middle.
    scene.standIn = (
      place: place,
      scene: scene.scene.standIn(
        place,
        points: Float64List.fromList([
          ...[10, 15, 0, 50, 15, 0],
          ...[50, 15, 20, 10, 15, 20],
        ]),
        faces: Int32List.fromList([0, 1, 2, 0, 2, 3]),
        edges: Int32List.fromList([0, 1, 1, 2, 2, 3, 3, 0]),
        normals: Float64List.fromList([0, 1, 0]),
        normalOf: Int32List(6),
      )!,
    );
    await show(t);
    final hit = scene.pick(scene.project(const CadVec3(20, 15, 5)));
    expect(hit?.point.z, closeTo(5, 0.1));
    expect(scene.pick(scene.project(const CadVec3(20, 15, 15))), isNull);
    scene.cut = null;
    await show(t);
    expect(scene.pick(scene.project(const CadVec3(20, 15, 15))), isNotNull);
  });

  test('says when there is nothing', () {
    final c = CadViewController(CadDrawing())
      ..attachViewport(const Size(800, 600));
    _type(c, ['SECTIONPLANE']);
    expect(c.history.last, 'There is nothing in 3D to cut open.');
    expect(c.command, isNull);
  });
}
