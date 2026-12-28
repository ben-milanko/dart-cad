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
  SolidSize.distance: 1.0,
  SolidSize.taper: 0.0,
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
    for (final kind in volumes.keys) {
      final mesh = meshSolid(feature(kind).build(), tolerance: 1e-3);
      expect(mesh.isClosed, isTrue, reason: '$kind');
      final v = volumes[kind]!;
      expect(mesh.volume, closeTo(v, v * 2e-3), reason: '$kind');
      expect(feature(kind).volume, closeTo(v, v * 1e-12), reason: '$kind');
    }
  });

  group('made along the way', () {
    void survives(SolidFeature f) {
      final again = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
      expect(jsonEncode(again.toJson()), jsonEncode(f.toJson()));
      expect(again.build().bounds.hi.z, closeTo(f.build().bounds.hi.z, 1e-9));
      expect(f.isVolumeExact, f.kind == SolidKind.sweep);
    }

    test('a tapered extrusion, and one saved before there were any', () {
      final f = SolidFeature(
        kind: SolidKind.extrusion,
        sizes: {SolidSize.height: 5, SolidSize.taper: math.atan(0.2)},
        outline: rectangleLoop(0, 0, 10, 10),
      );
      // A pyramid without its top: 10 square below, 8 above.
      const v = 5 / 3 * (100 + 64 + 80);
      expect(f.volume, closeTo(v, v * 1e-4));
      survives(f);
      final old = feature(SolidKind.extrusion).toJson();
      (old['sizes']! as Map).remove('taper');
      final read = SolidFeature.fromJson(old);
      expect(read.sizes[SolidSize.taper], 0);
      expect(read.isVolumeExact, isTrue);
    });

    test('a sweep, the outline upright and seen from the end', () {
      final f = SolidFeature(
        kind: SolidKind.sweep,
        sizes: const {},
        // From 1 to 3 to the right of the path as one comes back along it,
        // and from 0 to 5 up.
        outline: rectangleLoop(1, 0, 2, 5),
        path: const [CadPolylineVertex(0, 0), CadPolylineVertex(20, 0)],
        position: const CadVec3(0, 0, 7),
      );
      final Box3(lo: low, hi: high) = f.build().bounds;
      expect(
        [low.x, low.y, low.z],
        [closeTo(0, 1e-9), closeTo(1, 1e-9), closeTo(7, 1e-9)],
      );
      expect(
        [high.x, high.y, high.z],
        [closeTo(20, 1e-9), closeTo(3, 1e-9), closeTo(12, 1e-9)],
      );
      expect(f.volume, closeTo(200, 1e-2));
      survives(f);
    });

    test('a sweep round a closed path, and one without a path', () {
      final f = SolidFeature(
        kind: SolidKind.sweep,
        sizes: const {},
        outline: circleLoop(0, 0, 1),
        path: circleLoop(0, 0, 10),
        pathClosed: true,
      );
      const v = 2 * math.pi * math.pi * 10;
      expect(f.volume, closeTo(v, v * 1e-3));
      survives(f);
      expect(
        () => SolidFeature(
          kind: SolidKind.sweep,
          sizes: const {},
          outline: circleLoop(0, 0, 1),
        ).build(),
        throwsA(isA<SolidException>()),
      );
    });

    test('a loft, whose heights can be changed', () {
      final f = SolidFeature(
        kind: SolidKind.loft,
        sizes: const {},
        sections: [
          (outline: rectangleLoop(0, 0, 10, 10), height: 0),
          (outline: const [CadPolylineVertex(5, 5)], height: 6),
        ],
      );
      expect(f.volume, closeTo(200, 1e-2));
      survives(f);
      final taller = f.copyWith(
        sections: [
          f.sections.first,
          (outline: f.sections.last.outline, height: 12),
        ],
      );
      expect(taller.volume, closeTo(400, 2e-2));
      expect(
        taller.copyWith(position: const CadVec3(1, 0)).sections.last.height,
        12,
      );
      expect(
        () => SolidFeature.fromJson(f.toJson()..remove('sections')),
        throwsFormatException,
      );
    });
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
    for (final kind in SolidKind.values.where((k) => !k.hasParts)) {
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

  group('fillets and chamfers', () {
    SolidFeature block(double length) => SolidFeature(
      kind: SolidKind.box,
      sizes: {
        SolidSize.length: length,
        SolidSize.width: 20,
        SolidSize.height: 10,
      },
    );
    SolidEdge upright(Solid s) => s.edges.firstWhere(
      (e) => (e.middle - CadVec3(s.bounds.hi.x, 20, 5)).length < 1e-9,
    );
    SolidFeature blend(SolidKind kind, SolidFeature part, double size) =>
        SolidFeature(
          kind: kind,
          sizes: {for (final s in kind.sizes) s: size},
          parts: [part],
          edges: [EdgeMark.of(part.build(), upright(part.build()))],
        );

    test('take the corner off, also after the part has changed', () {
      const lost = 4 * (1 - math.pi / 4) * 10;
      final round = blend(SolidKind.fillet, block(30), 2);
      expect(round.volume, closeTo(6000 - lost, 0.5));
      final cut = blend(SolidKind.chamfer, block(30), 2);
      expect(cut.volume, closeTo(6000 - 20, 1e-6));
      final longer = cut.copyWith(parts: [block(50)]);
      expect(longer.volume, closeTo(10000 - 20, 1e-6));
      expect(longer.build().bounds.hi.x, closeTo(50, 1e-9));
      final moved = cut.copyWith(position: const CadVec3(0, 0, 7));
      expect(moved.build().bounds.lo.z, closeTo(7, 1e-9));
      final back = SolidFeature.fromJson(
        jsonDecode(jsonEncode(moved.toJson())),
      );
      expect(back.volume, closeTo(5980, 1e-6));
      expect(back.copyWith(parts: [block(50)]).volume, closeTo(9980, 1e-6));
    });

    /// The top edge along the front, cut 2 back along the one face and 1 along
    /// the other.
    SolidFeature uneven() {
      final s = block(30).build();
      final e = s.edges.firstWhere(
        (e) => (e.middle - const CadVec3(15, 0, 10)).length < 1e-9,
      );
      return SolidFeature(
        kind: SolidKind.chamfer,
        sizes: const {SolidSize.distance: 2, SolidSize.secondDistance: 1},
        parts: [block(30)],
        edges: [EdgeMark.of(s, e)],
      ).fitted();
    }

    /// How far [f] is cut back along its top and down its front.
    (double, double) backs(SolidFeature f) {
      final s = f.build();
      final b = s.bounds;
      double from(CadVec3 p, CadVec3 way) {
        for (var i = 0; i < 100; i++) {
          final q = p + way * (0.1 * i + 0.05);
          if (s.locate(q) == Containment.boundary) return 0.1 * i;
        }
        return double.nan;
      }

      return (
        from(CadVec3(b.center.x, b.lo.y, b.hi.z), const CadVec3(0, 1)),
        from(CadVec3(b.center.x, b.lo.y, b.hi.z), CadVec3.unitZ * -1),
      );
    }

    Matcher cutBack(double top, double front) => isA<(double, double)>()
        .having((c) => c.$1, 'top', closeTo(top, 1e-9))
        .having((c) => c.$2, 'front', closeTo(front, 1e-9));

    test('take a second distance or an angle', () {
      final f = uneven();
      expect(f.extra, SolidSize.secondDistance);
      final (top, front) = backs(f);
      expect({top.round(), front.round()}, {1, 2});
      final other = f.withOtherSide();
      expect(backs(other), cutBack(front, top));
      expect(backs(other.withOtherSide()), cutBack(top, front));

      expect(f.volume, closeTo(6000 - 30, 1e-6));
      final even = f.withExtra(null);
      expect(even.extra, isNull);
      expect(even.volume, closeTo(6000 - 60, 1e-6));
      expect(even.withExtra(SolidSize.secondDistance).numbers, {
        ...even.numbers,
        'secondDistance': 2,
      });
      final angled = f.withExtra(SolidSize.angle);
      expect(angled.numbers['angle'], closeTo(26.565051177, 1e-6));
      expect(angled.numbers.containsKey('secondDistance'), isFalse);
      expect(backs(angled), cutBack(top, front));
      expect(
        angled.withExtra(SolidSize.secondDistance).numbers['secondDistance'],
        closeTo(1, 1e-9),
      );
      expect(
        angled
            .withNumber('angle', 120)
            .withExtra(null)
            .withExtra(SolidSize.angle)
            .numbers['angle'],
        closeTo(45, 1e-9),
      );
      expect(
        angled
            .withNumber('angle', 120)
            .withExtra(SolidSize.secondDistance)
            .numbers['secondDistance'],
        2,
      );
      // Setting one takes the other away.
      final set = angled.withNumber('secondDistance', 3);
      expect(set.sizes, {SolidSize.distance: 2, SolidSize.secondDistance: 3});
      expect(set.withNumber('angle', 45).extra, SolidSize.angle);
    });

    test('keep their sides when the part or the chamfer changes', () {
      final f = uneven();
      final (top, front) = backs(f);
      final json = jsonDecode(jsonEncode(f.toJson()));
      expect(backs(SolidFeature.fromJson(json)), cutBack(top, front));
      expect(
        backs(f.copyWith(parts: [block(50)]).fitted()),
        cutBack(top, front),
      );
      expect(backs(f.scaled(3)), cutBack(3 * top, 3 * front));
      final m = f.mirrored(MirrorPlane(CadVec3.zero, const CadVec3(1, 0)));
      expect(backs(m), cutBack(top, front));
      final out = f.copyWith(parts: [block(30).copyWith(suppressed: true)]);
      expect(
        out
            .mirrored(MirrorPlane(CadVec3.zero, const CadVec3(1, 0)))
            .edges
            .single
            .side,
        f.edges.single.side,
      );
      // Fitting again changes nothing.
      expect(f.fitted().edges.single, same(f.edges.single));
      // Even ones don't say a side, unless it was given before.
      expect(f.withExtra(null).fitted().edges.single.side, f.edges.single.side);
    });

    test('measure along the face that all their edges share', () {
      final s = block(30).build();
      final rim = [
        for (final e in s.edges)
          if ((e.middle.z - 10).abs() < 1e-9) e,
      ];
      final f = SolidFeature(
        kind: SolidKind.chamfer,
        sizes: const {SolidSize.distance: 2, SolidSize.secondDistance: 1},
        parts: [block(30)],
        edges: [for (final e in rim) EdgeMark.of(s, e)],
      ).fitted();
      expect(backs(f), cutBack(2, 1));
      expect(f.edges.every((e) => e.side!.z > 0.99), isTrue);
    });

    test('stay on their edge when another takes its place', () {
      final s = block(30).build();
      final top = s.edges.firstWhere(
        (e) => (e.middle - const CadVec3(15, 0, 10)).length < 1e-9,
      );
      final cut = SolidFeature(
        kind: SolidKind.chamfer,
        sizes: const {SolidSize.distance: 2},
        parts: [block(30)],
        edges: [EdgeMark.of(s, top)],
      );
      final up = cut.copyWith(
        parts: [block(30).copyWith(position: const CadVec3(0, 0, 10))],
      );
      final made = up.build();
      expect(
        made.edges.any(
          (e) => (e.middle - const CadVec3(15, 0, 18)).length < 1e-6,
        ),
        isTrue,
      );
    });

    test('find their edge by place when others were added', () {
      final cut = blend(SolidKind.chamfer, block(30), 2);
      final s = block(30).build();
      final far = s.edges.firstWhere(
        (e) => (e.middle - const CadVec3(0, 0, 5)).length < 1e-9,
      );
      final other = SolidFeature(
        kind: SolidKind.fillet,
        sizes: const {SolidSize.radius: 1},
        parts: [block(30)],
        edges: [EdgeMark.of(s, far)],
      );
      expect(
        cut.copyWith(parts: [other]).volume,
        closeTo(6000 - 20 - (1 - math.pi / 4) * 10, 0.3),
      );
    });

    test('say so when the edge is gone', () {
      final cut = blend(SolidKind.chamfer, block(30), 2);
      const ball = SolidFeature(
        kind: SolidKind.sphere,
        sizes: {SolidSize.radius: 5},
      );
      expect(
        cut.copyWith(parts: [ball]).build,
        throwsA(
          isA<SolidException>().having(
            (e) => e.message,
            'message',
            contains('no longer there'),
          ),
        ),
      );
    });

    test('seams are the edges within round faces', () {
      expect(block(30).build().seams, isEmpty);
      final s = cylinderSolid(5, 20);
      expect(s.seams, hasLength(2));
      expect(s.seams.every((e) => e.curve is LineCurve), isTrue);
    });
  });

  group('combinations', () {
    SolidFeature box(double x, {double size = 10}) => SolidFeature(
      kind: SolidKind.box,
      sizes: {
        SolidSize.length: size,
        SolidSize.width: size,
        SolidSize.height: size,
      },
      position: CadVec3(x, 0),
    );
    SolidFeature of(SolidKind kind, List<SolidFeature> parts) =>
        SolidFeature(kind: kind, sizes: const {}, parts: parts);

    test('join, cut and keep what is common', () {
      final parts = [box(0), box(4), box(8)];
      expect(of(SolidKind.union, parts).volume, closeTo(1800, 1e-6));
      expect(of(SolidKind.subtraction, parts).volume, closeTo(400, 1e-6));
      expect(of(SolidKind.intersection, parts).volume, closeTo(200, 1e-6));
      expect(of(SolidKind.union, parts).isVolumeExact, isFalse);
      expect(box(0).isVolumeExact, isTrue);
      final drilled = of(SolidKind.subtraction, [
        box(0),
        const SolidFeature(
          kind: SolidKind.cylinder,
          sizes: {SolidSize.radius: 3, SolidSize.height: 20},
          position: CadVec3(5, 5, -5),
        ),
      ]);
      const exact = 1000 - 90 * math.pi;
      expect(drilled.volume, closeTo(exact, exact * 1e-4));
      expect(drilled.volume, drilled.volume);
    });

    test('refuse to vanish', () {
      Matcher no(String words) => throwsA(
        isA<SolidException>().having(
          (e) => e.message,
          'message',
          contains(words),
        ),
      );
      expect(of(SolidKind.union, [box(0)]).build, no('two solids'));
      expect(
        of(SolidKind.subtraction, [box(0), box(-1, size: 12)]).build,
        no('Nothing would be left'),
      );
      expect(
        of(SolidKind.intersection, [box(0), box(50)]).build,
        no('Nothing would be left'),
      );
    });

    test('move as one, and come apart where they are', () {
      for (final rotation in const [
        CadVec3.zero,
        CadVec3(0.4, -1.1, 2.5),
        CadVec3(0, math.pi / 2, 0.7),
        CadVec3(0.3, -math.pi / 2),
      ]) {
        final whole = of(SolidKind.union, [
          box(0),
          of(SolidKind.subtraction, [
            box(4),
            box(8),
          ]).copyWith(rotation: const CadVec3(0, 0, 0.5)),
        ]).copyWith(position: const CadVec3(100, 20, 3), rotation: rotation);
        final parts = whole.separate();
        final apart = of(SolidKind.union, parts);
        final (a, b) = (whole.build().bounds, apart.build().bounds);
        expect((a.lo - b.lo).length, lessThan(1e-6), reason: '$rotation');
        expect((a.hi - b.hi).length, lessThan(1e-6), reason: '$rotation');
        final back = SolidFeature.fromJson(
          jsonDecode(jsonEncode(whole.toJson())),
        );
        expect(back.build().bounds.hi, a.hi);
        expect(back.parts.last.parts, hasLength(2));
      }
    });
  });
}
