import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

CadPageSetup? setup({
  double width = 297,
  double height = 210,
  List<double> margins = const [1, 2, 3, 4],
  double offsetX = 0,
  int rotation = 0,
  int flags = 0,
  int plotType = 5,
  int standardScale = 16,
  List<double> window = const [0, 0, 0, 0],
}) => CadPageSetup.fromPlotSettings(
  paperWidth: width,
  paperHeight: height,
  margins: margins,
  offsetX: offsetX,
  rotation: rotation,
  flags: flags,
  plotType: plotType,
  standardScale: standardScale,
  windowX0: window[0],
  windowY0: window[1],
  windowX1: window[2],
  windowY1: window[3],
);

void main() {
  test('paper without a usable size is no page', () {
    expect(setup(width: 0), isNull);
    expect(setup(height: -1), isNull);
    expect(setup(width: double.nan), isNull);
    expect(setup(height: 1e9), isNull);
  });

  test('a sideways sheet swaps its sides and turns its margins', () {
    List<double> sides(int rotation) {
      final p = setup(rotation: rotation)!;
      return [p.width, p.height, p.left, p.bottom, p.right, p.top];
    }

    expect(sides(0), [297, 210, 1, 2, 3, 4]);
    expect(sides(1), [210, 297, 2, 3, 4, 1]);
    expect(sides(2), [297, 210, 3, 4, 1, 2]);
    expect(sides(3), [210, 297, 4, 1, 2, 3]);
  });

  test('plot area', () {
    expect(setup()!.area, CadPlotArea.layout);
    expect(setup(plotType: 1)!.area, CadPlotArea.extents);
    expect(setup(plotType: 0)!.area, CadPlotArea.extents);
    final w = setup(plotType: 4, window: [10, 20, 0, 5])!;
    expect(w.area, CadPlotArea.window);
    expect('${w.window}', 'CadBounds(0.0, 5.0, 10.0, 20.0)');
    // A window of no size, or a damaged one, plots everything.
    for (final bad in [
      [5.0, 5.0, 5.0, 9.0],
      [0.0, 0.0, double.nan, 1.0],
    ]) {
      expect(setup(plotType: 4, window: bad)!.area, CadPlotArea.extents);
    }
  });

  test('flags', () {
    final p = setup(flags: 4 | 16, standardScale: 0)!;
    expect((p.centered, p.scaleToFit), (true, true));
    expect(setup(flags: 16)!.scaleToFit, isFalse);
    expect(setup(standardScale: 0)!.scaleToFit, isFalse);
  });

  test('damaged margins and offsets count as none', () {
    final p = setup(margins: [double.infinity, 1e9, 3, 4], offsetX: -1e9)!;
    expect((p.left, p.bottom, p.right, p.offsetX), (0, 0, 3, 0));
  });
}
