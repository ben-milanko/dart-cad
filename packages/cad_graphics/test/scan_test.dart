import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const props = CadEntityProps();

/// A drawing of [scan] at the origin, or as [insert] puts it.
CadDrawing drawingOf(
  CadScan scan, {
  CadInsert? insert,
  List<CadEntity>? more,
}) => CadDrawing(
  blocks: {
    'SCAN': CadBlock(
      'SCAN',
      scan: scan,
      entities: [const CadLine(props, start: CadVec3.zero, end: CadVec3(1, 0))],
    ),
  },
  modelSpace: [
    insert ?? const CadInsert(props, block: 'SCAN', position: CadVec3.zero),
    ...?more,
  ],
);

/// A wall of points from 0 to [size] in X and Y, at [z].
CadScan wall({
  int side = 100,
  double size = 100,
  double z = 0,
  int? color,
  bool faces = false,
  CadVec3 origin = CadVec3.zero,
}) {
  final n = side * side;
  final p = Float32List(n * 3);
  for (var i = 0; i < n; i++) {
    p[i * 3] = (i % side) * size / (side - 1);
    p[i * 3 + 1] = (i ~/ side) * size / (side - 1);
    p[i * 3 + 2] = z;
  }
  return CadScan(
    origin: origin,
    points: p,
    colors: color == null ? null : (Uint32List(n)..fillRange(0, n, color)),
    triangles: !faces
        ? null
        : Int32List.fromList([
            for (var y = 0; y < side - 1; y++)
              for (var x = 0; x < side - 1; x++) ...[
                y * side + x, y * side + x + 1, (y + 1) * side + x, //
                y * side + x + 1, (y + 1) * side + x + 1, (y + 1) * side + x,
              ],
          ]),
  );
}

/// Straight down, a pixel to a unit, [CadScene.origin] at 50, 150.
const down = CadMatrix(1, 0, 0, 50, 0, -1, 0, 150, 0, 0, 1, 0);

int pixel(CadSceneImage i, int x, int y) =>
    Uint32List.sublistView(i.pixels)[y * i.width + x];

int covered(CadSceneImage i) =>
    Uint32List.sublistView(i.pixels).where((p) => p != 0).length;

void main() {
  test('a scan is one item in place of the entities of its block', () {
    final d = drawingOf(
      wall(origin: const CadVec3(5000000, 0)),
      insert: const CadInsert(
        CadEntityProps(layer: 'Scans'),
        block: 'SCAN',
        position: CadVec3(10, 20, 30),
        scale: CadVec3(2, 2, 2),
      ),
    );
    final scene = CadScene.of(d);
    final item = scene.items.single;
    expect(item.primitive, isA<CadScanSkin>());
    expect(scene.layers, contains('Scans'));
    expect(item.source, d.modelSpace.single);
    expect(item.place!.insert, d.modelSpace.single);
    expect(item.low + scene.origin, const CadVec3(10000010, 20, 30));
    expect(item.high + scene.origin, const CadVec3(10000210, 220, 30));
    // The plan has only what the block holds.
    final plan = CadDisplayListBuilder(d).buildModel();
    expect(plan.primitives.single, isA<CadStroke>());
  });

  for (final eye in [null, 1000.0]) {
    final view = eye == null ? 'parallel' : 'perspective';
    test('points fill what they are on, in $view', () {
      final scene = CadScene.of(drawingOf(wall(color: 0x102030)));
      final i = CadSceneRenderer(scene).render(down, 200, 200, eye: eye);
      expect(pixel(i, 100, 100), 0xFF302010);
      expect(pixel(i, 20, 100), 0);
      expect(covered(i), closeTo(101 * 101, 400));

      // One of the points, and where it is.
      final hit = i.pick(100.5, 100.5)!;
      expect(hit.scanPoint, isNotNull);
      expect(hit.normal, isNull);
      expect(hit.point.x, closeTo(50, 1));
      expect(hit.point.y, closeTo(50, 1));
      expect(i.pick(10, 100, reach: 5), isNull);
      expect(i.pick(46, 100, reach: 5)!.point.x, closeTo(0, 0.01));
    });

    test('a surface is lit and picked by its triangles, in $view', () {
      final scene = CadScene.of(drawingOf(wall(faces: true, side: 11)));
      final i = CadSceneRenderer(scene).render(down, 200, 200, eye: eye);
      final light = pixel(i, 100, 100) & 0xFF;
      expect(light, inInclusiveRange(0x80, 0xC0));
      expect(covered(i), closeTo(100 * 100, 250));
      final hit = i.pick(83.5, 71.5)!;
      expect(hit.normal, const CadVec3(0, 0, 1));
      expect(hit.point.x, closeTo(33.5, 1e-3));
      expect(hit.point.y, closeTo(78.5, 1e-3));
      final (a, b, c) = hit.triangle!;
      expect((b - a).cross(c - a).length, closeTo(100, 1e-3));
    });
  }

  test('colours of a comparison show just behind a face', () {
    for (final faces in [false, true]) {
      final scan = wall(z: -0.4, color: 0x0000FF, faces: faces);
      const face = CadFace(
        props,
        corners: [
          CadVec3.zero,
          CadVec3(100, 0),
          CadVec3(100, 100),
          CadVec3(0, 100),
        ],
      );
      final scene = CadScene.of(drawingOf(scan, more: const [face]));
      int seen() =>
          pixel(CadSceneRenderer(scene).render(down, 200, 200), 100, 100);
      expect(seen(), isNot(0xFFFF0000));
      scan.shades = Uint32List(scan.pointCount)
        ..fillRange(0, scan.pointCount, 0xFF0000);
      expect(seen() & 0xFFFF00, 0);
      expect(seen() & 0xFF, greaterThan(100)); // red as bytes
    }
  });

  test('steep and in perspective, a surface is picked where it is', () {
    final scene = CadScene.of(drawingOf(wall(faces: true, side: 5)));
    // Turned about X by 60 degrees.
    final c = math.cos(math.pi / 3), s = math.sin(math.pi / 3);
    final m = CadMatrix(1, 0, 0, 50, 0, -c, -s, 120, 0, -s, c, 0);
    const eye = 300.0;
    final i = CadSceneRenderer(scene).render(m, 200, 200, eye: eye);
    final p = i.pick(100.5, 100.5)!.point;
    // Back to the picture.
    final q = m.map(p), k = 1 / (1 - q.z / eye);
    expect(p.z, closeTo(0, 1e-6));
    expect(100 + (q.x - 100) * k, closeTo(100.5, 1e-3));
    expect(100 + (q.y - 100) * k, closeTo(100.5, 1e-3));
  });

  test('fewer points still cover it, and a surface turns into points', () {
    final scan = wall(faces: true);
    final scene = CadScene.of(drawingOf(scan));
    final r = CadSceneRenderer(scene);
    final whole = r.render(down, 200, 200);
    expect(whole.pick(100, 100)!.triangle, isNotNull);
    final few = r.render(down, 200, 200, mostOfScans: 2500);
    expect(covered(few), greaterThan(9000));
    // Those are lit like the surface.
    expect(
      pixel(few, 100, 100) & 0xFF,
      closeTo(pixel(whole, 100, 100) & 0xFF, 2),
    );
    // Lines alone would be a mess of them.
    final wires = r.render(down, 200, 200, style: CadViewStyle.wireframe);
    // The points at its edges stick out by up to a pixel.
    expect(covered(wires), inInclusiveRange(100 * 100, 103 * 103));
  });

  test('covers what is behind it, and is covered', () {
    final scene = CadScene.of(
      drawingOf(
        wall(color: 0x0000FF),
        more: [
          for (final z in [-10.0, 10.0])
            CadLine(
              const CadEntityProps(color: CadTrueColor(0xFF0000)),
              start: CadVec3(20, 50 + z, z),
              end: CadVec3(80, 50 + z, z),
            ),
        ],
      ),
    );
    final i = CadSceneRenderer(scene).render(down, 200, 200);
    expect(pixel(i, 100, 90), 0xFF0000FF); // red as bytes
    expect(pixel(i, 100, 110), 0xFFFF0000); // blue as bytes
  });

  test('what is behind an edge is darker beside it', () {
    final near = wall(side: 50, size: 50, z: 60, color: 0x808080);
    final far = wall(color: 0x808080);
    final d = CadDrawing(
      blocks: {
        'A': CadBlock('A', scan: far),
        'B': CadBlock('B', scan: near),
      },
      modelSpace: const [
        CadInsert(props, block: 'A', position: CadVec3.zero),
        CadInsert(props, block: 'B', position: CadVec3.zero),
      ],
    );
    final i = CadSceneRenderer(CadScene.of(d)).render(down, 200, 200);
    expect(pixel(i, 130, 120), 0xFF808080);
    expect(pixel(i, 102, 120) & 0xFF, lessThan(0x80));
    expect(pixel(i, 75, 98) & 0xFF, lessThan(0x80));
  });

  test('selected and tinted ones show it through their colours', () {
    for (final faces in [false, true]) {
      final scene = CadScene.of(drawingOf(wall(color: 0x808080, faces: faces)));
      final r = CadSceneRenderer(scene);
      final plain = pixel(r.render(down, 200, 200), 100, 100);
      expect(plain & 0xFF, plain >> 16 & 0xFF);
      final selected = pixel(
        r.render(down, 200, 200, selected: Uint8List.fromList([1])),
        100,
        100,
      );
      expect(selected >> 16 & 0xFF, greaterThan(selected & 0xFF));
      final tinted = pixel(
        r.render(down, 200, 200, tints: Int32List.fromList([0xFF0000])),
        100,
        100,
      );
      expect(tinted & 0xFF, greaterThan(tinted >> 16 & 0xFF));
    }
  });

  test('from within a scan, what is behind the eye is left out', () {
    for (final faces in [false, true]) {
      final scene = CadScene.of(drawingOf(wall(faces: faces)));
      // Along the wall, the eye in the middle of it.
      const m = CadMatrix(4, 0, 0, -100, 0, 0, -4, 110, 0, -4, 0, 200);
      final r = CadSceneRenderer(scene);
      final i = r.render(m, 200, 200, eye: 100);
      expect(covered(i), greaterThan(0));
      for (var y = 0; y < 90; y++) {
        expect(pixel(i, 100, y), 0, reason: 'above the horizon');
      }
      expect(() => i.pick(100, 130, reach: 5), returnsNormally);
    }
  });

  test('moves with its insert', () {
    final scene = CadScene.of(drawingOf(wall()));
    scene.move(scene.items, CadMatrix.translation(40, 0));
    final i = CadSceneRenderer(scene).render(down, 200, 200);
    expect(pixel(i, 60, 100), 0);
    expect(i.pick(100, 100)!.point.x, closeTo(50, 1));
  });

  test('many points to a pixel are not all drawn', () {
    // The same picture, whether or not it could spend more.
    final scene = CadScene.of(drawingOf(wall(side: 400, size: 20)));
    final i = CadSceneRenderer(scene).render(down, 200, 200);
    expect(covered(i), closeTo(21 * 21, 60));
  });

  test('a scan is cut open with everything else', () {
    for (final faces in [false, true]) {
      final whole = CadScene.of(
        drawingOf(wall(size: 200, faces: faces, color: 0xFF0000)),
      );
      final cut = whole.cutBy(
        const CadSceneCut(CadVec3(100.5, 0), CadVec3(1, 0)),
      );
      const down = CadMatrix(1, 0, 0, 0, 0, -1, 0, 200, 0, 0, 1, 0);
      bool shows(CadScene s, int x) {
        final i = CadSceneRenderer(s).render(down, 200, 200);
        expect(
          i.pick(x + 0.0, 100, reach: 0) != null,
          i.pixels[(100 * 200 + x) * 4 + 3] > 0,
        );
        return i.pixels[(100 * 200 + x) * 4 + 3] > 0;
      }

      expect((shows(whole, 60), shows(whole, 150)), (true, true));
      expect((shows(cut, 60), shows(cut, 150)), (true, false));
      expect(cut.joined(whole).items.first.scanPast, isNotNull);
    }
  });
}
