import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

Matcher near(double v) => closeTo(v, 1e-9);

CadDrawing _drawing(
  List<CadEntity> content, {
  Map<String, List<CadEntity>> nested = const {},
}) => CadDrawing(
  blocks: {
    'B': CadBlock('B', basePoint: const CadVec3(1, 2), entities: content),
    for (final MapEntry(:key, :value) in nested.entries)
      key: CadBlock(key, entities: value),
  },
);

const _stretched = CadInsert(
  p0,
  block: 'B',
  position: CadVec3(10, 20),
  scale: CadVec3(3, 1, 1),
  rotation: 0.4,
);

/// Everything [es] draws, as line segments (x0, y0, x1, y1).
List<(double, double, double, double)> _drawn(
  CadDrawing d,
  List<CadEntity> es,
) {
  final out = <(double, double, double, double)>[];
  void ring(List<double> p, bool closed) {
    final n = p.length ~/ 2;
    for (var i = 0; i < (closed ? n : n - 1); i++) {
      final j = (i + 1) % n;
      out.add((p[i * 2], p[i * 2 + 1], p[j * 2], p[j * 2 + 1]));
    }
  }

  void add(CadPrimitive p) {
    switch (p) {
      case CadStroke():
        ring(p.points, p.closed);
      case CadSegments():
        for (var i = 0; i + 3 < p.points.length; i += 4) {
          ring(p.points.sublist(i, i + 4), false);
        }
      case CadFill():
        for (final r in p.rings) {
          ring(r, true);
        }
      case CadRaster():
        ring(p.outline, true);
      case CadClipGroup():
        p.children.forEach(add);
      case CadTextRun():
        break;
    }
  }

  final list = CadDisplayListBuilder(
    CadDrawing(blocks: d.blocks, modelSpace: es),
  ).buildModel();
  list.primitives.forEach(add);
  return out;
}

/// The furthest any part of [a] is from [b].
double _stray(
  List<(double, double, double, double)> a,
  List<(double, double, double, double)> b,
) {
  var worst = 0.0;
  for (final (ax, ay, bx, by) in a) {
    for (final t in [0.0, 0.5, 1.0]) {
      final x = ax + (bx - ax) * t, y = ay + (by - ay) * t;
      var best = double.infinity;
      for (final (x0, y0, x1, y1) in b) {
        final dx = x1 - x0, dy = y1 - y0, l = dx * dx + dy * dy;
        final u = l == 0
            ? 0.0
            : (((x - x0) * dx + (y - y0) * dy) / l).clamp(0.0, 1.0);
        final ex = x0 + dx * u - x, ey = y0 + dy * u - y;
        best = math.min(best, math.sqrt(ex * ex + ey * ey));
      }
      worst = math.max(worst, best);
    }
  }
  return worst;
}

/// The parts of [d]'s edges that no other of its fills covers, as points
/// of no length.
List<(double, double, double, double)> _visible(
  CadDrawing d,
  List<CadEntity> es,
) {
  final rings = [
    for (final p in CadDisplayListBuilder(
      CadDrawing(blocks: d.blocks, modelSpace: es),
    ).buildModel().primitives.whereType<CadFill>())
      p.rings.single,
  ];
  bool covers(List<double> r, double x, double y) {
    var inside = false;
    final n = r.length ~/ 2;
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final x0 = r[i * 2], y0 = r[i * 2 + 1];
      final x1 = r[j * 2], y1 = r[j * 2 + 1];
      if ((y0 > y) != (y1 > y) && x < x0 + (y - y0) / (y1 - y0) * (x1 - x0)) {
        inside = !inside;
      }
    }
    return inside;
  }

  return [
    for (final (x0, y0, x1, y1) in _drawn(d, es))
      for (var i = 0; i <= 200; i++)
        if ((x0 + (x1 - x0) * i / 200, y0 + (y1 - y0) * i / 200)
            case (final x, final y)
            when [
              // Just beside it on every side, or it is part of the outline.
              (x + 1e-4, y + 1e-4),
              (x - 1e-4, y + 1e-4),
              (x + 1e-4, y - 1e-4),
              (x - 1e-4, y - 1e-4),
            ].any((q) => !rings.any((r) => covers(r, q.$1, q.$2))))
          (x, y, x, y),
  ];
}

/// Explodes [ins] and checks that the drawing looks the same after. With
/// [outline] edges that another fill covers may differ.
List<CadEntity> _explode(
  CadInsert ins,
  CadDrawing d, {
  double off = 0.03,
  bool outline = false,
}) {
  final out = explodeEntity(ins, d)!;
  final before = _drawn(d, [ins]), after = _drawn(d, out);
  expect(before, isNotEmpty);
  final seen = outline ? _visible : _drawn;
  expect(_stray(seen(d, out), before), lessThan(off));
  expect(_stray(seen(d, [ins]), after), lessThan(off));
  return out;
}

void main() {
  const bulged = [
    CadPolylineVertex(0, 0, bulge: 0.6),
    CadPolylineVertex(4, 0),
    CadPolylineVertex(4, 3, bulge: -1.4),
    CadPolylineVertex(0, 3),
  ];
  const straight = [
    CadPolylineVertex(0, 0),
    CadPolylineVertex(4, 0),
    CadPolylineVertex(4, 3),
  ];
  const hatch = CadHatch(
    p0,
    loops: [bulged],
    pattern: 'P',
    patternLines: [
      CadHatchLine(
        angle: 0.5,
        base: CadVec3(0.2, 0.1),
        offset: CadVec3(-0.3, 0.6),
      ),
    ],
  );
  const contents = <String, List<CadEntity>>{
    'circle': [CadCircle(p0, center: CadVec3(2, 1), radius: 2)],
    'arc': [
      CadArc(
        p0,
        center: CadVec3(2, 1),
        radius: 2,
        startAngle: 5,
        endAngle: 1.2,
      ),
    ],
    'arc facing down': [
      CadArc(
        p0,
        center: CadVec3(2, 1),
        radius: 2,
        startAngle: 5,
        endAngle: 1.2,
        normal: CadVec3(0, 0, -1),
      ),
    ],
    'tilted arc': [
      CadArc(
        p0,
        center: CadVec3(2, 1),
        radius: 2,
        startAngle: 5,
        endAngle: 1.2,
        normal: CadVec3(0.6, 0, 0.8),
      ),
    ],
    'ellipse': [
      CadEllipse(
        p0,
        center: CadVec3(1, 1),
        majorAxis: CadVec3(2, 1),
        ratio: 0.4,
      ),
    ],
    'elliptical arc': [
      CadEllipse(
        p0,
        center: CadVec3(1, 1),
        majorAxis: CadVec3(2, 1),
        ratio: 0.4,
        startParam: 1,
        endParam: 2.5,
      ),
    ],
    'polyline': [CadPolyline(p0, vertices: straight)],
    'polyline with arcs': [CadPolyline(p0, vertices: bulged, closed: true)],
    'open polyline with arcs': [CadPolyline(p0, vertices: bulged)],
    'tilted polyline': [
      CadPolyline(
        p0,
        vertices: straight,
        elevation: 1,
        normal: CadVec3(0, 0.6, 0.8),
      ),
    ],
    'points and lines': [
      CadLine(p0, start: CadVec3(0, 0), end: CadVec3(3, 1)),
      CadFace(
        p0,
        corners: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(1, 1), CadVec3(0, 1)],
      ),
      CadSpline(
        p0,
        degree: 3,
        fitPoints: [CadVec3(0, 0), CadVec3(1, 2), CadVec3(3, 1)],
      ),
    ],
    'solid': [
      CadSolid(
        p0,
        corners: [CadVec3(0, 0), CadVec3(2, 0), CadVec3(0, 1), CadVec3(2, 1)],
      ),
    ],
    'hatch': [hatch],
  };
  const inserts = {
    'stretched': _stretched,
    'mirrored': CadInsert(
      p0,
      block: 'B',
      position: CadVec3(-5, 3),
      scale: CadVec3(-0.5, 2, 1),
      rotation: 2,
    ),
    'facing down': CadInsert(
      p0,
      block: 'B',
      position: CadVec3(1, 1),
      scale: CadVec3(1, 2.5, 1),
      rotation: 1,
      normal: CadVec3(0, 0, -1),
    ),
    'arrayed': CadInsert(
      p0,
      block: 'B',
      position: CadVec3.zero,
      scale: CadVec3(2, 1, 1),
      columns: 2,
      rows: 2,
      columnSpacing: 20,
      rowSpacing: 12,
    ),
  };
  for (final i in inserts.entries) {
    group('exploding a ${i.key} block looks the same:', () {
      for (final c in contents.entries) {
        test(c.key, () => _explode(i.value, _drawing(c.value)));
      }
      test('nested blocks', () {
        for (final nested in const [
          CadInsert(p0, block: 'N', position: CadVec3(3, 1)),
          // Turned a quarter, mirrored and arrayed: still an insert.
          CadInsert(
            p0,
            block: 'N',
            position: CadVec3(3, 1),
            scale: CadVec3(1, -2, 1),
            rotation: math.pi / 2,
            columns: 2,
            rows: 3,
            columnSpacing: 7,
            rowSpacing: 9,
          ),
        ]) {
          final out = _explode(
            i.value,
            _drawing([nested], nested: {'N': contents['arc']!}),
          );
          expect(out, everyElement(isA<CadInsert>()));
        }
        // Turned any other way it is sheared, which only its content can be.
        final out = _explode(
          i.value,
          _drawing(
            const [
              CadInsert(p0, block: 'N', position: CadVec3(3, 1), rotation: 0.5),
            ],
            nested: {
              'N': [...contents['arc']!, hatch],
            },
          ),
        );
        expect(out.whereType<CadInsert>(), isEmpty);
      });
    });
  }

  test('a stretched circle is an exact ellipse', () {
    final e =
        _explode(
              const CadInsert(
                CadEntityProps(layer: 'L'),
                block: 'B',
                position: CadVec3.zero,
                scale: CadVec3(1, 3, 1),
              ),
              _drawing(const [
                CadCircle(p0, center: CadVec3(1, 2, 7), radius: 2),
              ]),
            ).single
            as CadEllipse;
    expect(e.props.layer, 'L');
    expect(e.center, const CadVec3(0, 0, 7));
    expect(e.majorAxis.x, near(0));
    expect(e.majorAxis.y.abs(), near(6));
    expect(e.ratio, near(1 / 3));
    expect(e.normal.isUnitZ, isTrue);
    expect((e.startParam, e.endParam), (0, 2 * math.pi));
  });

  test('hatch dashes stretch along their line', () {
    final h =
        explodeEntity(
              const CadInsert(
                p0,
                block: 'B',
                position: CadVec3(3, 2),
                scale: CadVec3(3, 1, 1),
              ),
              _drawing(const [
                CadHatch(
                  p0,
                  loops: [straight],
                  patternLines: [
                    CadHatchLine(
                      angle: 0,
                      base: CadVec3(1, 1),
                      offset: CadVec3(0.5, 1),
                      dashes: [1, -0.5],
                    ),
                    CadHatchLine(
                      angle: math.pi / 2,
                      base: CadVec3.zero,
                      offset: CadVec3(1, 0),
                      dashes: [1, -0.5],
                    ),
                  ],
                ),
              ]),
            )!.single
            as CadHatch;
    final [along, across] = h.patternLines;
    expect(along.base, const CadVec3(3, 1));
    expect(along.offset, const CadVec3(1.5, 1));
    expect(along.dashes, [3, -1.5]);
    expect(across.offset.x, near(3));
    expect(across.dashes, [near(1), near(-0.5)]);
  });

  test('a scale of zero flattens without breaking', () {
    final out = explodeEntity(
      const CadInsert(
        p0,
        block: 'B',
        position: CadVec3.zero,
        scale: CadVec3(0, 1, 1),
      ),
      _drawing(const [
        CadCircle(p0, center: CadVec3(1, 2), radius: 2),
        CadPolyline(p0, vertices: straight, constantWidth: 1),
        CadText(p0, text: 'T', position: CadVec3.zero, height: 1),
      ]),
    )!;
    final e = out[0] as CadEllipse;
    expect(e.ratio, near(0));
    expect(e.majorAxis.length, near(2));
    expect((out[1] as CadPolyline).vertices.first.startWidth.isFinite, isTrue);
    expect((out[2] as CadText).rotation.isFinite, isTrue);
    // A point: no size at all.
    final dot =
        explodeEntity(
              const CadInsert(
                p0,
                block: 'B',
                position: CadVec3.zero,
                scale: CadVec3(0, 1, 1),
              ),
              _drawing(const [
                CadEllipse(
                  p0,
                  center: CadVec3.zero,
                  majorAxis: CadVec3(1, 0),
                  ratio: 0,
                ),
              ]),
            )!.single
            as CadEllipse;
    expect(dot.ratio, 1);
  });

  test('polyline widths stretch across the segment', () {
    const d = [
      CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(4, 0, startWidth: 1, endWidth: 2),
          CadPolylineVertex(4, 3),
        ],
        constantWidth: 0.5,
      ),
    ];
    const ins = CadInsert(
      p0,
      block: 'B',
      position: CadVec3.zero,
      scale: CadVec3(3, 1, 1),
    );
    final pl = _explode(ins, _drawing(d), outline: true).single as CadPolyline;
    expect(pl.vertices[0].startWidth, near(0.5));
    expect(pl.vertices[1].startWidth, near(3));
    expect(pl.vertices[1].endWidth, near(6));
    // Wide arcs stay one wide polyline. Its pieces are cut square and the
    // arc's edges are smooth, so corners stray by about the width.
    final ring =
        _explode(
              ins,
              _drawing(const [
                CadPolyline(
                  p0,
                  // No corner so sharp that stretching decides whether
                  // it is cut straight.
                  vertices: [
                    CadPolylineVertex(0, 0, bulge: 0.6),
                    CadPolylineVertex(4, 0),
                    CadPolylineVertex(4, 3, bulge: 1.4),
                    CadPolylineVertex(0, 3),
                  ],
                  closed: true,
                  constantWidth: 0.2,
                ),
              ]),
              off: 0.21,
              outline: true,
            ).single
            as CadPolyline;
    expect(ring.closed, isTrue);
    expect(ring.vertices.length, greaterThan(20));
  });

  group('text', () {
    CadText explode(CadText t, CadVec3 scale) =>
        explodeEntity(
              CadInsert(
                p0,
                block: 'B',
                position: const CadVec3(1, 2),
                scale: scale,
              ),
              _drawing([t]),
            )!.single
            as CadText;

    test('stretches along or across its direction', () {
      const flat = CadText(
        p0,
        text: 'T',
        position: CadVec3.zero,
        height: 2,
        widthFactor: 0.8,
      );
      final wide = explode(flat, const CadVec3(3, 1, 1));
      expect(wide.height, near(2));
      expect(wide.widthFactor, near(2.4));
      expect(wide.oblique, near(0));
      final upright = explode(
        copyText(flat, rotation: math.pi / 2),
        const CadVec3(3, 1, 1),
      );
      expect(upright.height, near(6));
      expect(upright.widthFactor, near(0.8 / 3));
    });

    test('MTEXT takes the average scale', () {
      final t =
          explodeEntity(
                _stretched,
                _drawing(const [
                  CadMText(
                    p0,
                    text: 'T',
                    position: CadVec3(1, 2),
                    height: 2,
                    width: 10,
                  ),
                ]),
              )!.single
              as CadMText;
      expect(t.position, _stretched.position);
      expect(t.height, near(2 * math.sqrt(3)));
      expect(t.width, near(10 * math.sqrt(3)));
    });

    test('at an angle leans, and mirrored leans the other way', () {
      const slanted = CadText(
        p0,
        text: 'T',
        position: CadVec3.zero,
        height: 1,
        rotation: math.pi / 4,
      );
      final t = explode(slanted, const CadVec3(3, 1, 1));
      expect(t.rotation, near(math.atan2(1, 3)));
      // Up was (-1, 1), so is now (-3, 1): 4/5 back along (3, 1).
      expect(math.tan(t.oblique), near(-8 / 6));
      expect(t.height, near(6 / math.sqrt(20)));
      final m = explode(slanted, const CadVec3(3, -1, 1));
      expect(m.oblique, near(-t.oblique));
      expect(m.height, near(t.height));
    });
  });

  test('sheared nested content inherits, and keeps attributes', () {
    const nested = CadInsert(
      CadEntityProps(color: CadColor.byBlock),
      block: 'N',
      position: CadVec3.zero,
      rotation: 0.5,
      attributes: [CadText(p0, text: 'A', position: CadVec3.zero, height: 1)],
    );
    final out = explodeEntity(
      const CadInsert(
        CadEntityProps(layer: 'L', color: CadIndexColor(3)),
        block: 'B',
        position: CadVec3.zero,
        scale: CadVec3(2, 1, 1),
      ),
      _drawing(
        const [nested],
        nested: {
          'N': const [
            CadLine(
              CadEntityProps(color: CadColor.byBlock),
              start: CadVec3.zero,
              end: CadVec3(1, 0),
            ),
          ],
        },
      ),
    )!;
    expect(out, [isA<CadLine>(), isA<CadText>()]);
    expect(out.first.props.color, const CadIndexColor(3));
    expect(out.map((e) => e.props.layer), ['L', 'L']);
  });

  test('a sheared reference with nothing to place is kept', () {
    for (final name in ['MISSING', 'B']) {
      final out = explodeEntity(
        _stretched,
        _drawing([
          CadInsert(p0, block: name, position: CadVec3.zero, rotation: 0.5),
        ]),
      )!;
      expect((out.single as CadInsert).block, name);
    }
  });
}
