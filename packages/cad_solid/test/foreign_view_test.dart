// 2D views that another program drew, and solids of theirs that come in few
// flat strips.
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

/// A plate of 80 by 40 by 10 as another program gives it: only its skin, and
/// its true edges where those are round. It has a hole with a radius of 8, a
/// hole of eight sides and a corner with a radius of 10.
CadBlock _plate(
  String name, {
  double long = 80,
  List<CadEntity>? edges,
  bool smooth = true,
}) {
  CadPolylineVertex on(double x, double y, double r, double degrees) {
    final t = degrees * math.pi / 180;
    return CadPolylineVertex(x + r * math.cos(t), y + r * math.sin(t));
  }

  final mesh = PartSource.solids([
    SolidFeature(
      kind: SolidKind.extrusion,
      sizes: {SolidSize.height: 10},
      outline: [
        const CadPolylineVertex(0, 0),
        CadPolylineVertex(long, 0),
        for (var i = 0; i <= 3; i++) on(long - 10, 30, 10, i * 30),
        const CadPolylineVertex(0, 40),
      ],
      holes: [
        [for (var i = 0; i < 16; i++) on(20, 20, 8, i * 22.5)],
        [for (var i = 0; i < 8; i++) on(50, 15, 6, i * 45)],
      ],
    ),
  ]).mesh()!;
  // The walls of the hole and the corner are one side each.
  int side(int face, List<CadVec3> at) {
    bool round(double x, double y, double r) =>
        at.every((p) => ((p - CadVec3(x, y, p.z)).length - r).abs() < 1e-6);
    if (!smooth || at.every((p) => p.z == at.first.z)) return face;
    if (round(20, 20, 8)) return 1000;
    return round(long - 10, 30, 10) ? 1001 : face;
  }

  final faces = <int, List<List<int>>>{};
  for (var i = 0; i < mesh.triangleCount; i++) {
    final t = mesh.triangles.sublist(i * 3, i * 3 + 3);
    final n = side(mesh.faces[i], [for (final k in t) mesh.points[k]]);
    (faces[n] ??= []).add(t);
  }
  return CadBlock(
    name,
    entities:
        edges ??
        [
          for (final z in [0.0, 10.0]) ...[
            // As seen from below, where X is the other way.
            CadCircle(
              _p,
              center: CadVec3(-20, 20, -z),
              radius: 8,
              normal: const CadVec3(0, 0, -1),
            ),
            CadArc(
              _p,
              center: CadVec3(long - 10, 30, z),
              radius: 10,
              startAngle: 0,
              endAngle: math.pi / 2,
            ),
          ],
        ],
    readSurfaces: () => [
      for (final f in faces.values)
        CadSurface(_p, points: mesh.points, faces: f),
    ],
  );
}

final _at = Frame3(
  const CadVec3(40, 20, 5),
  ViewDirection.isoSouthWest.across,
  ViewDirection.isoSouthWest.up,
  ViewDirection.isoSouthWest.frame.z,
);

Frame3 _look(ViewDirection v) =>
    Frame3(_at.origin, v.across, v.up, v.across.cross(v.up));

/// A drawing with a plate and a view of it whose middle is at 500, 300, as
/// another program leaves it. [change] alters its lines, which are around 0.
CadDrawing _drawing(
  ModelView view, {
  CadBlock? plate,
  Frame3? says,
  List<String> of = const ['plate'],
  bool isWhole = true,
  List<CadEntity> Function(List<CadEntity> drawn)? change,
}) {
  const middle = CadVec3(500, 300);
  final d = CadDrawing(
    blocks: {'PLATE': _plate('PLATE')},
    modelSpace: [const CadInsert(_p, block: 'PLATE', position: CadVec3.zero)],
  );
  final drawn = view.draw(modelPieces(d.modelSpace, d.block));
  final look = says ?? view.look;
  d.blocks['V'] = CadBlock(
    'V',
    basePoint: middle,
    entities: [
      for (final e in change?.call(drawn) ?? drawn)
        switch (e) {
          CadLine() => CadLine(
            e.props,
            start: e.start + middle,
            end: e.end + middle,
          ),
          CadCircle() => CadCircle(
            e.props,
            center: e.center + middle,
            radius: e.radius,
          ),
          CadArc() => CadArc(
            e.props,
            center: e.center + middle,
            radius: e.radius,
            startAngle: e.startAngle,
            endAngle: e.endAngle,
          ),
          CadEllipse() => CadEllipse(
            e.props,
            center: e.center + middle,
            majorAxis: e.majorAxis,
            ratio: e.ratio,
            startParam: e.startParam,
            endParam: e.endParam,
          ),
          CadPolyline() => CadPolyline(
            e.props,
            vertices: [
              for (final v in e.vertices)
                CadPolylineVertex(v.x + middle.x, v.y + middle.y),
            ],
            closed: e.closed,
          ),
          _ => e,
        },
    ],
    readView: () => CadSolidView(
      origin: look.origin,
      x: look.x,
      y: look.y,
      solids: of,
      isSection: view.cut.isNotEmpty,
      isWhole: isWhole,
    ),
  );
  if (plate != null) d.blocks['PLATE'] = plate;
  return d;
}

ModelView? _match(CadDrawing d) => ForeignView.of(d.block('V')!, d)!.match();

void main() {
  List<PartEdge> edges(CadBlock b) =>
      partEdges(meshOfBlock(b, (_) => null), drawn: b.entities);

  group('edges of a solid in few strips', () {
    test('are round where the drawing has circles and arcs', () {
      final round = [...edges(_plate('P')).whereType<RoundEdge>()];
      final holes = [...round.where((e) => e.full)];
      expect(holes, hasLength(2));
      for (final h in holes) {
        expect(h.radius, 8);
        expect((h.frame.origin.x, h.frame.origin.y), (20, 20));
      }
      final corners = [...round.where((e) => !e.full)];
      expect(corners, hasLength(2));
      for (final c in corners) {
        expect(c.sweep, closeTo(math.pi / 2, 1e-9));
        expect(c.points, hasLength(4));
        expect(c.angleOf(c.points.last), closeTo(math.pi / 2, 1e-9));
      }
    });

    test('are straight without, and where they only cross a circle', () {
      final none = edges(_plate('P', edges: const []));
      expect(none.whereType<RoundEdge>().where((e) => e.radius == 8), isEmpty);
      // Four corners of the plate are on this one.
      final far = edges(
        _plate(
          'P',
          edges: [
            CadCircle(
              _p,
              center: const CadVec3(40, 20),
              radius: CadVec3(40, 20).length,
            ),
          ],
        ),
      );
      expect(far.map((e) => e.points.length), none.map((e) => e.points.length));
    });

    test('are there when all of it is one side', () {
      final all = meshSolid(boxSolid(10, 20, 30));
      final one = CadBlock(
        'O',
        readSurfaces: () => [
          CadSurface(
            _p,
            points: all.points,
            faces: [
              for (var i = 0; i < all.triangles.length; i += 3)
                all.triangles.sublist(i, i + 3),
            ],
          ),
        ],
      );
      expect(edges(one), hasLength(12));
    });

    test('a bend has none inside it', () {
      int lines(CadBlock b) => meshOfBlock(b, (_) => null).sharpEdges.length;
      // The hole has 16 strips and the corner three.
      expect(lines(_plate('P', smooth: false)) - lines(_plate('P')), 16 + 2);
    });
  });

  group('a view of another program', () {
    ModelView view(ViewDirection v, {bool hidden = false}) =>
        ModelView(look: _look(v), hidden: hidden, plain: true);

    test('is known when it comes out the same', () {
      for (final v in [
        ViewDirection.front,
        ViewDirection.top,
        ViewDirection.bottom,
        ViewDirection.isoSouthWest,
      ]) {
        final d = _drawing(view(v));
        final of = ForeignView.of(d.block('V')!, d)!;
        expect(of.triangleCount, greaterThan(20));
        expect(of.shows.single.block, 'PLATE');
        final found = of.match()!;
        expect(found.look.z.dot(_look(v).z), closeTo(1, 1e-9), reason: v.name);
        expect(found.hidden, isFalse);
        expect(found.plain, isTrue);
        expect(found.shows, hasLength(1));
      }
    });

    test('one with hidden lines, and one of outlines', () {
      final found = _match(_drawing(view(ViewDirection.front, hidden: true)))!;
      expect(found.hidden, isTrue);
      final outline = _drawing(
        view(ViewDirection.front),
        change: (all) => [
          for (final e in all)
            if (e is CadLine)
              CadPolyline(
                e.props,
                vertices: [
                  CadPolylineVertex(e.start.x, e.start.y),
                  CadPolylineVertex(e.end.x, e.end.y),
                ],
                closed: true,
              )
            else
              e,
          const CadPoint(_p, position: CadVec3.zero),
        ],
      );
      expect(_match(outline), isNotNull);
    });

    test('one that was turned after', () {
      final v = _look(ViewDirection.isoSouthWest);
      for (final degrees in [30, 180, 250]) {
        final t = degrees * math.pi / 180;
        final x = v.x * math.cos(t) + v.y * math.sin(t);
        final says = Frame3(v.origin, x, v.z.cross(x), v.z);
        final found = _match(
          _drawing(view(ViewDirection.isoSouthWest), says: says),
        )!;
        expect((found.look.x - v.x).length, lessThan(1e-6));
      }
    });

    test('a section keeps the distance of its hatching', () {
      final front = _look(ViewDirection.front);
      final cut = ModelView(
        look: front,
        hidden: false,
        hatch: 4,
        plain: true,
        cut: [front.origin, front.origin + front.x],
      );
      // The other program draws the hatching as lines.
      final d = _drawing(
        cut,
        change: (all) => [
          for (final e in all)
            if (e is! CadHatch) e,
          for (var i = 0; i < 5; i++)
            CadLine(
              const CadEntityProps(lineweight: 20),
              start: CadVec3(-30 + i * 4 * math.sqrt2, -5),
              end: CadVec3(-20 + i * 4 * math.sqrt2, 5),
            ),
        ],
      );
      final found = _match(d)!;
      expect(found.cut, hasLength(2));
      expect(found.hatch, closeTo(4, 1e-9));
      final bare = _drawing(
        cut,
        change: (all) => [
          for (final e in all)
            if (e is! CadHatch) e,
        ],
      );
      expect(_match(bare)!.hatch, 3);
    });

    test('stays a picture when it is something else', () {
      final top = view(ViewDirection.top);
      expect(_match(_drawing(top, plate: _plate('PLATE', long: 90))), isNull);
      expect(_match(_drawing(top, change: (_) => const [])), isNull);
      List<CadEntity> more(List<CadEntity> all, String? linetype, double to) =>
          [
            ...all,
            CadLine(
              CadEntityProps(
                linetype: linetype == null
                    ? CadLinetypeRef.byLayer
                    : CadLinetypeRef.named(linetype),
              ),
              start: const CadVec3(-20, -5),
              end: CadVec3(to, -5),
            ),
          ];
      // Lines where bends start are left out here, unless there are many.
      expect(
        _match(_drawing(top, change: (a) => more(a, 'Continuous', 0))),
        isNotNull,
      );
      expect(_match(_drawing(top, change: (a) => more(a, null, 35))), isNull);
      // A dashed one, or a solid that isn't known, says that more is shown.
      expect(
        _match(_drawing(top, change: (a) => more(a, 'DASHED', 0))),
        isNull,
      );
      expect(
        _match(_drawing(top, isWhole: false, change: (a) => more(a, null, 0))),
        isNull,
      );
    });

    test('is none without its solids', () {
      final top = view(ViewDirection.top);
      ForeignView? of(CadDrawing d) => ForeignView.of(d.block('V')!, d);
      expect(of(_drawing(top, of: ['PLATE', 'GONE'])), isNull);
      expect(of(_drawing(top, plate: CadBlock('PLATE'))), isNull);
      final d = _drawing(top);
      expect(ForeignView.of(d.block('PLATE')!, d), isNull);
      expect(ForeignView.of(CadBlock('N', readView: () => null), d), isNull);
      expect(
        ForeignView.of(d.block('V')!.copyWith(source: 'known already'), d),
        isNull,
      );
    });
  });

  test('a plain view has the colour and lines of what it is in', () {
    final d = _drawing(ModelView(look: _at));
    final front = _look(ViewDirection.front);
    final drawn = ModelView(
      look: front,
      plain: true,
      cut: [front.origin, front.origin + front.x],
    ).draw(modelPieces(d.modelSpace, d.block));
    for (final e in drawn) {
      expect(e.props.layer, '0');
      expect(e.props.color, CadColor.byBlock);
    }
    final hatches = drawn.whereType<CadHatch>();
    expect(hatches.map((e) => e.props.lineweight).toSet(), {20});
  });
}
