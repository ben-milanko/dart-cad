import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

/// [page] after saving and reading back.
CadPageSetup? roundTrip(CadPageSetup? page, {double unitsPerMm = 1}) {
  final drawing = CadDrawing(
    blocks: {'*Paper_Space': CadBlock('*Paper_Space')},
    layouts: [
      CadLayout(
        'Sheet',
        block: '*Paper_Space',
        tabOrder: 1,
        unitsPerMm: unitsPerMm,
        page: page,
      ),
    ],
  );
  final back = readDxf(encodeDxf(drawing)).layouts.single;
  expect(back.unitsPerMm, closeTo(unitsPerMm, 1e-12));
  return back.page;
}

void main() {
  test('paper, margins and offset survive a save', () {
    final p = roundTrip(
      const CadPageSetup(
        width: 841,
        height: 594,
        left: 5,
        bottom: 6,
        right: 7,
        top: 8,
        offsetX: -1,
        offsetY: 2,
      ),
    )!;
    expect((p.width, p.height), (841, 594));
    expect((p.left, p.bottom, p.right, p.top), (5, 6, 7, 8));
    expect((p.offsetX, p.offsetY), (-1, 2));
    expect(p.area, CadPlotArea.layout);
    expect((p.centered, p.window), (false, null));
  });

  test('a window at its own scale is not turned into one scaled to fit', () {
    final window = CadBounds()
      ..add(-10, 0)
      ..add(90, 50);
    final p = roundTrip(
      CadPageSetup(
        width: 297,
        height: 210,
        centered: true,
        area: CadPlotArea.window,
        window: window,
      ),
      unitsPerMm: 0.5,
    )!;
    expect(p.area, CadPlotArea.window);
    expect('${p.window}', '$window');
    expect((p.centered, p.scaleToFit), (true, false));
  });

  test('extents scaled to fit', () {
    final p = roundTrip(
      const CadPageSetup(
        width: 297,
        height: 210,
        scaleToFit: true,
        area: CadPlotArea.extents,
      ),
    )!;
    expect((p.area, p.scaleToFit), (CadPlotArea.extents, true));
  });

  test('a sheet of unknown size does not come back as A3', () {
    expect(roundTrip(null), isNull);
  });
}
