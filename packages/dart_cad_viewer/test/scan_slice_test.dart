import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/cad_scan_slice.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Two walls at a corner, 5 and 4 m long and 2.5 m high, and the floor, seen
/// with 2 mm of noise. In metres, as scanners
/// write; the drawing is in millimetres.
CadScan _corner() {
  final r = math.Random(5);
  const n = 90000;
  final out = Float32List(n * 3);
  for (var i = 0; i < n; i++) {
    final a = r.nextDouble(), b = r.nextDouble();
    final e = (r.nextDouble() + r.nextDouble() - 1) * 0.004;
    final p = switch (i % 3) {
      0 => CadVec3(a * 5, b * 4, e),
      1 => CadVec3(a * 5, 4 + e, b * 2.5),
      _ => CadVec3(5 + e, a * 4, b * 2.5),
    };
    out[i * 3] = p.x;
    out[i * 3 + 1] = p.y;
    out[i * 3 + 2] = p.z;
  }
  return CadScan(points: out);
}

/// A plate of 80 by 50 by 10 with a round hole of 20 through its middle, as
/// triangles.
CadScan _plate() {
  final points = <double>[];
  final triangles = <int>[];
  int at(double x, double y, double z) {
    points.addAll([x, y, z]);
    return points.length ~/ 3 - 1;
  }

  const n = 72;
  (double, double) rim(int i) {
    final a = i * 2 * math.pi / n;
    final x = math.cos(a), y = math.sin(a);
    // The nearest go to the corners themselves.
    if ((x.abs() * 25 - y.abs() * 40).abs() < 2) {
      return (40 + 40 * x.sign, 25 + 25 * y.sign);
    }
    final k = math.min(40 / x.abs(), 25 / y.abs());
    return (40 + x * k, 25 + y * k);
  }

  (double, double) hole(int i) {
    final a = i * 2 * math.pi / n;
    return (40 + 10 * math.cos(a), 25 + 10 * math.sin(a));
  }

  // Both rims, and the sides between them.
  for (var i = 0; i < n; i++) {
    for (final edge in [rim, hole]) {
      final (ax, ay) = edge(i);
      final (bx, by) = edge(i + 1);
      final a = at(ax, ay, 0), b = at(bx, by, 0);
      final c = at(bx, by, 10), d = at(ax, ay, 10);
      triangles.addAll([a, b, c, a, c, d]);
    }
  }
  return CadScan(
    points: Float32List.fromList(points),
    triangles: Int32List.fromList(triangles),
  );
}

Future<(CadViewController, CadSceneController)> _show(
  WidgetTester t,
  CadDrawing d,
) async {
  final c = CadViewController(d);
  final scene = CadSceneController(c);
  addTearDown(c.dispose);
  addTearDown(scene.dispose);
  await t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: CadSceneView(controller: scene),
    ),
  );
  c
    ..attachViewport(const Size(800, 600))
    ..lens = scene;
  await _drawn(t);
  return (c, scene);
}

Future<void> _drawn(WidgetTester t) async {
  await t.pump();
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await t.pump();
}

Future<void> _cut(WidgetTester t, CadViewController c) async {
  await _drawn(t);
  for (var i = 0; i < 100 && c.command!.prompt.contains('Finding'); i++) {
    await _drawn(t);
  }
  expect(c.command!.prompt, isNot(contains('Finding')));
}

List<CadEntity> _made(CadViewController c) => [
  for (final e in c.entities)
    if (e.props.layer == 'Scan slice') e,
];

void main() {
  test('a cut through triangles gives outlines and round holes', () {
    final slice = sliceScan(
      _plate(),
      origin: const CadVec3(0, 0, 4),
      x: const CadVec3(1, 0),
      y: const CadVec3(0, 1),
    );
    final made = sliceShapes(
      slice,
      const CadEntityProps(),
      scale: 2,
      elevation: 8,
    );
    expect(made, hasLength(2));
    final hole = made.whereType<CadCircle>().single;
    expect(hole.radius, closeTo(20, 0.1));
    expect(hole.center.x, closeTo(80, 0.05));
    expect(hole.center.y, closeTo(50, 0.05));
    expect(hole.center.z, 8);
    final edge = made.whereType<CadPolyline>().single;
    expect(edge.closed, isTrue);
    expect(edge.elevation, 8);
    expect(edge.vertices, hasLength(4));
    for (final v in edge.vertices) {
      expect(v.bulge, 0);
      expect(math.min(v.x.abs(), (v.x - 160).abs()), lessThan(0.1));
      expect(math.min(v.y.abs(), (v.y - 100).abs()), lessThan(0.1));
    }
  });

  testWidgets('a scan of points is cut where it is clicked', (t) async {
    final (c, scene) = await _show(
      t,
      scanDrawing(
        'room.ply',
        _corner(),
        const CadScanSetup(units: CadUnits.meters, yUp: false),
      ),
    );
    c.runCommand('SCANSLICE');
    expect(c.command!.keywords, ['Upright', 'Thickness']);
    final before = c.entities.length;
    c.tapAt(scene.project(const CadVec3(2500, 4000, 1200)));
    await _cut(t, c);
    final made = _made(c);
    expect(c.entities, hasLength(before + 1));
    expect(c.drawing.layers, contains('Scan slice'));
    final corner = made.single as CadPolyline;
    expect(corner.closed, isFalse);
    expect(corner.elevation, closeTo(1200, 50));
    expect(corner.vertices, hasLength(3));
    expect(corner.vertices[1].x, closeTo(5000, 3));
    expect(corner.vertices[1].y, closeTo(4000, 3));

    // It goes on, and each cut is undone by itself.
    c.commandInput('500');
    await _cut(t, c);
    expect(_made(c), hasLength(2));
    expect((_made(c).last as CadPolyline).elevation, 500);
    c.enter();
    expect(c.command, isNull);
    c.undo();
    expect(_made(c), hasLength(1));
    c.undo();
    expect(_made(c), isEmpty);
    expect(c.canUndo, isFalse);
  });

  testWidgets('an upright cut stands where it was cut', (t) async {
    final (c, scene) = await _show(
      t,
      scanDrawing(
        'room.ply',
        _corner(),
        const CadScanSetup(units: CadUnits.meters, yUp: false),
      ),
    );
    c.runCommand('SCANSLICE');
    c.commandInput('U');
    expect(c.command!.keywords, ['Level', 'Thickness']);
    // A height means nothing here.
    expect(c.commandInput('1'), isFalse);
    c.tapAt(scene.project(const CadVec3(1000, 2000)));
    await _drawn(t);
    expect(c.command!.keywords, isEmpty);
    // Enter takes the first point back.
    c.enter();
    c.tapAt(scene.project(const CadVec3(1000, 2000)));
    await _drawn(t);
    c.tapAt(scene.project(const CadVec3(3500, 2020)));
    await _cut(t, c);
    final cut = _made(c).single as CadPolyline;
    expect(cut.normal.y.abs(), 1);
    final (x, y, z) = ocsAxes(cut.normal);
    final at = [
      for (final v in cut.vertices) x * v.x + y * v.y + z * cut.elevation,
    ];
    expect(at, hasLength(3));
    expect(at[1].x, closeTo(5000, 5));
    expect(at[1].z, closeTo(0, 5));
    for (final p in at) {
      expect(p.y, closeTo(2000, 50));
    }
    c.commandInput('L');
    expect(c.command!.keywords.first, 'Upright');
  });

  testWidgets('the thickness can be set, and where nothing is, it says so', (
    t,
  ) async {
    final (c, scene) = await _show(
      t,
      scanDrawing(
        'room.ply',
        _corner(),
        const CadScanSetup(units: CadUnits.meters, yUp: false),
      ),
    );
    c.runCommand('SCANSLICE');
    c.commandInput('T');
    expect(c.command!.prompt, contains('thick'));
    expect(c.commandInput('0'), isFalse);
    c.commandInput('50');
    expect(c.command!.prompt, contains('height'));
    c.commandInput('T');
    c.enter();
    expect(c.command, isNotNull);
    c.commandInput('9000');
    await _cut(t, c);
    expect(c.history.last, contains('No lines'));
    expect(_made(c), isEmpty);
    expect(c.canUndo, isFalse);

    // Where it would cut shows under the pointer.
    final at = scene.project(const CadVec3(2500, 4000, 1200));
    c.hover(at);
    final shown = c.command!.preview(at).single as CadPolyline;
    expect(shown.vertices.first.z, closeTo(1200, 50));
    expect(shown.vertices, hasLength(4));
  });

  testWidgets('without a scan it says what it needs', (t) async {
    final (c, _) = await _show(t, CadDrawing());
    c.runCommand('SCANSLICE');
    expect(c.command, isNull);
    expect(_made(c), isEmpty);
  });
}
