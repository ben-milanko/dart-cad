import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  final content = CadBounds()
    ..add(100, 200)
    ..add(300, 300);

  test('a layout starts at the corner of the printable area', () {
    const page = CadPageSetup(
      width: 420,
      height: 297,
      left: 5,
      bottom: 6,
      offsetX: 1,
      offsetY: -2,
    );
    expect(page.place(content, 2), (x: -12.0, y: -8.0, unitsPerMm: 2.0));
    for (final unknown in [null, 0.0, double.nan]) {
      expect(page.place(content, unknown), isNull);
    }
  });

  test('what is plotted starts there otherwise, or sits in the middle', () {
    const corner = CadPageSetup(
      width: 420,
      height: 297,
      left: 10,
      bottom: 20,
      area: CadPlotArea.extents,
    );
    expect(corner.place(content, 1), (x: 90.0, y: 180.0, unitsPerMm: 1.0));
    expect(corner.place(CadBounds(), 1), isNull);

    const middle = CadPageSetup(
      width: 420,
      height: 300,
      centered: true,
      area: CadPlotArea.extents,
    );
    expect(middle.place(content, 1), (x: -10.0, y: 100.0, unitsPerMm: 1.0));
  });

  test('a window is scaled to fit when no scale is set', () {
    final page = CadPageSetup(
      width: 100,
      height: 100,
      area: CadPlotArea.window,
      window: CadBounds()
        ..add(0, 0)
        ..add(400, 50),
    );
    expect(page.place(content, null), (x: 0.0, y: 0.0, unitsPerMm: 4.0));
    final point = CadBounds()..add(3, 4);
    const extents = CadPageSetup(
      width: 100,
      height: 100,
      area: CadPlotArea.extents,
      scaleToFit: true,
    );
    expect(extents.place(point, 7), (x: 3.0, y: 4.0, unitsPerMm: 1.0));
  });
}
