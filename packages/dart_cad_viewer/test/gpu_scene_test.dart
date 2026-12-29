import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera;
import 'package:dart_cad_viewer/src/gpu/scene_drawer.dart';
import 'package:dart_cad_viewer/src/gpu/scene_gpu.dart';
import 'package:dart_cad_viewer/src/orbit_marks.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

/// A box from [a] to [b] with its edges.
CadBlock _box(String name, CadVec3 a, CadVec3 b, int color, int opacity) {
  final at = [
    for (final z in [a.z, b.z]) ...[
      CadVec3(a.x, a.y, z),
      CadVec3(b.x, a.y, z),
      CadVec3(b.x, b.y, z),
      CadVec3(a.x, b.y, z),
    ],
  ];
  final props = CadEntityProps(color: CadIndexColor(color), opacity: opacity);
  return CadBlock(
    name,
    entities: [
      for (var i = 0; i < 4; i++) ...[
        CadLine(props, start: at[i], end: at[(i + 1) % 4]),
        CadLine(props, start: at[i + 4], end: at[(i + 1) % 4 + 4]),
        CadLine(props, start: at[i], end: at[i + 4]),
      ],
    ],
    readSurfaces: () => [
      CadSurface(
        props,
        points: at,
        faces: [
          const [0, 3, 2, 1],
          const [4, 5, 6, 7],
          for (var i = 0; i < 4; i++) [i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4],
        ],
      ),
    ],
  );
}

/// Far from the origin, as survey drawings are.
const _far = CadVec3(3e5, 5.8e6, 40);

CadDrawing _drawing() => CadDrawing(
  blocks: {
    'A': _box('A', CadVec3.zero, const CadVec3(60, 40, 30), 30, 255),
    'B': _box('B', CadVec3.zero, const CadVec3(20, 20, 60), 5, 255),
    'GLASS': _box('GLASS', CadVec3.zero, const CadVec3(8, 70, 50), 4, 110),
  },
  modelSpace: [
    const CadInsert(_p, block: 'A', position: _far),
    CadInsert(_p, block: 'B', position: _far + const CadVec3(70, 5)),
    CadInsert(_p, block: 'GLASS', position: _far + const CadVec3(100, -10)),
    CadHatch(
      const CadEntityProps(color: CadIndexColor(3)),
      solid: true,
      elevation: _far.z,
      loops: [
        for (final (a, b) in const [(0.0, 50.0), (15.0, 35.0)])
          [
            for (final (x, y) in [(a, a), (b, a), (b, b), (a, b)])
              CadPolylineVertex(_far.x + x - 20, _far.y + y - 60),
          ],
      ],
    ),
    CadLine(
      const CadEntityProps(color: CadIndexColor(1)),
      start: _far + const CadVec3(-30, -30, 5),
      end: _far + const CadVec3(120, 60, 70),
    ),
  ],
);

const _w = 500, _h = 360;
const _camera = OrbitCamera(
  yaw: -0.7,
  pitch: 0.5,
  target: CadVec3(50, 0, 20),
  scale: 2.4,
);

/// To pixels of a picture [k] times as big, in the coordinates of [s].
CadMatrix _view(CadScene s, double k) {
  final c = _camera, n = c.scale * k, off = s.origin - _far - c.target;
  final x = c.rightAxis, y = c.upAxis * -1.0, z = c.backAxis;
  return CadMatrix(
    x.x * n,
    x.y * n,
    x.z * n,
    off.dot(x) * n + _w * k / 2,
    y.x * n,
    y.y * n,
    y.z * n,
    off.dot(y) * n + _h * k / 2,
    z.x * n,
    z.y * n,
    z.z * n,
    off.dot(z) * n,
  );
}

/// How many pixels in a hundred of one have nothing like them in the other,
/// there or next to it: lines are smoothed another way.
double _differ(Uint8List a, Uint8List b) {
  bool like(Uint8List a, int i, Uint8List b, int j) {
    for (var k = 0; k < 4; k++) {
      if ((a[i + k] - b[j + k]).abs() > 60) return false;
    }
    return true;
  }

  bool found(Uint8List a, Uint8List b, int x, int y) {
    final i = (y * _w + x) * 4;
    if (like(a, i, b, i)) return true;
    for (var v = math.max(0, y - 1); v <= math.min(_h - 1, y + 1); v++) {
      for (var u = math.max(0, x - 1); u <= math.min(_w - 1, x + 1); u++) {
        if (like(a, i, b, (v * _w + u) * 4)) return true;
      }
    }
    return false;
  }

  var n = 0;
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      if (!found(a, b, x, y) || !found(b, a, x, y)) n++;
    }
  }
  return n * 100 / (_w * _h);
}

void main() {
  test('the shaders are built from their source', () {
    final flutter = File(Platform.resolvedExecutable).parent.path;
    final root = flutter.substring(0, flutter.indexOf('/bin/cache/'));
    final dir = Directory.systemTemp.createTempSync('shaders');
    addTearDown(() => dir.deleteSync(recursive: true));
    final out = '${dir.path}/scene.shaderbundle';
    final done = Process.runSync('sh', ['tool/shaders.sh', root, out]);
    expect(done.exitCode, 0, reason: '${done.stderr}');
    expect(
      File(out).readAsBytesSync(),
      File('assets/scene.shaderbundle').readAsBytesSync(),
      reason: 'run tool/shaders.sh',
    );
  }, skip: !Platform.isLinux);

  testWidgets('scenes with scans are left to the plain renderer', (t) async {
    expect(SceneShot.canDraw(CadScene.of(_drawing())), isTrue);
  });

  testWidgets('the graphics card draws what the plain renderer does', (
    t,
  ) async {
    await t.runAsync(() async {
      final open = await openSceneGpu();
      if (open == null) {
        // Only with --enable-impeller --enable-flutter-gpu.
        expect(Platform.environment['NEEDS_GPU'], isNull);
        markTestSkipped('no graphics card here');
        return;
      }
      final drawer = open()!;
      final drawing = _drawing(), scene = CadScene.of(drawing);
      final plain = CadSceneRenderer(scene);
      final selected = Uint8List(scene.items.length)
        ..fillRange(0, scene.items.length ~/ 3, 1);
      Future<double> compare(
        CadViewStyle style, {
        double? eye,
        bool select = false,
        List<CadSceneMark> marks = const [],
        CadMaterial? material,
        CadLight light = CadLight.usual,
      }) async {
        final materials = material == null
            ? null
            : [for (final _ in scene.items) material];
        final a = plain.render(
          _view(scene, 2),
          _w * 2,
          _h * 2,
          style: style,
          eye: eye == null ? null : eye * 2,
          selected: select ? selected : null,
          marks: marks,
          materials: materials,
          light: light,
          lineWidth: 2,
        );
        final small = CadSceneRenderer.halved(a.pixels, _w, _h);
        final image = drawer.draw(
          SceneShot(
            scene: scene,
            view: _view(scene, 1),
            width: _w,
            height: _h,
            look: (select, material),
            style: style,
            eye: eye,
            selected: select ? selected : null,
            marks: marks,
            materials: materials,
            light: light,
          ),
        );
        final b = (await image.toByteData())!;
        if (Platform.environment['GPU_PICTURES'] case final dir?) {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$dir/${style.name}${eye == null ? '' : '-eye'}'
            '${material == null ? '' : '-${material.finish.name}'}'
            '${light == CadLight.usual ? '' : '-light-${light.withModel}'}'
            '${select ? '-selected' : ''}${marks.isEmpty ? '' : '-marks'}.png',
          ).writeAsBytesSync(png!.buffer.asUint8List());
        }
        image.dispose();
        return _differ(small, b.buffer.asUint8List());
      }

      for (final style in CadViewStyle.values) {
        // Mostly thin lines, that are smoothed another way; the wobble of
        // sketched ones isn't the same either.
        final most = switch (style) {
          CadViewStyle.wireframe ||
          CadViewStyle.hidden ||
          CadViewStyle.sketchy => 2.5,
          _ => 0.7,
        };
        expect(await compare(style), lessThan(most), reason: style.name);
        expect(
          await compare(style, eye: 900),
          lessThan(most),
          reason: '${style.name} in perspective',
        );
      }
      for (final finish in CadFinish.values) {
        for (final color in [null, 0xC9A84A]) {
          expect(
            await compare(
              CadViewStyle.realistic,
              material: CadMaterial(color: color, finish: finish),
            ),
            lessThan(0.7),
            reason: finish.name,
          );
        }
      }
      for (final withModel in [false, true]) {
        for (final style in [CadViewStyle.realistic, CadViewStyle.shaded]) {
          expect(
            await compare(
              style,
              light: CadLight(
                from: CadLight.towards(100, 10, withModel: withModel),
                brightness: 1.2,
                withModel: withModel,
              ),
            ),
            lessThan(0.7),
            reason: '${style.name}, light with the model: $withModel',
          );
        }
      }
      const style = CadViewStyle.shadedWithEdges;
      expect(await compare(style, select: true), lessThan(0.7));
      final without = await compare(style);

      // One part moved, as while it is dragged: its edges go with it.
      scene.move(
        scene.itemsOf(drawing.modelSpace[1]),
        CadMatrix.translation(0, 0, 30),
      );
      expect(await compare(style), lessThan(0.7));
      scene.move(scene.itemsOf(drawing.modelSpace[1]), null);

      // The centre of the orbit, in front of the parts and among them.
      for (final at in const [CadVec3(50, 0, 20), CadVec3(30, 20, 15)]) {
        final marks = [
          for (final m in orbitMarks(at, _camera))
            CadSceneMark(
              color: m.color,
              colors: m.colors,
              opacity: m.opacity,
              through: m.through,
              lineWidth: m.lineWidth,
              triangles: [for (final p in m.triangles) p + _far],
              lines: [for (final p in m.lines) p + _far],
            ),
        ];
        // More draws than fit in one of the card's buffers.
        final many = [for (var i = 0; i < 100; i++) ...marks];
        expect(await compare(style, marks: many), lessThan(without + 0.1));
        // It covers more than this of the picture.
        expect(await compare(style, marks: marks), lessThan(without + 0.1));
      }

      // Cut open, so that the inside shows.
      final cut = scene.cutBy(
        CadSceneCut(
          _far + const CadVec3(30, 12, 20),
          const CadVec3(0.1, -1, 0.2).normalized(),
        ),
      );
      expect(cut.faceCount, greaterThan(20));
      for (final style in [style, CadViewStyle.xRay]) {
        final a = CadSceneRenderer(cut)
            .render(_view(cut, 2), _w * 2, _h * 2, style: style, lineWidth: 2);
        final image = drawer.draw(
          SceneShot(
            scene: cut,
            view: _view(cut, 1),
            width: _w,
            height: _h,
            look: 0,
            style: style,
          ),
        );
        if (Platform.environment['GPU_PICTURES'] case final dir?) {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/${style.name}-cut.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
        final b = (await image.toByteData())!.buffer.asUint8List();
        image.dispose();
        final small = CadSceneRenderer.halved(a.pixels, _w, _h);
        expect(_differ(small, b), lessThan(0.7), reason: 'cut, ${style.name}');
      }

      // A part shown another way than the scene has it, and then another.
      final place = scene.itemsOf(drawing.modelSpace[1]).first.place!;
      expect(place.insert.block, 'B');
      final visible = Uint8List.fromList([
        for (final i in scene.items) i.place == place ? 0 : 1,
      ]);
      const faces = [0, 1, 2, 0, 2, 3], edges = [0, 1, 1, 2, 2, 3, 3, 0];
      final at = Int32List.fromList(faces);
      for (final z in [5.0, 60.0]) {
        final standIn = scene.standIn(
          place,
          points: Float64List.fromList([
            for (final (x, y) in const [
              (0, 0),
              (60, 0),
              (60, 60),
              (0, 60),
            ]) ...[_far.x + 20 + x, _far.y + y, _far.z + z],
          ]),
          faces: at,
          edges: Int32List.fromList(edges),
          normals: Float64List.fromList([0, 0, 1]),
          normalOf: Int32List(6),
        )!;
        for (final style in [style, CadViewStyle.xRay]) {
          final a = CadSceneRenderer(scene.joined(standIn)).render(
            _view(scene, 2),
            _w * 2,
            _h * 2,
            style: style,
            visible: Uint8List.fromList([...visible, 1, 1]),
            lineWidth: 2,
          );
          SceneShot shot(
            CadScene s, {
            Uint8List? visible,
            SceneShot? standIn,
          }) => SceneShot(
            scene: s,
            view: _view(scene, 1),
            width: _w,
            height: _h,
            look: 'stand-in',
            style: style,
            visible: visible,
            standIn: standIn,
          );
          final image = drawer.draw(
            shot(scene, visible: visible, standIn: shot(standIn)),
          );
          final b = (await image.toByteData())!;
          final small = CadSceneRenderer.halved(a.pixels, _w, _h);
          image.dispose();
          expect(
            _differ(small, b.buffer.asUint8List()),
            lessThan(0.7),
            reason: '${style.name} $z',
          );
        }
      }
      drawer.dispose();
    });
  });

  testWidgets('edits and selection only upload changed GPU chunks', (t) async {
    await t.runAsync(() async {
      final open = await openSceneGpu();
      if (open == null) {
        expect(Platform.environment['NEEDS_GPU'], isNull);
        markTestSkipped('no graphics card here');
        return;
      }
      // Four parts with >256 triangles each so each part gets its own chunk.
      CadBlock gridPart(String name, int color, int opacity) {
        final props = CadEntityProps(
          color: CadIndexColor(color),
          opacity: opacity,
        );
        const cells = 12; // 12*12*2 = 288 triangles
        const step = 3.0;
        return CadBlock(
          name,
          entities: [
            for (var y = 0; y < cells; y++)
              for (var x = 0; x < cells; x++)
                CadFace(
                  props,
                  corners: [
                    CadVec3(x * step, y * step, 0),
                    CadVec3((x + 1) * step, y * step, 0),
                    CadVec3((x + 1) * step, (y + 1) * step, 4),
                    CadVec3(x * step, (y + 1) * step, 4),
                  ],
                ),
          ],
        );
      }

      final parts = [
        const CadInsert(_p, block: 'P0', position: _far),
        CadInsert(_p, block: 'P1', position: _far + const CadVec3(45, 0, 10)),
        CadInsert(_p, block: 'P2', position: _far + const CadVec3(0, 45, 20)),
        CadInsert(_p, block: 'P3', position: _far + const CadVec3(45, 45, 5)),
      ];
      final drawing = CadDrawing(
        blocks: {
          'P0': gridPart('P0', 1, 255),
          'P1': gridPart('P1', 3, 255),
          'P2': gridPart('P2', 5, 140),
          'P3': gridPart('P3', 30, 255),
        },
        modelSpace: [...parts],
      );
      final keeper = CadSceneKeeper();
      final drawer = open()!;
      var scene = keeper.of(drawing);

      Future<void> check(
        CadScene s,
        CadViewStyle style, {
        Object look = 0,
        Uint8List? selected,
      }) async {
        final plain = CadSceneRenderer(s).render(
          _view(s, 2),
          _w * 2,
          _h * 2,
          style: style,
          selected: selected,
          lineWidth: 2,
        );
        final image = drawer.draw(
          SceneShot(
            scene: s,
            view: _view(s, 1),
            width: _w,
            height: _h,
            look: look,
            style: style,
            selected: selected,
          ),
        );
        final gpuBytes = (await image.toByteData())!.buffer.asUint8List();
        image.dispose();
        final small = CadSceneRenderer.halved(plain.pixels, _w, _h);
        expect(
          _differ(small, gpuBytes),
          lessThan(0.7),
          reason: '${style.name} $look',
        );
      }

      // First draw uploads all 4 chunks.
      await check(scene, CadViewStyle.shadedWithEdges, look: 'init');
      expect(sceneGpuLastStats(), (4, 0, 4));

      // Selecting one part uploads 0 geometry chunks and only 1 paint chunk.
      final sel = Uint8List(scene.items.length);
      for (var i = 0; i < scene.items.length; i++) {
        if (identical(scene.items[i].source, drawing.modelSpace[1])) sel[i] = 1;
      }
      await check(
        scene,
        CadViewStyle.shadedWithEdges,
        look: 'sel-1',
        selected: sel,
      );
      expect(sceneGpuLastStats(), (0, 4, 1));

      // Moving one part only uploads 1 chunk and reuses the other 3.
      drawing.modelSpace[1] = CadInsert(
        _p,
        block: 'P1',
        position: _far + const CadVec3(55, 10, 25),
      );
      scene = keeper.of(drawing);
      await check(scene, CadViewStyle.shadedWithEdges, look: 'moved');
      expect(sceneGpuLastStats(), (1, 3, 1));

      // X-ray sorts translucent triangles across all 4 chunks without re-uploading
      // geometry.
      await check(scene, CadViewStyle.xRay, look: 'xray');
      expect(sceneGpuLastStats(), (0, 4, 4));

      drawer.dispose();
    });
  });
}
