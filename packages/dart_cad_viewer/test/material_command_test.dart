// MATERIAL: typed, for one part and for several, and how it looks in 3D.
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

PartSource _box(double height) => PartSource.solids([
  SolidFeature(
    kind: SolidKind.box,
    sizes: {
      SolidSize.length: 100,
      SolidSize.width: 100,
      SolidSize.height: height,
    },
  ),
]);

CadDrawing _drawing() => CadDrawing(
  layers: const {'0': CadLayer('0')},
  units: CadUnits.millimeters,
  blocks: {
    'A': _box(10).block('A')!,
    'B': _box(20).block('B')!,
    'L': CadBlock(
      'L',
      entities: const [CadLine(_p, start: CadVec3.zero, end: CadVec3(1, 1))],
    ),
  },
  modelSpace: const [
    CadInsert(_p, block: 'A', position: CadVec3.zero),
    CadInsert(_p, block: 'A', position: CadVec3(200, 0)),
    CadInsert(_p, block: 'B', position: CadVec3(400, 0)),
    CadInsert(_p, block: 'L', position: CadVec3(600, 0)),
  ],
);

CadViewController _ctl() => CadViewController(_drawing())
  ..attachViewport(const Size(800, 600))
  ..osnapOn = false
  ..polarOn = false;

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

PartSource _part(CadViewController c, String block) =>
    PartSource.decode(c.drawing.block(block)!.source)!;

void main() {
  test('one from the list brings its density and look', () {
    final c = _ctl();
    c.select([c.entities[0], c.entities[1]]);
    _type(c, ['MATERIAL']);
    expect(c.command!.prompt, 'Choose a material');
    expect(c.command!.keywords, contains('sTainless'));
    _type(c, ['T']);
    expect(c.command, isNull);
    final part = _part(c, 'A');
    expect(part.material, 'Stainless steel');
    expect(part.density, 7.9);
    expect(part.look!.finish, CadFinish.brushed);
    // Both of them.
    expect(c.history.last, 'Weight: 1.58 kg');
    expect(c.undoLabel, 'Material');
    expect(_part(c, 'B').material, isEmpty);
    c.undo();
    expect(_part(c, 'A').material, isEmpty);
    c.redo();

    // Another finish leaves the rest.
    c.select([c.entities[0]]);
    _type(c, ['MAT']);
    expect(c.command!.prompt, 'Choose a material, now Stainless steel');
    _type(c, ['Finish']);
    expect(c.command!.prompt, 'Choose how the surface shines');
    _type(c, ['Polished']);
    expect(_part(c, 'A').look!.finish, CadFinish.polished);
    expect(_part(c, 'A').look!.color, part.look!.color);
    expect(_part(c, 'A').density, 7.9);

    c.select([c.entities[0]]);
    _type(c, ['MATERIALS', 'None']);
    expect(_part(c, 'A').material, isEmpty);
    expect(_part(c, 'A').look, isNull);
    expect(_part(c, 'A').density, isNull);
  });

  test('one of their own is typed, with what it weighs', () {
    final c = _ctl();
    c.select([c.entities[2]]);
    _type(c, ['RMAT', 'Other']);
    expect(c.command!.prompt, 'Type the name of the material');
    c.commandInput(' ');
    expect(c.command!.prompt, 'Type the name of the material');
    _type(c, ['Hardox 450']);
    expect(c.command!.prompt, 'Type its density in g/cm³ <7.85>');
    _type(c, ['0']);
    expect(c.history.last, 'A density has to be above zero.');
    _type(c, ['7.8']);
    expect(_part(c, 'B').material, 'Hardox 450');
    expect(_part(c, 'B').density, 7.8);
    expect(c.history.last, 'Weight: 1.56 kg');

    // Enter takes the density offered, and a name that is known its look.
    c.select([c.entities[2]]);
    _type(c, ['MATERIAL', 'Other', 'laiton', '']);
    expect(_part(c, 'B').material, 'laiton');
    expect(_part(c, 'B').look!.finish, CadFinish.polished);
    expect(_part(c, 'B').density, 7.8);
  });

  test('parts are selected first, and anything else says so', () {
    final c = _ctl();
    _type(c, ['MATERIAL']);
    expect(c.command!.prompt, startsWith('Select parts'));
    expect(c.command!.keywords, isEmpty);
    expect(c.command!.canPick(c.entities[3]), isFalse);
    expect(c.command!.canPick(c.entities[2]), isTrue);
    c.cancel();
    c.select([c.entities[3]]);
    _type(c, ['MATERIAL']);
    expect(c.history.last, startsWith('None of these is a part'));
  });

  test('materials are known by their names in every language', () {
    for (final locale in DartCadViewerLocalizations.supportedLocales) {
      final s = lookupDartCadViewerLocalizations(locale);
      for (final m in PartMaterial.all) {
        expect(materialCalled(materialName(m, s)), m, reason: '$locale');
      }
      expect({
        for (final f in CadFinish.values) finishName(f, s),
      }, hasLength(5));
    }
    expect(materialCalled('Unobtainium'), isNull);
    expect(massText(0), '0');
    expect(massText(1234.56), '1235');
    expect(massText(0.0012345), '0.001234');
    expect(massText(1.5), '1.5');
  });

  testWidgets('shows in the realistic style', (t) async {
    final c = CadSceneController(CadViewController(_drawing()));
    final key = GlobalKey();
    Future<int> middle() async {
      late int rgb;
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() async {
          await t.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: const MediaQueryData(),
                child: RepaintBoundary(
                  key: key,
                  child: CadSceneView(controller: c, autofocus: false),
                ),
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 60));
        });
        await t.pump(const Duration(milliseconds: 200));
      }
      await t.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage();
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final p = c.project(const CadVec3(50, 50, 10));
        final at = (p.dy.round() * image.width + p.dx.round()) * 4;
        rgb = bytes.getUint32(at) >> 8;
        image.dispose();
      });
      return rgb;
    }

    await middle();
    c.fit(CadSceneController.top);
    c.style = CadViewStyle.realistic;
    final bare = await middle();
    c.drawing.select([c.drawing.entities[0]]);
    _type(c.drawing, ['MATERIAL', 'Copper']);
    c.drawing.clearSelection();
    final copper = await middle();
    expect(copper, isNot(bare));
    expect(copper >> 16, greaterThan((copper & 255) + 40));
    c.style = CadViewStyle.shaded;
    final shaded = await middle();
    expect(((shaded >> 16) - (shaded & 255)).abs(), lessThan(20));
    c.dispose();
  });
}
