import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

SolidFeature _box(double x, double y, double z, {double hole = 0}) =>
    SolidFeature(
      kind: SolidKind.extrusion,
      sizes: {SolidSize.height: z},
      outline: rectangleLoop(0, 0, x, y),
      holes: [if (hole > 0) circleLoop(x / 4, y / 2, hole)],
    );

final _plate = PartSource.solids([_box(40, 20, 10, hole: 4)]);

/// The skin of a cube with sides of 10, as another program gives it.
CadBlock _cube(String name) {
  const c = [
    CadVec3(0, 0, 0), CadVec3(10, 0, 0), CadVec3(10, 10, 0), //
    CadVec3(0, 10, 0), CadVec3(0, 0, 10), CadVec3(10, 0, 10),
    CadVec3(10, 10, 10), CadVec3(0, 10, 10),
  ];
  return CadBlock(
    name,
    readSurfaces: () => [
      for (final f in const [
        [0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], //
        [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7],
      ])
        CadSurface(
          _p,
          points: [for (final i in f) c[i]],
          faces: const [
            [0, 1, 2, 3],
          ],
        ),
    ],
  );
}

CadDrawing _drawing(List<CadBlock> blocks, List<CadEntity> model) =>
    CadDrawing(blocks: {for (final b in blocks) b.name: b}, modelSpace: model);

void main() {
  List<ModelPiece> pieces(CadDrawing d) => modelPieces(d.modelSpace, d.block);
  void box(Iterable<ModelPiece> all, CadVec3 low, CadVec3 high) {
    final (lo, hi) = piecesBox(all, Frame3.world);
    expect((lo - low).length, closeTo(0, 1e-3), reason: '$lo');
    expect((hi - high).length, closeTo(0, 1e-3), reason: '$hi');
  }

  group('pieces', () {
    test('of designs, solids, loose faces and blocks of them', () {
      final d = _drawing(
        [
          _plate.block('PLATE')!,
          _cube('CUBE'),
          CadBlock(
            'BOTH',
            basePoint: const CadVec3(5, 0),
            entities: const [
              CadInsert(_p, block: 'PLATE', position: CadVec3.zero),
              CadInsert(_p, block: 'CUBE', position: CadVec3(50, 0)),
              CadInsert(_p, block: 'GONE', position: CadVec3.zero),
            ],
          ),
          CadBlock(
            'FLAT',
            entities: const [CadPoint(_p, position: CadVec3.zero)],
          ),
        ],
        const [
          CadInsert(_p, block: 'BOTH', position: CadVec3(105, 0)),
          CadInsert(_p, block: 'FLAT', position: CadVec3.zero),
          CadFace(
            _p,
            corners: [
              CadVec3(0, 0, 90), CadVec3(1, 0, 90), //
              CadVec3(0, 1, 90), CadVec3(0, 1, 90),
            ],
          ),
        ],
      );
      final all = pieces(d);
      expect(all, hasLength(3));
      expect(all[0].mesh.triangleCount, 1);
      box([all[1]], const CadVec3(100, 0), const CadVec3(140, 20, 10));
      box([all[2]], const CadVec3(150, 0), const CadVec3(160, 10, 10));
      expect(all[1].rounds, isNotNull);
      expect(all[2].rounds, isNull);
      // The second time from what is known.
      expect(pieces(d)[1].mesh.triangles, same(all[1].mesh.triangles));
    });

    test('repeated, stretched and in a mirror', () {
      final d = _drawing(
        [_plate.block('PLATE')!],
        const [
          CadInsert(
            _p,
            block: 'PLATE',
            position: CadVec3.zero,
            rows: 2,
            columns: 3,
            rowSpacing: 30,
            columnSpacing: 50,
          ),
          CadInsert(
            _p,
            block: 'PLATE',
            position: CadVec3(-100, 0),
            scale: CadVec3(-1, 1, 1),
          ),
          CadInsert(
            _p,
            block: 'PLATE',
            position: CadVec3(0, 100),
            scale: CadVec3(2, 1, 1),
          ),
        ],
      );
      final all = pieces(d);
      expect(all, hasLength(8));
      box(all.take(6), CadVec3.zero, const CadVec3(140, 50, 10));
      for (final p in all) {
        expect(p.mesh.isClosed, isTrue);
        expect(p.mesh.volume, greaterThan(0));
      }
      expect(all[7].mesh.volume, closeTo(2 * all[0].mesh.volume, 1e-6));
      List<CadEntity> seen(ModelPiece p) =>
          projectPieces([p], ViewDirection.top.frame).lines[ViewLine.visible]!;
      expect(
        seen(all[6]).whereType<CadCircle>().single.radius,
        closeTo(4, 1e-6),
      );
      // A circle that is stretched isn't one.
      expect(seen(all[7]).whereType<CadCircle>(), isEmpty);
    });

    test('of a design that lies elsewhere in its block', () {
      final moved = _plate.copyWith(
        frame: Frame3(
          const CadVec3(0, 0, 100),
          Frame3.world.x,
          Frame3.world.y,
          Frame3.world.z,
        ),
      );
      final d = _drawing(
        [moved.block('PLATE')!],
        const [CadInsert(_p, block: 'PLATE', position: CadVec3.zero)],
      );
      final all = pieces(d);
      box(all, const CadVec3(0, 0, 100), const CadVec3(40, 20, 110));
      expect(all.single.rounds!.solids.single.bounds.lo.z, closeTo(100, 0.2));
    });

    test('of a design that is broken, from its picture', () {
      final good = _plate.block('PLATE')!;
      final d = _drawing(
        [
          CadBlock(
            'PLATE',
            entities: good.entities,
            source: PartSource(
              id: 'x',
              kind: PartSource.solidsKind,
              data: const {
                'solids': [<String, Object?>{}],
              },
            ).encode(),
          ),
        ],
        const [CadInsert(_p, block: 'PLATE', position: CadVec3.zero)],
      );
      box(pieces(d), CadVec3.zero, const CadVec3(40, 20, 10));
    });

    test('a block that holds itself ends', () {
      final d = _drawing(
        [
          CadBlock(
            'LOOP',
            entities: const [
              CadInsert(_p, block: 'LOOP', position: CadVec3(1, 0)),
            ],
          ),
        ],
        const [CadInsert(_p, block: 'LOOP', position: CadVec3.zero)],
      );
      expect(pieces(d), isEmpty);
      expect(designsIn(d.modelSpace, d.block), isEmpty);
      expect(piecesBox(const [], Frame3.world), (CadVec3.zero, CadVec3.zero));
    });
  });

  test('one part hides another, and each is cut on its own', () {
    final d = _drawing(
      [_plate.block('PLATE')!, _cube('CUBE')],
      const [
        CadInsert(_p, block: 'PLATE', position: CadVec3.zero),
        CadInsert(_p, block: 'CUBE', position: CadVec3(20, 30)),
        CadInsert(_p, block: 'CUBE', position: CadVec3(20, -90)),
      ],
    );
    final all = pieces(d);
    final front = projectPieces(all.take(2), ViewDirection.front.frame);
    // The cube is right behind the plate; so are the sides of the hole.
    expect(front.lines[ViewLine.hidden]!.whereType<CadLine>(), hasLength(4));

    final f = ViewDirection.front.frame;
    final cut = projectPieces(
      all,
      f,
      section: Frame3(const CadVec3(0, 10), f.x, f.y, f.z),
    );
    // Through the hole: two pieces of the plate. The cube behind is whole,
    // the one in front is gone.
    expect(cut.regions, hasLength(2));
    expect(projectPieces(const [], f).lines, isEmpty);
  });

  group('a view', () {
    final view = ModelView(
      look: ViewDirection.right.frame,
      shows: [
        ViewedPart.of(
          const CadInsert(
            _p,
            block: 'PLATE',
            position: CadVec3(1, 2, 3),
            rotation: 1,
          ),
        ),
      ],
      hidden: false,
      dashes: 5,
      plain: true,
    );

    test('is kept in the source of its block', () {
      final text = view.source(CadUnits.millimeters, uses: ['a']).encode();
      final back = ModelView.decode(text)!;
      expect(back.toJson(), view.toJson());
      expect((back.look.z - view.look.z).length, lessThan(1e-12));
      expect(PartSource.decode(text)!.uses, ['a']);
      expect(ModelView.decode(_plate.encode()), isNull);
      expect(ModelView.decode(null), isNull);
      for (final (key, value) in [
        ('look', [1, 2]),
        ('hatch', 0),
        ('shows', 5),
        (
          'cut',
          [
            [0, 0, 0],
          ],
        ),
        ('text', 0),
        (
          'shows',
          [
            {
              'block': 'A',
              'at': <num>[1],
            },
          ],
        ),
      ]) {
        final bad = PartSource(
          id: 'x',
          kind: ModelView.kind,
          data: {...view.toJson(), key: value},
        );
        expect(ModelView.decode(bad.encode()), isNull, reason: key);
      }
    });

    test('changes one thing at a time', () {
      final other = view.copyWith(
        look: ViewDirection.top.frame,
        shows: const [],
        hidden: true,
        tangent: false,
        dashes: 2,
      );
      expect(other.look.z, CadVec3.unitZ);
      expect(
        (other.shows, other.hidden, other.tangent, other.dashes),
        (const <ViewedPart>[], true, false, 2),
      );
      expect(other.copyWith().toJson(), other.toJson());
    });

    test('finds its parts, those that moved too', () {
      CadInsert at(double x, [String block = 'PLATE']) =>
          CadInsert(_p, block: block, position: CadVec3(x, 0));
      final two = ModelView(
        look: Frame3.world,
        shows: [ViewedPart.of(at(0)), ViewedPart.of(at(100))],
      );
      final here = at(100), moved = at(7), far = at(500), other = at(1, 'B');
      expect(two.of([far, other, here, moved]), [here, moved]);
      expect(two.of([here]), [here]);
      expect(two.of([other]), isNull);
      expect(two.copyWith(shows: []).of([other]), [other]);
      expect(
        ViewedPart.of(here).isAt(
          CadInsert(
            _p,
            block: 'plate',
            position: here.position,
            rotation: 2 * math.pi,
          ),
        ),
        isTrue,
      );
    });
  });

  test('the edge of a hole with a pin in it is one line', () {
    final d = _drawing(
      [
        PartSource.solids([_box(40, 40, 8, hole: 6)]).block('LID')!,
        PartSource.solids([
          SolidFeature(
            kind: SolidKind.extrusion,
            sizes: const {SolidSize.height: 20},
            outline: circleLoop(0, 0, 6),
          ),
        ]).block('PIN')!,
      ],
      const [
        CadInsert(_p, block: 'LID', position: CadVec3.zero),
        // Turned a little, so that the steps of the two don't meet.
        CadInsert(_p, block: 'PIN', position: CadVec3(10, 20), rotation: 0.05),
      ],
    );
    final v = projectPieces(pieces(d), ViewDirection.isoSouthEast.frame);
    // The top of the pin and the front half of the hole.
    final seen = v.lines[ViewLine.visible]!.whereType<CadEllipse>().toList();
    expect(seen, hasLength(2));
    expect(
      seen.map((e) => e.endParam - e.startParam).reduce(math.min),
      closeTo(math.pi, 0.2),
    );
  });

  group('a section', () {
    // A plate with a hole at 10, 10 and a cube beside it.
    final d = _drawing(
      [_plate.block('PLATE')!, _cube('CUBE')],
      const [
        CadInsert(_p, block: 'PLATE', position: CadVec3.zero),
        CadInsert(_p, block: 'CUBE', position: CadVec3(50, 5)),
      ],
    );
    final all = pieces(d);
    final f = ViewDirection.front.frame;
    double area(PartView v) => v.regions.fold(
      0,
      (n, r) =>
          n +
          loopArea(r.outer) -
          r.holes.fold(0, (m, h) => m + loopArea(h).abs()),
    );
    List<double> uprights(PartView v) => {
      for (final e in v.lines[ViewLine.visible]!)
        if (e is CadLine && (e.start.x - e.end.x).abs() < 1e-6)
          (e.start.x * 1e3).round() / 1e3,
    }.toList()..sort();

    test('right through', () {
      final v = projectPieces(
        all,
        f,
        path: SectionPath.through(const [
          CadVec3(-5, 10),
          CadVec3(70, 10),
        ], f.z),
      );
      // The plate less the hole, and the cube.
      expect(area(v), closeTo((40 - 8) * 10 + 100, 1e-3));
      expect(v.owners.toSet(), {0, 1});
      expect(uprights(v), [0, 6, 14, 40, 50, 60]);
    });

    test('as far as the middle', () {
      final v = projectPieces(
        all,
        f,
        path: SectionPath.through(
          const [CadVec3(-5, 10), CadVec3(20, 10)],
          f.z,
          half: true,
        ),
      );
      expect(area(v), closeTo((20 - 8) * 10, 1e-3));
      expect(v.owners.toSet(), {0});
      // No line where the cut ends.
      expect(uprights(v), [0, 6, 14, 40, 50, 60]);
    });

    test('with a step', () {
      final v = projectPieces(
        all,
        f,
        path: SectionPath.through(const [
          CadVec3(-5, 10),
          CadVec3(20, 10),
          CadVec3(20, 2),
          CadVec3(70, 2),
        ], f.z),
      );
      // The cube is behind the second half.
      expect(area(v), closeTo((40 - 8) * 10, 1e-3));
      expect(uprights(v), [0, 6, 14, 40, 50, 60]);
      // From behind, it is cut away.
      final back = ViewDirection.back.frame;
      final other = projectPieces(
        all,
        back,
        path: SectionPath.through(const [
          CadVec3(-5, 10),
          CadVec3(20, 10),
          CadVec3(20, 2),
          CadVec3(70, 2),
        ], back.z),
      );
      expect(uprights(other), [-40, -14, -6, 0]);
    });

    test('with its name, and its line on another view', () {
      final view = ModelView(
        look: f,
        cut: const [CadVec3(-5, 10), CadVec3(70, 10)],
        label: 'B',
        textHeight: 2,
      );
      final back = ModelView.decode(
        view.source(CadUnits.millimeters).encode(),
      )!;
      expect(back.toJson(), view.toJson());
      expect(back.copyWith(hidden: false).cut, view.cut);
      final drawn = back.draw(all);
      final text = drawn.whereType<CadText>().single;
      expect(text.text, 'B-B');
      expect(text.position, const CadVec3(30, -4));
      final hatches = drawn.whereType<CadHatch>().toList();
      expect(
        hatches.first.patternLines.single.angle,
        closeTo(math.pi / 4, 1e-9),
      );
      expect(
        hatches.last.patternLines.single.angle,
        closeTo(3 * math.pi / 4, 1e-9),
      );

      final line = view.mark(ModelView(look: ViewDirection.top.frame));
      expect(line.whereType<CadText>().map((t) => t.text), ['B', 'B']);
      // The arrows point the way it looks, away from the viewer.
      final [cut, arrow, _] = [...line.whereType<CadPolyline>()];
      expect(cut.vertices.map((v) => (v.x, v.y)), [(-5, 10), (70, 10)]);
      expect(arrow.vertices.last.y, greaterThan(arrow.vertices.first.y));
      expect(ModelView.chain(2).pattern.first, 16);
    });
  });

  test('a view is drawn again when a part changes', () {
    final cube = _cube('CUBE');
    final d = _drawing(
      [_plate.block('PLATE')!, cube],
      const [
        CadInsert(_p, block: 'PLATE', position: CadVec3.zero),
        CadInsert(_p, block: 'CUBE', position: CadVec3(100, 0)),
        CadInsert(
          CadEntityProps(visible: false),
          block: 'CUBE',
          position: CadVec3(900, 0),
        ),
      ],
    );
    final view = ModelView(look: ViewDirection.front.frame);
    final shown = shownModel(d);
    expect(shown, hasLength(2));
    final uses = designsIn(shown, d.block);
    expect(uses, {_plate.id});
    d.blocks['VIEW1'] = CadBlock(
      'VIEW1',
      entities: view.draw(modelPieces(shown, d.block)),
      source: view.source(CadUnits.millimeters, uses: [...uses]).encode(),
    );
    // One whose parts are gone stays as it was.
    d.blocks['VIEW2'] = CadBlock(
      'VIEW2',
      source: view
          .copyWith(
            shows: [
              ViewedPart.of(
                const CadInsert(_p, block: 'NONE', position: CadVec3.zero),
              ),
            ],
          )
          .source(CadUnits.millimeters, uses: [_plate.id])
          .encode(),
    );
    final taller = _plate.copyWith(
      data: PartSource.solids([_box(40, 20, 35)]).data,
    );
    final change = changePart(d, taller, builders: modelViewBuilders(d));
    expect(change.blocks.map((b) => b.name), ['PLATE', 'VIEW1']);
    final top = change.blocks.last.entities
        .whereType<CadLine>()
        .map((l) => math.max(l.start.y, l.end.y))
        .reduce(math.max);
    expect(top, closeTo(35, 1e-6));
    expect(change.blocks.last.source, d.blocks['VIEW1']!.source);
  });

  test('a view knows a part by the new name of its block', () {
    const at = CadInsert(_p, block: 'CUBE', position: CadVec3(5, 0));
    final d = _drawing([_plate.block('PLATE')!, _cube('CUBE')], const [at]);
    final view = ModelView(
      look: ViewDirection.front.frame,
      shows: [
        ViewedPart.of(at),
        ViewedPart.of(
          const CadInsert(_p, block: 'PLATE', position: CadVec3.zero),
        ),
      ],
    );
    final source = view.source(CadUnits.millimeters, uses: ['x']);
    d.blocks['VIEW'] = CadBlock('VIEW', source: source.encode());
    expect(designsNaming(d, 'NONE', 'Die'), isEmpty);
    final now = designsNaming(d, 'cube', 'Die').single;
    expect(now.name, 'VIEW');
    final kept = PartSource.decode(now.source)!;
    expect(kept.id, source.id);
    expect(kept.uses, ['x']);
    final shows = ModelView.decode(now.source)!.shows;
    expect([for (final p in shows) p.block], ['Die', 'PLATE']);
    expect(shows.first.isAt(at), isFalse);
    expect(shows.first.position, at.position);
  });
}
