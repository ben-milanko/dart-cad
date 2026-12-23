import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(layer: 'L');

void main() {
  test('places, and back', () {
    // Two that overlap, one that is apart and one too short to matter.
    final b = BrokenView(const [
      ViewBreak(20, 30),
      ViewBreak(25, 50),
      ViewBreak(70, 90),
      ViewBreak(60, 61),
      ViewBreak(5, 15, level: true),
    ], 2);
    expect(b.place(const CadVec3(20, 0)).x, closeTo(20 + 14 + 9, 1e-9));
    expect(b.place(const CadVec3(50, 0)).x, closeTo(50 - 14 + 9, 1e-9));
    expect(b.place(const CadVec3(90, 0)).x, closeTo(90 - 14 - 9, 1e-9));
    expect(b.place(const CadVec3(0, 20)).y, closeTo(20 - 4, 1e-9));
    for (var x = -10.0; x < 110; x += 3.7) {
      final p = CadVec3(x, x / 3);
      expect((b.whole(b.place(p)) - p).length, lessThan(1e-9));
    }
    const p = CadVec3(3, 4);
    expect(BrokenView(const [], 2).place(p), p);
    expect(BrokenView(const [], 2).whole(p), p);
  });

  test('draws every kind of line where it goes', () {
    final all = BrokenView(const [ViewBreak(40, 60)], 4).draw(
      const [
        CadLine(_p, start: CadVec3.zero, end: CadVec3(100, 0)),
        CadCircle(_p, center: CadVec3(20, 10), radius: 5),
        CadCircle(_p, center: CadVec3(40, 10), radius: 5),
        CadEllipse(
          _p,
          center: CadVec3(80, 10),
          majorAxis: CadVec3(5, 0),
          ratio: 0.5,
        ),
        CadPolyline(
          _p,
          vertices: [CadPolylineVertex(45, 1), CadPolylineVertex(70, 1)],
        ),
        CadHatch(
          _p,
          loops: [
            [
              CadPolylineVertex(0, 0), CadPolylineVertex(100, 0), //
              CadPolylineVertex(100, 9), CadPolylineVertex(0, 9),
            ],
          ],
          pattern: 'ANSI31',
        ),
      ],
      CadVec3.zero,
      const CadVec3(100, 20),
      props: const CadEntityProps(layer: 'Z'),
      over: 3,
    );
    final [left, right] = all.whereType<CadLine>().toList();
    expect((left.start.x, left.end.x), (8, 48));
    expect((right.start.x, right.end.x), (52, 92));
    expect(all.whereType<CadCircle>().single.center.x, 28);
    expect(all.whereType<CadArc>().single.center.x, 48);
    expect(all.whereType<CadEllipse>().single.center.x, 72);
    expect(
      all.whereType<CadHatch>().map((h) => loopArea(h.loops.single).abs()),
      [closeTo(360, 1e-9), closeTo(360, 1e-9)],
    );
    final zigzags = all.where((e) => e.props.layer == 'Z').toList();
    expect(zigzags, hasLength(2));
    expect((zigzags.first as CadPolyline).vertices.first.y, -3);
    expect((zigzags.first as CadPolyline).vertices.last.x, 48);
    final path = all.whereType<CadPolyline>().firstWhere(
      (e) => e.props.layer == 'L',
    );
    expect(path.vertices.map((v) => v.x), [52, 62]);
    // What isn't a line is left alone, and level breaks lie the other way.
    const point = CadPoint(_p, position: CadVec3.zero);
    final level = BrokenView(const [ViewBreak(4, 16, level: true)], 2).draw(
      const [point],
      CadVec3.zero,
      const CadVec3(50, 20),
      props: _p,
      over: 3,
    );
    expect(level.whereType<CadPolyline>().last.vertices.last.x, 53);
  });

  test('a view keeps its breaks', () {
    final piece = ModelPiece(
      PartSource.solids([
        SolidFeature(
          kind: SolidKind.extrusion,
          sizes: const {SolidSize.height: 10},
          outline: rectangleLoop(0, 0, 1000, 20),
        ),
      ]).mesh()!,
    );
    final view = ModelView(
      look: ViewDirection.top.frame,
      label: 'A',
      breaks: const [ViewBreak(100, 900), ViewBreak(5, 15, level: true)],
    );
    final again = ModelView.fromJson(view.toJson());
    expect(again.breaks.map((b) => b.level), [false, true]);
    final drawn = again.draw([piece]);
    final ends = [
      for (final e in drawn.whereType<CadLine>()) ...[e.start.x, e.end.x],
    ]..sort();
    expect(ends.last - ends.first, closeTo(203, 1e-6));
    // The name is below the middle of what is left.
    expect(
      drawn.whereType<CadText>().single.position.x,
      closeTo((ends.first + ends.last) / 2, 1e-6),
    );
    for (final bad in [
      ['z', 1, 2],
      ['x', 2, 1],
      3,
    ]) {
      expect(
        () => ModelView.fromJson({
          ...view.toJson(),
          'breaks': [bad],
        }),
        throwsFormatException,
      );
    }
  });

  test('what is left out', () {
    final broken = BrokenView(const [
      ViewBreak(100, 900),
      ViewBreak(5, 15, level: true),
      // Too short to be worth a gap.
      ViewBreak(950, 952),
    ], 3);
    for (final (x, y, out) in [
      (100.0, 0.0, false),
      (500.0, 0.0, true),
      (900.0, 10.0, true),
      (900.0, 15.0, false),
      (951.0, 0.0, false),
    ]) {
      expect(broken.leavesOut(CadVec3(x, y)), out, reason: '$x, $y');
    }
  });
}
