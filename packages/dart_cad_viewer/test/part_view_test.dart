import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final part = SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  flanges: [const SheetFlange(edge: 1, length: 30)],
);

CadPartController controller() =>
    CadPartController(part.mesh(), edges: part.edges());

Widget host(CadPartController c, {ValueChanged<Offset>? onTap}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: Center(
          child: SizedBox(
            width: 400,
            height: 300,
            child: CadPartView(controller: c, onTap: onTap),
          ),
        ),
      ),
    );

/// Pumps the view, letting the engine decode the picture.
Future<void> show(WidgetTester tester, CadPartController c) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(host(c));
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await tester.pump();
}

Offset at(WidgetTester tester, Offset local) =>
    tester.getTopLeft(find.byType(CadPartView)) + local;

void main() {
  testWidgets('fits the part, draws it and picks its edges', (tester) async {
    final c = controller();
    await show(tester, c);
    for (final p in c.mesh.points) {
      expect(
        (Offset.zero & const Size(400, 300)).contains(c.toScreen(p)),
        isTrue,
      );
    }
    c.camera = OrbitCamera.top.fit(c.mesh, 400, 300);
    await tester.pump();
    final front = c.edges.firstWhere((e) => e.path.isEmpty && e.edge == 0);
    final middle = (c.toScreen(front.start) + c.toScreen(front.end)) / 2;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: at(tester, middle));
    await mouse.moveTo(at(tester, middle + const Offset(3, 3)));
    await tester.pump();
    await tester.tapAt(at(tester, middle + const Offset(3, 3)));
    await tester.pump(kDoubleTapTimeout);
    expect(c.selected, front);

    // The part changes but the edge is still there.
    c.show(part.mesh(fold: 0.5), edges: part.edges(fold: 0.5));
    expect(c.selected!.edge, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.selected, isNull);
    await tester.tapAt(at(tester, middle));
    await tester.pump(kDoubleTapTimeout);
    c.show(part.mesh());
    expect(c.selected, isNull);
    await tester.tapAt(at(tester, middle));
    await tester.pump(kDoubleTapTimeout);
    expect(c.selected, isNull, reason: 'no edges to pick');
    await mouse.moveTo(Offset.zero);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('several lines are picked and dropped again', (tester) async {
    final solid = meshSolid(boxSolid(100, 60, 40));
    final c = CadPartController(solid)
      ..lines = const [
        [CadVec3(0, 0, 40), CadVec3(100, 0, 40)],
        [CadVec3(100, 0, 40), CadVec3(100, 30, 40), CadVec3(100, 60, 40)],
        // Behind the box, seen from the front.
        [CadVec3(0, 60, 20), CadVec3(100, 60, 20)],
      ];
    var taps = 0;
    await tester.runAsync(() async {
      await tester.pumpWidget(host(c, onTap: (_) => taps++));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    Future<void> tap(CadVec3 p) async {
      await tester.tapAt(at(tester, c.toScreen(p)));
      await tester.pump(kDoubleTapTimeout);
    }

    await tap(const CadVec3(50, 0, 40));
    await tap(const CadVec3(100, 45, 40));
    expect(c.picked, {0, 1});
    await tap(const CadVec3(50, 0, 40));
    expect(c.picked, {1});
    expect(taps, 0);
    c.fit(OrbitCamera.front);
    await tap(const CadVec3(50, 0, 20));
    expect(c.picked, {1});
    expect(taps, 1);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: at(tester, const Offset(1, 1)));
    await mouse.moveTo(at(tester, c.toScreen(const CadVec3(50, 0, 40))));
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.picked, isEmpty);
    c.lines = const [];
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('of two edges in line, the nearer is picked', (tester) async {
    final c = controller();
    await show(tester, c);
    c.fit(OrbitCamera.front);
    // Seen from the front, the plate's front and back edges coincide.
    final p = c.toScreen(const CadVec3(50, 0, 1));
    expect(c.edgeAt(p)!.edge, 0);
    expect(c.edgeAt(p + const Offset(0, 40)), isNull);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('drag turns, right-drag and Shift move, wheel zooms', (
    tester,
  ) async {
    final c = controller();
    await show(tester, c);
    final start = c.camera;
    final middle = at(tester, const Offset(200, 150));

    Future<OrbitCamera> drag(int buttons) async {
      final g = await tester.startGesture(
        middle,
        kind: PointerDeviceKind.mouse,
        buttons: buttons,
      );
      await g.moveBy(const Offset(40, 20));
      await g.moveBy(const Offset(40, 20));
      await g.up();
      await tester.pump(const Duration(seconds: 1));
      return c.camera;
    }

    final turned = await drag(kPrimaryButton);
    expect(turned.yaw, lessThan(start.yaw));
    expect(turned.pitch, greaterThan(start.pitch));
    expect(turned.target, start.target);

    final moved = await drag(kSecondaryButton);
    expect(moved.yaw, turned.yaw);
    expect(moved.target, isNot(turned.target));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    final again = await drag(kPrimaryButton);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(again.yaw, turned.yaw);
    expect(again.target, isNot(moved.target));

    final wheel = TestPointer(9, PointerDeviceKind.mouse)..hover(middle);
    await tester.sendEventToBinding(wheel.scroll(const Offset(0, -400)));
    expect(c.camera.scale, closeTo(start.scale * math.e, 1e-9));

    // Pinching with two fingers.
    final a = await tester.startGesture(middle - const Offset(20, 0));
    final b = await tester.startGesture(middle + const Offset(20, 0));
    await b.moveBy(const Offset(40, 0));
    await b.moveBy(const Offset(40, 0));
    await a.up();
    await b.up();
    expect(c.camera.scale, greaterThan(start.scale * 3));
    expect(c.camera.yaw, turned.yaw);
    await tester.pump(const Duration(seconds: 1));

    await tester.tapAt(middle);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(middle);
    await tester.pump(const Duration(seconds: 1));
    expect(c.camera.scale, lessThan(start.scale * 2), reason: 'shown whole');
  });

  testWidgets('keys', (tester) async {
    final c = controller();
    await show(tester, c);
    final start = c.camera;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(c.camera.yaw, lessThan(start.yaw));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(c.camera.yaw, closeTo(start.yaw, 1e-12));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(c.camera.pitch, greaterThan(start.pitch));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    expect(c.camera.scale, closeTo(start.scale * 1.25, 1e-9));
    await tester.sendKeyEvent(LogicalKeyboardKey.minus);
    await tester.sendKeyEvent(LogicalKeyboardKey.minus);
    expect(c.camera.scale, closeTo(start.scale * 0.8, 1e-9));
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    expect(c.camera.scale, closeTo(start.scale, 1e-9));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('another controller, and closing while drawing', (tester) async {
    await show(tester, controller());
    final next = controller();
    await tester.runAsync(() async {
      await tester.pumpWidget(host(next));
      next.camera = next.camera.orbit(10, 10);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    expect(tester.takeException(), isNull);
  });
}
