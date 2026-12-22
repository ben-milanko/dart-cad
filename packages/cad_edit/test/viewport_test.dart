import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

CadBounds _box(double x0, double y0, double x1, double y1) => CadBounds()
  ..add(x0, y0)
  ..add(x1, y1);

const _view = CadViewport(
  CadEntityProps(layer: 'VP'),
  center: CadVec3(50, 40),
  width: 20,
  height: 10,
  viewCenter: CadVec3(7, 8),
  viewHeight: 100,
  viewTarget: CadVec3(1, 2),
  twist: 0.3,
  style: CadViewStyle.hidden,
  frozenLayers: ['A'],
  locked: true,
);

/// Where the model point (x, y) shows on the sheet.
(double, double) _shown(CadViewport v, double x, double y) {
  final p = viewportMatrix(v).map(CadVec3(x, y));
  return (p.x, p.y);
}

void _same((double, double) a, (double, double) b) {
  expect(a.$1, closeTo(b.$1, 1e-9));
  expect(a.$2, closeTo(b.$2, 1e-9));
}

void main() {
  test('copying keeps what is not replaced', () {
    final v = copyViewport(_view, on: false, twist: 1);
    expect((v.on, v.twist, v.locked), (false, 1.0, true));
    expect(v.style, CadViewStyle.hidden);
    expect(
      (v.width, v.viewHeight, v.viewTarget),
      (20.0, 100.0, _view.viewTarget),
    );
    expect(v.frozenLayers, ['A']);
    expect(
      transformEntity(_view, CadTransforms.move(1, 0)),
      isA<CadViewport>()
          .having((v) => v.locked, 'locked', isTrue)
          .having((v) => v.center.x, 'x', 51),
    );
  });

  test('a corner grip shows more of the model, which stays put', () {
    final grips = gripsOf(_view);
    expect(grips, hasLength(5));
    expect(
      [for (final g in grips.skip(1)) (g.x, g.y)],
      [(40.0, 35.0), (60.0, 35.0), (60.0, 45.0), (40.0, 45.0)],
    );
    final at = _shown(_view, 3, 4);
    final to = {
      1: (30.0, 20.0),
      2: (80.0, 20.0),
      3: (80.0, 60.0),
      4: (30.0, 60.0),
    };
    for (final MapEntry(key: i, value: (x, y)) in to.entries) {
      final v = moveGrip(_view, grips[i], x, y) as CadViewport;
      final b = viewportBounds(v);
      expect([b.minX, b.maxX], contains(closeTo(x, 1e-9)));
      expect([b.minY, b.maxY], contains(closeTo(y, 1e-9)));
      expect(b.width, greaterThan(20));
      expect(v.scale, closeTo(_view.scale, 1e-12));
      _same(_shown(v, 3, 4), at);
    }
    expect(moveGrip(_view, grips[1], 60, 20), same(_view), reason: 'no width');
    expect(resizeViewport(_view, CadBounds()), same(_view));
  });

  test('stretching takes the corners in the window along', () {
    final v = stretchEntity(_view, 55, 0, 70, 100, 5, 0)! as CadViewport;
    final b = viewportBounds(v);
    expect((b.minX, b.maxX, b.minY, b.maxY), (40.0, 65.0, 35.0, 45.0));
  });

  test('scaling keeps the middle of the view', () {
    final v = scaleViewport(_view, 0.5);
    expect(v.scale, 0.5);
    expect(v.viewCenter, _view.viewCenter);
    for (final bad in [0.0, -1.0, double.infinity, double.nan]) {
      expect(scaleViewport(_view, bad), same(_view));
    }
  });

  test('true size depends on the units of the model and the sheet', () {
    double full(CadUnits u, double? perMm) => fullSizeScale(
      CadDrawing(units: u),
      CadLayout('L', block: 'L', unitsPerMm: perMm),
    );
    expect(full(CadUnits.millimeters, 1), 1);
    expect(full(CadUnits.meters, 1), 1000);
    expect(full(CadUnits.inches, 1 / 25.4), closeTo(1, 1e-12));
    expect(full(CadUnits.unitless, 1), 1);
    expect(full(CadUnits.meters, null), 1);
    expect(full(CadUnits.meters, 0), 1);
    expect(
      [for (final u in CadUnits.values) millimetersPer(u)],
      [null, 25.4, 304.8, 1609344, 1, 10, 1000, 1e6],
    );
  });

  test('plot scales read and write', () {
    expect(formatPlotScale(1), '1:1');
    expect(formatPlotScale(0.02), '1:50');
    expect(formatPlotScale(2), '2:1');
    expect(formatPlotScale(1 / 87.5), '1:87.5');
    expect(formatPlotScale(1 / 333.33), '1:333.3');
    expect(formatPlotScale(0), '');
    expect(formatPlotScale(double.infinity), '');
    expect(parsePlotScale(' 1:50 '), 0.02);
    expect(parsePlotScale('1/4'), 0.25);
    expect(parsePlotScale('2=1'), 2);
    expect(parsePlotScale('0.1'), 0.1);
    for (final bad in ['', 'x', '1:', '1:0', '-1', '1:2:3', '1:x']) {
      expect(parsePlotScale(bad), isNull, reason: bad);
    }
    for (final s in plotScales) {
      expect(parsePlotScale(formatPlotScale(s)), closeTo(s, 1e-12));
    }
  });

  test('a new viewport shows the whole model at a round scale', () {
    CadViewport show(CadBounds model, [double full = 1]) => viewportShowing(
      const CadEntityProps(),
      _box(10, 10, 210, 110),
      model,
      fullSize: full,
    );
    final v = show(_box(0, 0, 9000, 1000));
    expect(v.scale, closeTo(1 / 50, 1e-12));
    expect(v.viewCenter, const CadVec3(4500, 500));
    expect(
      (v.center, v.width, v.height),
      (const CadVec3(110, 60), 200.0, 100.0),
    );
    expect(show(_box(0, 0, 0, 1000)).scale, closeTo(0.1, 1e-12));
    // A model in metres.
    expect(show(_box(0, 0, 9, 1), 1000).scale, closeTo(20, 1e-9));
    expect(show(_box(0, 0, 1e9, 1)).scale, closeTo(2e-7, 1e-12));
    final empty = show(CadBounds());
    expect((empty.scale, empty.viewCenter), (1.0, CadVec3.zero));
  });

  test('the sheet has a viewport of its own', () {
    final v = sheetViewport(_box(0, 0, 420, 297));
    expect((v.width, v.height, v.scale), (420.0, 297.0, 1.0));
    expect(v.viewCenter, v.center);
    expect(math.max(v.twist, 0), 0);
  });

  test('sheet and model points are found from each other', () {
    final shown = _shown(_view, 30, -12);
    _same(modelToSheet(_view, 30, -12), shown);
    _same(sheetToModel(_view, shown.$1, shown.$2), (30, -12));
  });

  test('panning and zooming keep the point under the pointer', () {
    final at = _shown(_view, 3, 4);
    final moved = panViewport(_view, 2, -1);
    _same(modelToSheet(moved, 3, 4), (at.$1 + 2, at.$2 - 1));
    final near = zoomViewport(_view, at.$1, at.$2, 4);
    expect(near.scale, closeTo(_view.scale * 4, 1e-12));
    _same(modelToSheet(near, 3, 4), at);
    expect(zoomViewport(_view, 0, 0, double.nan), same(_view));
  });

  test('only plan views that are on can be worked in', () {
    expect(isPlanViewport(_view), isTrue);
    expect(isPlanViewport(copyViewport(_view, on: false)), isFalse);
    const side = CadViewport(
      CadEntityProps(),
      center: CadVec3(0, 0),
      width: 1,
      height: 1,
      viewCenter: CadVec3(0, 0),
      viewHeight: 1,
      viewDirection: CadVec3(1, 0, 0),
    );
    expect(isPlanViewport(side), isFalse);
  });

  group('adjusting a view', () {
    late CadDrawing d;
    late CadEditSession s;
    late List<CadEntity> list;
    setUp(() {
      d = CadDrawing(modelSpace: [_view]);
      s = CadEditSession(d);
      list = d.modelSpace;
    });
    void pan(double x, {bool step = true}) => s.adjust(
      list,
      list.single,
      panViewport(list.single as CadViewport, x, 0),
      step: step,
    );

    test('a run of changes is one step', () {
      pan(1);
      pan(1);
      final last = list.single;
      expect(s.dirty, isTrue);
      expect(s.undoLabel, 'View');
      s.undo();
      expect(list.single, same(_view));
      expect(s.lastChange!.removed.single, same(last));
      expect((s.canUndo, s.dirty), (false, false));
      s.redo();
      expect(list.single, same(last));

      // Another edit between two runs keeps them apart.
      s.change(list, add: [_view]);
      s.adjust(list, last, _view);
      s.undo();
      expect(list.first, same(last));
    });

    test('without a step only the drawing changes', () {
      pan(1, step: false);
      expect((s.canUndo, s.dirty), (false, true));
      s.markSaved();
      expect(s.dirty, isFalse);
    });

    test('what is not in the list is left alone', () {
      s.adjust(list, copyViewport(_view), _view);
      expect(s.canUndo, isFalse);
    });

    test('undo has a limit', () {
      final s = CadEditSession(d, maxUndo: 1)..change(list, add: [_view]);
      s.adjust(list, list.first, copyViewport(_view));
      s.undo();
      expect(s.canUndo, isFalse);
    });
  });
}
