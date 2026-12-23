import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

List<CadPolylineVertex> _ring(List<(double, double)> at) => [
  for (final (x, y) in at) CadPolylineVertex(x, y),
];

List<CadPolylineVertex> _square(double a, double b) =>
    _ring([(a, a), (b, a), (b, b), (a, b)]);

/// The corners of the triangles that fill a solid hatch with [loops].
List<CadVec3> _fill(
  List<List<CadPolylineVertex>> loops, {
  CadVec3 normal = CadVec3.unitZ,
  double elevation = 0,
}) {
  final s = CadScene.of(
    CadDrawing(
      modelSpace: [
        CadHatch(
          _p,
          solid: true,
          loops: loops,
          normal: normal,
          elevation: elevation,
        ),
      ],
    ),
  );
  final t = areaTriangles(s, s.items.single);
  expect(t.length % 9, 0);
  return [
    for (var i = 0; i < t.length; i += 3)
      s.origin + CadVec3(t[i], t[i + 1], t[i + 2]),
  ];
}

double _area(List<CadVec3> t) {
  var sum = 0.0;
  for (var i = 0; i < t.length; i += 3) {
    sum += (t[i + 1] - t[i]).cross(t[i + 2] - t[i]).length / 2;
  }
  return sum;
}

/// How many of the triangles [x], [y] is in.
int _over(List<CadVec3> t, double x, double y) {
  var n = 0;
  for (var i = 0; i < t.length; i += 3) {
    final turns = [
      for (var k = 0; k < 3; k++)
        (t[i + (k + 1) % 3].x - t[i + k].x) * (y - t[i + k].y) -
            (t[i + (k + 1) % 3].y - t[i + k].y) * (x - t[i + k].x),
    ];
    if (turns.every((v) => v > 0) || turns.every((v) => v < 0)) n++;
  }
  return n;
}

void main() {
  test('a hole stays open, whichever way round it runs', () {
    for (final hole in [_square(40, 60), _square(40, 60).reversed.toList()]) {
      final t = _fill([_square(10, 90), hole]);
      expect(_area(t), closeTo(6400 - 400, 1e-6));
      expect(_over(t, 50.3, 50.1), 0);
      expect(_over(t, 20.3, 50.1), 1);
      expect(_over(t, 50.3, 20.1), 1);
    }
  });

  test('a ring that crosses itself', () {
    // An hourglass on its side, and a star, whose middle is outside.
    final bow = _fill([
      _ring([(0, 0), (10, 10), (10, 0), (0, 10)]),
    ]);
    expect(_area(bow), closeTo(50, 1e-6));
    expect(_over(bow, 1.1, 5.2), 1);
    expect(_over(bow, 5.2, 1.1), 0);
    final star = _fill([
      _ring([(0, 100), (59, -81), (-95, 31), (95, 31), (-59, -81)]),
    ]);
    expect(_over(star, 0.3, 0.2), 0);
    expect(_over(star, 0.3, 60.2), 1);
    expect(_over(star, 40.3, -50.2), 1);
    expect(_over(star, 60.3, 60.2), 0);
  });

  test('an area that isn\'t level stays in its plane', () {
    final t = _fill(
      [_square(0, 10)],
      normal: const CadVec3(1, 0),
      elevation: 7,
    );
    expect(_area(t), closeTo(100, 1e-6));
    for (final p in t) {
      expect(p.x, closeTo(7, 1e-9));
    }
    final n = const CadVec3(1, 2, 3).normalized();
    final leaning = _fill([_square(0, 10)], normal: n, elevation: 7);
    expect(_area(leaning), closeTo(100, 1e-6));
    for (final p in leaning) {
      expect(p.dot(n), closeTo(7, 1e-9));
    }
  });

  test('a long way from the origin', () {
    const far = 6e6;
    final t = _fill([_square(far, far + 10)]);
    expect(_area(t), closeTo(100, 1e-4));
  });

  test('nothing to fill', () {
    final s = CadScene.of(
      CadDrawing(
        modelSpace: const [
          CadSolid(
            _p,
            corners: [
              CadVec3(0, 0),
              CadVec3(9, 0),
              CadVec3(5, 0),
              CadVec3(7, 0),
            ],
          ),
        ],
      ),
    );
    for (final i in s.items) {
      expect(areaTriangles(s, i), isEmpty);
    }
  });
}
