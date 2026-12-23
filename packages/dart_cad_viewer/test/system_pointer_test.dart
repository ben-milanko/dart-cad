// CadView hides the system's pointer only while it draws a crosshair.
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// What the platform was last told to show, as macOS keeps it.
  late List<String> shown;

  Future<(CadViewController, TestGesture)> pump(WidgetTester t) async {
    shown = [];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.mouseCursor,
      (call) async {
        shown.add((call.arguments as Map)['kind'] as String);
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.mouseCursor,
        null,
      ),
    );
    final c = CadViewController(
      CadDrawing(
        modelSpace: const [
          CadLine(
            CadEntityProps(layer: '0'),
            start: CadVec3.zero,
            end: CadVec3(100, 50),
          ),
        ],
      ),
      editable: true,
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            const SizedBox(height: 100, width: 800),
            Expanded(child: CadView(controller: c)),
          ],
        ),
      ),
    );
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 300));
    await t.pump();
    await mouse.moveTo(const Offset(410, 300));
    await t.pump();
    expect(shown.last, 'none');
    expect(c.pointer.value, isNotNull);
    return (c, mouse);
  }

  Future<void> state(WidgetTester t, AppLifecycleState s) async {
    t.binding.handleAppLifecycleStateChanged(s);
    await t.pump();
  }

  testWidgets('comes back when the mouse leaves the window', (t) async {
    final (c, mouse) = await pump(t);
    await mouse.removePointer();
    await t.pump();
    expect(shown.last, 'basic');
    expect(c.pointer.value, isNull);

    await mouse.addPointer(location: const Offset(400, 300));
    await t.pump();
    expect(shown.last, 'basic');
    await mouse.moveTo(const Offset(410, 300));
    await t.pump();
    expect(shown.last, 'none');
    expect(c.pointer.value, isNotNull);
    await mouse.removePointer();
  });

  testWidgets('comes back when another app is switched to', (t) async {
    final (c, mouse) = await pump(t);
    // Without a word about the mouse, which is still where it was.
    await state(t, AppLifecycleState.inactive);
    expect(shown.last, 'basic');
    expect(c.pointer.value, isNull);

    // Set again on return: it may not have taken in the background.
    shown.clear();
    await state(t, AppLifecycleState.resumed);
    expect(shown, ['basic']);

    await mouse.moveTo(const Offset(420, 300));
    await t.pump();
    expect(shown.last, 'none');
    expect(c.pointer.value, isNotNull);
    await mouse.removePointer();
  });

  testWidgets('comes back when the mouse leaves before the app', (t) async {
    final (_, mouse) = await pump(t);
    await mouse.removePointer();
    await state(t, AppLifecycleState.inactive);
    shown.clear();
    await state(t, AppLifecycleState.resumed);
    expect(shown, ['basic']);
  });

  testWidgets('is left alone when the mouse was elsewhere', (t) async {
    final (_, mouse) = await pump(t);
    await mouse.moveTo(const Offset(400, 50));
    await t.pump();
    expect(shown.last, 'basic');
    shown.clear();
    await state(t, AppLifecycleState.inactive);
    await state(t, AppLifecycleState.resumed);
    expect(shown, isEmpty);
    await mouse.removePointer();
  });
}
