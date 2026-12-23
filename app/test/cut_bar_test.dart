// 3DCLIP in the app, and the bar that moves the plane.
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/cut_bar.dart';
import 'package:dartcad/src/parts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _view = find.byType(CadSceneView);

CadSceneController _scene(WidgetTester t) =>
    t.widget<CadSceneView>(_view).controller;

void main() {
  testWidgets('cuts from the plan, and the bar moves it', (t) async {
    final c = await newDrawing(t);
    c.runCommand('3DCLIP');
    await settle(t);
    expect(c.command, isNull, reason: 'there is nothing');
    c.runCommand('PLAN');
    keepPart(
      c,
      PartSource.solids(const [
        SolidFeature(
          kind: SolidKind.box,
          sizes: {
            SolidSize.length: 60,
            SolidSize.width: 40,
            SolidSize.height: 20,
          },
        ),
      ]),
      label: 'Part',
    );
    await settle(t);
    c.runCommand('PLAN');
    await settle(t);
    c.runCommand('3DCLIP');
    await settle(t);
    final low = _scene(t).modelBox!.low;
    expect(find.text('Flip'), findsNothing);
    c.commandInput('XY');
    c.commandInput('${low.z + 5}');
    await settle(t);
    expect(c.command, isNull);
    expect(_scene(t).cut!.at.z, low.z + 5);

    final bar = find.byType(CutBar);
    await t.enterText(
      find.descendant(of: bar, matching: find.byType(TextField)),
      '${low.z + 12}',
    );
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(_scene(t).cut!.at.z, closeTo(low.z + 12, 1e-9));
    final slider = t.widget<Slider>(
      find.descendant(of: bar, matching: find.byType(Slider)),
    );
    expect((slider.min, slider.max), (low.z, low.z + 20));
    slider.onChanged!(low.z + 4);
    await settle(t);
    expect(_scene(t).cut!.at.z, closeTo(low.z + 4, 1e-9));

    await t.tap(find.descendant(of: bar, matching: find.text('Flip')));
    await settle(t);
    expect(_scene(t).cut!.normal, const CadVec3(0, 0, -1));
    // The number is the height still.
    slider.onChanged!(low.z + 4);
    expect(_scene(t).cut!.at.z, closeTo(low.z + 4, 1e-9));

    // Straight from above it doesn't give way to the plan.
    c.runCommand('TOP');
    await settle(t);
    c.runCommand('VSWIREFRAME');
    await settle(t);
    expect(_view, findsOne);
    await t.tap(find.byTooltip('Stop cutting open'));
    await settle(t);
    expect(_scene(t).cut, isNull);
    expect(find.text('Flip'), findsNothing);
  });

  testWidgets('a slanting one is measured along itself', (t) async {
    final c = await newDrawing(t);
    keepPart(
      c,
      PartSource.solids(const [
        SolidFeature(
          kind: SolidKind.box,
          sizes: {
            SolidSize.length: 10,
            SolidSize.width: 10,
            SolidSize.height: 10,
          },
        ),
      ]),
      label: 'Part',
    );
    await settle(t);
    c.runCommand('3DORBIT');
    await settle(t);
    final s = _scene(t), middle = s.modelBox!.center;
    s.cut = CadSceneCut(middle, const CadVec3(-3, -4).normalized());
    await settle(t);
    final slider = t.widget<Slider>(find.byType(Slider));
    expect(slider.max - slider.min, closeTo(14, 1e-9));
    expect(slider.value, closeTo((slider.min + slider.max) / 2, 1e-9));
    slider.onChanged!(slider.min);
    expect((s.cut!.at - middle).length, closeTo(7, 1e-9));
  });
}
