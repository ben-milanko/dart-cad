import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(layer: 'A');
const _wall = CadLine(_p, start: CadVec3.zero, end: CadVec3(5000, 0));

/// Shows the model at 1:50, with (2500, 0) at (150, 100).
const _view = CadViewport(
  _p,
  center: CadVec3(150, 100),
  width: 200,
  height: 100,
  viewCenter: CadVec3(2500, 0),
  viewHeight: 5000,
);

CadViewport _zoomed(CadViewport v, double viewHeight, {double x = 2500}) =>
    CadViewport(
      v.props,
      center: v.center,
      width: v.width,
      height: v.height,
      viewCenter: CadVec3(x, 0),
      viewHeight: viewHeight,
      twist: v.twist,
      viewDirection: v.viewDirection,
    );

Matcher _at(double x, double y) => predicate<CadVec3?>(
  (p) => p != null && (p - CadVec3(x, y)).length < 1e-6,
  'at ($x, $y)',
);

/// A wall in the model and its length on a sheet that shows it at 1:50.
class _Case {
  _Case({CadVec3 to = const CadVec3(200, 100), CadViewport view = _view}) {
    final d = newLinearDimension(
      _p,
      p1: const CadVec3(100, 100),
      p2: to,
      at: const CadVec3(150, 90),
      direction: 0,
      style: const CadDimStyle('', {
        CadDimVar.lengthFactor: 50,
        CadDimVar.decimals: 0,
      }),
    )!;
    drawing = CadDrawing(
      layers: {'A': const CadLayer('A')},
      modelSpace: [_wall],
      layouts: const [
        CadLayout('Gone', block: 'nowhere'),
        CadLayout('Sheet', block: 'S'),
      ],
      blocks: {
        'S': CadBlock(
          'S',
          entities: [
            view,
            attachThroughViewport(d, view, const [_wall]),
          ],
        ),
      },
    );
  }
  late final CadDrawing drawing;
  late final s = CadEditSession(drawing);
  List<CadEntity> get model => drawing.modelSpace;
  List<CadEntity> get sheet => drawing.block('S')!.entities;
  CadViewport get view => sheet.whereType<CadViewport>().first;
  CadDimension get d => sheet.whereType<CadDimension>().first;
  String get shown => d.picture.whereType<CadMText>().single.text;
  int get attached => d.links.nonNulls.length;

  void wall(CadVec3 start, CadVec3 end) => s.change(
    model,
    replace: {model.first: CadLine(_p, start: start, end: end)},
  );
}

void main() {
  test('a dimension on a sheet follows the model', () {
    final c = _Case();
    expect(c.attached, 2);
    expect(c.shown, '5000');
    final before = c.d;
    c.wall(CadVec3.zero, const CadVec3(6000, 500));
    expect(c.shown, '6000');
    expect(c.d.points[1], _at(220, 110));
    expect(c.d.links[1]!.object, same(c.model.first));
    expect(c.d.links[1]!.viewport, same(c.view));
    c.wall(CadVec3.zero, const CadVec3(7000, 0));
    expect(c.shown, '7000');
    c.s.undo();
    c.s.undo();
    expect(c.d, same(before));
    c.s.redo();
    expect(c.shown, '6000');
  });

  test('one moved in the model takes its dimension along', () {
    final c = _Case();
    final by = CadMatrix.translation(500, 0);
    c.s.transform(c.model, [c.model.first], by);
    expect(c.d.points[0], _at(110, 100));
    expect(c.shown, '5000');
    expect(c.attached, 2);
  });

  test('an edit that brings its own dimension keeps that', () {
    final c = _Case();
    final own = c.d.copyWith(text: 'own');
    c.s.change(
      c.model,
      remove: [c.model.first],
      elsewhere: Map.identity()..[c.sheet] = (Map.identity()..[c.d] = own),
    );
    expect(c.d, same(own));
    c.s.undo();
    expect(c.attached, 2);
    expect(c.shown, '5000');
  });

  test('what is erased lets go and leaves the size', () {
    final c = _Case();
    c.s.change(c.model, remove: [c.model.first]);
    expect(c.attached, 0);
    expect(c.shown, '5000');
    c.s.undo();
    expect(c.attached, 2);
  });

  test('zooming and panning the view keeps the size, in one step', () {
    // Its far point is on nothing.
    final c = _Case(to: const CadVec3(180, 100));
    expect(c.attached, 1);
    expect(c.shown, '4000');
    final before = c.d;
    void view(CadViewport next) => c.s.adjust(c.sheet, c.view, next);
    view(_zoomed(_view, 10000));
    expect(c.shown, '4000');
    expect(c.d.points[0], _at(125, 100));
    expect(c.d.points[1], _at(165, 100));
    view(_zoomed(_view, 10000, x: 0));
    expect(c.d.points[0], _at(150, 100));
    expect(c.shown, '4000');
    c.wall(const CadVec3(1000, 0), const CadVec3(5000, 0));
    expect(c.shown, '3000');
    c.s
      ..undo()
      ..undo();
    expect(c.d, same(before));
    expect(c.view, same(_view));
    expect(c.s.canUndo, isFalse);
    c.s.redo();
    expect(c.d.points[0], _at(150, 100));
  });

  test('a viewport moved, erased or turned to 3D', () {
    final c = _Case();
    c.s.transform(c.sheet, [c.view], CadMatrix.translation(10, 5));
    expect(c.d.points[0], _at(110, 105));
    expect(c.shown, '5000');
    expect(c.attached, 2);
    c.s.change(
      c.sheet,
      replace: {
        c.view: const CadViewport(
          _p,
          center: CadVec3(150, 100),
          width: 200,
          height: 100,
          viewCenter: CadVec3.zero,
          viewHeight: 5000,
          viewDirection: CadVec3(1, 1, 1),
        ),
      },
    );
    expect(c.attached, 0);
    c.s.undo();
    c.s.change(c.sheet, remove: [c.view]);
    expect(c.attached, 0);
    expect(c.shown, '5000');
  });

  test('moved off the wall it lets go of it', () {
    final c = _Case();
    c.s.transform(c.sheet, [c.d], CadMatrix.translation(0, 7));
    expect(c.attached, 0);
    expect(c.shown, '5000');
  });

  test('renaming a layer keeps the link', () {
    final c = _Case()..s.renameLayer('A', 'B');
    expect(c.view.props.layer, 'B');
    expect(c.d.links[0]!.viewport, same(c.view));
    expect(c.d.links[0]!.object, same(c.model.first));
    c.wall(CadVec3.zero, const CadVec3(4000, 0));
    expect(c.shown, '4000');
  });

  test('relinking to copies, and to something that is no viewport', () {
    final c = _Case();
    final other = copyViewport(_view);
    final d = relinkDimension(c.d, (e) => identical(e, _view) ? other : null);
    expect(d.links[0]!.viewport, same(other));
    expect(d.links[0]!.object, same(_wall));
    expect(relinkDimension(c.d, (_) => _wall).links.nonNulls, isEmpty);
  });

  test('a turned view, and what is not attached through one', () {
    final turned = CadViewport(
      _p,
      center: const CadVec3(150, 100),
      width: 200,
      height: 100,
      viewCenter: CadVec3.zero,
      viewHeight: 5000,
      twist: math.pi / 2,
    );
    final a = turned.toSheet(_wall.start), b = turned.toSheet(_wall.end);
    CadDimension across(CadVec3 p, CadVec3 q) => newLinearDimension(
      _p,
      p1: p,
      p2: q,
      at: const CadVec3(140, 100),
      direction: math.pi / 2,
    )!;
    final d = attachThroughViewport(across(a, b), turned, const [_wall]);
    expect(d.links[1]!.point, _at(b.x, b.y));
    final off = across(const CadVec3(1, 1), const CadVec3(2, 9));
    expect(attachThroughViewport(off, turned, const [_wall]), same(off));
    final round = CadDimension(
      _p,
      kind: CadDimensionKind.radius,
      points: [a, b],
    );
    expect(attachThroughViewport(round, turned, const [_wall]), same(round));
  });
}
