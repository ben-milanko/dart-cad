// Wipeouts on screen: they hide what is under them, also after an edit.
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/cad_painter.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();
const _red = CadEntityProps(color: CadIndexColor(1));
const _paper = ui.Color(0xFF1E2127);

CadHatch _hatch(double from, double to) => CadHatch(
  _red,
  pattern: 'SOLID',
  solid: true,
  loops: [
    [
      CadPolylineVertex(from, from),
      CadPolylineVertex(to, from),
      CadPolylineVertex(to, to),
      CadPolylineVertex(from, to),
    ],
  ],
);

final _mask = CadWipeout(
  _p,
  boundary: const [
    CadVec3(10, 10),
    CadVec3(50, 10),
    CadVec3(50, 50),
    CadVec3(10, 50),
  ],
);

/// The colour drawn at (x, x) of a 64 by 64 drawing.
Future<int> _at(
  CadViewController c,
  int x, {
  ui.Color? background = _paper,
  ui.Color? override,
}) async {
  final picture = CadPictureRecorder(
    displayList: c.displayList,
    origin: const ui.Offset(0, 64),
    isLayerVisible: (_) => true,
    foreground: const ui.Color(0xFFFFFFFF),
    background: background,
    colorOverride: override,
  ).record();
  final image = await picture.toImage(64, 64);
  final data = (await image.toByteData())!;
  final rgba = data.getUint32(((63 - x) * 64 + x) * 4);
  return rgba >> 8 | (rgba & 0xFF) << 24;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  CadViewController show(List<CadEntity> entities) {
    final c = CadViewController(CadDrawing(modelSpace: entities));
    addTearDown(c.dispose);
    return c;
  }

  test('hide what came before and not what comes after', () async {
    final c = show([_hatch(0, 60), _mask, _hatch(20, 30)]);
    expect(await _at(c, 5), 0xFFFF0000);
    expect(await _at(c, 40), _paper.toARGB32());
    expect(await _at(c, 25), 0xFFFF0000);
    // Without paper, or as a highlight, only the frame draws.
    expect(await _at(c, 40, background: null), 0xFFFF0000);
    expect(
      await _at(c, 40, override: const ui.Color(0xFF00FF00)),
      isNot(_paper.toARGB32()),
    );
  });

  test('go on hiding after an edit', () async {
    final first = _hatch(0, 60);
    final c = show([first, _mask]);
    c.session.change(c.session.entitiesOf(null), remove: [_mask]);
    expect(await _at(c, 40), 0xFFFF0000);
    c.session.undo();
    expect(await _at(c, 40), _paper.toARGB32());
    // Something new goes on top of the mask.
    c.session.change(c.session.entitiesOf(null), add: [_hatch(35, 45)]);
    expect(await _at(c, 40), 0xFFFF0000);
    expect(await _at(c, 25), _paper.toARGB32());
  });

  test('have names', () {
    const mline = CadMLine(_p, style: CadMLineStyle('S'), vertices: []);
    const tolerance = CadTolerance(_p, text: '', position: CadVec3.zero);
    CadRay ray(bool bothWays) => CadRay(
      _p,
      start: CadVec3.zero,
      direction: CadVec3.unitZ,
      bothWays: bothWays,
    );
    expect(
      [
        for (final e in [_mask, mline, tolerance, ray(true), ray(false)])
          entityTypeLabel(e, cadEnglish),
      ],
      ['Wipeout', 'Multiline', 'Tolerance', 'Construction Line', 'Ray'],
    );
  });
}
