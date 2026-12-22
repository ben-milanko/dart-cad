import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('3D view opens, changes, and gives way to the plan', (t) async {
    final c = await newDrawing(t);
    c.session.change(
      c.entities,
      add: [line(0, 0, 100, 50)],
      label: 'x',
    );
    await settle(t);
    expect(c.runCommand('3dorbit'), isTrue);
    await settle(t);
    expect(find.byType(CadSceneView), findsOne);
    expect(find.byType(CadView), findsNothing);
    final scene = t.widget<CadSceneView>(find.byType(CadSceneView)).controller;

    await t.tap(find.text('Shaded with edges'));
    await settle(t);
    await t.tap(find.text('Hidden line'));
    await settle(t);
    expect(scene.style, CadViewStyle.hidden);
    await t.tap(find.text('View from'));
    await settle(t);
    await t.tap(find.text('Front'));
    await settle(t);
    expect(scene.camera.pitch, 0);
    await t.tap(find.byTooltip('Zoom extents (Home)').last);
    await settle(t);

    await t.tap(find.text('Back to plan'));
    await settle(t);
    expect(find.byType(CadView), findsOne);

    // Commands that pick points work in plan.
    c.runCommand('3DO');
    await settle(t);
    expect(find.byType(CadSceneView), findsOne);
    c.runCommand('LINE');
    await settle(t);
    expect(find.byType(CadView), findsOne);
    expect(c.command, isNotNull);

    c.runCommand('ORBIT');
    await settle(t);
    c.runCommand('PLAN');
    await settle(t);
    expect(find.byType(CadView), findsOne);
  });
}
