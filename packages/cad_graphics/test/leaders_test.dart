import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
const _line = [CadVec3.zero, CadVec3(10, 0), CadVec3(14, 0)];

List<CadPrimitive> _model(CadEntity e, {Map<String, CadBlock>? blocks}) =>
    CadDisplayListBuilder(CadDrawing(modelSpace: [e], blocks: blocks))
        .buildModel()
        .primitives;

CadBlock _arrow(String name) => CadBlock(
  name,
  entities: [
    const CadLine(
      CadEntityProps(color: CadColor.byBlock),
      start: CadVec3.zero,
      end: CadVec3(-1, 0),
    ),
  ],
);

Matcher _points(List<double> xy) =>
    pairwiseCompare(xy, (double a, double b) => (a - b).abs() < 1e-9, 'near');

void main() {
  test('a filled arrowhead on the first vertex', () {
    final [line as CadStroke, arrow as CadFill] = _model(
      const CadLeader(_p, vertices: _line, arrowSize: 3),
    );
    expect(line.points, _points([0, 0, 10, 0, 14, 0]));
    expect(arrow.rings.single, _points([0, 0, 3, 0.5, 3, -0.5]));
  });

  test('no arrowhead when it is off, or has no room', () {
    for (final l in const [
      CadLeader(_p, vertices: _line, arrow: false),
      CadLeader(_p, vertices: _line, arrowSize: 6),
      CadLeader(_p, vertices: _line, arrowSize: 1, arrowBlock: '_None'),
    ]) {
      expect(_model(l).single, isA<CadStroke>());
    }
    expect(_model(const CadLeader(_p, vertices: [CadVec3.zero])), isEmpty);
  });

  test('an arrowhead block, with the line cut back behind it', () {
    const red = CadEntityProps(color: CadIndexColor(1));
    CadLeader leader(String block, [CadVec3 normal = CadVec3.unitZ]) =>
        CadLeader(
          red,
          vertices: _line,
          arrowSize: 2,
          arrowBlock: block,
          normal: normal,
        );
    final [line as CadStroke, arrow as CadStroke] = _model(
      leader('_Dot'),
      blocks: {'_DOT': _arrow('_DOT')},
    );
    expect(line.points, _points([2, 0, 10, 0, 14, 0]));
    // The block points along +X, so it is turned around.
    expect(arrow.points, _points([0, 0, 2, 0]));
    expect(arrow.color, const CadIndexColor(1).rgb);

    final tick = _model(
      leader('_Oblique'),
      blocks: {'_OBLIQUE': _arrow('_OBLIQUE')},
    );
    expect((tick.first as CadStroke).points, _points([0, 0, 10, 0, 14, 0]));

    // Seen from below, it still lies along the line.
    final under = _model(
      leader('_Dot', const CadVec3(0, 0, -1)),
      blocks: {'_DOT': _arrow('_DOT')},
    );
    expect((under.last as CadStroke).points, _points([0, 0, 2, 0]));

    // A block the drawing lacks gives the usual arrowhead.
    expect(_model(leader('_Gone')).last, isA<CadFill>());
  });

  test('a splined leader curves through its vertices', () {
    final [line as CadStroke, arrow as CadFill] = _model(
      const CadLeader(
        _p,
        vertices: [CadVec3.zero, CadVec3(10, 10), CadVec3(20, 0)],
        splined: true,
        arrowSize: 1,
      ),
    );
    expect(line.points.length, greaterThan(20));
    expect(arrow.rings.single.take(2), [0, 0]);

    final cut = _model(
      const CadLeader(
        _p,
        vertices: [CadVec3.zero, CadVec3(10, 10), CadVec3(20, 0)],
        splined: true,
        arrowSize: 1,
        arrowBlock: 'A',
      ),
      blocks: {'A': _arrow('A')},
    );
    final start = (cut.first as CadStroke).points;
    expect(
      math.sqrt(start[0] * start[0] + start[1] * start[1]),
      closeTo(1, 0.1),
    );
  });

  group('images', () {
    CadImage image({
      String path = r'C:\plans\site.png',
      List<CadVec3> clip = const [],
      bool clipped = true,
      double height = 40,
      int displayFlags = 7,
      bool frame = true,
    }) => CadImage(
      _p,
      path: path,
      position: const CadVec3(100, 0),
      u: const CadVec3(0, 0.5),
      v: const CadVec3(-0.5, 0),
      pixelWidth: 80,
      pixelHeight: height,
      clip: clip,
      clipped: clipped,
      displayFlags: displayFlags,
      frame: frame,
      fade: 20,
    );
    CadStroke frameOf(CadImage e) => _model(e).whereType<CadStroke>().single;

    test('show their picture beneath their outline', () {
      final [raster as CadRaster, frame as CadStroke] = _model(image());
      final name = raster.name!;
      expect(raster.behind, isTrue);
      expect(raster.file, 'site.png');
      expect((raster.x, raster.y), (100, 0));
      expect((raster.across, raster.up), ((0, 40), (-20, 0)));
      expect(raster.outline, frame.points);
      expect(raster.fade, 20);
      expect(raster.bounds.minX, 80);
      expect(raster.bounds.maxY, 40);
      expect(frame.closed, isTrue);
      expect(frame.points, _points([100, 0, 100, 40, 80, 40, 80, 0]));
      expect(name.text, 'site.png');
      expect((name.x, name.y), (90, 20));
      expect(name.rotation, closeTo(math.pi / 2, 1e-12));
      expect(name.height, closeTo(2.5, 1e-12));
      expect(name.anchorX, CadTextAnchorX.center);
    });

    test('are cut to their clip boundary, which counts from the top', () {
      const box = [CadVec3(-0.5, -0.5), CadVec3(9.5, 19.5)];
      final frame = frameOf(image(clip: box));
      expect(frame.points, _points([80, 0, 80, 5, 90, 5, 90, 0]));
      const poly = [...box, CadVec3(-0.5, 19.5)];
      final three = frameOf(image(clip: poly));
      expect(three.points, hasLength(6));
      final whole = frameOf(image(clip: box, clipped: false));
      expect(whole.points, hasLength(8));
      expect(whole.points[3], 40);
    });

    test('without a name or a size show only the outline', () {
      for (final e in [image(path: ''), image(height: 0)]) {
        expect((_model(e).first as CadRaster).name, isNull);
      }
    });

    test('without a frame show only the picture', () {
      expect(_model(image(frame: false)).single, isA<CadRaster>());
    });

    test('that are switched off keep their outline', () {
      expect(_model(image(displayFlags: 0)).single, isA<CadStroke>());
    });

    test('turn with a layout viewport', () {
      CadDisplayList sheet(CadImage e) {
        final layout = CadLayout('Sheet', block: '*PAPER_SPACE');
        const view = CadViewport(
          _p,
          center: CadVec3(50, 50),
          width: 100,
          height: 100,
          viewCenter: CadVec3(90, 20),
          viewHeight: 200,
          twist: math.pi / 2,
        );
        return CadDisplayListBuilder(
          CadDrawing(
            modelSpace: [e],
            layouts: [layout],
            blocks: {
              layout.block: CadBlock(layout.block, entities: [view, view]),
            },
          ),
        ).buildLayout(layout);
      }

      List<CadRaster> rasters(CadDisplayList l) => [
        for (final p in l.primitives)
          if (p is CadClipGroup) ...p.children.whereType<CadRaster>(),
      ];
      final cached = rasters(sheet(image())).single;
      expect(rasters(sheet(image(path: ''))).single.name, isNull);
      CadDisplayListBuilder.planViewportCache = false;
      addTearDown(() => CadDisplayListBuilder.planViewportCache = true);
      final direct = rasters(sheet(image())).single;
      expect(cached.across.$1, closeTo(direct.across.$1, 1e-9));
      expect(cached.across.$2, closeTo(direct.across.$2, 1e-9));
      expect(cached.up.$1, closeTo(direct.up.$1, 1e-9));
      expect(cached.x, closeTo(direct.x, 1e-9));
      expect(cached.y, closeTo(direct.y, 1e-9));
      expect(cached.name!.text, 'site.png');
      expect(cached.up.$2.abs(), closeTo(10, 1e-9));
    });
  });
}
