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

  test('a part can be shown another way than the drawing has it', () {
    final d = CadDrawing(
      blocks: {'P': _plate('P', 10, 0), 'Q': _plate('Q', 10, 0)},
      modelSpace: const [
        CadInsert(_p, block: 'P', position: CadVec3(5, 5)),
        CadInsert(_red, block: 'Q', position: CadVec3(20, 0)),
        CadLine(_p, start: CadVec3.zero, end: CadVec3(1, 0)),
      ],
    );
    final s = CadScene.of(d);
    final place = s.itemsOf(d.modelSpace[1]).first.place!;
    // One triangle, 5 above where the plate was.
    CadScene? put(CadPlace at) => s.standIn(
      at,
      points: Float64List.fromList([20, 0, 5, 30, 0, 5, 20, 10, 5]),
      faces: Int32List.fromList([0, 1, 2]),
      edges: Int32List.fromList([0, 1, 2, 0]),
      normals: Float64List.fromList([0, 0, 1]),
      normalOf: Int32List(3),
    );
    final other = put(place)!;
    expect(other.origin, s.origin);
    expect(other.items.map((i) => i.place), everyElement(place));
    expect(other.items.first.source, d.modelSpace[1]);
    expect(other.items.first.primitive.color, 0xFF0000);
    expect(other.items.map((i) => i.ofPart), [false, true]);
    expect(other.box((_) => true)!.$1 + s.origin, const CadVec3(20, 0, 5));
    expect(other.normals, [0, 0, 1, 0, 0, 1, 0, 0, 1]);
    expect(other.lineCount, 2);
    // Nothing here is of that.
    expect(put(CadPlace(d.modelSpace[1] as CadInsert, place.matrix)), isNull);

    // Together with the rest it is what is on top.
    final all = s.joined(other);
    expect(all.items.length, s.items.length + 2);
    expect(all.faceCount, s.faceCount + 1);
    final picture = CadSceneRenderer(all).render(_above(all), 100, 100);
    final at = _above(all).map(const CadVec3(22, 2, 5) - all.origin);
    final hit = picture.pick(at.x, at.y)!;
    expect(hit.point.z, closeTo(5, 1e-6));
    expect(all.items.indexOf(hit.item), s.items.length);
    expect(hit.triangle!.$2, const CadVec3(30, 0, 5));
    final (l0, l1) = all.items.last.lines;
    expect((l0, l1), (s.lineCount, s.lineCount + 2));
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

    i = draw(CadViewStyle.xRay);
    // Both plates at once, and the edge below. The nearer one is picked.
    expect(_rgb(i, 40, 60) >> 16, greaterThan(0x11));
    expect(_rgb(i, 40, 60) >> 8 & 255, greaterThan(_rgb(i, 40, 60) >> 16));
    expect(_rgb(i, 60, 60) >> 16, greaterThan(_rgb(i, 40, 60) >> 16));
    expect(s.items[i.itemAt(40.5, 60.5)!].source, high);
    expect(s.items[i.itemAt(10.5, 90.5)!].source, low);
    i = draw(CadViewStyle.shadesOfGray);
    final gray = _rgb(i, 40, 60);
    expect(gray & 255, gray >> 16);
    expect(gray, _rgb(i, 10, 90));

    // Drawn by hand, and the same each time.
    i = draw(CadViewStyle.sketchy);
    expect(_rgb(i, 40, 60), 0x112233);
    int lines(CadSceneImage i) => [
      for (var y = 0; y < 100; y++)
        for (var x = 0; x < 100; x++)
          if (_rgb(i, x, y) != -1 && _rgb(i, x, y) != 0x112233) 1,
    ].length;
    expect(lines(i), greaterThan(lines(draw(CadViewStyle.hidden))));
    expect(draw(CadViewStyle.sketchy).pixels, i.pixels);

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

  test('parts look like what they are made of, in the realistic style', () {
    final d = CadDrawing(
      blocks: {'A': _plate('A', 60, 0)},
      modelSpace: const [CadInsert(_red, block: 'A', position: CadVec3.zero)],
    );
    final s = CadScene.of(d);
    int at(
      CadMaterial? m, {
      CadViewStyle style = CadViewStyle.realistic,
      bool selected = false,
      int? tint,
    }) => _rgb(
      CadSceneRenderer(s).render(
        _above(s),
        100,
        100,
        style: style,
        materials: [for (final _ in s.items) m],
        selected: selected ? (Uint8List(8)..fillRange(0, 8, 255)) : null,
        tints: tint == null
            ? null
            : (Int32List(s.items.length)..fillRange(0, s.items.length, tint)),
      ),
      30,
      70,
    );
    const blue = CadMaterial(color: 0x0000FF);
    expect(at(null) >> 16, greaterThan(at(null) & 255));
    expect(at(blue) >> 16, lessThan(at(blue) & 255));
    // Without a colour it is its own, thrown back otherwise.
    const matte = CadMaterial(finish: CadFinish.matte);
    expect(at(matte), isNot(at(null)));
    // Not in other styles, nor on what is selected or marked.
    const shaded = CadViewStyle.shaded;
    expect(at(blue, style: shaded), at(null, style: shaded));
    expect(at(blue, selected: true), at(null, selected: true));
    expect(at(blue, tint: 0x00FF00), at(null, tint: 0x00FF00));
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

  group('what is picked', () {
    // A plate in a block, in an assembly placed at 10, 20 and turned.
    final plate = _plate('P', 10, 0);
    const inner = CadInsert(
      _p,
      block: 'P',
      position: CadVec3(10, 0, 5),
      scale: _unit,
    );
    const outer = CadInsert(
      _p,
      block: 'A',
      position: CadVec3(10, 20),
      scale: _unit,
      columns: 2,
      columnSpacing: 40,
      attributes: [CadText(_p, text: 'A1', position: CadVec3(0, 0), height: 1)],
    );
    final d = CadDrawing(
      blocks: {
        'P': plate,
        'A': CadBlock(
          'A',
          entities: [inner, _line(CadVec3.zero, const CadVec3(0, 0, 1))],
        ),
      },
      modelSpace: const [outer],
    );

    test('is a triangle with its place, point and normal', () {
      final s = CadScene.of(d);
      final i = CadSceneRenderer(s).render(_above(s), 100, 100);
      final hit = i.pick(25.5, 100 - 25.5)!;
      expect(hit.place!.path, [outer, inner]);
      expect(hit.place!.parent!.column, 0);
      expect(hit.place!.matrix.map(CadVec3.zero), const CadVec3(20, 20, 5));
      expect(hit.point.x, closeTo(25.5, 1e-9));
      expect(hit.point.y, closeTo(25.5, 1e-9));
      expect(hit.point.z, closeTo(5, 1e-9));
      expect(hit.normal, CadVec3.unitZ);
      expect(hit.line, isNull);
      final (a, b, c) = hit.triangle!;
      expect({a.z, b.z, c.z}, {5});
      expect(hit.face, lessThan(s.faceCount));
      final other = i.pick(65, 75)!;
      expect(other.place!.parent!.column, 1);
      expect(i.pick(2, 2), isNull);
      // Attributes go with their reference.
      final text = s.items[s.texts.single];
      expect(text.place!.insert, outer);
      expect(s.itemsIn(text.place!).length, lessThan(s.items.length));
      expect(s.itemsOf(outer).length, s.items.length);
    });

    test('is the line first when asked, at the point nearest', () {
      final s = CadScene.of(d);
      final i = CadSceneRenderer(s).render(_above(s), 100, 100);
      final near = (22.0, 100 - 25.3);
      expect(i.pick(near.$1, near.$2, reach: 4)!.line, isNull);
      final hit = i.pick(near.$1, near.$2, reach: 4, lines: true)!;
      final (a, b) = hit.line!;
      expect({a.x, b.x}, {20});
      expect(hit.point.x, 20);
      expect(hit.point.y, closeTo(25.3, 1e-9));
      expect(hit.normal, isNull);
      expect(i.pick(25, 75, reach: 1, lines: true)!.triangle, isNotNull);
      // Seen end on, it is a point.
      expect(i.pick(10, 80, reach: 2)!.point.x, 10);
    });

    test('follows what is moved', () {
      final s = CadScene.of(d);
      final r = CadSceneRenderer(s);
      final place = r.render(_above(s), 100, 100).pick(25.5, 74.5)!.place!;
      final before = s.moves;
      s.move(s.itemsIn(place), CadMatrix.translation(0, 30, 2));
      expect(s.moves, isNot(before));
      final i = r.render(_above(s), 100, 100);
      expect(i.pick(25.5, 74.5), isNull);
      final hit = i.pick(25.5, 44.5)!;
      expect(hit.place, same(place));
      expect((hit.point - const CadVec3(25.5, 55.5, 7)).length, lessThan(1e-9));
      final line = i.pick(20, 45, reach: 2, lines: true)!;
      expect(line.line!.$1.z, 7);
      final (_, high) = s.box((_) => true)!;
      expect(s.origin.y + high.y, 60);
      s.move(s.items, null);
      expect(s.items.every((i) => i.moved == null), isTrue);
      expect(r.render(_above(s), 100, 100).pick(25.5, 74.5), isNotNull);
    });

    test('is the plane of a filled area', () {
      final d = CadDrawing(
        modelSpace: const [
          CadSolid(
            _p,
            corners: [
              CadVec3(0, 0, 3),
              CadVec3(50, 0, 3),
              CadVec3(0, 50, 3),
              CadVec3(50, 50, 3),
            ],
          ),
        ],
      );
      final s = CadScene.of(d);
      final i = CadSceneRenderer(s).render(_above(s), 100, 100);
      final hit = i.pick(20.5, 79.5)!;
      expect((hit.point - const CadVec3(20.5, 20.5, 3)).length, lessThan(1e-9));
      expect((hit.normal! - CadVec3.unitZ).length, lessThan(1e-9));
      expect((hit.place, hit.face), (null, null));
    });
  });

  test('marks go on top, behind what covers them unless told not to', () {
    final d = CadDrawing(
      blocks: {'P': _plate('P', 50, 10, color: const CadTrueColor(0))},
      modelSpace: const [
        CadInsert(_p, block: 'P', position: CadVec3.zero, scale: _unit),
      ],
    );
    final s = CadScene.of(d);
    final r = CadSceneRenderer(s);
    int at(double z, {bool through = false, int x = 25}) => _rgb(
      r.render(
        _above(s),
        100,
        100,
        marks: [
          CadSceneMark(
            color: 0xFF0000,
            opacity: 0.5,
            through: through,
            triangles: [
              CadVec3(0, 0, z),
              CadVec3(100, 0, z),
              CadVec3(0, 100, z),
            ],
            lines: [CadVec3(30, 0, z), CadVec3(30, 100, z)],
          ),
        ],
      ),
      x,
      80,
    );
    expect(at(5), 0);
    expect(at(10) >> 16, closeTo(128, 2));
    expect(at(5, through: true) >> 16, closeTo(128, 2));
    expect(at(5, x: 30), 0);
    expect(at(10, x: 30), 0xFF0000);
    expect(at(5, x: 30, through: true), 0xFF0000);
  });

  test(
    'a tint is instead of its own colour, and glass shows what is behind',
    () {
      CadSurface sheet(double z, int color, int opacity) => CadSurface(
        CadEntityProps(color: CadTrueColor(color), opacity: opacity),
        points: [
          CadVec3(0, 0, z),
          CadVec3(50, 0, z),
          CadVec3(50, 50, z),
          CadVec3(0, 50, z),
        ],
        faces: const [
          [0, 1, 2, 3],
        ],
      );
      final d = CadDrawing(
        blocks: {
          'P': CadBlock(
            'P',
            readSurfaces: () => [
              sheet(10, 0xFF0000, 127),
              sheet(0, 0x0000FF, 255),
            ],
          ),
        },
        modelSpace: const [
          CadInsert(_p, block: 'P', position: CadVec3.zero, scale: _unit),
        ],
      );
      final s = CadScene.of(d);
      final r = CadSceneRenderer(s);
      final mixed = _rgb(r.render(_above(s), 100, 100), 25, 80);
      expect(mixed >> 16, greaterThan(80));
      expect(mixed & 0xFF, greaterThan(80));
      final i = r.render(
        _above(s),
        100,
        100,
        tints: Int32List.fromList([0x00FF00, -1]),
      );
      final green = _rgb(i, 25, 80);
      expect(green >> 16, 0);
      expect(green >> 8 & 0xFF, greaterThan(80));
    },
  );

  test('a shallow edge of a part is sharp, and a curve beside it smooth', () {
    // Along Y: flat, down by 11 degrees (a chamfer), then a curve in three
    // steps of 10 degrees that starts as steep as the chamfer.
    final xs = <double>[0, 20, 30], zs = <double>[0, 0, -2];
    final start = math.atan2(2, 10);
    for (var i = 0; i < 3; i++) {
      final a = start + (i + 0.5) * math.pi / 18;
      xs.add(xs.last + 3 * math.cos(a));
      zs.add(zs.last - 3 * math.sin(a));
    }
    // Side 1 of a face is where it meets the next.
    CadFace strip(int i, {required bool triangle}) {
      CadVec3 at(int i, double y) => CadVec3(xs[i], y, zs[i]);
      final before = i > 1 ? 1 : 0, after = i > 0 && i < 4 ? 1 : 0;
      return triangle
          ? CadFace(
              _p,
              corners: [at(i, 0), at(i + 1, 0), at(i + 1, 9), at(i + 1, 9)],
              hiddenEdges: after << 1 | 4 | 8,
            )
          : CadFace(
              _p,
              corners: [at(i, 0), at(i + 1, 9), at(i, 9), at(i, 9)],
              hiddenEdges: 1 | 4 | before << 3,
            );
    }

    CadScene scene(String? source) => CadScene.of(
      CadDrawing(
        blocks: {
          'B': CadBlock(
            'B',
            source: source,
            entities: [
              for (var i = 0; i < 5; i++) ...[
                strip(i, triangle: true),
                strip(i, triangle: false),
              ],
            ],
          ),
        },
        modelSpace: const [
          CadInsert(_p, block: 'B', position: CadVec3.zero, scale: _unit),
        ],
      ),
    );

    /// The directions that corners at [x] are shaded in, as angles.
    Set<int> at(CadScene s, double x) => {
      for (var i = 0; i < s.faces.length; i++)
        if ((s.origin.x + s.corners[s.faces[i] * 3] - x).abs() < 1e-9)
          (math.atan2(s.normals[i * 3].abs(), s.normals[i * 3 + 2].abs()) *
                  180 /
                  math.pi)
              .round(),
    };
    // As good as one: unsmoothed, the steps of the curve are 10 apart.
    int spread(Set<int> all) => all.reduce(math.max) - all.reduce(math.min);
    final ours = scene('{}');
    expect(at(ours, 0), {0});
    expect(at(ours, 20), {0, 11}, reason: 'sharp, though shallow');
    expect(spread(at(ours, xs[3])), lessThan(6), reason: 'within the curve');
    expect(spread(at(ours, xs[4])), lessThan(6));
    expect(spread(at(ours, 30)), lessThan(6), reason: 'into the curve');
    // Other programs hide what they like: all of it looks smooth.
    expect(spread(at(scene(null), 20)), lessThan(6));
  });

  test('faces drawn one by one in a block are one smooth skin', () {
    CadFace strip(double a, double b) {
      CadVec3 at(double t, double y) =>
          CadVec3(20 * math.cos(t), y, 20 * math.sin(t));
      return CadFace(_p, corners: [at(a, 0), at(b, 0), at(b, 9), at(a, 9)]);
    }

    final faces = [for (var i = 0; i < 8; i++) strip(i * 0.2, (i + 1) * 0.2)];
    final inBlock = CadScene.of(
      CadDrawing(
        blocks: {'B': CadBlock('B', entities: faces)},
        modelSpace: const [
          CadInsert(_p, block: 'B', position: CadVec3.zero, scale: _unit),
        ],
      ),
    );
    final skins = inBlock.items.where((i) => i.primitive is CadSkin);
    expect(skins, hasLength(1));
    expect(inBlock.faceCount, 16);
    // The two sides of a joint face the same way there.
    final n = inBlock.normals;
    expect(n[3], closeTo(n[18], 1e-6));
    // On their own they are picked one by one.
    final loose = CadScene.of(CadDrawing(modelSpace: faces));
    expect(loose.items.where((i) => i.primitive is CadSkin), hasLength(8));
  });

  group('in perspective', () {
    // Seen from 100 above the middle of a picture 100 wide and high.
    CadSceneImage from100(
      CadSceneRenderer r, {
      CadViewStyle style = CadViewStyle.shadedWithEdges,
      List<CadSceneMark> marks = const [],
    }) => r.render(
      _above(r.scene),
      100,
      100,
      eye: 100,
      style: style,
      marks: marks,
    );

    CadScene plate(double z, {int opacity = 255}) => CadScene.of(
      CadDrawing(
        blocks: {
          'P': CadBlock(
            'P',
            entities: [_line(CadVec3(60, 50, z), CadVec3(60, 60, z - 50))],
            readSurfaces: () => [
              CadSurface(
                CadEntityProps(
                  color: const CadTrueColor(0xFF0000),
                  opacity: opacity,
                ),
                points: [
                  CadVec3(40, 40, z),
                  CadVec3(60, 40, z),
                  CadVec3(60, 60, z),
                  CadVec3(40, 60, z),
                ],
                faces: const [
                  [0, 1, 2, 3],
                ],
              ),
            ],
          ),
        },
        modelSpace: const [
          CadInsert(_p, block: 'P', position: CadVec3.zero, scale: _unit),
        ],
      ),
    );
    int width(CadSceneImage i) => [
      for (var x = 0; x < 100; x++)
        if (_rgb(i, x, 52) != -1) x,
    ].length;

    test('what is nearer is larger', () {
      expect(width(from100(CadSceneRenderer(plate(0)))), 20);
      expect(width(from100(CadSceneRenderer(plate(50)))), 40);
      expect(width(from100(CadSceneRenderer(plate(-100)))), 10);
      expect(width(from100(CadSceneRenderer(plate(50, opacity: 99)))), 40);
      // Behind the eye there is nothing.
      expect(width(from100(CadSceneRenderer(plate(160)))), 0);
    });

    test('a pick is still the point in the drawing', () {
      final i = from100(CadSceneRenderer(plate(50)));
      final hit = i.pick(65.5, 49.5)!;
      expect(
        (hit.point - const CadVec3(57.75, 50.25, 50)).length,
        lessThan(1e-9),
      );
      expect(hit.normal, CadVec3.unitZ);
      final p = i.pointAt(65, 49)!;
      expect((p - const CadVec3(57.75, 50.25, 50)).length, lessThan(0.5));
      expect(i.pointAt(1, 1), isNull);
    });

    test('a pick on a line that runs away from the eye', () {
      final i = from100(
        CadSceneRenderer(plate(50)),
        style: CadViewStyle.wireframe,
      );
      // From (70, 50) to (60, 40) on the picture.
      final hit = i.pick(65, 45, reach: 2, lines: true)!;
      final at = hit.point;
      expect(at.x, 60);
      // Halfway on the picture is two thirds nearer the eye's end.
      expect((at.x - 50) / (1 - at.z / 100), closeTo(15, 1e-6));
      expect(at.z, closeTo(50 - (at.y - 50) * 5, 1e-6));
    });

    test('what runs past the eye is cut off there', () {
      final d = CadDrawing(
        modelSpace: [
          const CadFace(
            _red,
            corners: [
              CadVec3(0, 30, -200),
              CadVec3(100, 30, -200),
              CadVec3(100, 30, 200),
              CadVec3(0, 30, 200),
            ],
          ),
          const CadSolid(
            _p,
            corners: [
              CadVec3(0, 90, 300),
              CadVec3(100, 90, 300),
              CadVec3(0, 90, -300),
              CadVec3(100, 90, 0),
            ],
          ),
        ],
      );
      final r = CadSceneRenderer(CadScene.of(d));
      final i = from100(
        r,
        marks: const [
          CadSceneMark(
            color: 0x00FF00,
            opacity: 1,
            through: true,
            triangles: [
              CadVec3(0, 20, -200),
              CadVec3(100, 20, -200),
              CadVec3(50, 20, 200),
            ],
          ),
        ],
      );
      // A floor below the eye: to the bottom of the picture, not above.
      expect(_rgb(i, 50, 60), isNot(-1));
      expect(_rgb(i, 50, 99), isNot(-1));
      expect(_rgb(i, 50, 40), -1);
      final hit = i.pick(50.5, 80.5)!;
      expect(hit.point.y, closeTo(30, 1e-9));
      expect(hit.normal, const CadVec3(0, 1));
    });

    test('a piece of a picture is as the whole one is there', () {
      final d = CadDrawing(
        blocks: {'P': _plate('P', 60, 10)},
        modelSpace: [
          const CadInsert(_red, block: 'P', position: CadVec3(20, 20)),
          _line(const CadVec3(0, 0), const CadVec3(100, 100, 40)),
        ],
      );
      final s = CadScene.of(d);
      for (final eye in [null, 100.0]) {
        final r = CadSceneRenderer(s);
        final whole = r.render(_above(s), 100, 100, eye: eye);
        final pixels = Uint8List.fromList(whole.pixels);
        final hit = whole.pick(30.5, 40.5)!;
        // 20 x 15 pixels from (25, 32).
        final piece = r.render(
          CadMatrix.translation(-25, -32) * _above(s),
          20,
          15,
          eye: eye,
          middle: (50 - 25, 50 - 32),
        );
        for (var y = 0; y < 15; y++) {
          for (var x = 0; x < 20; x++) {
            final a = (y * 20 + x) * 4, b = ((y + 32) * 100 + x + 25) * 4;
            expect(
              piece.pixels.sublist(a, a + 4),
              pixels.sublist(b, b + 4),
              reason: '$x, $y',
            );
          }
        }
        final same = piece.pick(5.5, 8.5)!;
        expect(same.item, hit.item);
        expect((same.point - hit.point).length, closeTo(0, 1e-6));
      }
    });

    test('a filled area', () {
      final d = CadDrawing(
        modelSpace: const [
          CadSolid(
            _p,
            corners: [
              CadVec3(40, 40, 50),
              CadVec3(60, 40, 50),
              CadVec3(40, 60, 50),
              CadVec3(60, 60, 50),
            ],
          ),
        ],
      );
      final hit = from100(CadSceneRenderer(CadScene.of(d))).pick(65.5, 49.5)!;
      expect(
        (hit.point - const CadVec3(57.75, 50.25, 50)).length,
        lessThan(1e-9),
      );
    });
  });
}
