// LIGHT in the app.
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('LIGHT turns the plan, in a style that shows it', (t) async {
    final c = await newDrawing(t);
    c.runCommand('LIGHT');
    await settle(t);
    final scene = t.widget<CadSceneView>(find.byType(CadSceneView)).controller;
    expect(scene.style, CadViewStyle.shadedWithEdges);
    expect(c.command!.name, 'LIGHT');
    c.commandInput('Brightness');
    c.commandInput('150');
    expect(scene.light.brightness, 1.5);
  });
}
