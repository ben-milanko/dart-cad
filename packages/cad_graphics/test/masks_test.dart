// Wipeouts, endless lines, multilines and tolerances.
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

/// The first viewport of a sheet is the sheet itself.
const _sheet = CadViewport(
  _p,
  center: CadVec3.zero,
  width: 100,
  height: 100,
  viewCenter: CadVec3.zero,
  viewHeight: 100,
);
const _x = CadVec3(1, 0), _y = CadVec3(0, 1);

List<CadVec3> _box(double x0, double y0, double x1, double y1) => [
  CadVec3(x0, y0),
  CadVec3(x1, y0),
  CadVec3(x1, y1),
  CadVec3(x0, y1),
];

CadHatch _hatch(double x0, double y0, double x1, double y1) => CadHatch(
  _p,
  pattern: 'SOLID',
  solid: true,
  loops: [
    [for (final c in _box(x0, y0, x1, y1)) CadPolylineVertex(c.x, c.y)],
  ],
);

CadLine _line(double x0, double y0, double x1, double y1) =>
    CadLine(_p, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

CadDisplayList _model(
  List<CadEntity> entities, {
  Map<String, CadBlock>? blocks,
  Map<String, CadLinetype>? linetypes,
}) => CadDisplayListBuilder(
  CadDrawing(modelSpace: entities, blocks: blocks, linetypes: linetypes),
).buildModel();

void main() {
  group('masks', () {
    final mask = CadWipeout(_p, boundary: _box(0, 0, 10, 10));

    test('are filled with the paper, framed or not', () {
      final [_, fill as CadFill, frame as CadStroke] = _model([
        _line(0, 0, 10, 10),
        mask,
      ]).primitives;
      expect(fill.color, backgroundColor);
      expect((frame.closed, frame.color), (true, foregroundColor));
      expect(
        _model([
          CadWipeout(_p, boundary: _box(0, 0, 1, 1), frame: false),
          const CadWipeout(_p, boundary: [CadVec3.zero, _x]),
        ]).primitives,
        hasLength(1),
      );
    });

    test('fills over a fill over a mask stay over it', () {
      final under = _hatch(2, 2, 30, 30), over = _hatch(12, 12, 20, 20);
      final list = _model([mask, under, over]).primitives;
      expect(list.last.source, over);
    });

    test('hide fills before them, not fills after them', () {
      final before = _hatch(1, 1, 9, 9), after = _hatch(2, 2, 3, 3);
      final away = _hatch(20, 20, 30, 30);
      final list = _model([before, mask, after, away]).primitives;
      expect(
        [for (final p in list) p.source],
        [before, away, mask, mask, after],
      );
    });

    test('in a viewport and a block, stay in their turn', () {
      final d = CadDrawing(
        modelSpace: [
          CadInsert(
            _p,
            block: 'TAG',
            position: CadVec3.zero,
            attributes: const [
              CadText(_p, text: 'A-1', position: _x, height: 1),
            ],
          ),
        ],
        blocks: {
          'TAG': CadBlock('TAG', entities: [mask]),
          'Sheet': CadBlock(
            'Sheet',
            entities: const [
              _sheet,
              CadViewport(
                _p,
                center: CadVec3.zero,
                width: 100,
                height: 100,
                viewCenter: CadVec3.zero,
                viewHeight: 100,
              ),
            ],
          ),
        },
        layouts: const [CadLayout('Sheet', block: 'Sheet')],
      );
      final b = CadDisplayListBuilder(d);
      // The attribute is read against the mask of its block.
      final model = b.buildModel().primitives;
      expect(model.first.color, backgroundColor);
      expect(model.last, isA<CadTextRun>());
      final view = b
          .buildLayout(d.layouts.single)
          .primitives
          .whereType<CadClipGroup>()
          .single;
      expect(view.children.first.color, backgroundColor);
      expect(view.children.last, isA<CadTextRun>());
    });
  });

  group('endless lines', () {
    const ray = CadRay(_p, start: CadVec3(5, 5), direction: _x);
    const line = CadRay(
      _p,
      start: CadVec3(5, 5),
      direction: _y,
      bothWays: true,
    );

    test('go far past the drawing without counting to its extents', () {
      final list = _model([_line(0, 0, 30, 40), ray, line]);
      final [_, a as CadStroke, b as CadStroke] = list.primitives;
      expect(a.points, [5, 5, 5005, 5]);
      expect(b.points, [5, -4995, 5, 5005]);
      expect(a.endlessFrom, (5, 5));
      expect(list.bounds.maxX, 30);
      expect(a.bounds.maxX, 5);
      expect(a.reach.maxX, 5005);
    });

    test('alone, or drawn along with something else', () {
      final alone = _model([ray]).primitives.single as CadStroke;
      expect(alone.points[2], greaterThan(1e5));
      final around = CadBounds()
        ..add(0, 0)
        ..add(300, 400);
      final list = CadDisplayListBuilder(CadDrawing())
          .buildEntities([ray], around: around);
      expect((list.primitives.single as CadStroke).points[2], 50005);
    });

    test('dashed as far as dashes may go', () {
      CadDisplayList dashed(double size, double extent) => _model(
        [
          _line(0, 0, extent, 0),
          CadRay(
            _p.copyWith(linetype: CadLinetypeRef.named('D')),
            start: const CadVec3(5, 5),
            direction: _x,
            bothWays: true,
          ),
        ],
        linetypes: {
          'D': CadLinetype('D', pattern: [size, -size]),
        },
      );
      final s = dashed(1, 10).primitives.last as CadSegments;
      expect(s.endlessFrom, (5, 5));
      expect(s.bounds.minX, 5);
      expect(s.reach.width, greaterThan(100));
      // Too fine for the drawing: solid.
      expect(dashed(1e-6, 1e6).primitives.last, isA<CadStroke>());
    });

    test('seen end on, are a point', () {
      final p =
          _model([const CadRay(_p, start: _x, direction: CadVec3.unitZ)])
                  .primitives
                  .single
              as CadStroke;
      expect(p.points, [1, 0]);
    });

    test('in a sheet, keep their start', () {
      final d = CadDrawing(
        modelSpace: [
          _line(0, 0, 10, 10),
          ray,
          CadRay(
            _p.copyWith(linetype: CadLinetypeRef.named('D')),
            start: CadVec3.zero,
            direction: _y,
          ),
        ],
        linetypes: {
          'D': const CadLinetype('D', pattern: [1, -1]),
        },
        blocks: {
          for (final z in [1.0, 0.5])
            'S$z': CadBlock(
              'S$z',
              entities: [
                _sheet,
                CadViewport(
                  _p,
                  center: const CadVec3(50, 50),
                  width: 100,
                  height: 100,
                  viewCenter: CadVec3.zero,
                  viewHeight: 50,
                  viewDirection: CadVec3(1 - z, 0, z),
                ),
              ],
            ),
        },
        layouts: const [
          CadLayout('Plan', block: 'S1.0'),
          CadLayout('Tilted', block: 'S0.5'),
        ],
      );
      final b = CadDisplayListBuilder(d);
      for (final l in d.layouts) {
        final list = b.buildLayout(l);
        final view = list.primitives.whereType<CadClipGroup>().single;
        final [_, solid as CadStroke, dashes as CadSegments] = view.children;
        if (l.name == 'Plan') {
          expect(solid.endlessFrom, (60, 60));
          expect(dashes.endlessFrom, (50, 50));
        }
        final reach = solid.reach;
        expect(reach.width + reach.height, greaterThan(100));
      }
    });

    test('snap only to their start', () {
      final snap = CadSnapIndex(_model([_line(0, 0, 10, 0), ray]));
      expect(snap.nearest(5.1, 5, 1), isNotNull);
      expect(snap.nearest(1005, 5, 1), isNull);
    });
  });

  test('multilines and tolerances draw as their parts', () {
    const vertex = CadMLineVertex(
      CadVec3.zero,
      direction: _x,
      miter: _y,
      params: [
        [1, 0],
        [-1, 0],
      ],
    );
    final m = CadMLine(
      _p,
      style: const CadMLineStyle('S'),
      vertices: [
        vertex,
        CadMLineVertex(
          const CadVec3(10, 0),
          direction: _x,
          miter: _y,
          params: vertex.params,
        ),
      ],
    );
    const t = CadTolerance(
      _p,
      text: 'A',
      position: CadVec3.zero,
      textHeight: 2,
    );
    final list = _model([m, t]).primitives;
    expect(list.where((p) => p.source == m), hasLength(2));
    expect(
      list.where((p) => p.source == t).whereType<CadTextRun>(),
      hasLength(1),
    );
  });
}
