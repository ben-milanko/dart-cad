import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/src/page_layout.dart';
import 'package:test/test.dart';

CadBounds box(double x0, double y0, double x1, double y1) => CadBounds()
  ..add(x0, y0)
  ..add(x1, y1);

void main() {
  PagePlacement place(
    CadBounds content, {
    bool isModel = false,
    CadPageSetup? page,
    double? own,
    CadPaper? paper,
    double? scale,
  }) => placeOnPage(
    content: content,
    isModel: isModel,
    page: page,
    unitsPerMm: own,
    paper: paper,
    scale: scale,
  );

  /// Page position in mm of a drawing point.
  (double, double) at(PagePlacement p, double x, double y) =>
      ((x - p.x0) / p.unitsPerMm, (y - p.y0) / p.unitsPerMm);

  group('the paper in the file', () {
    test('a sheet has its origin at the corner of the printable area', () {
      final p = place(
        box(0, 0, 800, 500),
        own: 2,
        page: const CadPageSetup(
          width: 420,
          height: 297,
          left: 5,
          bottom: 10,
          offsetX: 1,
          offsetY: -2,
        ),
      );
      expect((p.width, p.height, p.unitsPerMm), (420, 297, 2));
      expect(at(p, 0, 0), (6, 8));
      expect(at(p, 100, 0), (56, 8));
    });

    test('a window starts at the corner, or sits in the middle', () {
      PagePlacement window({bool centered = false, bool fit = false}) => place(
        box(-999, -999, 999, 999),
        own: 1,
        page: CadPageSetup(
          width: 210,
          height: 110,
          left: 10,
          bottom: 10,
          centered: centered,
          scaleToFit: fit,
          area: CadPlotArea.window,
          window: box(1000, 2000, 1050, 2040),
        ),
      );
      expect(at(window(), 1000, 2000), (10, 10));
      expect(at(window(centered: true), 1000, 2000), (85, 40));
      final fitted = window(fit: true);
      expect(fitted.unitsPerMm, 0.4);
      expect(at(fitted, 1050, 2040), (135, 110));
    });

    test('extents of a layout without a plot scale are fitted', () {
      final p = place(
        box(0, 0, 400, 100),
        page: const CadPageSetup(
          width: 200,
          height: 200,
          area: CadPlotArea.extents,
        ),
      );
      expect(p.unitsPerMm, 2);
    });

    test('is passed over when bigger than a PDF page', () {
      final p = place(
        box(0, 0, 297, 210),
        own: 1,
        page: const CadPageSetup(width: 9000, height: 100),
      );
      expect((p.width, p.height), (297, 210));
    });
  });

  group('a scale but no paper', () {
    test('takes the standard sheet the border matches', () {
      final d = place(box(0, 0, 863, 558), own: 1);
      expect((d.width, d.height), (863.6, 558.8));
      final a1 = place(box(0, 0, 59.4, 84.1), own: 0.1);
      expect((a1.width, a1.height), (594, 841));
    });

    test('or the smallest ISO sheet that holds it', () {
      final p = place(box(0, 0, 250, 150), own: 1);
      expect((p.width, p.height, p.unitsPerMm), (297, 210, 1));
      expect(at(p, 125, 75), (148.5, 105));
    });

    test('or, past A0, a sheet of its own; model space is fitted', () {
      final roll = place(box(0, 0, 3000, 900), own: 1);
      expect((roll.width, roll.height), (3000, 900));
      final model = place(box(0, 0, 3000, 900), own: 1, isModel: true);
      expect((model.width, model.height), (420, 297));
      expect(model.unitsPerMm, 7.5);
      final huge = place(box(0, 0, 9000, 900), own: 1);
      expect(huge.width, 420);
    });
  });

  group('asked for', () {
    test('paper, turned to suit, with the drawing fitted', () {
      final p = place(
        box(0, 0, 100, 220),
        own: 1,
        paper: const CadPaper(120, 80),
        page: const CadPageSetup(width: 420, height: 297),
      );
      expect((p.width, p.height, p.unitsPerMm), (80, 120, 2.2));
    });

    test('a scale, on that paper or on a sheet that holds it', () {
      final p = place(
        box(0, 0, 10000, 5000),
        isModel: true,
        scale: 100,
        paper: CadPaper.a4,
      );
      expect((p.width, p.height, p.unitsPerMm), (297, 210, 100));
      expect(at(p, 5000, 2500), (148.5, 105));
      final own = place(box(0, 0, 1e5, 5000), isModel: true, scale: 50);
      expect((own.width, own.height), (2000, 100));
    });
  });

  test('nothing to place still gives a page', () {
    final p = place(CadBounds(), isModel: true);
    expect((p.width, p.height, p.unitsPerMm), (297, 420, 1));
    expect(at(p, 0, 0), (148.5, 210));
  });
}
