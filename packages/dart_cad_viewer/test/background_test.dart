// What the model and the sheets are drawn on.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/cad_painter.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadHatch _square(double x, double y, CadColor color, [double size = 20]) =>
    CadHatch(
      CadEntityProps(layer: '0', color: color),
      loops: [
        [
          CadPolylineVertex(x, y),
          CadPolylineVertex(x + size, y),
          CadPolylineVertex(x + size, y + size),
          CadPolylineVertex(x, y + size),
        ],
      ],
      solid: true,
    );

const _white = CadIndexColor(7);

/// A sheet with squares of its own, in a block and seen in a viewport:
/// colour 7 at x = 20, 60 and 200, a true white and a red beside.
CadDrawing _drawing() => CadDrawing(
  units: CadUnits.millimeters,
  modelSpace: [_square(-10, -10, _white), _square(20, -10, _white)],
  blocks: {
    'B': CadBlock('B', entities: [_square(0, 0, CadColor.byBlock)]),
    '*Paper_Space': CadBlock(
      '*Paper_Space',
      entities: [
        const CadViewport(
          CadEntityProps(layer: '0'),
          center: CadVec3(210, 148),
          width: 420,
          height: 297,
          viewCenter: CadVec3(210, 148),
          viewHeight: 297,
        ),
        _square(20, 20, _white),
        const CadInsert(
          CadEntityProps(layer: '0', color: _white),
          block: 'B',
          position: CadVec3(60, 20),
        ),
        _square(100, 20, const CadTrueColor(0xFF0000)),
        _square(140, 20, const CadTrueColor(0xFFFFFE)),
        const CadViewport(
          CadEntityProps(layer: '0'),
          center: CadVec3(210, 150),
          width: 100,
          height: 80,
          viewCenter: CadVec3.zero,
          viewHeight: 80,
        ),
      ],
    ),
  },
  layouts: const [
    CadLayout(
      'Sheet',
      block: '*Paper_Space',
      unitsPerMm: 1,
      page: CadPageSetup(width: 420, height: 297),
    ),
  ],
  initialLayout: 'Sheet',
);

void main() {
  test('the model is dark and sheets are white until chosen', () {
    final c = CadViewController(_drawing());
    addTearDown(c.dispose);
    final sheet = c.space;
    expect((c.background, c.darkBackground), (0xFFFFFF, false));
    c.space = const CadModelSpace();
    expect((c.background, c.darkBackground), (0x1E2127, true));

    // The switch is for what is shown.
    c.darkBackground = false;
    expect((c.modelColor, c.sheetColor), (0xFFFFFF, 0xFFFFFF));
    c.space = sheet;
    c.darkBackground = true;
    expect((c.modelColor, c.sheetColor), (0xFFFFFF, 0x1E2127));

    var told = 0;
    c.addListener(() => told++);
    final version = c.contentVersion;
    c.sheetColor = 0xFBF6E6;
    c.sheetColor = 0xFBF6E6;
    expect((told, c.contentVersion), (1, version + 1));
    expect(c.darkBackground, isFalse);
    expect(c.canUndo, isFalse, reason: 'the drawing is as it was');
    expect(c.aids.sheetColor, 0xFBF6E6);
  });

  testWidgets('colour 7 turns black on paper, and other colours stay', (
    t,
  ) async {
    const key = ValueKey('view');
    final c = CadViewController(_drawing());
    addTearDown(c.dispose);
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 840,
            height: 600,
            child: RepaintBoundary(
              key: key,
              child: CadView(controller: c),
            ),
          ),
        ),
      ),
    );
    Future<List<int>> at(List<Offset> places) async {
      await t.pump();
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(key));
      final (width, data) = (await t.runAsync(() async {
        final image = await box.toImage();
        final ByteData data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return (image.width, data);
      }))!;
      return [
        for (final p in places.map(c.toScreen))
          data.getUint32((p.dy.floor() * width + p.dx.floor()) * 4) >> 8,
      ];
    }

    const sheet = [
      Offset(5, 5),
      Offset(30, 30),
      Offset(70, 30),
      Offset(110, 30),
      Offset(150, 30),
      Offset(210, 150),
      Offset(225, 150),
    ];
    expect(await at(sheet), [
      0xFFFFFF, 0, 0, 0xFF0000, 0xFFFFFE, 0, 0xFFFFFF, //
    ]);

    // The same with the model being worked on in its viewport.
    c.enterViewport(c.entities.whereType<CadViewport>().last);
    expect(await at(const [Offset.zero, Offset(15, 0)]), [0, 0xFFFFFF]);
    c.leaveViewport();

    c.sheetColor = 0x203040;
    expect(await at(sheet), [
      0x203040, 0xFFFFFF, 0xFFFFFF, 0xFF0000, 0xFFFFFE, 0xFFFFFF, 0x203040, //
    ]);

    c.space = const CadModelSpace();
    c.toggleGrid();
    expect(await at(const [Offset.zero, Offset(15, 0)]), [0xFFFFFF, 0x1E2127]);
    c.modelColor = 0xFBF6E6;
    expect(await at(const [Offset.zero, Offset(15, 0)]), [0, 0xFBF6E6]);
  });

  testWidgets('what is selected or drawn shows in full, colour 7 too', (
    t,
  ) async {
    for (final (color, alpha) in [
      (foregroundColor, 255),
      (0xFF0000, 255),
      (foregroundTranslucent, 0x40),
      (translucentBit | 0xFF0000, 0x40),
    ]) {
      final picture = CadPictureRecorder(
        displayList: CadDisplayList([
          CadFill('0', color, [
            Float64List.fromList([0, 0, 10, 0, 10, -10, 0, -10]),
          ]),
        ], layers: const []),
        origin: Offset.zero,
        isLayerVisible: (_) => true,
        foreground: const Color(0xFF000000),
        colorOverride: const Color(0xFF1A73E8),
      ).record();
      final data = (await t.runAsync(() async {
        final image = await picture.toImage(10, 10);
        return image.toByteData();
      }))!;
      picture.dispose();
      expect(data.getUint8((5 * 10 + 5) * 4 + 3), alpha, reason: '$color');
    }
  });
}
