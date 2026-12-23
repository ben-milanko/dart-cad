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
    // The wall is still seen, shorter, and keeps its true size.
    expect(c.attached, 2);
    expect(c.shown, '5000');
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

  group('seen from', () {
    CadViewport from(CadVec3 direction, {double viewHeight = 5000}) =>
        CadViewport(
          _p,
          center: const CadVec3(150, 100),
          width: 200,
          height: 100,
          viewCenter: CadVec3.zero,
          viewTarget: const CadVec3(1000, 0, 500),
          viewHeight: viewHeight,
          viewDirection: direction,
        );
    CadDimension over(CadViewport v, CadLine e, {double factor = 50}) =>
        newLinearDimension(
          _p,
          p1: v.toSheet(e.start),
          p2: v.toSheet(e.end),
          at: v.toSheet(e.end) + const CadVec3(5, 9),
          direction: null,
          style: CadDimStyle('', {
            CadDimVar.lengthFactor: factor,
            CadDimVar.decimals: 0,
          }),
        )!;
    String shown(CadDimension d) => d.picture.whereType<CadMText>().single.text;
    CadDimension after(
      CadViewport v,
      CadDimension d,
      CadLine was,
      CadLine now,
    ) => followObjects(
      [d],
      replace: {was: now},
      remove: const {},
      add: const [],
    )[d]!;

    test('the front, a dimension follows a post in the model', () {
      const post = CadLine(
        _p,
        start: CadVec3(1000, 300),
        end: CadVec3(1000, 300, 2000),
      );
      final v = from(const CadVec3(0, -1, 0));
      expect(v.isPictorial, isFalse);
      final d = attachThroughViewport(over(v, post), v, const [post]);
      expect(d.links.nonNulls, hasLength(2));
      expect(shown(d), '2000');
      final higher = after(
        v,
        d,
        post,
        const CadLine(
          _p,
          start: CadVec3(1000, 300),
          end: CadVec3(1000, 300, 2600),
        ),
      );
      expect(shown(higher), '2600');
      expect((higher.points[1] - d.points[1]).length, closeTo(12, 1e-6));
    });

    test('a corner, it keeps showing the true length', () {
      const post = CadLine(_p, start: CadVec3.zero, end: CadVec3(0, 0, 2000));
      const longer = CadLine(
        _p,
        start: CadVec3.zero,
        end: CadVec3(1000, 0, 2000),
      );
      final v = from(const CadVec3(1, -1, 1));
      expect(v.isPictorial, isTrue);
      final plain = attachThroughViewport(over(v, post), v, const [post]);
      final d = showingLength(plain, post.start, post.end);
      expect(shown(d), '2000');
      expect(shown(after(v, d, post, longer)), '2236');

      // Zoomed, and then from the front, where it is its height that shows.
      final near = from(v.viewDirection, viewHeight: 2500);
      CadDimension through(CadDimension d, CadViewport a, CadViewport b) =>
          followObjects(
            [d],
            replace: {a: b},
            remove: const {},
            add: const [],
          )[d]!;
      final zoomed = through(d, v, near);
      expect(shown(zoomed), '2000');
      final front = from(const CadVec3(0, -1, 0));
      expect(shown(through(zoomed, near, front)), '2000');
      // One end gone, the other still held.
      final half = zoomed.copyWith(links: [zoomed.links[0], null, null]);
      expect(shown(through(half, near, v)), isNot('0'));
      expect(showingLength(d, post.start, post.start), same(d));
    });

    test('a corner, the points of the model are found', () {
      const near = CadLine(_p, start: CadVec3.zero, end: CadVec3(0, 0, 2000));
      // Hides behind it, and one end on.
      const by = CadVec3(-100, 100, -100);
      final behind = CadLine(_p, start: by, end: near.end + by);
      final endOn = CadLine(_p, start: near.end, end: near.end + by);
      final v = from(const CadVec3(1, -1, 1));
      final scene = CadScene.of(
        CadDrawing(
          layers: {'A': const CadLayer('A')},
          modelSpace: [behind, near, endOn],
        ),
      );
      Matcher at(CadVec3 q) =>
          predicate<CadVec3>((p) => (p - q).length < 1e-6, 'at $q');
      final a = v.toSheet(near.start), b = v.toSheet(near.end);
      final both = modelPointsBehind(scene, v, a, b)!;
      expect(both.$1, at(near.start));
      expect(both.$2, at(near.end));
      final part = modelPointsBehind(scene, v, (a + b) * 0.5, b)!;
      expect(part.$1, at(const CadVec3(0, 0, 1000)));
      final other = modelPointsBehind(
        scene,
        v,
        a,
        b,
        shows: (i) => identical(i.source, behind),
      )!;
      expect(other.$1, at(behind.start));
      expect(
        modelPointsBehind(
          scene,
          v,
          b,
          b,
          shows: (i) => identical(i.source, endOn),
        )!.$1,
        at(near.end),
      );
      expect(modelPointsBehind(scene, v, a, a + const CadVec3(3, 0)), isNull);
      expect(modelPointsBehind(scene, v, a + const CadVec3(1, 5), b), isNull);
    });
  });
}
