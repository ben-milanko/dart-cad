import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _quarter = math.pi / 2;

/// Flat length of a quarter turn on [_plate].
const _ba = _quarter * (3 + 0.4 * 2);

/// A 100 x 60 plate, 2 thick, with 3 inside radius and a K-factor of 0.4.
SheetMetalPart _plate({
  List<SheetFold> folds = const [],
  List<SheetFlange> flanges = const [],
  List<Loop> holes = const [],
  List<SheetForm> forms = const [],
  Loop? outline,
}) => SheetMetalPart(
  outline: outline ?? rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  radius: 3,
  rule: const KFactorRule(0.4),
  folds: folds,
  flanges: flanges,
  holes: holes,
  forms: forms,
);

/// The part is one closed solid, folded, half-way and flat, and its volume
/// is that of the blank but for what the bends stretch.
void _check(SheetMetalPart p) {
  final flat = p.flatPattern();
  var volume = flat.area * p.thickness;
  for (final b in flat.bends) {
    final r = b.radius, t = p.thickness;
    volume += b.length * (b.angle / 2 * (2 * r * t + t * t) - b.allowance * t);
  }
  final mesh = p.mesh(tolerance: 1e-4);
  expect(mesh.isClosed, isTrue);
  expect(mesh.volume, closeTo(volume, volume * 1e-4));
  expect(p.mesh(fold: 0.5).isClosed, isTrue);
  final open = p.mesh(fold: 0, tolerance: 1e-4);
  expect(open.isClosed, isTrue);
  expect(open.volume, closeTo(flat.area * p.thickness, volume * 1e-4));
  expect(
    meshSolid(solidOfSheetMetal(p), tolerance: 1e-3).volume,
    closeTo(volume, volume * 1e-3),
  );
}

Matcher _fails(String text) => throwsA(
  isA<SheetMetalException>().having(
    (e) => e.message,
    'message',
    contains(text),
  ),
);

(double, double, double) _size(TriMesh m) {
  final (lo, hi) = m.bounds;
  return (hi.x - lo.x, hi.y - lo.y, hi.z - lo.z);
}

void main() {
  const fold = SheetFold(edge: 0, distance: 20);

  test('bends a plate along a line, and the blank stays as it is', () {
    final p = _plate(folds: const [fold]);
    _check(p);
    final flat = p.flatPattern();
    expect(flat.area, closeTo(6000, 1e-6));
    expect(flat.outline.map((v) => v.y).reduce(math.min), closeTo(0, 1e-9));
    final b = flat.bends.single;
    expect(b.start.y, closeTo(20, 1e-9));
    expect(b.end.y, closeTo(20, 1e-9));
    expect(b.length, closeTo(100, 1e-9));
    expect(b.path, isEmpty);
    final (x, y, z) = _size(p.mesh());
    expect(x, closeTo(100, 1e-9));
    expect(y, closeTo(40 - _ba / 2 + 5, 1e-6));
    expect(z, closeTo(20 - _ba / 2 + 5, 1e-6));
    // The other way, and shown flat.
    final (lo, _) = _plate(folds: [fold.copyWith(down: true)]).mesh().bounds;
    expect(lo.z, closeTo(-(20 - _ba / 2 + 3), 1e-6));
    expect(
      _size(_plate(folds: [fold.copyWith(unbent: true)]).mesh()).$2,
      closeTo(60, 1e-9),
    );
  });

  test('takes what is past the line along', () {
    final p = _plate(
      folds: const [fold],
      holes: [circleLoop(30, 8, 3), circleLoop(50, 45, 5)],
      forms: const [
        SheetLouvre(x: 70, y: 45, length: 20, width: 8, depth: 5, angle: 1),
      ],
      flanges: const [
        SheetFlange(edge: 0, length: 15),
        SheetFlange(edge: 2, length: 15),
        SheetFlange(edge: 1, length: 12, startInset: 30, endInset: 5),
        SheetFlange(edge: 1, length: 12, startInset: 2, endInset: 48),
      ],
    );
    _check(_plate(folds: p.folds, holes: p.holes, flanges: p.flanges));
    final mesh = p.mesh();
    expect(mesh.isClosed, isTrue);
    final plain = _plate(
      holes: p.holes,
      forms: p.forms,
      flanges: p.flanges,
    ).flatPattern();
    final flat = p.flatPattern();
    expect(flat.area, closeTo(plain.area, 1e-6));
    // Holes stay where they were in the blank.
    expect(
      {
        for (final h in flat.holes)
          h.map((v) => v.x).reduce(math.min).toStringAsFixed(3),
      },
      {
        for (final h in plain.holes)
          h.map((v) => v.x).reduce(math.min).toStringAsFixed(3),
      },
    );
    // Flanges keep their numbers, wherever they are.
    expect(
      {for (final b in flat.bends) b.path.join('.')},
      {'', '0', '1', '2', '3'},
    );
    expect(p.outlineAt(const [0]), hasLength(4));
    expect(p.frameAt(const [0]).origin.z, greaterThan(10));
    expect(p.frameAt(const []).z.z, closeTo(1, 1e-9));
    final up = p.frameAt(const [], near: const CadPolylineVertex(30, 8));
    expect(up.z.z, closeTo(0, 1e-9));
    // The hole's middle, on the part that stands.
    final m = up.at(30, 8);
    expect(m.x, closeTo(30, 1e-6));
    expect(m.y, closeTo(20 + _ba / 2 - 5, 1e-6));
    expect(m.z, closeTo(5 + 12 - _ba / 2, 1e-6));
    expect(p.foldedAt(const [], 0), hasLength(4));
    expect(p.foldedAt(const [], 1), isEmpty);
    // Edges on both sides of the bend are parts of the same one.
    final side = p.edges().where((e) => e.path.isEmpty && e.edge == 1);
    expect(side, hasLength(2));
    expect(side.map((e) => e.from), contains(closeTo(20 + _ba / 2, 1e-6)));
    expect(p.corners, isEmpty);
  });

  test('takes a stamp or louvre along', () {
    const louvre = SheetLouvre(
      x: 50,
      y: 15,
      length: 30,
      width: 14,
      depth: 4,
      angle: math.pi / 3,
      radius: 1,
      cornerRadius: 5,
    );
    final past = [fold.copyWith(distance: 35)];
    final mesh = _plate(folds: past, forms: const [louvre]).mesh();
    expect(mesh.isClosed, isTrue);
    expect(mesh.volume, isNot(closeTo(_plate(folds: past).mesh().volume, 1)));
    expect(
      _plate(folds: const [fold], forms: const [louvre]).mesh,
      _fails('A stamp, louvre or bead is in the way'),
    );
  });

  test('at an angle, in a row, and on flanges', () {
    _check(_plate(folds: [fold.copyWith(distance: 30, rotation: 0.2)]));
    _check(
      _plate(folds: [fold.copyWith(distance: 30, rotation: -0.2, down: true)]),
    );
    // A channel from two sides, and steps from one, in either order.
    _check(_plate(folds: const [fold, SheetFold(edge: 2, distance: 20)]));
    const further = SheetFold(edge: 0, distance: 40, down: true);
    final a = _plate(folds: const [fold, further]);
    final b = _plate(folds: const [further, fold]);
    _check(a);
    _check(b);
    expect(_size(a.mesh()).$3, closeTo(_size(b.mesh()).$3, 1e-9));
    // On a flange the part with its own bend stays.
    SheetMetalPart wall(SheetFold fold) => _plate(
      flanges: [
        SheetFlange(edge: 0, length: 40, cornerRadius: 4, folds: [fold]),
      ],
    );
    _check(wall(const SheetFold(edge: 2, distance: 15, angle: 1)));
    expect(
      wall(const SheetFold(edge: 1, distance: 15)).flatPattern,
      _fails('hangs from'),
    );
    // Measured from the side, either way round.
    for (final turn in [_quarter, -_quarter]) {
      final p = wall(SheetFold(edge: 1, distance: 15, rotation: turn));
      _check(p);
      final (_, _, height) = _size(p.mesh());
      expect(height, lessThan(30), reason: 'the end is turned, not the plate');
    }
    // Across a corner, measured from the side.
    _check(
      wall(const SheetFold(edge: 1, distance: 4, rotation: 0.6, angle: 0.5)),
    );
    _check(
      _plate(
        flanges: const [
          SheetFlange(
            edge: 0,
            length: 30,
            jog: 10,
            folds: [SheetFold(edge: 2, distance: 12)],
          ),
        ],
      ),
    );
    final jogged = _plate(folds: const [fold], holes: [circleLoop(50, 6, 2)])
        .addJog(
          const SheetFlange(
            edge: 0,
            length: 8,
            jog: 9,
            position: FlangePosition.materialInside,
            measure: FlangeLength.tangent,
          ),
        );
    expect(jogged.mesh().isClosed, isTrue);
  });

  test('refuses what it can\'t bend', () {
    void fails(SheetMetalPart p, String why) =>
        expect(p.flatPattern, _fails(why));
    fails(_plate(folds: const [SheetFold(edge: 0, distance: 90)]), 'not on');
    fails(_plate(folds: const [SheetFold(edge: 0, distance: 1)]), 'not on');
    fails(_plate(folds: const [SheetFold(edge: 7, distance: 9)]), 'straight');
    fails(
      _plate(folds: const [SheetFold(edge: 0, distance: double.nan)]),
      'place',
    );
    fails(_plate(folds: [fold.copyWith(angle: 4)]), '180');
    fails(_plate(folds: const [fold], holes: [circleLoop(9, 20, 3)]), 'hole');
    fails(
      _plate(
        folds: const [fold],
        flanges: const [SheetFlange(edge: 1, length: 9)],
      ),
      'across',
    );
    fails(
      _plate(
        folds: const [fold],
        flanges: const [SheetFlange(edge: 9, length: 9)],
      ),
      'no free edge',
    );
    fails(
      _plate(folds: const [fold, SheetFold(edge: 1, distance: 50)]),
      'cross',
    );
    fails(_plate(outline: circleLoop(0, 0, 30), folds: const [fold]), 'edge');
    Loop loop(List<(double, double, double)> l) => [
      for (final (x, y, b) in l) CadPolylineVertex(x, y, bulge: b),
    ];
    fails(
      _plate(
        outline: loop(const [(0, 0, 0), (100, 0, 1), (100, 60, 0), (0, 60, 0)]),
        folds: const [fold],
      ),
      'straight edges',
    );
    fails(
      _plate(
        outline: loop(const [
          (0, 0, 0),
          (100, 0, 0),
          (100, 21, 0),
          (90, 60, 0),
          (0, 60, 0),
        ]),
        folds: const [fold],
      ),
      'corner',
    );
    fails(
      _plate(
        outline: loop(const [
          (0, 60, 0),
          (0, 0, 0),
          (30, 0, 0),
          (30, 40, 0),
          (70, 40, 0),
          (70, 0, 0),
          (100, 0, 0),
          (100, 60, 0),
        ]),
        folds: const [SheetFold(edge: 1, distance: 20)],
      ),
      'twice',
    );
  });

  test('is saved, and follows the sketch', () {
    final p = _plate(
      folds: [
        fold.copyWith(rotation: 0.1, radius: 4, allowance: 7, unbent: true),
      ],
      flanges: const [
        SheetFlange(
          edge: 2,
          length: 30,
          folds: [SheetFold(edge: 2, distance: 12)],
        ),
      ],
    );
    final back = SheetMetalPart.fromJson(jsonDecode(jsonEncode(p.toJson())));
    expect(jsonEncode(back.toJson()), jsonEncode(p.toJson()));
    expect(_plate().toJson(), isNot(contains('folds')));
    final drawn = p.withSketch(p.sketchAt(const []));
    expect(drawn.folds.single.edge, 0);
    expect(_plate().addFold(fold).folds, [fold]);
    expect(
      _plate(flanges: const [SheetFlange(edge: 0, length: 30)])
          .addFold(const SheetFold(edge: 2, distance: 12), parent: const [0])
          .flangeAt(const [0])
          .folds,
      hasLength(1),
    );
  });
}
