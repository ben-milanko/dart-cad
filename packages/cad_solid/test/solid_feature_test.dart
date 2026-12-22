import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _sizes = {
  SolidSize.length: 30.0,
  SolidSize.width: 20.0,
  SolidSize.height: 10.0,
  SolidSize.radius: 8.0,
  SolidSize.topRadius: 4.0,
  SolidSize.tube: 2.0,
  SolidSize.angle: math.pi,
};

SolidFeature feature(SolidKind kind) => SolidFeature(
  kind: kind,
  sizes: {for (final s in kind.sizes) s: _sizes[s]!},
  outline: rectangleLoop(5, 0, 10, 6),
  holes: [circleLoop(10, 3, 1)],
);

void main() {
  test('every kind has the volume of its shape', () {
    const pi = math.pi;
    final volumes = {
      SolidKind.box: 6000.0,
      SolidKind.wedge: 3000.0,
      SolidKind.cylinder: 640 * pi,
      SolidKind.cone: pi * 10 / 3 * (64 + 32 + 16),
      SolidKind.sphere: 4 / 3 * pi * 512,
      SolidKind.torus: 2 * pi * pi * 8 * 4,
      SolidKind.extrusion: (60 - pi) * 10,
      // Half a turn of a section whose middle is 10 from the axis.
      SolidKind.revolution: (60 - pi) * 10 * pi,
    };
    for (final kind in SolidKind.values) {
      final mesh = meshSolid(feature(kind).build(), tolerance: 1e-3);
      expect(mesh.isClosed, isTrue, reason: '$kind');
      final v = volumes[kind]!;
      expect(mesh.volume, closeTo(v, v * 2e-3), reason: '$kind');
      expect(feature(kind).volume, closeTo(v, v * 1e-12), reason: '$kind');
    }
  });

  test('moments of an outline with arcs both ways', () {
    const loop = [
      CadPolylineVertex(3, 2, bulge: 0.4),
      CadPolylineVertex(20, 5, bulge: -0.3),
      CadPolylineVertex(22, 18, bulge: 1.4),
      CadPolylineVertex(4, 15),
    ];
    for (final l in [loop, reverseLoop(loop)]) {
      // Fine steps, as flattenLoop's own are too coarse to compare with.
      final fine = <CadPolylineVertex>[];
      for (var i = 0; i < l.length; i++) {
        final a = l[i], b = l[(i + 1) % l.length];
        const n = 2000;
        final sweep = 4 * math.atan(a.bulge);
        for (var j = 0; j < n; j++) {
          final t = j / n;
          if (sweep == 0) {
            fine.add(
              CadPolylineVertex(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t),
            );
            continue;
          }
          // The chord to a point on the arc turns by half the angle to go.
          final k = math.sin(sweep * t / 2) / math.sin(sweep / 2);
          final turn = -sweep * (1 - t) / 2;
          final dx = (b.x - a.x) * k, dy = (b.y - a.y) * k;
          fine.add(
            CadPolylineVertex(
              a.x + dx * math.cos(turn) - dy * math.sin(turn),
              a.y + dx * math.sin(turn) + dy * math.cos(turn),
            ),
          );
        }
      }
      expect(loopArea(l), closeTo(loopArea(fine), 1e-2));
      final (x, y) = loopMoments(l);
      final (fx, fy) = loopMoments(fine);
      expect(x, closeTo(fx, 0.05));
      expect(y, closeTo(fy, 0.05));
    }
  });

  test('place: turned about X, then Y, then Z, then moved', () {
    const quarter = math.pi / 2;
    CadVec3 at(CadVec3 rotation, CadVec3 p) => SolidFeature(
      kind: SolidKind.box,
      sizes: const {},
      position: const CadVec3(100, 0, 0),
      rotation: rotation,
    ).frame.movePoint(p);
    void near(CadVec3 a, CadVec3 b) => expect((a - b).length, lessThan(1e-9));
    const p = CadVec3(1, 2, 3);
    near(at(CadVec3.zero, p), const CadVec3(101, 2, 3));
    near(at(const CadVec3(quarter, 0, 0), p), const CadVec3(101, -3, 2));
    near(at(const CadVec3(0, quarter, 0), p), const CadVec3(103, 2, -1));
    near(at(const CadVec3(0, 0, quarter), p), const CadVec3(98, 1, 3));
    near(at(const CadVec3(quarter, 0, quarter), p), const CadVec3(103, 1, 2));
  });

  test('saves and loads', () {
    for (final kind in SolidKind.values) {
      final f = feature(kind).copyWith(
        position: const CadVec3(1, 2, 3),
        rotation: const CadVec3(0.1, 0.2, 0.3),
      );
      final json = jsonDecode(jsonEncode(f.toJson()));
      final back = SolidFeature.fromJson(json);
      expect(back.toJson(), f.toJson());
      expect(back.kind, kind);
      expect(back.position, f.position);
    }
    for (final bad in [
      null,
      {'kind': 'prism'},
      {'kind': 'box', 'sizes': <String, Object?>{}},
      {
        ...feature(SolidKind.sphere).toJson(),
        'position': [1],
      },
    ]) {
      expect(() => SolidFeature.fromJson(bad), throwsFormatException);
    }
  });

  test('joined meshes are drawn and picked by face', () {
    final a = meshSolid(feature(SolidKind.box).build());
    final b = meshSolid(
      feature(SolidKind.box)
          .copyWith(position: const CadVec3(50, 0, 0))
          .build(),
    );
    final both = TriMesh.joined([a, b]);
    expect(both.isClosed, isTrue);
    expect(both.volume, closeTo(12000, 1e-6));
    expect(both.faceCount, 12);
    expect(TriMesh.joined(const []).faceCount, 0);

    final r = MeshRenderer(both);
    final camera = OrbitCamera.top.fit(both, 200, 100);
    int? at(CadVec3 p) {
      final v = camera.project(p, 200, 100);
      return r.faceAt(camera, v.x, v.y, 200, 100);
    }

    final left = at(const CadVec3(10, 10))!;
    final right = at(const CadVec3(60, 10))!;
    expect(left, lessThan(6));
    expect(right, left + 6);
    expect(at(const CadVec3(40, 10)), isNull);

    final image = r.render(
      camera,
      200,
      100,
      color: 0x0000ff,
      faceColor: (f) => f < 6 ? 0xff0000 : null,
    );
    List<int> pixel(CadVec3 p) {
      final v = camera.project(p, 200, 100);
      final i = (v.y.floor() * 200 + v.x.floor()) * 4;
      return image.pixels.sublist(i, i + 3);
    }

    expect(pixel(const CadVec3(10, 10))[2], 0);
    expect(pixel(const CadVec3(10, 10))[0], greaterThan(100));
    expect(pixel(const CadVec3(60, 10))[0], 0);
    expect(pixel(const CadVec3(60, 10))[2], greaterThan(100));
  });
}
