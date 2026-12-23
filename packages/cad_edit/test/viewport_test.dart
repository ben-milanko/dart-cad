import 'dart:math' as math;
import 'dart:typed_data';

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

void _at(CadVec3 p, CadVec3 want) =>
    expect((p - CadVec3(want.x, want.y)).length, lessThan(1e-9));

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
  group('cut to a shape', () {
    const p = CadEntityProps(layer: 'Cut');
    CadPolyline poly(List<(double, double)> ps, {double bulge = 0}) =>
        CadPolyline(
          p,
          vertices: [
            for (final (x, y) in ps) CadPolylineVertex(x, y, bulge: bulge),
          ],
          closed: true,
        );
    final triangle = poly([(40, 30), (80, 30), (40, 50)]);
    final cut = cutViewport(_view, triangle);

    void box(CadViewport v, double x0, double y0, double x1, double y1) {
      final b = viewportBounds(v);
      for (final (is_, want) in [
        (b.minX, x0),
        (b.minY, y0),
        (b.maxX, x1),
        (b.maxY, y1),
      ]) {
        expect(is_, closeTo(want, 1e-6));
      }
    }

    test('the window is the box round it, and the model stays put', () {
      box(cut, 40, 30, 80, 50);
      expect(cut.boundary, same(triangle));
      expect(cut.scale, closeTo(_view.scale, 1e-12));
      _same(_shown(cut, 3, 4), _shown(_view, 3, 4));
      expect(viewportHolds(cut, 45, 35), isTrue);
      expect(viewportHolds(cut, 78, 48), isFalse, reason: 'in the box only');
      final back = cutViewport(cut, null);
      expect(back.boundary, isNull);
      box(back, 40, 30, 80, 50);
      expect(viewportHolds(back, 78, 48), isTrue);
      expect(copyViewport(cut, on: false).boundary, same(triangle));
    });

    test('its corners are snapped to, and a rectangle holds its sides', () {
      final sheet = CadBlock(
        '*Paper_Space',
        entities: [sheetViewport(_box(0, 0, 100, 100)), cut],
      );
      const layout = CadLayout('Sheet', block: '*Paper_Space');
      final list = CadDisplayListBuilder(
        CadDrawing(blocks: {sheet.name: sheet}, layouts: const [layout]),
      ).buildLayout(layout);
      final hit = CadOsnap(CadPickIndex(list)).find(79.5, 30, 1)!;
      expect((hit.x, hit.y, hit.mode), (80, 30, CadOsnapMode.endpoint));
      expect(hit.entity, same(cut));

      expect(viewportHolds(_view, 60, 45), isTrue);
      expect(viewportHolds(_view, 61, 45), isFalse);
    });

    test('only by what is closed and flat', () {
      CadCircle circle(CadVec3 normal) =>
          CadCircle(p, center: CadVec3.zero, radius: 1, normal: normal);
      expect(canCutViewport(triangle), isTrue);
      expect(canCutViewport(circle(CadVec3.unitZ)), isTrue);
      expect(canCutViewport(circle(const CadVec3(0, 0, -1))), isTrue);
      expect(canCutViewport(circle(const CadVec3(0, 1, 1))), isFalse);
      expect(canCutViewport(poly([(0, 0), (1, 1)])), isFalse);
      expect(
        canCutViewport(
          const CadLine(p, start: CadVec3.zero, end: CadVec3(1, 1)),
        ),
        isFalse,
      );
      expect(
        canCutViewport(
          const CadSpline(
            p,
            degree: 1,
            knots: [0, 0, 1, 2, 3, 3],
            controlPoints: [
              CadVec3(0, 0),
              CadVec3(4, 0),
              CadVec3(0, 3),
              CadVec3(0, 0),
            ],
          ),
        ),
        isTrue,
      );
    });

    test('the shape moves, turns and scales with it', () {
      final moved =
          transformEntity(cut, CadTransforms.move(5, 1)) as CadViewport;
      box(moved, 45, 31, 85, 51);
      final turned = transformEntity(
        cut,
        CadTransforms.rotate(40, 30, math.pi / 2),
      ) as CadViewport;
      box(turned, 20, 30, 40, 70);
      expect(turned.scale, closeTo(cut.scale, 1e-12));
      final half =
          transformEntity(cut, CadTransforms.scale(40, 30, 0.5)) as CadViewport;
      box(half, 40, 30, 60, 40);
      expect(half.viewHeight, closeTo(cut.viewHeight, 1e-9));
    });

    test('resizing stretches it', () {
      final wide = resizeViewport(cut, _box(0, 0, 80, 20));
      box(wide, 0, 0, 80, 20);
      final vs = (wide.boundary as CadPolyline).vertices;
      expect([for (final v in vs) (v.x, v.y)], [(0, 0), (80, 0), (0, 20)]);
      _same(_shown(wide, 3, 4), _shown(_view, 3, 4));
      // A circle becomes an ellipse, and one drawn as a polyline short sides.
      const circle = CadCircle(p, center: CadVec3(5, 5), radius: 5);
      final round = resizeViewport(
        cutViewport(_view, circle),
        _box(0, 0, 20, 10),
      );
      expect(round.boundary, isA<CadEllipse>());
      box(round, 0, 0, 20, 10);
      final arcs = resizeViewport(
        cutViewport(_view, poly([(0, 5), (10, 5)], bulge: 1)),
        _box(0, 0, 20, 10),
      );
      box(arcs, 0, 0, 20, 10);
      expect(arcs.boundary!.props.layer, 'Cut');
      expect(areaOf(arcs.boundary!)!.area, closeTo(math.pi * 50, 0.1));
    });

    test('its grips are those of the shape', () {
      final grips = gripsOf(cut);
      expect(grips.first.kind, CadGripKind.move);
      final corner = grips.firstWhere((g) => g.x == 80 && g.y == 30);
      final next = moveGrip(cut, corner, 100, 30) as CadViewport;
      box(next, 40, 30, 100, 50);
      _same(_shown(next, 3, 4), _shown(_view, 3, 4));
      expect(
        moveGrip(cut, corner, 40, 40),
        same(cut),
        reason: 'nothing left of it',
      );
      box(moveGrip(cut, grips.first, 61, 40) as CadViewport, 41, 30, 81, 50);
    });

    test('its layer counts as one of the viewport\'s', () {
      expect(layersOf(cut), ['VP', 'Cut']);
      final other = withProps(cut, const CadEntityProps(layer: 'X'));
      expect(layersOf(other), ['X', 'X']);
      expect(layersOf(withLayerRenamed(cut, 'cut', 'New')), ['VP', 'New']);
      expect(layersOf(withLayerRenamed(cut, 'vp', 'New')), ['New', 'Cut']);
      expect(withLayerRenamed(cut, 'B', 'New'), same(cut));

      final d = CadDrawing(
        layers: {
          for (final n in ['0', 'A', 'VP', 'Cut', 'Unused']) n: CadLayer(n),
        },
        blocks: {
          '*Paper_Space': CadBlock('*Paper_Space', entities: [cut]),
        },
        layouts: const [CadLayout('Sheet', block: '*Paper_Space')],
      );
      final (_, define) = CadClipboard(d, [cut]).pasteInto(CadDrawing());
      expect(
        define.layers.map((l) => l.name),
        containsAll(<String>['VP', 'Cut']),
      );
    });
  });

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

  test('a view turned to another side keeps its middle and scale', () {
    const model = (CadVec3(0, 0, 0), CadVec3(100, 60, 20));
    final plan = copyViewport(
      _view,
      twist: 0,
      viewTarget: CadVec3.zero,
      viewCenter: const CadVec3(70, 10),
      name: 'A',
    );
    expect(CadStandardView.of(plan), CadStandardView.top);
    expect(CadStandardView.of(_view), isNull);
    for (final s in CadStandardView.values) {
      final v = turnViewport(plan, s.direction, model: model);
      expect(CadStandardView.of(v), s);
      expect(v.scale, plan.scale);
      expect(v.name, 'A');
      _at(v.toSheet(const CadVec3(70, 10, 10)), v.center);
    }
    final odd = turnViewport(plan, const CadVec3(1, 2, 3), twist: 0.2);
    expect(CadStandardView.of(odd), isNull);
    _at(odd.toSheet(const CadVec3(70, 10)), odd.center);
  });

  test('all of the model fits, seen from any side', () {
    const model = (CadVec3(500, 0, 0), CadVec3(1500, 600, 200));
    final front = turnViewport(_view, CadStandardView.front.direction);
    final v = fitViewport(front, model);
    // 1000 by 200 in 20 by 10.
    expect(v.scale, closeTo(1 / 50, 1e-12));
    _at(v.toSheet(const CadVec3(1000, 7, 100)), v.center);
    final same = fitViewport(front, model, keepScale: true);
    expect(same.scale, front.scale);
    _at(same.toSheet(const CadVec3(1000, 0, 100)), v.center);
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

  group('several viewports', () {
    const front = CadVec3(0, -1), above = CadVec3(0, 0, 1);
    const side = CadVec3(1, 0);
    const model = (CadVec3(0, 0), CadVec3(100, 50, 20));

    test('four views line up, at one scale', () {
      final views = fourViewports(
        const CadEntityProps(),
        _box(0, 0, 200, 200),
        model,
      );
      expect(views, hasLength(4));
      CadViewport from(CadVec3 d) => views.singleWhere(
        (v) => (v.viewDirection.normalized() - d).length < 1e-9,
      );
      final f = from(front), a = from(above), r = from(side);
      expect(a.scale, closeTo(f.scale, 1e-9));
      expect(r.scale, closeTo(f.scale, 1e-9));
      const corner = CadVec3(100, 0, 20);
      expect(a.toSheet(corner).x, closeTo(f.toSheet(corner).x, 1e-9));
      expect(r.toSheet(corner).y, closeTo(f.toSheet(corner).y, 1e-9));
      // Third angle: from above is above the front, from the right beside it.
      expect(a.center.y, greaterThan(f.center.y));
      expect(r.center.x, greaterThan(f.center.x));
      expect(views.where((v) => v.isPictorial), hasLength(1));
    });

    test('first angle puts the view from above below', () {
      final views = fourViewports(
        const CadEntityProps(),
        _box(0, 0, 200, 200),
        model,
        firstAngle: true,
      );
      final f = views.singleWhere((v) => v.viewDirection.normalized().y < -.99);
      final a = views.singleWhere((v) => v.viewDirection.normalized().z > .99);
      expect(a.center.y, lessThan(f.center.y));
    });

    final view = copyViewport(_view, locked: false);
    final flat = turnViewport(view, above, twist: 0);

    test('one lines up with another beside or above it', () {
      const p = CadVec3(3, 4);
      final beside = copyViewport(
        flat,
        center: flat.center + const CadVec3(40, 3),
      );
      final next = alignViewport(scaleViewport(beside, 1), flat)!;
      expect(next.scale, closeTo(flat.scale, 1e-9));
      expect(next.toSheet(p).y, closeTo(flat.toSheet(p).y, 1e-9));
      final over = copyViewport(
        flat,
        center: flat.center + const CadVec3(3, 40),
      );
      final up = alignViewport(over, flat)!;
      expect(up.toSheet(p).x, closeTo(flat.toSheet(p).x, 1e-9));
      expect(
        alignViewport(turnViewport(flat, const CadVec3(1, 1, 1)), flat),
        isNull,
      );
    });

    test('one takes the look of another, a locked one keeps its view', () {
      final from = copyViewport(
        scaleViewport(turnViewport(view, front, twist: 0), 2),
        frozenLayers: ['B'],
      );
      final next = matchViewport(flat, from);
      expect(next.scale, closeTo(2, 1e-9));
      expect((next.viewDirection.normalized() - front).length, lessThan(1e-9));
      expect(next.frozenLayers, ['B']);
      final kept = matchViewport(copyViewport(flat, locked: true), from);
      expect(kept.scale, flat.scale);
      expect(kept.viewDirection, flat.viewDirection);
      expect(kept.frozenLayers, ['B']);
      expect(kept.locked, isFalse);
    });
  });

  test('layers of one viewport', () {
    const red = CadLayerLook(color: CadIndexColor(1));
    var v = freezeIn(_view, 'walls', true);
    expect(v.frozenLayers, ['A', 'walls']);
    expect(isFrozenIn(v, 'WALLS'), isTrue);
    expect(freezeIn(v, 'Walls', false).frozenLayers, ['A']);
    v = withLayerLook(v, 'walls', red);
    expect(layerLookIn(v, 'WALLS'), red);
    expect(layerLookIn(v, 'A'), isNull);
    v = withLayerLook(v, 'Walls', red.copyWith(lineweight: 50));
    expect(v.layerLooks.keys, ['Walls']);
    expect(v.withBoundary(null).layerLooks, v.layerLooks);
    expect(withLayerLook(v, 'WALLS', const CadLayerLook()).layerLooks, isEmpty);
    expect(matchViewport(_view, v).layerLooks, v.layerLooks);
  });

  test('the layer of what is drawn nearest', () {
    CadStroke line(String layer, double y) =>
        CadStroke(layer, 0, Float64List.fromList([0, y, 10, y]));
    final drawn = [
      CadClipGroup('VP', Float64List.fromList([0, 0, 10, 0, 10, 10]), [
        line('A', 1),
        line('B', 2),
      ]),
      line('C', 5),
    ];
    expect(layerNearest(drawn, 5, 1.2, 1), 'A');
    expect(layerNearest(drawn, 5, 1.8, 1), 'B');
    expect(layerNearest(drawn, 5, 1.8, 1, include: (l) => l != 'B'), 'A');
    expect(layerNearest(drawn, 5, 8, 1), isNull);
  });
}
