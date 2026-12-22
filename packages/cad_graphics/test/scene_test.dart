import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
const _red = CadEntityProps(color: CadIndexColor(1));
const _x = CadVec3(1, 0), _unit = CadVec3(1, 1, 1);

CadLine _line(CadVec3 a, CadVec3 b, [CadEntityProps p = _p]) =>
    CadLine(p, start: a, end: b);

/// A square of side [s] at [z], with its faces to be read.
CadBlock _plate(String name, double s, double z, {CadColor? color}) => CadBlock(
  name,
  entities: [
    CadPolyline(
      const CadEntityProps(color: CadColor.byBlock),
      is3d: true,
      closed: true,
      vertices: [
        CadPolylineVertex(0, 0, z: z),
        CadPolylineVertex(s, 0, z: z),
        CadPolylineVertex(s, s, z: z),
        CadPolylineVertex(0, s, z: z),
      ],
    ),
  ],
  readSurfaces: () => [
    CadSurface(
      CadEntityProps(color: color ?? CadColor.byBlock),
      points: [
        CadVec3(0, 0, z),
        CadVec3(s, 0, z),
        CadVec3(s, s, z),
        CadVec3(0, s, z),
      ],
      faces: const [
        [0, 1, 2, 3],
        [0, 9, 2], // damaged
        [0, 0, 1], // nothing to it
      ],
    ),
  ],
);

/// From above, [scale] pixels a unit, with (0, 0) at the bottom left of a
/// picture 100 high.
CadMatrix _above(CadScene s, [double scale = 1]) =>
    CadMatrix(scale, 0, 0, 0, 0, -scale, 0, 100, 0, 0, scale, 0) *
    CadMatrix.translation(s.origin.x, s.origin.y, s.origin.z);

int _rgb(CadSceneImage i, int x, int y) {
  final at = (y * i.width + x) * 4, p = i.pixels;
  return p[at + 3] == 0 ? -1 : p[at] << 16 | p[at + 1] << 8 | p[at + 2];
}

void main() {
  test('a list for space keeps heights and faces, the plan one does not', () {
    final d = CadDrawing(
      modelSpace: [
        _line(const CadVec3(0, 0, 5), const CadVec3(0, 0, 9)),
        const CadFace(
          _p,
          corners: [
            CadVec3.zero,
            CadVec3(1, 0, 2),
            CadVec3(1, 1, 2),
            CadVec3(0, 1),
          ],
        ),
      ],
    );
    final plan = CadDisplayListBuilder(d).buildModel();
    expect(plan.primitives.any((p) => p.spatial != null), isFalse);
    expect(plan.primitives.whereType<CadSkin>(), isEmpty);
    final s = CadScene.of(d);
    expect(s.lines.sublist(0, 6), [0, 0, 0, 0, 0, 4]);
    expect(s.origin, const CadVec3(0, 0, 5));
    expect(s.faceCount, 2);
    expect(s.items.where((i) => i.ofPart), hasLength(4));
  });

  test('parts are placed, coloured and told apart', () {
    final insert = CadInsert(
      _red,
      block: 'P',
      position: const CadVec3(10, 0, 3),
    );
    final d = CadDrawing(
      blocks: {'P': _plate('P', 20, 1)},
      modelSpace: [insert],
    );
    final s = CadScene.of(d);
    expect(s.faceCount, 2, reason: 'the damaged ones are left out');
    expect(s.items.map((i) => i.source).toSet(), {insert});
    final (low, high) = s.box((_) => true)!;
    expect(s.origin + low, const CadVec3(10, 0, 4));
    expect(s.origin + high, const CadVec3(30, 20, 4));
    final edge = s.items.singleWhere((i) => i.primitive is CadStroke);
    expect(edge.ofPart, isTrue);
    expect(s.box((_) => false), isNull);
  });

  test('what is nearer covers what is behind it, in each style', () {
    final low = CadInsert(_red, block: 'A', position: CadVec3.zero);
    final high = CadInsert(
      const CadEntityProps(color: CadIndexColor(3)),
      block: 'B',
      position: const CadVec3(20, 20),
    );
    final d = CadDrawing(
      blocks: {'A': _plate('A', 60, 0), 'B': _plate('B', 60, 30)},
      // Drawn in the wrong order for a painter.
      modelSpace: [high, low],
    );
    final s = CadScene.of(d);
    final r = CadSceneRenderer(s);
    CadSceneImage draw(CadViewStyle style, {Uint8List? selected}) => r.render(
      _above(s),
      100,
      100,
      style: style,
      selected: selected,
      colors: const CadSceneColors(background: 0x112233),
    );

    var i = draw(CadViewStyle.shaded);
    expect(_rgb(i, 10, 90) >> 8, greaterThan(0), reason: 'red alone');
    expect(_rgb(i, 40, 60) >> 16, 0, reason: 'green over red');
    expect(_rgb(i, 40, 60) & 0xFF00, isNot(0));
    expect(_rgb(i, 95, 5), -1);
    expect(s.items[i.itemAt(40.5, 60.5)!].source, high);
    expect(s.items[i.itemAt(10.5, 90.5)!].source, low);
    expect(i.itemAt(95, 5), isNull);
    expect(s.items[i.itemAt(83, 50, reach: 5)!].source, high);
    expect(i.depthAt(40, 60), greaterThan(i.depthAt(10, 90)));
    expect(i.depthAt(-1, 0), double.negativeInfinity);
    // Without edges, the one of the low plate can't show where it is bare.
    expect(_rgb(i, 59, 95) & 0xFFFF, 0);

    i = draw(CadViewStyle.shadedWithEdges);
    expect(_rgb(i, 60, 95) >> 16, inInclusiveRange(1, 100));
    i = draw(CadViewStyle.hidden);
    expect(_rgb(i, 40, 60), 0x112233);
    expect(_rgb(i, 60, 95), 0xFF0000);
    expect(_rgb(i, 60, 60), 0x112233, reason: 'that edge is covered');
    i = draw(CadViewStyle.wireframe);
    expect(_rgb(i, 40, 60), -1);
    expect(_rgb(i, 60, 60), 0xFF0000);

    final chosen = Uint8List(s.items.length);
    for (final (k, item) in s.items.indexed) {
      if (item.source == low) chosen[k] = 1;
    }
    i = draw(CadViewStyle.shaded, selected: chosen);
    expect(_rgb(i, 60, 95), const CadSceneColors().selected);
    i = r.render(_above(s), 100, 100, visible: chosen);
    expect(s.items[i.itemAt(40.5, 60.5)!].source, low);
  });

  test('curved faces shade smoothly, sharp ones do not', () {
    // A quarter of a pipe in ten pieces, each with corners of its own.
    final points = <CadVec3>[];
    final faces = <List<int>>[];
    CadVec3 at(int k, double y) {
      final a = k / 10 * math.pi / 2;
      return CadVec3(50 * math.cos(a), y, 50 * math.sin(a));
    }

    for (var k = 0; k < 10; k++) {
      final n = points.length;
      points.addAll([at(k, 0), at(k, 50), at(k + 1, 50), at(k + 1, 0)]);
      // Going round either way.
      faces.add(k.isEven ? [n, n + 1, n + 2, n + 3] : [n + 3, n + 2, n + 1, n]);
    }
    final d = CadDrawing(
      blocks: {
        'C': CadBlock(
          'C',
          readSurfaces: () => [CadSurface(_p, points: points, faces: faces)],
        ),
      },
      modelSpace: [const CadInsert(_p, block: 'C', position: CadVec3.zero)],
    );
    final s = CadScene.of(d);
    final i = CadSceneRenderer(s)
        .render(_above(s), 60, 100, style: CadViewStyle.shaded);
    final row = [for (var x = 1; x < 45; x++) _rgb(i, x, 80) & 0xFF];
    for (var k = 1; k < row.length; k++) {
      expect((row[k] - row[k - 1]).abs(), lessThan(8));
    }
    expect(row.toSet().length, greaterThan(10));
  });

  test('areas have holes, lie at their height and let through', () {
    List<CadPolylineVertex> square(double a, double b) => [
      CadPolylineVertex(a, a),
      CadPolylineVertex(b, a),
      CadPolylineVertex(b, b),
      CadPolylineVertex(a, b),
    ];
    final d = CadDrawing(
      modelSpace: [
        CadHatch(
          _red,
          solid: true,
          loops: [square(10, 90), square(40, 60)],
          elevation: 5,
        ),
        const CadSolid(
          CadEntityProps(color: CadIndexColor(3)),
          corners: [
            CadVec3(0, 0),
            CadVec3(20, 0),
            CadVec3(0, 20),
            CadVec3(20, 20),
          ],
        ),
        // No pattern: shown as a tint.
        CadHatch(
          const CadEntityProps(color: CadIndexColor(5)),
          loops: [square(42, 58)],
        ),
        // Edge on.
        const CadSolid(
          _p,
          normal: _x,
          corners: [CadVec3(0, 0), CadVec3(9, 0), CadVec3(0, 9), CadVec3(9, 9)],
        ),
      ],
    );
    final s = CadScene.of(d);
    final i = CadSceneRenderer(s).render(_above(s), 100, 100);
    expect(_rgb(i, 30, 50), 0xFF0000);
    expect(_rgb(i, 15, 85), 0xFF0000, reason: 'above the green one');
    expect(_rgb(i, 5, 95), 0x00FF00);
    expect(_rgb(i, 41, 41), -1);
    final at = (50 * 100 + 50) * 4;
    expect(i.pixels.sublist(at, at + 4), [0, 0, 63, 63]);
    expect(s.items[i.itemAt(50.5, 50.5)!].source, d.modelSpace[2]);
  });

  test('dashes run along a line whichever way it goes', () {
    final d = CadDrawing(
      linetypes: {
        'D': const CadLinetype('D', pattern: [2, -1]),
      },
      modelSpace: [
        _line(
          CadVec3.zero,
          const CadVec3(0, 0, 9),
          const CadEntityProps(linetype: CadLinetypeRef.named('D')),
        ),
      ],
    );
    final s = CadScene.of(d);
    expect(s.lineCount, 3);
    expect(s.lines.sublist(6, 12), [0, 0, 3, 0, 0, 5]);
  });

  test('endless lines go past everything, one way or both', () {
    final d = CadDrawing(
      modelSpace: [
        _line(CadVec3.zero, const CadVec3(10, 0)),
        const CadRay(_p, start: CadVec3(1, 1), direction: CadVec3.unitZ),
        const CadRay(
          _p,
          start: CadVec3(1, 1),
          direction: CadVec3.unitZ,
          bothWays: true,
        ),
      ],
    );
    final s = CadScene.of(d);
    expect(s.lines.sublist(6, 12), [1, 1, 0, 1, 1, 1000]);
    expect(s.lines.sublist(12), [1, 1, -1000, 1, 1, 1000]);
    expect(s.box((_) => true)!.$2, const CadVec3(10, 0));
    // They have no box, and are drawn all the same.
    final i = CadSceneRenderer(s).render(_above(s, 10), 100, 100);
    expect(_rgb(i, 10, 90), isNot(-1));

    final alone = CadScene.of(CadDrawing(modelSpace: [d.modelSpace[1]]));
    expect(alone.lines.last, 1e6);
  });

  test('text knows the plane it is written on', () {
    final d = CadDrawing(
      modelSpace: [
        const CadText(
          _p,
          text: 'wall',
          position: CadVec3(2, 3, 4),
          height: 2,
          normal: _x,
        ),
        const CadMText(
          _p,
          text: 'floor',
          position: CadVec3(5, 6, 7),
          height: 1,
        ),
        const CadMText(
          _p,
          text: 'wall too',
          position: CadVec3(5, 6, 7),
          height: 1,
          xAxis: CadVec3(0, 1),
          normal: _x,
        ),
      ],
    );
    final s = CadScene.of(d);
    expect(s.texts, [0, 1, 2]);
    final runs = [for (final i in s.texts) s.items[i].primitive as CadTextRun];
    CadVec3 at(CadTextRun r) => r.spatial!.plane!.map(CadVec3(r.x, r.y));
    // On the plane X = 4, whose own X runs along Y and own Y up.
    expect(at(runs[0]), const CadVec3(4, 2, 3));
    expect(runs[0].height, 2);
    expect(at(runs[1]), const CadVec3(5, 6, 7));
    final p = at(runs[2]);
    expect((p - const CadVec3(5, 6, 7)).length, lessThan(1e-9));
    expect(runs[2].height, closeTo(1, 1e-9));
    expect(runs[2].rotation, closeTo(0, 1e-9));
    expect(runs[0].limitedTo(1).spatial, runs[0].spatial);
  });

  test('a clipped reference shows only what is inside its outline', () {
    final d = CadDrawing(
      blocks: {
        'B': CadBlock(
          'B',
          entities: [
            _line(const CadVec3(-50, 5, 1), const CadVec3(50, 5, 1)),
            const CadFace(
              _p,
              corners: [
                CadVec3(20, 0),
                CadVec3(30, 0),
                CadVec3(30, 9),
                CadVec3(20, 9),
              ],
            ),
            const CadText(_p, text: 'out', position: CadVec3(20, 0), height: 1),
            const CadSolid(
              _p,
              corners: [
                CadVec3(20, 0),
                CadVec3(30, 0),
                CadVec3(20, 9),
                CadVec3(30, 9),
              ],
            ),
          ],
        ),
      },
      modelSpace: [
        const CadInsert(
          _p,
          block: 'B',
          position: CadVec3.zero,
          scale: _unit,
          clip: [
            CadVec3(0, 0),
            CadVec3(10, 0),
            CadVec3(10, 10),
            CadVec3(0, 10),
          ],
        ),
      ],
    );
    final s = CadScene.of(d);
    expect(s.lineCount, 1);
    expect(s.origin.x + s.lines[0], 0);
    expect(s.origin.x + s.lines[3], 10);
    expect((s.faceCount, s.texts.length, s.rings.length), (0, 0, 0));
  });

  test('a stray far away does not count for the box', () {
    final d = CadDrawing(
      modelSpace: [
        for (var i = 0; i < 100; i++)
          _line(CadVec3(i * 1.0, 0), CadVec3(i * 1.0, 10)),
        _line(const CadVec3(1e6, 0), const CadVec3(1e6, 5)),
      ],
    );
    final (_, high) = CadScene.of(d).box((_) => true)!;
    expect(high.x, 99);
  });

  test('halving averages, and a wide line is wide', () {
    final d = CadDrawing(
      modelSpace: [_line(const CadVec3(0, 50), const CadVec3(200, 50))],
    );
    final s = CadScene.of(d);
    final i = CadSceneRenderer(s).render(_above(s), 100, 100, lineWidth: 3);
    var rows = 0;
    for (var y = 0; y < 100; y++) {
      if (_rgb(i, 50, y) != -1) rows++;
    }
    expect(rows, 3);
    final half = CadSceneRenderer.halved(
      Uint8List.fromList([
        255, 0, 100, 255, 255, 0, 100, 255, //
        0, 0, 100, 255, 0, 0, 100, 255,
      ]),
      1,
      1,
    );
    expect(half, [128, 0, 100, 255]);
  });

  test('a matrix undone is where it started', () {
    final m =
        CadMatrix.translation(3, 4, 5) *
        CadMatrix.rotationZ(1) *
        CadMatrix.scale(2, 3, 4);
    final p = (m.inverted() * m).map(const CadVec3(7, 8, 9));
    expect((p - const CadVec3(7, 8, 9)).length, lessThan(1e-12));
    expect(m.spatialScale, closeTo(math.pow(24, 1 / 3), 1e-12));
    expect(CadMatrix.scale(1, 1, 0).inverted().isIdentity, isTrue);
  });
}
