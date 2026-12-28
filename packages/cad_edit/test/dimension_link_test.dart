import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(layer: 'A');
const _line = CadLine(_p, start: CadVec3.zero, end: CadVec3(100, 0));
const _box = CadPolyline(
  _p,
  closed: true,
  vertices: [
    CadPolylineVertex(0, 0),
    CadPolylineVertex(100, 0),
    CadPolylineVertex(100, 50),
    CadPolylineVertex(0, 50),
  ],
);

CadDimension _across({
  CadVec3 p1 = CadVec3.zero,
  CadVec3 p2 = const CadVec3(100, 0),
  CadVec3 at = const CadVec3(0, -20),
  double? direction = 0,
}) => newLinearDimension(
  _p,
  p1: p1,
  p2: p2,
  at: at,
  direction: direction,
  textHeight: 2.5,
)!;

Matcher _at(double x, double y) => predicate<CadVec3?>(
  (p) => p != null && (p - CadVec3(x, y)).length < 1e-6,
  'at ($x, $y)',
);

/// A session on [objects], and [d] attached to them, which comes last.
class _Case {
  _Case(List<CadEntity> objects, CadDimension d, {bool along = false})
    : drawing = CadDrawing(
        layers: {'A': const CadLayer('A')},
        modelSpace: [
          ...objects,
          attachDimension(d, objects, along: along),
        ],
      );
  final CadDrawing drawing;
  late final s = CadEditSession(drawing);
  List<CadEntity> get list => drawing.modelSpace;
  CadDimension get d => list.whereType<CadDimension>().first;
  String get shown => d.picture.whereType<CadMText>().single.text;
  int get attached => d.links.nonNulls.length;

  void put(CadEntity old, CadEntity next) =>
      s.change(list, replace: {old: next});
}

void main() {
  test('a dimension follows the end of a line, and undo takes it back', () {
    final c = _Case([_line], _across());
    expect(c.attached, 2);
    final before = c.d;
    const longer = CadLine(_p, start: CadVec3.zero, end: CadVec3(120, 10));
    c.put(_line, longer);
    expect(c.shown, '120');
    expect(c.d.points, [_at(0, 0), _at(120, 10), _at(10, -20)]);
    expect(c.d.links[1]!.object, same(longer));
    expect(c.s.lastChange!.added, hasLength(2));
    expect(c.s.lastFollowed[before], same(c.d));
    c.s.undo();
    expect(c.d, same(before));
    c.s.redo();
    expect(c.shown, '120');
    // And goes on following.
    c.put(longer, _line);
    expect(c.shown, '100');
  });

  test('moved with its object, line and text and all', () {
    final c = _Case([_box], _across());
    final text =
        c.d.textPosition ?? c.d.picture.whereType<CadMText>().single.position;
    c.s.transform(c.list, [_box], CadMatrix.translation(5, 7));
    expect(c.shown, '100');
    expect(c.d.points, [_at(5, 7), _at(105, 7), _at(5, -13)]);
    expect(
      c.d.picture.whereType<CadMText>().single.position,
      _at(text.x + 5, text.y + 7),
    );
    expect(c.attached, 2);
  });

  test('an aligned one keeps its distance, and a moved text its place', () {
    final d = _across(direction: null)
        .copyWith(textPosition: const CadVec3(50, -20), textMoved: true);
    final c = _Case([_line], d);
    c.put(_line, const CadLine(_p, start: CadVec3.zero, end: CadVec3(0, 60)));
    expect(c.shown, '60');
    expect(c.d.points[2].x, closeTo(20, 1e-9));
    expect(c.d.textPosition, _at(20, 30));
  });

  test('moved off its object it lets go, one point at a time', () {
    final c = _Case([_line], _across());
    c.put(c.d, moveGrip(c.d, gripsOf(c.d)[1], 80, 0));
    expect(c.shown, '80');
    expect(c.d.links, [isNotNull, isNull, isNull]);
    c.s.transform(c.list, [c.d], CadMatrix.translation(0, 5));
    expect(c.attached, 0);
    c.put(_line, const CadLine(_p, start: CadVec3(9, 9), end: CadVec3(8, 0)));
    expect(c.shown, '80');
  });

  test('erased objects let it go, and it can go too', () {
    final c = _Case([_line], _across());
    c.s.change(c.list, remove: [_line]);
    expect(c.attached, 0);
    expect(c.shown, '100');
    c.s.undo();
    expect(c.attached, 2);
    c.s.change(c.list, remove: [_line, c.d]);
    expect(c.list, isEmpty);
  });

  test('exploded or cut, it stays on the pieces', () {
    final c = _Case([_box], _across());
    final parts = explodeEntity(_box, c.drawing)!;
    c.s.change(c.list, remove: [_box], add: parts);
    expect(c.attached, 2);
    expect(c.d.links[0]!.object, isA<CadLine>());
    expect(c.d.links[1]!.object, isIn(parts));

    final cut = _Case([_line], _across());
    const left = CadLine(_p, start: CadVec3.zero, end: CadVec3(40, 0));
    const right = CadLine(_p, start: CadVec3(60, 0), end: CadVec3(100, 0));
    cut.s.change(cut.list, replace: {_line: left}, add: [right]);
    expect(cut.shown, '100');
    expect(cut.d.links[1]!.object, same(right));
  });

  test('copied with its object it is attached to the copy', () {
    final c = _Case([_line], _across());
    final [line, d] = c.s.transform(
      c.list,
      [...c.list],
      CadMatrix.translation(0, 200),
      copy: true,
    );
    expect((d as CadDimension).links[0]!.object, same(line));
    final [alone] = c.s.transform(
      c.list,
      [c.d],
      CadMatrix.translation(0, 300),
      copy: true,
    );
    expect((alone as CadDimension).links, isEmpty);
    final (es, _) = CadClipboard(c.drawing, c.list).pasteInto(CadDrawing());
    expect((es[1] as CadDimension).links[1]!.object, same(es[0]));
  });

  test('moved, turned and mirrored together, it stays attached', () {
    const arc = CadArc(
      _p,
      center: CadVec3.zero,
      radius: 50,
      startAngle: 0,
      endAngle: math.pi / 2,
    );
    for (final m in [
      CadTransforms.rotate(10, 20, 0.7),
      CadTransforms.mirror(0, 0, 0, 1),
      CadTransforms.scale(0, 0, 2),
    ]) {
      final c = _Case([
        arc,
      ], _across(p1: const CadVec3(50, 0), p2: const CadVec3(0, 50)));
      expect(c.attached, 2);
      final want = [for (final p in c.d.points) m.map(p)];
      c.s.transform(c.list, [...c.list], m);
      expect(c.attached, 2);
      expect(c.d.points, [for (final p in want) _at(p.x, p.y)]);

      final r = newRadialDimension(
        _p,
        center: CadVec3.zero,
        radius: 50,
        at: const CadVec3(30, 40),
        diameter: false,
        textHeight: 2.5,
      )!;
      final k = _Case([arc], r);
      expect(k.attached, 2);
      final at = m.map(k.d.points[1]);
      k.s.transform(k.list, [...k.list], m);
      expect(k.d.points[1], _at(at.x, at.y));
      expect(k.attached, 2);
    }
    // The arc alone.
    final c = _Case([arc], _across(p1: const CadVec3(50, 0), p2: CadVec3.zero));
    c.s.transform(c.list, [arc], CadTransforms.mirror(0, 0, 0, 1));
    expect(c.d.points[0], _at(-50, 0));
  });

  test('radius and diameter follow the size of a circle', () {
    const circle = CadCircle(_p, center: CadVec3.zero, radius: 10);
    const bigger = CadCircle(_p, center: CadVec3(5, 0), radius: 20);
    CadDimension of(bool diameter) => newRadialDimension(
      _p,
      center: CadVec3.zero,
      radius: 10,
      at: const CadVec3(15, 0),
      diameter: diameter,
      textHeight: 2.5,
    )!;
    var c = _Case([_line, circle], of(false));
    expect(c.d.links[0]!.object, same(circle));
    final text = c.d.textPosition!;
    c.put(circle, bigger);
    expect(c.shown, 'R20');
    expect(c.d.textPosition!.x - text.x, closeTo(15, 1e-9));
    c = _Case([circle], of(true));
    c.put(circle, bigger);
    expect(c.d.measurement, closeTo(40, 1e-9));
    expect(c.attached, 2);
  });

  test('an angle turns with its sides', () {
    const other = CadLine(_p, start: CadVec3.zero, end: CadVec3(0, 100));
    final lines = newAngularDimension(
      _p,
      sides: const [
        CadVec3.zero,
        CadVec3(100, 0),
        CadVec3.zero,
        CadVec3(0, 100),
      ],
      at: const CadVec3(30, 30),
      textHeight: 2.5,
    )!;
    var c = _Case([_line, other], lines);
    expect(c.attached, 4);
    c.put(other, const CadLine(_p, start: CadVec3.zero, end: CadVec3(-70, 70)));
    expect(c.d.measurement, closeTo(3 * math.pi / 4, 1e-9));
    expect(c.d.points.last.length, closeTo(math.sqrt(1800), 1e-9));

    const third = CadLine(_p, start: CadVec3(0, 100), end: CadVec3.zero);
    final points = newAngularDimension(
      _p,
      sides: const [CadVec3.zero, CadVec3(100, 0), CadVec3(0, 100)],
      at: const CadVec3(30, 30),
      textHeight: 2.5,
    )!.copyWith(textPosition: const CadVec3(40, 40), textMoved: true);
    c = _Case([_line, third], points);
    expect(c.attached, 3);
    c.put(_line, const CadLine(_p, start: CadVec3.zero, end: CadVec3(0, -9)));
    expect(c.d.measurement, closeTo(math.pi, 1e-9));
    // Sides that no longer meet: the points, with the old picture.
    c = _Case([_line, other], lines);
    c.put(other, const CadLine(_p, start: CadVec3(0, 9), end: CadVec3(9, 9)));
    expect(c.shown, '90°');
  });

  test('an ordinate follows its point, not its datum', () {
    final d = newOrdinateDimension(
      _p,
      datum: CadVec3.zero,
      feature: const CadVec3(100, 0),
      end: const CadVec3(100, -30),
      alongX: true,
      textHeight: 2.5,
    )!;
    final c = _Case([_line], d);
    expect(c.d.links, [isNull, isNotNull, isNull]);
    c.put(_line, const CadLine(_p, start: CadVec3(9, 9), end: CadVec3(110, 0)));
    expect(c.shown, '110');
    expect(c.d.points, [_at(0, 0), _at(110, 0), _at(110, -30)]);
  });

  test('attaches to the object with most of its points', () {
    const up = CadLine(_p, start: CadVec3.zero, end: CadVec3(0, 9));
    final d = attachDimension(_across(), const [_line, up]);
    expect(d.links.nonNulls.map((l) => l.object), everyElement(same(_line)));
    expect(attachDimension(_across(), const [up]).links, [
      isNotNull,
      isNull,
      isNull,
    ]);
    final far = _across(p1: const CadVec3(1, 1), p2: const CadVec3(30, 0));
    expect(attachDimension(far, const [_line]), same(far));
    expect(
      attachDimension(far, const [_line], along: true).links[1]!.param,
      closeTo(0.3, 1e-12),
    );
    expect(linkablePoints(far.copyWith(points: const [])), isEmpty);
    expect(relinkDimension(far, (e) => e), same(far));
  });

  test('renaming a layer and editing a style keep the link', () {
    final c = _Case([_line], _across());
    c.s.renameLayer('A', 'B');
    expect(c.d.links[0]!.object, same(c.list.first));
    expect(c.d.props.layer, 'B');
    c.s.setDimStyles([
      c.d.style.withValues({CadDimVar.decimals: 1}),
    ]);
    c.put(
      c.list.first,
      const CadLine(_p, start: CadVec3.zero, end: CadVec3(70, 0)),
    );
    expect(c.shown, '70');
  });

  test('the end of a wall comes before the middle of another', () {
    const wall = CadLine(_p, start: CadVec3(50, 0), end: CadVec3(50, 50));
    // Both points are on the box, one halfway along its side.
    final d = attachDimension(_across(p2: const CadVec3(50, 0)), [wall, _box]);
    expect(d.links[0]!.object, same(_box));
    expect(d.links[1]!.object, same(wall));
  });
}
