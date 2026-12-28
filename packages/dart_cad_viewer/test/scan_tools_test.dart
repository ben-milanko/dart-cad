import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_edit/cad_edit.dart' show CadOsnapMode;
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// How the scanner stood: turned, tilted and somewhere else.
final _stood =
    Frame3(
      const CadVec3(300, -200, 1500),
      Frame3.world.x,
      Frame3.world.y,
      Frame3.world.z,
    ).moveFrame(
      turnAbout(
        CadVec3.zero,
        CadVec3.unitZ,
        0.35,
      ).moveFrame(turnAbout(CadVec3.zero, const CadVec3(1, 0), 0.08)),
    );

/// The floor and two walls of a room of 5 by 4 by 2.5 m, and a step of
/// 180 mm, seen by a scanner with 2 mm of noise. The far walls are missing,
/// so that it can be looked into.
CadScan _room() {
  final r = math.Random(7);
  const n = 60000;
  final out = Float32List(n * 3);
  for (var i = 0; i < n; i++) {
    final a = r.nextDouble(), b = r.nextDouble();
    final e = (r.nextDouble() + r.nextDouble() - 1) * 4;
    final p = _stood.movePoint(switch (i % 8) {
      < 4 => CadVec3(a * 5000, b * 4000, e),
      4 => CadVec3(3000 + a * 1500, 1000 + b * 1500, 180 + e),
      5 || 6 => CadVec3(a * 5000, 4000 + e, b * 2500),
      _ => CadVec3(5000 + e, a * 4000, b * 2500),
    });
    out[i * 3] = p.x;
    out[i * 3 + 1] = p.y;
    out[i * 3 + 2] = p.z;
  }
  return CadScan(points: out);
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

CadDrawing _scanned() => scanDrawing(
  'room.ply',
  _room(),
  const CadScanSetup(units: CadUnits.millimeters, yUp: false),
);

/// Where a point of the room is in the drawing now.
CadVec3 _now(CadViewController c, CadVec3 p) => placeOfInsert(
  c.entities.whereType<CadInsert>().single,
  CadVec3.zero,
)!.movePoint(_stood.movePoint(p));

void main() {
  testWidgets('a scan is lined up by three clicks', (t) async {
    final (c, scene) = await _show(t, _scanned());
    Future<void> click(CadVec3 p) async {
      final now = _now(c, p);
      // Picking goes by what is drawn, which comes later than the move.
      for (var i = 0; i < 50; i++) {
        final hit = scene.pick(scene.project(now));
        if (hit != null && (hit.point - now).length < 100) break;
        await _drawn(t);
      }
      c.tapAt(scene.project(now));
      await _drawn(t);
    }

    c.runCommand('SCANALIGN');
    expect(c.command!.prompt, contains('floor'));
    await click(const CadVec3(2000, 2000));
    final a = _now(c, CadVec3.zero), b = _now(c, const CadVec3(5000, 4000));
    expect(a.z.abs(), lessThan(1.5));
    expect(b.z.abs(), lessThan(1.5));

    // Only what is upright says which way it is turned.
    await click(const CadVec3(1000, 1000));
    expect(c.history.last, contains('upright'));
    await click(const CadVec3(2500, 4000, 1200));
    final x = _now(c, const CadVec3(5000, 0)) - _now(c, CadVec3.zero);
    final across = math.min(x.x.abs(), x.y.abs());
    expect(across, lessThan(3));

    await click(const CadVec3(3700, 1700, 180));
    expect(c.command, isNull);
    final zero = _now(c, const CadVec3(3700, 1700, 180));
    expect(zero.z, closeTo(180, 2));
    expect(Offset(zero.x, zero.y).distance, lessThan(80));

    // Each was an edit of its own.
    c.undo();
    c.undo();
    c.undo();
    expect(_now(c, CadVec3.zero), _stood.movePoint(CadVec3.zero));
    expect(c.canUndo, isFalse);
  });

  testWidgets('a scan lines itself up', (t) async {
    final (c, _) = await _show(t, _scanned());
    c.runCommand('SCANALIGN');
    expect(c.command!.keywords, ['Automatic']);
    c.commandInput('A');
    expect(c.command!.prompt, contains('Looking'));
    // Nothing else goes on meanwhile.
    c.enter();
    expect(c.commandInput('A'), isFalse);
    for (var i = 0; i < 100 && c.command!.prompt.contains('Looking'); i++) {
      await _drawn(t);
    }
    expect(c.command!.prompt, contains('X 0'));
    c.enter();
    expect(c.command, isNull);
    for (final p in const [CadVec3.zero, CadVec3(5000, 4000)]) {
      expect(_now(c, p).z.abs(), lessThan(1.5));
    }
    final x = _now(c, const CadVec3(5000, 0)) - _now(c, CadVec3.zero);
    expect(math.min(x.x.abs(), x.y.abs()), lessThan(3));
  });

  testWidgets('steps can be left out, and it needs a scan', (t) async {
    final (c, _) = await _show(t, _scanned());
    c.runCommand('SCANALIGN');
    c.enter();
    expect(c.command!.prompt, contains('wall'));
    c.enter();
    c.enter();
    expect(c.command, isNull);
    expect(c.canUndo, isFalse);
    c.lens = null;
    c.runCommand('SCANALIGN');
    expect(c.command, isNull);
    expect(c.history.last, contains('3D scan'));
  });

  testWidgets('measures between surfaces of a scan', (t) async {
    final (c, scene) = await _show(t, _scanned());
    c.runCommand('DIST');
    c.measureTap(scene.project(_now(c, const CadVec3(1500, 1500))));
    expect(c.measureFrom, isNotNull);
    final up = scene.project(_now(c, const CadVec3(3700, 1700, 180)));
    c.hover(up);
    expect(c.pointer.value!.spot, isNotNull);
    c.measureTap(up);
    final m = c.measurement!;
    expect(m.distance, closeTo(math.sqrt(2200 * 2200 + 200 * 200), 80));
    // Far nearer than the points are to each other.
    expect(m.gap, closeTo(180, 1.5));
    expect(c.history.last, contains('Between surfaces'));

    // The floor and a wall are no distance apart.
    c.measureTap(scene.project(_now(c, const CadVec3(1500, 1500))));
    c.measureTap(scene.project(_now(c, const CadVec3(2500, 4000, 1200))));
    expect(c.measurement!.gap, isNull);
  });

  testWidgets('measures from corner to corner of a part', (t) async {
    final part = PartSource.solids([
      const SolidFeature(
        kind: SolidKind.box,
        sizes: {
          SolidSize.length: 80,
          SolidSize.width: 50,
          SolidSize.height: 30,
        },
      ),
    ], units: CadUnits.millimeters);
    final d = CadDrawing(
      units: CadUnits.millimeters,
      blocks: {'P': part.block('P')!},
      modelSpace: [
        CadInsert(const CadEntityProps(), block: 'P', position: CadVec3.zero),
      ],
    );
    final (c, scene) = await _show(t, d);
    final box = CadBounds();
    var top = 0.0;
    for (final i in scene.scene.items) {
      final o = scene.scene.origin;
      box
        ..add(i.low.x + o.x, i.low.y + o.y)
        ..add(i.high.x + o.x, i.high.y + o.y);
      top = math.max(top, i.high.z + o.z);
    }
    c.runCommand('DI');
    // From the top corner at the back to the one in front.
    c.measureTap(scene.project(CadVec3(box.minX, box.minY, top)));
    c.measureTap(scene.project(CadVec3(box.maxX, box.minY, top - 30)));
    final m = c.measurement!;
    expect(m.dx, closeTo(80, 1e-6));
    expect(m.dz, closeTo(-30, 1e-6));
    expect(m.distance, closeTo(math.sqrt(6400 + 900), 1e-6));
    expect(m.gap, isNull);
  });

  testWidgets('new lines start on what was scanned', (t) async {
    final (c, scene) = await _show(t, _scanned());
    final on = scene.project(_now(c, const CadVec3(2500, 4000, 1200)));
    c
      ..osnapOn = true
      ..runCommand('LINE')
      ..hover(on);
    final p = c.pointer.value!;
    expect(p.snapMode, CadOsnapMode.nearest);
    // On the wall, though that is upright.
    (double, double) of(CadPointer p) {
      final back = placeOfInsert(
        c.entities.whereType<CadInsert>().single,
        CadVec3.zero,
      )!.inverse.movePoint(CadVec3(p.snap!.dx, p.snap!.dy, p.height));
      final r = _stood.inverse.movePoint(back);
      return (r.y, r.z);
    }

    final (y, z) = of(p);
    expect(y, closeTo(4000, 1.5));
    expect(z, closeTo(1200, 80));

    // With snaps off it only says how high.
    c
      ..osnapOn = false
      ..hover(on);
    expect(c.pointer.value!.snap, isNull);
    expect(c.pointer.value!.height, closeTo(p.height, 1));
  });
}
