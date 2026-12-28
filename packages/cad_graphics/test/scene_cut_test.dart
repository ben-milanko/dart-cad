// Scenes that are cut open with a plane.
import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
const _red = CadEntityProps(color: CadTrueColor(0xFF0000));

const _sides = [
  [0, 3, 2, 1],
  [4, 5, 6, 7],
  [0, 1, 5, 4],
  [1, 2, 6, 5],
  [2, 3, 7, 6],
  [3, 0, 4, 7],
];

List<CadVec3> _corners(CadVec3 a, CadVec3 b) => [
  for (final z in [a.z, b.z]) ...[
    CadVec3(a.x, a.y, z),
    CadVec3(b.x, a.y, z),
    CadVec3(b.x, b.y, z),
    CadVec3(a.x, b.y, z),
  ],
];

/// A box from [a] to [b] without the [open] ones of its sides.
CadSurface _box(CadVec3 a, CadVec3 b, {Set<int> open = const {}}) => CadSurface(
  _red,
  points: _corners(a, b),
  faces: [
    for (final (i, f) in _sides.indexed)
      if (!open.contains(i)) f,
  ],
);

/// The same with a surface for each side, as some files have it.
List<CadSurface> _apart(CadVec3 a, CadVec3 b) => [
  for (var i = 0; i < 6; i++)
    _box(a, b, open: {for (var k = 0; k < 6; k++) k}..remove(i)),
];

CadBlock _part(String name, List<CadSurface> surfaces, {CadEntity? edge}) =>
    CadBlock(
      name,
      entities: [
        edge ??
            const CadLine(_p, start: CadVec3(0, 0, 0), end: CadVec3(0, 0, 10)),
      ],
      readSurfaces: () => surfaces,
    );

CadScene _scene(
  List<CadSurface> surfaces, {
  CadInsert insert = const CadInsert(_p, block: 'P', position: CadVec3.zero),
  CadEntity? edge,
  List<CadEntity> more = const [],
}) => CadScene.of(
  CadDrawing(
    blocks: {'P': _part('P', surfaces, edge: edge)},
    modelSpace: [insert, ...more],
  ),
);

CadSceneCut _level(double z) => CadSceneCut(CadVec3(0, 0, z), CadVec3.unitZ);

/// The triangles of what [test] accepts, in the drawing.
List<CadVec3> _triangles(CadScene s, bool Function(CadSceneItem) test) => [
  for (final i in s.items)
    if (test(i))
      for (var k = i.faces.$1 * 3; k < i.faces.$2 * 3; k++)
        s.origin +
            (i.moved ?? CadMatrix.identity).map(
              CadVec3(
                s.corners[s.faces[k] * 3],
                s.corners[s.faces[k] * 3 + 1],
                s.corners[s.faces[k] * 3 + 2],
              ),
            ),
];

double _area(List<CadVec3> t) {
  var sum = 0.0;
  for (var i = 0; i < t.length; i += 3) {
    sum += (t[i + 1] - t[i]).cross(t[i + 2] - t[i]).length / 2;
  }
  return sum;
}

final _inside = cutFaceColor(0xFF0000);
bool _isCap(CadSceneItem i) =>
    i.primitive is CadSkin && i.primitive.color == _inside;
bool _isOwn(CadSceneItem i) => i.primitive is CadSkin && !_isCap(i);

/// How long the edge round the cut faces is.
double _round(CadScene s) {
  final l = s.lines;
  var sum = 0.0;
  for (final i in s.items) {
    if (i.primitive is! CadSegments || !i.ofPart) continue;
    for (var k = i.lines.$1 * 6; k < i.lines.$2 * 6; k += 6) {
      sum += CadVec3(
        l[k + 3] - l[k],
        l[k + 4] - l[k + 1],
        l[k + 5] - l[k + 2],
      ).length;
    }
  }
  return sum;
}

void main() {
  const o = CadVec3.zero, ten = CadVec3(10, 10, 10);

  test('a block is closed where it is cut', () {
    final s = _scene([_box(o, ten)]);
    final cut = s.cutBy(_level(4));
    expect(_area(_triangles(cut, _isOwn)), closeTo(100 + 4 * 40, 1e-9));
    final cap = _triangles(cut, _isCap);
    expect(_area(cap), closeTo(100, 1e-9));
    expect(cap.map((p) => p.z), everyElement(closeTo(4, 1e-12)));
    expect(_round(cut), closeTo(40, 1e-9));
    // Its own edge ends there.
    final edge = cut.items.firstWhere((i) => i.primitive is CadStroke);
    expect(cut.origin.z + edge.high.z, closeTo(4, 1e-12));
    for (final i in cut.items) {
      expect(i.source, same(s.items.first.source));
      expect(i.place, s.items.first.place);
      expect(cut.origin.z + i.high.z, closeTo(4, 1e-12));
    }
    // The faces keep their own directions, and the new one looks out.
    for (final i in cut.items.where((i) => i.primitive is CadSkin)) {
      for (var k = i.faces.$1 * 9; k < i.faces.$2 * 9; k += 3) {
        final n = CadVec3(
          cut.normals[k],
          cut.normals[k + 1],
          cut.normals[k + 2],
        );
        expect(n.length, closeTo(1, 1e-6));
        if (_isCap(i)) expect(n, CadVec3.unitZ);
      }
    }
    expect(s.faceCount, 12, reason: 'the scene itself stays as it was');
  });

  test('a hollow shows as one, also with a surface for each face', () {
    const a = CadVec3(2, 2, 2), b = CadVec3(8, 8, 8);
    for (final surfaces in [
      [
        CadSurface(
          _red,
          points: [..._corners(o, ten), ..._corners(a, b)],
          faces: [
            ..._sides,
            for (final f in _sides) [for (final i in f) i + 8],
          ],
        ),
      ],
      [..._apart(o, ten), ..._apart(a, b)],
    ]) {
      final cut = _scene(surfaces).cutBy(
        CadSceneCut(
          const CadVec3(5, 5, 5),
          const CadVec3(1, 1, 0) * math.sqrt1_2,
        ),
      );
      final wide = 10 * math.sqrt2, inner = 6 * math.sqrt2;
      expect(
        _area(_triangles(cut, _isCap)),
        closeTo(wide * 10 - inner * 6, 1e-6),
      );
      expect(_round(cut), closeTo(2 * (wide + 10 + inner + 6), 1e-6));
    }
  });

  test('faces that do not quite meet are closed, and open ones are not', () {
    // One side ends a little short of its neighbours.
    final sides = _apart(o, ten);
    sides[2] = _box(
      const CadVec3(0.02, 0),
      const CadVec3(9.98, 10, 10),
      open: {
        0, 1, 3, 4, 5, //
      },
    );
    final gap = _scene(sides).cutBy(_level(4));
    expect(_area(_triangles(gap, _isCap)), closeTo(100, 0.5));
    final wall = _scene([sides[2], sides[5], sides[3]]).cutBy(_level(4));
    expect(_triangles(wall, _isCap), isEmpty);
    // Wherever it starts, what is left of a wall without a neighbour is one.
    for (final order in [
      [5, 2, 3],
      [3, 2, 5],
      [2, 5, 3],
    ]) {
      final three = _apart(o, ten);
      final left = _scene([for (final i in order) three[i]]).cutBy(_level(4));
      expect(_triangles(left, _isCap), isEmpty);
      expect(_round(left), closeTo(30, 1e-9));
    }
    final open = _scene([
      _box(o, ten, open: {2, 4}),
    ]).cutBy(_level(4));
    expect(_triangles(open, _isCap), isEmpty);
    expect(_round(open), closeTo(20, 1e-9));
  });

  test('a plane right on a face takes nothing or all of it', () {
    final s = _scene([_box(o, ten)]);
    expect(s.cutBy(_level(10)).faceCount, 12);
    expect(s.cutBy(_level(0)).faceCount, 0);
    expect(s.cutBy(_level(-5)).items, isEmpty);
    final step = _scene([
      CadSurface(
        _red,
        points: [
          for (final y in [0.0, 10.0])
            for (final (x, z) in [
              (0.0, 0.0),
              (10.0, 0.0),
              (10.0, 4.0),
              (5.0, 4.0),
              (5.0, 10.0),
              (0.0, 10.0),
            ])
              CadVec3(x, y, z),
        ],
        faces: const [
          [0, 1, 2, 3],
          [0, 3, 4, 5],
          [9, 8, 7, 6],
          [11, 10, 9, 6],
          [0, 6, 7, 1],
          [1, 7, 8, 2],
          [2, 8, 9, 3],
          [3, 9, 10, 4],
          [4, 10, 11, 5],
          [5, 11, 6, 0],
        ],
      ),
    ]);
    expect(
      _area(_triangles(step.cutBy(_level(4)), _isCap)),
      closeTo(100, 1e-9),
    );
    // From below, only what goes on past the step is cut.
    expect(
      _area(
        _triangles(
          step.cutBy(CadSceneCut(const CadVec3(0, 0, 4), CadVec3(0, 0, -1))),
          _isCap,
        ),
      ),
      closeTo(50, 1e-9),
    );
  });

  test('a part that is moved is cut where it shows', () {
    final s = _scene([_box(o, ten)]);
    s.move(s.items, const CadMatrix(1, 0, 0, 0, 0, 0, -1, 0, 0, 1, 0, 3));
    final cut = s.cutBy(_level(4));
    final cap = _triangles(cut, _isCap);
    expect(_area(cap), closeTo(100, 1e-9));
    expect(cap.map((p) => p.z), everyElement(closeTo(4, 1e-9)));
    expect(_area(_triangles(cut, _isOwn)), closeTo(100 + 40, 1e-9));
  });

  test('lines, areas and text', () {
    final s = _scene(
      [_box(o, ten)],
      more: [
        const CadLine(_p, start: CadVec3(20, 0, 0), end: CadVec3(20, 0, 10)),
        const CadLine(_p, start: CadVec3(20, 0, 10), end: CadVec3(20, 0, 0)),
        const CadLine(_p, start: CadVec3(20, 0, 5), end: CadVec3(20, 0, 9)),
        const CadLine(_p, start: CadVec3(0, 0, 4), end: CadVec3(5, 0, 4)),
        const CadRay(_p, start: CadVec3(30, 0, 0), direction: CadVec3.unitZ),
        CadHatch(
          _p,
          solid: true,
          normal: const CadVec3(0, -1, 0),
          loops: [
            [
              const CadPolylineVertex(0, 0),
              const CadPolylineVertex(10, 0),
              const CadPolylineVertex(10, 10),
              const CadPolylineVertex(0, 10),
            ],
          ],
        ),
        const CadText(_p, position: CadVec3(0, 0, 1), height: 1, text: 'low'),
        const CadText(_p, position: CadVec3(0, 0, 8), height: 1, text: 'high'),
      ],
    );
    final cut = s.cutBy(_level(4));
    double top(CadSceneItem i) => cut.origin.z + i.high.z;
    final lines = cut.items
        .where((i) => i.source is CadLine)
        .map((i) => (cut.origin.z + i.low.z, top(i)))
        .toList();
    expect(lines, [(0, 4), (0, 4), (4, 4)]);
    final ray = cut.items.singleWhere((i) => i.source is CadRay);
    final l = cut.lines, at = ray.lines.$1 * 6;
    expect(cut.origin.z + math.max(l[at + 2], l[at + 5]), closeTo(4, 1e-9));
    final area = cut.items.singleWhere((i) => i.source is CadHatch);
    final t = areaTriangles(cut, area);
    expect(
      _area([
        for (var i = 0; i < t.length; i += 3) CadVec3(t[i], t[i + 1], t[i + 2]),
      ]),
      closeTo(40, 1e-9),
    );
    expect(cut.texts.map((i) => (cut.items[i].primitive as CadTextRun).text), [
      'low',
    ]);
    // Standing text goes by the middle of a box that it fits in.
    final standing = CadScene.of(
      CadDrawing(
        modelSpace: const [
          CadText(
            _p,
            position: CadVec3.zero,
            height: 10,
            text: 'I',
            normal: CadVec3(0, -1, 0),
          ),
        ],
      ),
    );
    expect(standing.cutBy(_level(9)).texts, hasLength(1));
    expect(standing.cutBy(_level(-10)).items, isEmpty);
  });

  test('cuts and colours compare', () {
    expect(_level(4), _level(4));
    expect(_level(4).hashCode, _level(4).hashCode);
    expect(_level(4), isNot(_level(5)));
    expect(cutFaceColor(foregroundColor), cutFaceColor(0x9AA3AD));
    expect(cutFaceColor(0xE8704A) & 0xFF, greaterThan(0x80));
  });
}
