import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

final tray = SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  holes: [circleLoop(50, 30, 10)],
  flanges: [
    const SheetFlange(edge: 0, length: 30, unbent: true, radius: 4),
    const SheetFlange(
      edge: 1,
      length: 30,
      startInset: 10,
      relief: BendRelief(shape: ReliefShape.obround, width: 4, depth: 6),
      position: FlangePosition.materialInside,
      flanges: [SheetFlange(edge: 2, length: 12, down: true)],
    ),
  ],
);

void main() {
  test('the camera projects, pans and zooms about the cursor', () {
    const p = CadVec3(3, 4, 5);
    expect(OrbitCamera.top.project(p, 100, 100).x, closeTo(53, 1e-9));
    expect(OrbitCamera.top.project(p, 100, 100).y, closeTo(46, 1e-9));
    expect(OrbitCamera.top.project(p, 100, 100).z, closeTo(5, 1e-9));
    expect(OrbitCamera.front.project(p, 100, 100).y, closeTo(45, 1e-9));
    expect(OrbitCamera.right.project(p, 100, 100).x, closeTo(54, 1e-9));

    const c = OrbitCamera(scale: 2);
    final before = c.project(p, 200, 100);
    final moved = c.pan(7, -3).project(p, 200, 100);
    expect(moved.x - before.x, closeTo(7, 1e-9));
    expect(moved.y - before.y, closeTo(-3, 1e-9));
    final zoomed = c
        .zoom(3, before.x - 100, before.y - 50)
        .project(p, 200, 100);
    expect(zoomed.x, closeTo(before.x, 1e-9));
    expect(zoomed.y, closeTo(before.y, 1e-9));
    // It can't tip over the top.
    expect(c.orbit(0, 1e6).pitch, math.pi / 2);
  });

  test('fit shows the whole part in the middle', () {
    final mesh = tray.mesh();
    final c = const OrbitCamera().fit(mesh, 300, 200);
    var minX = double.infinity, maxX = 0.0, minY = minX, maxY = 0.0;
    for (final p in mesh.points) {
      final v = c.project(p, 300, 200);
      minX = math.min(minX, v.x);
      maxX = math.max(maxX, v.x);
      minY = math.min(minY, v.y);
      maxY = math.max(maxY, v.y);
    }
    expect(minX + maxX, closeTo(300, 1e-6));
    expect(minY + maxY, closeTo(200, 1e-6));
    expect(
      math.max((maxX - minX) / 300, (maxY - minY) / 200),
      closeTo(0.85, 1e-9),
    );
    expect(c.fit(mesh, 0, 0), same(c));
  });

  test('a plate from above: solid, with a hole and edges', () {
    final plate = tray.copyWith(flanges: []);
    final r = MeshRenderer(plate.mesh());
    final camera = OrbitCamera.top.copyWith(target: const CadVec3(50, 30, 0));
    for (final smooth in [false, true]) {
      final image = r.render(camera, 120, 80, smooth: smooth);
      int alpha(int x, int y) => image.pixels[(y * 120 + x) * 4 + 3];
      int red(int x, int y) => image.pixels[(y * 120 + x) * 4];
      expect(alpha(60, 40), 0, reason: 'hole');
      expect(alpha(5, 5), 0, reason: 'outside');
      expect(alpha(30, 40), 255);
      expect(image.depthAt(30, 40), closeTo(2, 1e-6));
      expect(image.depthAt(60, 40), double.negativeInfinity);
      expect(image.depthAt(-1, 0), double.negativeInfinity);
      expect(red(10, 40), lessThan(red(30, 40)), reason: 'edge line');
    }
  });

  test('styles', () {
    final r = MeshRenderer(tray.copyWith(flanges: []).mesh());
    final camera = OrbitCamera.top.copyWith(target: const CadVec3(50, 30, 0));
    for (final style in CadViewStyle.values) {
      final image = r.render(camera, 120, 80, style: style);
      int at(int x, int y, int c) => image.pixels[(y * 120 + x) * 4 + c];
      expect(at(60, 40, 3), 0, reason: 'hole');
      expect(
        at(30, 40, 3),
        style.isLit
            ? style.faceOpacity < 1
                  ? inExclusiveRange(90, 255)
                  : 255
            : 0,
        reason: '$style',
      );
      expect(
        at(10, 40, 0) != at(30, 40, 0) || at(10, 40, 3) != at(30, 40, 3),
        style.hasEdges,
        reason: '$style',
      );
      // What is chosen shows in any style.
      final chosen = r.render(
        camera,
        120,
        80,
        style: style,
        faceColor: (_) => 0xFF0000,
      );
      expect(chosen.pixels[(40 * 120 + 30) * 4 + 3], greaterThan(0));
    }
  });

  test('near surfaces hide far ones and their edges', () {
    // From the front, the tab's far face and bend are behind the plate.
    final mesh = SheetMetalPart(
      outline: rectangleLoop(0, 0, 40, 40),
      thickness: 10,
    ).mesh();
    final c = OrbitCamera.front.copyWith(target: const CadVec3(20, 20, 5));
    final image = MeshRenderer(mesh).render(c, 60, 30);
    expect(image.depthAt(30, 15), closeTo(20, 1e-6));
    final middle = image.pixels.sublist((15 * 60 + 30) * 4)[0];
    expect(middle, greaterThan(0x1b), reason: 'no hidden edge shows');
  });

  test('zoomed in far past the picture', () {
    final r = MeshRenderer(tray.mesh());
    final c = const OrbitCamera(target: CadVec3(20, 20, 2), scale: 1e4);
    final image = r.render(c, 50, 50);
    expect(image.pixels[3], 255);
    // Straight down an edge, and past everything.
    final beside = OrbitCamera.top.copyWith(target: const CadVec3(1e4, 0, 0));
    expect(r.render(beside, 50, 50).pixels.any((b) => b != 0), isFalse);
  });

  test('edges for picking follow the fold', () {
    final edges = tray.edges();
    // The base's four, three on each flange, three on the flange's flange.
    expect(edges, hasLength(4 + 3 + 3 + 3));
    expect(edges.where((e) => e.used).map((e) => '${e.path}${e.edge}'), [
      '[]0',
      '[]1',
      '[1]2',
    ]);
    final far = edges.singleWhere((e) => '${e.path}' == '[0]' && e.edge == 2);
    expect(far.start.z, closeTo(1, 1e-9), reason: 'unbent');
    final up = edges.singleWhere((e) => '${e.path}' == '[1]' && e.edge == 2);
    expect(up.start.z, closeTo(30, 1e-9));
    expect(up.start.x, closeTo(99, 1e-9));
    final flat = tray
        .edges(fold: 0)
        .singleWhere((e) => '${e.path}' == '[1]' && e.edge == 2);
    expect(flat.start.z, closeTo(1, 1e-9));
    // A round plate has nowhere to put one.
    expect(
      SheetMetalPart(outline: circleLoop(0, 0, 5), thickness: 1).edges(),
      isEmpty,
    );
  });

  group('saving a part', () {
    test('keeps everything', () {
      for (final rule in <BendRule>[
        const KFactorRule(0.38),
        const Din6935Rule(),
        const BendTableRule([
          BendTableRow(thickness: 2, radius: 2, angle: 1.5, deduction: 3),
        ], otherwise: KFactorRule(0.3)),
      ]) {
        final part = tray
            .copyWith(rule: rule)
            .updateFlange([0], (f) => f.copyWith(allowance: 7))
            .addHole(circleLoop(20, 10, 3), parent: [1]);
        final text = jsonEncode(part.toJson());
        final back = SheetMetalPart.fromJson(jsonDecode(text));
        expect(jsonEncode(back.toJson()), text);
        expect(back.mesh().volume, part.mesh().volume);
      }
    });

    test('refuses anything else', () {
      final good = tray.toJson();
      for (final bad in <Object?>[
        null,
        'part',
        {'version': 2},
        {...good, 'outline': 3},
        {
          ...good,
          'holes': [
            [
              [1],
            ],
          ],
        },
        {
          ...good,
          'rule': {'type': 'magic'},
        },
        {
          ...good,
          'flanges': [
            {...tray.flanges[0].toJson(), 'position': 'sideways'},
          ],
        },
      ]) {
        expect(() => SheetMetalPart.fromJson(bad), throwsFormatException);
      }
      expect(
        () => SheetMetalPart.fromJson({...good, 'thickness': 0}),
        throwsA(isA<SheetMetalException>()),
      );
    });
  });

  test('a camera can lie on its side', () {
    const right = CadVec3(0, 0, -1), back = CadVec3(0, -1, 0);
    final c = OrbitCamera.facing(right: right, back: back);
    expect((c.rightAxis - right).length, lessThan(1e-9));
    expect((c.backAxis - back).length, lessThan(1e-9));
    expect((c.upAxis - const CadVec3(1, 0)).length, lessThan(1e-9));
    // What is near the viewer follows the pointer all the same.
    const p = CadVec3(0, -10);
    for (final (dx, dy) in [(10.0, 0.0), (0.0, 10.0)]) {
      final from = c.project(p, 100, 100);
      final to = c.orbit(dx, dy).project(p, 100, 100);
      expect((to.x - from.x) * dx + (to.y - from.y) * dy, greaterThan(5));
    }
    // From straight above too.
    final top = OrbitCamera.facing(
      right: const CadVec3(0, 1),
      back: CadVec3.unitZ,
    );
    expect((top.rightAxis - const CadVec3(0, 1)).length, lessThan(1e-9));
  });
}
