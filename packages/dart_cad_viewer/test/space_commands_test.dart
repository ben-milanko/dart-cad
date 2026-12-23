// 3DMOVE, 3DROTATE, ROTATE3D, 3DSCALE, MIRROR3D, 3DARRAY and ALIGN, typed
// over the plan and clicked while the drawing is turned in space.
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();
const line = CadLine(_p, start: CadVec3(0, 0), end: CadVec3(10, 0));
const ring = CadCircle(_p, center: CadVec3(50, 50), radius: 10);
const post = CadLine(_p, start: CadVec3(80, 0), end: CadVec3(80, 0, 40));

CadViewController ctl([List<CadEntity> es = const [line]]) {
  final c = CadViewController(CadDrawing(modelSpace: [...es]));
  c.attachViewport(const Size(800, 800));
  c.osnapOn = false;
  c.polarOn = false;
  c.select([es.first]);
  return c;
}

void type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

/// Undoes, and selects the first object again.
void back(CadViewController c) {
  c.undo();
  c.select([c.entities.first]);
}

void near(CadVec3 a, CadVec3 b, [double by = 1e-6]) =>
    expect((a - b).length, lessThan(by), reason: '$a, not $b');

void isLine(CadEntity e, CadVec3 from, CadVec3 to) {
  near((e as CadLine).start, from);
  near(e.end, to);
}

void main() {
  group('typed', () {
    test('3DMOVE goes up by coordinates and along an axis by a number', () {
      final c = ctl();
      type(c, ['3DMOVE', '0,0,5', '@1,2,3']);
      isLine(
        c.entities.single,
        const CadVec3(1, 2, 3),
        const CadVec3(11, 2, 3),
      );
      expect(c.command, isNull);
      expect(c.undoLabel, 'Move');
      type(c, ['3M', '0,0', 'Z', '-20']);
      isLine(
        c.entities.single,
        const CadVec3(1, 2, -17),
        const CadVec3(11, 2, -17),
      );
      back(c);
      // Another axis, none, and copies.
      type(c, ['3M', '0,0', 'x', 'F', 'Y', 'C', '10', '20', '']);
      expect(c.entities, hasLength(3));
      isLine(
        c.entities.last,
        const CadVec3(1, 22, 3),
        const CadVec3(11, 22, 3),
      );
    });

    test('MOVE keeps to its two points as before', () {
      final c = ctl();
      type(c, ['M', '0,0', '5,5']);
      isLine(c.entities.single, const CadVec3(5, 5), const CadVec3(15, 5));
      type(c, ['M', '0,0,0', '0,0,7']);
      expect((c.entities.single as CadLine).start.z, 7);
    });

    test('3DROTATE turns about an axis through a point', () {
      final c = ctl();
      type(c, ['3DROTATE', '0,0', 'Y', '90']);
      isLine(c.entities.single, CadVec3.zero, const CadVec3(0, 0, -10));
      back(c);
      // Enter is up; the axis can also go to a point.
      type(c, ['3R', '0,0', '', '90']);
      isLine(c.entities.single, CadVec3.zero, const CadVec3(0, 10));
      back(c);
      type(c, ['3R', '0,0', '0,-1,0', 'C', '90']);
      expect(c.entities, hasLength(2));
      isLine(c.entities.last, CadVec3.zero, const CadVec3(0, 0, 10));
    });

    test('3DROTATE takes the angle from two points', () {
      final c = ctl();
      type(c, ['3R', '0,0', 'X', '0,1,0', '0,0,1']);
      expect(c.command, isNull);
      isLine(c.entities.single, CadVec3.zero, const CadVec3(10, 0));
      type(c, ['3R', '0,0', 'Y', '1,0,0', '0,0,1']);
      isLine(c.entities.single, CadVec3.zero, const CadVec3(0, 0, 10));
    });

    test('ROTATE3D takes its axis from points, the drawing or an object', () {
      final c = ctl([line, ring, post]);
      type(c, ['ROTATE3D', '0,0', '0,5', '-90']);
      isLine(c.entities.first, CadVec3.zero, const CadVec3(0, 0, 10));
      back(c);
      type(c, ['ROTATE3D', 'Y', '10,0,0', '180']);
      isLine(c.entities.first, const CadVec3(20, 0), const CadVec3(10, 0));
      back(c);
      type(c, ['ROTATE3D', 'V', '', '90']);
      isLine(c.entities.first, CadVec3.zero, const CadVec3(0, 10));
      back(c);
      type(c, ['ROTATE3D', 'O']);
      c.tapAt(c.toScreen(const Offset(60, 50)));
      type(c, ['180']);
      isLine(c.entities.first, const CadVec3(100, 100), const CadVec3(90, 100));
    });

    test('an object without an axis or a plane says so', () {
      const text = CadText(_p, text: 'MMMM', position: CadVec3.zero, height: 9);
      final c = ctl([text]);
      type(c, ['ROTATE3D', 'O']);
      c.tapAt(c.toScreen(const Offset(5, 4)));
      expect(c.history.last, 'That has no axis');
      c.cancel();
      type(c, ['MIRROR3D', 'O']);
      c.tapAt(c.toScreen(const Offset(5, 4)));
      expect(c.history.last, "That isn't flat");
    });

    test('3DSCALE scales up from its point', () {
      final c = ctl([post]);
      type(c, ['3DSCALE', '80,0,10', '2']);
      isLine(
        c.entities.single,
        const CadVec3(80, 0, -10),
        const CadVec3(80, 0, 70),
      );
      type(c, ['3S', '80,0,-10', 'R', '80', '40']);
      isLine(
        c.entities.single,
        const CadVec3(80, 0, -10),
        const CadVec3(80, 0, 30),
      );
    });

    test('MIRROR3D mirrors in any plane', () {
      final c = ctl([post]);
      type(c, ['MIRROR3D', 'XY', '', 'Y']);
      isLine(
        c.entities.single,
        const CadVec3(80, 0),
        const CadVec3(80, 0, -40),
      );
      type(c, ['MIRROR3D', 'YZ', '100,0', 'N']);
      expect(c.entities, hasLength(2));
      isLine(
        c.entities.last,
        const CadVec3(120, 0),
        const CadVec3(120, 0, -40),
      );
      back(c);
      type(c, ['MIRROR3D', 'ZX', '0,10', '']);
      expect((c.entities.last as CadLine).start.y, 20);
      back(c);
      type(c, ['MIRROR3D', '0,0,1', '1,0,1', '0,1,1', 'Y']);
      isLine(
        c.entities.single,
        const CadVec3(80, 0, 2),
        const CadVec3(80, 0, 42),
      );
      back(c);
      type(c, ['MIRROR3D', 'Z', '0,0,-5', '0,0,3', 'Y']);
      near((c.entities.single as CadLine).start, const CadVec3(80, 0, -10));
      back(c);
      type(c, ['MIRROR3D', 'V', '0,0,-20', 'Y']);
      isLine(
        c.entities.single,
        const CadVec3(80, 0, -40),
        const CadVec3(80, 0),
      );
    });

    test('MIRROR3D takes a plane from what is flat', () {
      for (final (e, at) in <(CadEntity, Offset)>[
        (ring, const Offset(60, 50)),
        (
          const CadArc(
            _p,
            center: CadVec3(50, 50),
            radius: 10,
            startAngle: -1,
            endAngle: 1,
          ),
          const Offset(60, 50),
        ),
        (
          const CadEllipse(
            _p,
            center: CadVec3(50, 50),
            majorAxis: CadVec3(10, 0),
            ratio: 0.5,
            startParam: 0,
            endParam: 2 * math.pi,
          ),
          const Offset(60, 50),
        ),
        (
          const CadPolyline(
            _p,
            vertices: [CadPolylineVertex(40, 50), CadPolylineVertex(60, 50)],
          ),
          const Offset(50, 50),
        ),
        (
          const CadFace(
            _p,
            corners: [
              CadVec3(40, 50),
              CadVec3(60, 50),
              CadVec3(60, 60),
              CadVec3(40, 60),
            ],
          ),
          const Offset(50, 50),
        ),
      ]) {
        final c = ctl([post, e]);
        type(c, ['MIRROR3D', 'O']);
        c.tapAt(c.toScreen(at));
        type(c, ['Y']);
        near((c.entities.first as CadLine).end, const CadVec3(80, 0, -40));
      }
    });

    test('3DARRAY makes rows, columns and levels', () {
      final c = ctl();
      type(c, ['3DARRAY', 'R', '2', '3', '2', '5', '20', '7']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(12));
      expect(
        {for (final e in c.entities.cast<CadLine>()) e.start},
        {
          for (final x in [0.0, 20.0, 40.0])
            for (final y in [0.0, 5.0])
              for (final z in [0.0, 7.0]) CadVec3(x, y, z),
        },
      );
      back(c);
      expect(c.entities, hasLength(1));
      // Enter takes what the prompt offers.
      type(c, ['3A', '', '', '', '3', '', '']);
      expect(c.entities, hasLength(12));
      expect((c.entities[1] as CadLine).start, const CadVec3(15, 0));
      expect(c.commandInput('3A') && !c.commandInput('0'), isTrue);
    });

    test('3DARRAY goes round an axis, turning or not', () {
      final c = ctl();
      type(c, ['3A', 'P', '4', '', '', '0,0', 'Y']);
      expect(c.entities, hasLength(4));
      isLine(c.entities[1], CadVec3.zero, const CadVec3(0, 0, -10));
      isLine(c.entities[2], CadVec3.zero, const CadVec3(-10, 0));
      back(c);
      type(c, ['3A', 'P', '3', '180', 'N', '0,0', '0,0,1']);
      isLine(c.entities[1], const CadVec3(-5, 5), const CadVec3(5, 5));
      isLine(c.entities[2], const CadVec3(-10, 0), CadVec3.zero);
      back(c);
      type(c, ['3A', 'P', '', '', 'Y', '0,0', '']);
      expect(c.entities, hasLength(6));
    });

    test('ALIGN stands things up', () {
      final c = ctl();
      type(c, ['3DALIGN', '0,0,0', '5,5,5', '10,0,0', '5,5,9', '', 'N']);
      isLine(
        c.entities.single,
        const CadVec3(5, 5, 5),
        const CadVec3(5, 5, 15),
      );
    });
  });

  group('while turned', () {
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

    Future<void> start(WidgetTester t, List<CadEntity> es) async {
      scene = CadSceneController(CadViewController(CadDrawing(modelSpace: es)));
      c().polarOn = false;
      await show(t);
      scene.fit(CadSceneController.southWest);
      c().zoomBy(0.6);
      await show(t);
      c().select([es.first]);
      await t.pump();
    }

    Future<void> click(WidgetTester t, CadVec3 p) async {
      final at = scene.project(p) + const Offset(1, 1);
      c().hover(at);
      await t.pump();
      await t.tapAt(at, kind: PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 400));
    }

    const beam = CadLine(_p, start: CadVec3(0, 0), end: CadVec3(60, 0));

    testWidgets('MOVE goes from a low end to a high one', (t) async {
      await start(t, [beam, post]);
      c().runCommand('MOVE');
      await click(t, const CadVec3(60, 0));
      await click(t, const CadVec3(80, 0, 40));
      isLine(
        c().entities.first,
        const CadVec3(20, 0, 40),
        const CadVec3(80, 0, 40),
      );
    });

    testWidgets('kept to Z the pointer moves things up', (t) async {
      await start(t, [beam, post]);
      type(c(), ['3DMOVE', '0,0', 'Z']);
      c().osnapOn = false;
      c().hover(scene.project(const CadVec3(0, 0, 25)));
      await t.pump();
      final p = c().pointer.value!;
      near(p.inSpace, const CadVec3(0, 0, 25));
      expect(c().command!.readout(p.point), '25.00');
      final m = c().command!.previewMatrix(p.point)!;
      expect(m.tz, closeTo(25, 1e-6));
      // Something snapped to says how far.
      c().osnapOn = true;
      await click(t, const CadVec3(80, 0, 40));
      isLine(
        c().entities.first,
        const CadVec3(0, 0, 40),
        const CadVec3(60, 0, 40),
      );
    });

    testWidgets('3DROTATE is clicked round its axis', (t) async {
      await start(t, [beam, post]);
      c().osnapOn = false;
      type(c(), ['3DROTATE', '0,0', 'Y', '1,0,0']);
      c().orthoOn = true;
      c().hover(scene.project(const CadVec3(3, 0, 50)));
      await t.pump();
      expect(c().command!.readout(c().pointer.value!.point), '-90.0°');
      final at = scene.project(const CadVec3(3, 0, 50));
      await t.tapAt(at, kind: PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 400));
      isLine(c().entities.first, CadVec3.zero, const CadVec3(0, 0, 60));
    });

    /// The middle of what shows for [h], on the screen.
    Offset on(CadHandle h) {
      final s = c().handles!.shape(h);
      return s.length == 4
          ? (s[0] + s[2]) / 2
          : s.length == 2
          ? Offset.lerp(s[0], s[1], 0.7)!
          : s[s.length ~/ 2];
    }

    Future<void> drag(WidgetTester t, Offset from, Offset to) async {
      final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
      await g.moveTo(Offset.lerp(from, to, 0.5)!);
      await g.moveTo(to);
      await t.pump();
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
    }

    testWidgets('dragging an arrow moves things along it', (t) async {
      await start(t, [beam, post]);
      c().osnapOn = false;
      const up = CadHandle(CadHandleKind.move, 2);
      final from = on(up);
      c().hover(from);
      expect(c().pointer.value!.handle, up);
      expect(c().pointer.value!.hover, isNull);
      final mid = scene.project(const CadVec3(30, 0));
      final by = scene.project(const CadVec3(30, 0, 25)) - mid;
      await drag(t, from, from + by);
      expect(c().command, isNull);
      isLine(
        c().entities.first,
        const CadVec3(0, 0, 25),
        const CadVec3(60, 0, 25),
      );
      expect(c().undoLabel, 'Move');
      // The handles went along.
      near(c().handles!.at, const CadVec3(30, 0, 25));
    });

    testWidgets('a clicked arrow waits for a number', (t) async {
      await start(t, [beam, post]);
      await t.tapAt(
        on(const CadHandle(CadHandleKind.move, 1)),
        kind: PointerDeviceKind.mouse,
      );
      await t.pump(const Duration(milliseconds: 400));
      expect(c().command, isA<MoveCommand>());
      expect(c().handles, isNull);
      type(c(), ['-12.5']);
      isLine(
        c().entities.first,
        const CadVec3(0, -12.5),
        const CadVec3(60, -12.5),
      );
      // Clicked twice in the same place, nothing moves.
      final at = on(const CadHandle(CadHandleKind.slide, 2));
      final before = c().entities.first;
      for (var i = 0; i < 2; i++) {
        await t.tapAt(at, kind: PointerDeviceKind.mouse);
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(c().command, isNull);
      expect(c().entities.first, same(before));
    });

    testWidgets('by a handle, only a snap asked for goes off course', (
      t,
    ) async {
      await start(t, [beam, post]);
      final from = on(const CadHandle(CadHandleKind.move, 2));
      final top = scene.project(const CadVec3(80, 0, 40));
      c().beginHandle(from);
      c().hover(top);
      expect(c().pointer.value!.snap, isNull);
      type(c(), ['END']);
      c().hover(top);
      expect(c().command!.readout(c().pointer.value!.point), '40.00');
      await t.tapAt(top, kind: PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 400));
      expect((c().entities.first as CadLine).start.z, closeTo(40, 1e-6));
      // A snap where the pointer already is, is taken.
      c().beginHandle(on(const CadHandle(CadHandleKind.move, 0)));
      c().hover(scene.project(const CadVec3(80, 0, 40)));
      expect(c().pointer.value!.snap, isNotNull);
    });

    testWidgets('the arcs turn and the square scales', (t) async {
      await start(t, [beam, post]);
      c().osnapOn = false;
      await t.tapAt(
        on(const CadHandle(CadHandleKind.turn, 1)),
        kind: PointerDeviceKind.mouse,
      );
      await t.pump(const Duration(milliseconds: 400));
      type(c(), ['90']);
      isLine(
        c().entities.first,
        const CadVec3(30, 0, 30),
        const CadVec3(30, 0, -30),
      );
      final all = c().handles!;
      final size = all.sizeAt;
      await drag(t, size, all.center + (size - all.center) * 2);
      isLine(
        c().entities.first,
        const CadVec3(30, 0, 60),
        const CadVec3(30, 0, -60),
      );
      await t.tapAt(c().handles!.sizeAt, kind: PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 400));
      expect(c().commandPrompt, contains('scale factor'));
      type(c(), ['0.5']);
      expect((c().entities.first as CadLine).start.z, closeTo(30, 1e-6));
    });

    testWidgets('3DMOVE and 3DROTATE take their axis from a handle', (t) async {
      await start(t, [beam, post]);
      type(c(), ['3DMOVE', '0,0']);
      await t.tapAt(
        on(const CadHandle(CadHandleKind.move, 2)),
        kind: PointerDeviceKind.mouse,
      );
      await t.pump(const Duration(milliseconds: 400));
      type(c(), ['8']);
      expect((c().entities.first as CadLine).start.z, 8);
      type(c(), ['3DROTATE', '0,0,8']);
      final ring = on(const CadHandle(CadHandleKind.turn, 1));
      c().hover(ring);
      expect(c().pointer.value!.handle!.axis, 1);
      await t.tapAt(ring, kind: PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 400));
      type(c(), ['-90']);
      isLine(
        c().entities.first,
        const CadVec3(0, 0, 8),
        const CadVec3(0, 0, 68),
      );
    });

    testWidgets('handles hide what is seen from its end or edge', (t) async {
      await start(t, [beam, post]);
      scene.fit(CadSceneController.top);
      await show(t);
      final shown = c().handles!.shown;
      expect(shown, isNot(contains(const CadHandle(CadHandleKind.move, 2))));
      expect(shown, contains(const CadHandle(CadHandleKind.turn, 2)));
      expect(shown, isNot(contains(const CadHandle(CadHandleKind.turn, 0))));
      c().select(const []);
      expect(c().handles, isNull);
      c().lens = null;
      c().select([c().entities.first]);
      expect(c().handles, isNull);
    });

    testWidgets('an axis seen from its end asks to turn the view', (t) async {
      await start(t, [beam, post]);
      c().lens = null;
      type(c(), ['3DMOVE', '0,0', 'Z']);
      c().tapAt(const Offset(100, 100));
      expect(c().history.last, startsWith('Turn the view a little'));
      expect(c().command, isNotNull);
      type(c(), ['5']);
      expect((c().entities.first as CadLine).start.z, 5);
    });
  });

  test('holds find the nearest point and the one under the pointer', () {
    const h = CadLineHold(CadVec3(1, 2, 3), CadVec3(1, 0));
    near(h.nearest(const CadVec3(9, 9, 9)), const CadVec3(9, 2, 3));
    near(
      h.under(null, Offset.zero, const Offset(7, 9))!,
      const CadVec3(7, 2, 3),
    );
    const f = CadPlaneHold(CadVec3(0, 0, 4), CadVec3.unitZ);
    near(f.nearest(const CadVec3(9, 9, 9)), const CadVec3(9, 9, 4));
    near(
      f.under(null, Offset.zero, const Offset(7, 9))!,
      const CadVec3(7, 9, 4),
    );
    const edge = CadPlaneHold(CadVec3.zero, CadVec3(1, 0));
    expect(edge.under(null, Offset.zero, const Offset(7, 9)), isNull);
  });
}
