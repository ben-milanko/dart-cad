import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart';
import 'package:test/test.dart';

/// Turned by [yaw] about Z, then tilted by [tilt] about X.
CadVec3 _turned(CadVec3 p, double yaw, double tilt) {
  final c = math.cos(yaw), s = math.sin(yaw);
  final x = p.x * c - p.y * s, y = p.x * s + p.y * c;
  final d = math.cos(tilt), t = math.sin(tilt);
  return CadVec3(x, y * d - p.z * t, y * t + p.z * d);
}

/// A room of 5 by 4 by 2.5 m in millimetres, with a table, as points
/// [noise] off.
CadScan _room({
  int points = 60000,
  double noise = 3,
  double yaw = 0,
  double tilt = 0,
}) {
  final r = math.Random(4);
  double off() =>
      noise *
      math.sqrt(-2 * math.log(1 - r.nextDouble())) *
      math.cos(2 * math.pi * r.nextDouble());
  final out = Float32List(points * 3);
  for (var i = 0; i < points; i++) {
    final a = r.nextDouble(), b = r.nextDouble();
    final p = switch (r.nextInt(12)) {
      < 4 => CadVec3(a * 5000, b * 4000, off()),
      < 6 => CadVec3(a * 5000, b * 4000, 2500 + off()),
      6 || 7 => CadVec3(a * 5000, off(), b * 2500),
      8 || 9 => CadVec3(off(), a * 4000, b * 2500),
      10 => CadVec3(5000 + off(), a * 4000, b * 2500),
      _ => CadVec3(1000 + a * 1500, 1000 + b * 800, 740 + off()),
    };
    final q = _turned(p, yaw, tilt);
    out[i * 3] = q.x;
    out[i * 3 + 1] = q.y;
    out[i * 3 + 2] = q.z;
  }
  return CadScan(points: out);
}

/// The outside of a box as a mesh of 12 triangles.
CadScan _box(double x, double y, double z, {double yaw = 0, double tilt = 0}) {
  final points = Float32List(24);
  for (var i = 0; i < 8; i++) {
    final p = _turned(
      CadVec3(i & 1 == 0 ? 0 : x, i & 2 == 0 ? 0 : y, i & 4 == 0 ? 0 : z),
      yaw,
      tilt,
    );
    points[i * 3] = p.x;
    points[i * 3 + 1] = p.y;
    points[i * 3 + 2] = p.z;
  }
  return CadScan(
    points: points,
    triangles: Int32List.fromList([
      ...[0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 1, 4, 1, 5, 4],
      ...[2, 6, 3, 3, 6, 7, 0, 4, 2, 2, 4, 6, 1, 3, 5, 3, 7, 5],
    ]),
  );
}

double _degrees(CadVec3 a, CadVec3 b) =>
    math.acos((a.dot(b) / (a.length * b.length)).abs().clamp(0, 1)) *
    180 /
    math.pi;

void main() {
  test('finds the plane of a noisy floor far better than a point is', () {
    final room = _room();
    final s = flatSurfaceAt(room, const CadVec3(3500, 3000, 4))!;
    expect(_degrees(s.normal, CadVec3.unitZ), lessThan(0.02));
    expect(s.heightOf(const CadVec3(2000, 2000)).abs(), lessThan(0.5));
    expect(s.roughness, closeTo(3, 0.5));
    expect(s.reach, greaterThan(1000));
  });

  test('stays on the wall that was clicked, also near its edge', () {
    final room = _room();
    final s = flatSurfaceAt(room, const CadVec3(2, 200, 150))!;
    expect(_degrees(s.normal, const CadVec3(1, 0)), lessThan(0.1));
    expect(s.heightOf(const CadVec3(0, 2000, 1000)).abs(), lessThan(1.5));
    expect(s.facing(const CadVec3(1, 0)).normal.x, greaterThan(0.99));
    expect(s.facing(const CadVec3(-1, 0)).normal.x, lessThan(-0.99));
  });

  test('is exact on the few large triangles of a drawn part', () {
    final s = flatSurfaceAt(_box(80, 50, 30), const CadVec3(40, 25, 30))!;
    expect(_degrees(s.normal, CadVec3.unitZ), lessThan(1e-3));
    expect(s.point.z, closeTo(30, 1e-4));
    // Next to an edge too.
    final side = flatSurfaceAt(_box(80, 50, 30), const CadVec3(80, 49.5, 9))!;
    expect(_degrees(side.normal, const CadVec3(1, 0)), lessThan(1e-3));
  });

  test('finds nothing flat on a ball, and nothing where nothing is', () {
    final r = math.Random(2);
    final points = Float32List(6000);
    for (var i = 0; i < 2000; i++) {
      final z = r.nextDouble() * 2 - 1, a = r.nextDouble() * 2 * math.pi;
      final c = math.sqrt(1 - z * z);
      points[i * 3] = c * math.cos(a);
      points[i * 3 + 1] = c * math.sin(a);
      points[i * 3 + 2] = z;
    }
    final ball = CadScan(points: points);
    final s = flatSurfaceAt(ball, const CadVec3(0, 0, 1));
    // A small piece of a ball is nearly flat, but it isn't followed.
    expect(s == null || s.reach < 0.7, isTrue);
    expect(flatSurfaceAt(ball, const CadVec3(100, 0)), isNull);
    expect(
      flatSurfaceAt(CadScan(points: Float32List(0)), CadVec3.zero),
      isNull,
    );
    expect(lieOf(CadScan(points: Float32List(0))), isNull);
    // In a line there is no telling which way it faces.
    final line = Float32List(300);
    for (var i = 0; i < 100; i++) {
      line[i * 3] = i.toDouble();
    }
    expect(flatSurfaceAt(CadScan(points: line), const CadVec3(50, 0)), isNull);
  });

  group('how a scan lies', () {
    test('a room that is askew and tilted', () {
      const yaw = 0.3, tilt = 0.12;
      final lie = lieOf(_room(yaw: yaw, tilt: tilt))!;
      CadVec3 real(CadVec3 p) => _turned(p, yaw, tilt);
      expect(_degrees(lie.floor.normal, real(CadVec3.unitZ)), lessThan(0.05));
      expect(lie.floor.normal.z, greaterThan(0));
      // The floor, not the table or the ceiling.
      expect(lie.floor.heightOf(real(CadVec3.zero)).abs(), lessThan(2));
      final along = lie.along!;
      expect(along.dot(lie.floor.normal).abs(), lessThan(1e-6));
      final off = _degrees(along, real(const CadVec3(1, 0)));
      expect(math.min(off, 90 - off), lessThan(0.3));
    });

    test('a part of triangles', () {
      final lie = lieOf(_box(80, 50, 30, yaw: -0.4, tilt: 0.2))!;
      expect(
        _degrees(lie.floor.normal, _turned(CadVec3.unitZ, -0.4, 0.2)),
        lessThan(0.01),
      );
      expect(lie.floor.heightOf(CadVec3.zero).abs(), lessThan(1e-3));
      final off = _degrees(lie.along!, _turned(const CadVec3(1, 0), -0.4, 0.2));
      expect(math.min(off, 90 - off), lessThan(0.01));
    });

    test('a floor without walls has no direction', () {
      final r = math.Random(1);
      final points = Float32List(30000);
      for (var i = 0; i < 10000; i++) {
        points[i * 3] = r.nextDouble() * 100;
        points[i * 3 + 1] = r.nextDouble() * 100;
      }
      final lie = lieOf(CadScan(points: points))!;
      expect(_degrees(lie.floor.normal, CadVec3.unitZ), lessThan(0.01));
      expect(lie.along, isNull);
    });

    test('nothing level', () {
      expect(lieOf(_box(80, 50, 30, tilt: math.pi / 4)), isNull);
    });
  });
}
