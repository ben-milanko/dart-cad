import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_graphics/src/shade.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

/// Corners of a box, and its six sides.
List<CadVec3> _corners(CadVec3 a, CadVec3 b) => [
  for (var i = 0; i < 8; i++)
    CadVec3(
      i & 1 == 0 ? a.x : b.x,
      i & 2 == 0 ? a.y : b.y,
      i & 4 == 0 ? a.z : b.z,
    ),
];
const _sides = [
  [0, 1, 3, 2],
  [4, 5, 7, 6],
  [0, 1, 5, 4],
  [2, 3, 7, 6],
  [0, 2, 6, 4],
  [1, 3, 7, 5],
];

/// A box as the block of a solid: its twelve edges and its skin.
CadBlock _box(
  CadVec3 a,
  CadVec3 b, {
  String name = 'BOX',
  CadEntityProps props = _p,
}) {
  final c = _corners(a, b);
  return CadBlock(
    name,
    entities: [
      for (var i = 0; i < 8; i++)
        for (final bit in [1, 2, 4])
          if (i & bit == 0) CadLine(props, start: c[i], end: c[i | bit]),
    ],
    readSurfaces: () => [CadSurface(props, points: c, faces: _sides)],
  );
}

CadInsert _insert(
  String block, {
  CadVec3 at = CadVec3.zero,
  CadEntityProps props = const CadEntityProps(color: CadTrueColor(0xC0C0C0)),
  List<CadVec3> clip = const [],
}) => CadInsert(props, block: block, position: at, clip: clip);

/// What a 100 x 100 viewport round (50, 50) shows, at half size.
List<CadPrimitive> _view(
  List<CadEntity> model,
  List<CadBlock> blocks, {
  CadViewStyle style = CadViewStyle.shaded,
  CadVec3 direction = CadVec3.unitZ,
  CadVec3 center = CadVec3.zero,
  double twist = 0,
  double height = 200,
  List<String> frozen = const [],
  List<CadLayer> layers = const [],
}) {
  final view = CadViewport(
    _p,
    center: const CadVec3(50, 50),
    width: 100,
    height: 100,
    viewCenter: center,
    viewHeight: height,
    viewDirection: direction,
    twist: twist,
    frozenLayers: frozen,
    style: style,
  );
  const layout = CadLayout('L', block: 'L');
  final d = CadDrawing(
    modelSpace: model,
    layers: {for (final l in layers) l.name: l},
    layouts: [layout],
    blocks: {
      for (final b in blocks) b.name: b,
      'L': CadBlock('L', entities: [view, view]),
    },
  );
  return CadDisplayListBuilder(d)
          .buildLayout(layout)
          .primitives
          .whereType<CadClipGroup>()
          .firstOrNull
          ?.children ??
      const [];
}

/// The colour on top at (x, y).
int? _at(List<CadPrimitive> prims, double x, double y) {
  int? color;
  for (final f in prims.whereType<CadFill>()) {
    var inside = false;
    for (final r in f.rings) {
      for (var i = 0, j = r.length - 2; i < r.length; j = i, i += 2) {
        if ((r[i + 1] > y) != (r[j + 1] > y) &&
            x < (r[j] - r[i]) * (y - r[i + 1]) / (r[j + 1] - r[i + 1]) + r[i]) {
          inside = !inside;
        }
      }
    }
    if (inside) color = f.color;
  }
  return color;
}

/// Whether an edge through (x, y) is drawn after any face over it.
bool _edgeShows(List<CadPrimitive> prims, double x, double y) {
  var shows = false;
  for (final p in prims) {
    if (p is CadSegments) {
      final s = p.points;
      for (var i = 0; i < s.length; i += 4) {
        final a = (s[i] - x, s[i + 1] - y);
        final b = (s[i + 2] - x, s[i + 3] - y);
        final cross = a.$1 * b.$2 - a.$2 * b.$1;
        if (cross.abs() < 1e-6 && a.$1 * b.$1 + a.$2 * b.$2 <= 0) shows = true;
      }
    } else if (_at([p], x, y) != null) {
      shows = false;
    }
  }
  return shows;
}

int _grey(int full, double light) => (full * light).round() * 0x010101;

double _length(Float64List xy) {
  var sum = 0.0;
  for (var i = 0; i + 3 < xy.length; i += 4) {
    final dx = xy[i + 2] - xy[i], dy = xy[i + 3] - xy[i + 1];
    sum += math.sqrt(dx * dx + dy * dy);
  }
  return sum;
}

void main() {
  test('sides are lit from the upper left', () {
    double light(double x, double y, double z) {
      final l = math.sqrt(x * x + y * y + z * z);
      return faceBrightness(x / l, y / l, z / l);
    }

    expect(light(-1, 1, 1), greaterThan(light(0, 0, 1)));
    expect(light(0, 0, 1), greaterThan(light(1, 0, 1)));
    expect(light(1, 0, 1), greaterThan(light(1, -1, 1)));
    expect(light(1, -1, 0.01), greaterThanOrEqualTo(0.25));
  });

  group('a box', () {
    final box = _box(const CadVec3(-20, -20, -20), const CadVec3(20, 20, 20));

    test('seen from a corner shows three sides, each in its shade', () {
      final prims = _view(
        [_insert('BOX')],
        [box],
        direction: const CadVec3(-1, -1, 1),
      );
      final top = _at(prims, 50, 55), left = _at(prims, 45, 45);
      final right = _at(prims, 55, 45);
      expect({top, left, right}, hasLength(3));
      expect(top, greaterThan(left!));
      expect(left, greaterThan(right!));
      expect(_at(prims, 5, 5), isNull);
      expect(prims.whereType<CadSegments>(), isEmpty);
    });

    test('hides its far edges', () {
      for (final style in [CadViewStyle.shadedWithEdges, CadViewStyle.hidden]) {
        final prims = _view(
          [_insert('BOX')],
          [box],
          style: style,
          direction: const CadVec3(-1, -1, 1),
        );
        // The near corner is in the middle. An edge runs down from it, and
        // one up from the far corner behind it.
        expect(_edgeShows(prims, 50, 42), isTrue);
        expect(_edgeShows(prims, 50, 58), isFalse);
        if (style == CadViewStyle.hidden) {
          expect(_at(prims, 50, 55), backgroundColor);
        }
      }
    });

    test('lets through in X-ray, and has no colour in greys', () {
      List<CadPrimitive> prims(CadViewStyle style) => _view(
        [_insert('BOX')],
        [box],
        style: style,
        direction: const CadVec3(-1, -1, 1),
      );
      final faces = prims(CadViewStyle.xRay).whereType<CadFill>();
      expect(faces, isNotEmpty);
      expect(
        faces.map((f) => f.opacity),
        everyElement(inExclusiveRange(0, CadOpacity.opaque)),
      );
      final gray = _at(prims(CadViewStyle.shadesOfGray), 50, 55)!;
      expect(gray, (gray & 255) * 0x010101);
      expect(prims(CadViewStyle.realistic).whereType<CadSegments>(), isEmpty);
    });

    test('is seen through in a wireframe', () {
      final prims = _view(
        [_insert('BOX')],
        [box],
        style: CadViewStyle.wireframe,
      );
      expect(prims.whereType<CadFill>(), isEmpty);
      expect(prims.whereType<CadStroke>(), hasLength(12));
    });

    test('from above shows one side, below what is flat', () {
      const note = CadLine(_p, start: CadVec3(-50, 0), end: CadVec3(50, 0));
      final prims = _view(
        [note, _insert('BOX')],
        [box],
        style: CadViewStyle.shadedWithEdges,
      );
      expect(_at(prims, 50, 50), _grey(0xC0, faceBrightness(0, 0, 1)));
      expect(prims.last, isA<CadStroke>());
    });

    test('takes its colour from the reference or its layer', () {
      const red = CadLayer('R', color: CadIndexColor(1));
      final own = _box(
        const CadVec3(20, 20),
        const CadVec3(40, 40, 10),
        name: 'OWN',
        props: const CadEntityProps(layer: 'R'),
      );
      final prims = _view(
        [
          _insert('BOX', props: const CadEntityProps(layer: 'R')),
          _insert('OWN', at: const CadVec3(20, 20)),
          _insert('BOX', at: const CadVec3(-60, 0), props: _p),
        ],
        [box, own],
        layers: [red],
      );
      final lit = (0xFF * faceBrightness(0, 0, 1)).round() << 16;
      expect(_at(prims, 50, 50), lit);
      expect(_at(prims, 75, 75), lit);
      // The foreground has no shades of its own.
      expect(_at(prims, 20, 50), _grey(0xC0, faceBrightness(0, 0, 1)));
    });

    test('on a frozen layer', () {
      const ice = CadLayer('ICE', frozen: true);
      final model = [_insert('BOX', props: const CadEntityProps(layer: 'ICE'))];
      final prims = _view(
        model,
        [box],
        style: CadViewStyle.shadedWithEdges,
        layers: [ice],
      );
      expect(prims, isNotEmpty);
      expect([for (final p in prims) p.frozenBy], everyElement(['ICE']));
      expect(_view(model, [box], frozen: ['ice']), isEmpty);
      final inside = _box(
        const CadVec3(-20, -20, -20),
        const CadVec3(20, 20, 20),
        props: const CadEntityProps(layer: 'ICE'),
      );
      expect(_view([_insert('BOX')], [inside], frozen: ['ice']), isEmpty);
    });

    test('cut by its reference stays a wireframe', () {
      final prims = _view(
        [
          _insert(
            'BOX',
            clip: const [CadVec3(-5, -5), CadVec3(5, -5), CadVec3(5, 5)],
          ),
          _insert('BOX', at: const CadVec3(50, 0)),
        ],
        [box],
      );
      expect(prims.whereType<CadClipGroup>(), hasLength(1));
      expect(_at(prims, 50, 50), isNull);
      expect(_at(prims, 75, 50), isNotNull);
    });
  });

  group('a part made of faces', () {
    const corner = CadVec3(1, -1, 1);
    final c = _corners(CadVec3.zero, const CadVec3(40, 30, 20));
    // Some with a third corner twice, as triangles are kept.
    final faces = [
      for (final s in _sides)
        for (final t in [
          [s[0], s[1], s[2]],
          [s[0], s[2], s[3]],
        ])
          CadFace(
            _p,
            corners: [c[t[0]], c[t[1]], c[t[2]], c[t[2]]],
            hiddenEdges: 15,
          ),
    ];
    final edges = _box(CadVec3.zero, const CadVec3(40, 30, 20)).entities;
    final block = CadBlock('FACES', entities: [...faces, ...edges]);

    test('is covered and shaded like a solid', () {
      for (final style in [
        CadViewStyle.shaded,
        CadViewStyle.shadedWithEdges,
        CadViewStyle.hidden,
      ]) {
        final ours = _view(
          [_insert('FACES')],
          [block],
          style: style,
          direction: corner,
        );
        final solid = _view(
          [_insert('BOX')],
          [_box(CadVec3.zero, const CadVec3(40, 30, 20))],
          style: style,
          direction: corner,
        );
        expect(ours.whereType<CadFill>(), isNotEmpty);
        for (var x = 0.5; x < 100; x += 3) {
          for (var y = 0.5; y < 100; y += 3) {
            expect(_at(ours, x, y), _at(solid, x, y), reason: '$style $x $y');
          }
        }
        double drawn(List<CadPrimitive> prims) {
          var length = 0.0;
          for (final p in prims.whereType<CadSegments>()) {
            final s = p.points;
            for (var i = 0; i + 3 < s.length; i += 4) {
              length += math.sqrt(
                math.pow(s[i + 2] - s[i], 2) + math.pow(s[i + 3] - s[i + 1], 2),
              );
            }
          }
          return length;
        }

        expect(drawn(solid) > 0, style.hasEdges);
        expect(drawn(ours), closeTo(drawn(solid), 1e-3), reason: '$style');
      }
    });

    test('is seen through in a wireframe', () {
      final prims = _view(
        [_insert('FACES')],
        [block],
        style: CadViewStyle.wireframe,
        direction: corner,
      );
      expect(prims.whereType<CadFill>(), isEmpty);
      expect(prims, hasLength(12));
    });

    test('loose in the model covers what is behind it, with its edges', () {
      const top = CadFace(
        CadEntityProps(color: CadTrueColor(0x808080)),
        corners: [
          CadVec3(-20, -20, 9),
          CadVec3(20, -20, 9),
          CadVec3(20, 20, 9),
          CadVec3(-20, 20, 9),
        ],
      );
      final prims = _view(
        [top, _insert('FACES')],
        [block],
        style: CadViewStyle.shadedWithEdges,
      );
      expect(prims.whereType<CadSegments>(), isNotEmpty);
      // The box is higher, so it is what shows where both are.
      expect(_at(prims, 55, 55), isNot(_at(prims, 45, 45)));
      expect(_at(prims, 45, 45), isNotNull);
    });
  });

  test('closed outlines keep their last side', () {
    final block = CadBlock(
      'RING',
      entities: const [
        CadPolyline(
          _p,
          closed: true,
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(20, 0),
            CadPolylineVertex(20, 20),
            CadPolylineVertex(0, 20),
          ],
        ),
      ],
      readSurfaces: () => const [
        CadSurface(
          _p,
          points: [CadVec3.zero, CadVec3(20, 0), CadVec3(20, 20)],
          faces: [
            [0, 1, 2],
            [0, 1], // no face
            [0, 1, 1], // nor this
          ],
        ),
      ],
    );
    final prims = _view(
      [_insert('RING')],
      [block],
      style: CadViewStyle.shadedWithEdges,
    );
    expect(prims.whereType<CadFill>().single.rings, hasLength(1));
    final edges = prims.whereType<CadSegments>();
    expect(edges.fold(0.0, (s, e) => s + _length(e.points)), closeTo(40, 1e-9));
  });

  test('a solid that turns out to have no faces shows its edges', () {
    final block = CadBlock(
      'BAD',
      entities: const [CadLine(_p, start: CadVec3.zero, end: CadVec3(20, 0))],
      readSurfaces: () => const [],
    );
    for (final (style, count) in [
      (CadViewStyle.shaded, 0),
      (CadViewStyle.hidden, 1),
    ]) {
      expect(_view([_insert('BAD')], [block], style: style), hasLength(count));
    }
  });

  test('the nearest of many crossing boxes is on top everywhere', () {
    final random = math.Random(7);
    double r(double max) => (random.nextDouble() * 2 - 1) * max;
    final shader = CadShader(CadViewStyle.shaded);
    final faces = <(CadVec3 normal, List<CadVec3> points, int color)>[];
    for (var k = 0; k < 25; k++) {
      final turn =
          CadMatrix.translation(r(30), r(30), r(30)) *
          CadMatrix.ocs(CadVec3(r(1), r(1), r(1)).normalized()) *
          CadMatrix.rotationZ(r(3));
      final half = CadVec3(5 + r(4), 15 + r(14), 5 + r(4));
      final points = [for (final c in _corners(half * -1, half)) turn.map(c)];
      final color = random.nextInt(0x1000000);
      shader.addSurface('0', color, points, _sides);
      for (final s in _sides) {
        final p = [for (final i in s) points[i]];
        var n = (p[1] - p[0]).cross(p[2] - p[1]).normalized();
        if (n.z < 0) n = n * -1;
        final light = faceBrightness(n.x, n.y, n.z);
        int part(int shift) => (((color >> shift) & 0xFF) * light).round();
        faces.add((n, p, part(16) << 16 | part(8) << 8 | part(0)));
      }
    }
    final prims = shader.build();
    var seen = 0;
    for (var i = 0; i < 2000; i++) {
      final x = r(50), y = r(50);
      int? color;
      var top = double.negativeInfinity, next = top;
      for (final (n, p, c) in faces) {
        final one = CadFill('0', c, [
          Float64List.fromList([
            for (final v in p) ...[v.x, v.y],
          ]),
        ]);
        if (_at([one], x, y) == null) continue;
        final z = (n.dot(p[0]) - n.x * x - n.y * y) / n.z;
        if (z > top) {
          next = top;
          top = z;
          color = c;
        } else if (z > next) {
          next = z;
        }
      }
      if (top - next < 1e-3) continue; // right where two cross
      if (color != null) seen++;
      expect(_at(prims, x, y), color, reason: '($x, $y)');
    }
    expect(seen, greaterThan(500));
  });

  group('what a view can not show', () {
    final far = [
      for (var i = 0; i < 10; i++)
        CadLine(
          _p,
          start: CadVec3(i * 1000, 0),
          end: CadVec3(i * 1000 + 10, 10),
        ),
    ];

    test('is left out', () {
      expect(_view(far, []), hasLength(1));
      expect(_view(far, [], center: const CadVec3(3000, 0)), hasLength(1));
      expect(_view(far, [], center: const CadVec3(-3000, 0)), isEmpty);
      expect(_view(far, [], direction: const CadVec3(0, -1, 0)), hasLength(1));
    });

    test('is worked out for views that are turned, too', () {
      // Turned a quarter, model X runs up the sheet.
      final prims = _view(
        far,
        [],
        twist: math.pi / 2,
        center: const CadVec3(0, 3000),
      );
      final line = prims.single as CadStroke;
      expect(line.points[0], closeTo(50, 1e-6));
      expect(line.points[1], closeTo(50, 1e-6));
      expect(line.points[2], closeTo(45, 1e-6));
    });
  });
}
