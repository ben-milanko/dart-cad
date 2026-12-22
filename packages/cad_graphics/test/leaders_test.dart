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
    );

    test('show their outline and file name', () {
      final [frame as CadStroke, name as CadTextRun] = _model(image());
      expect(frame.closed, isTrue);
      expect(frame.points, _points([100, 0, 100, 40, 80, 40, 80, 0]));
      expect(name.text, 'site.png');
      expect((name.x, name.y), (90, 20));
      expect(name.rotation, closeTo(math.pi / 2, 1e-12));
      expect(name.height, closeTo(2.5, 1e-12));
      expect(name.anchorX, CadTextAnchorX.center);
    });

    test('are cut to their clip boundary', () {
      const box = [CadVec3(-0.5, -0.5), CadVec3(9.5, 19.5)];
      final frame = _model(image(clip: box)).first as CadStroke;
      expect(frame.points, _points([100, 0, 100, 5, 90, 5, 90, 0]));
      const poly = [...box, CadVec3(-0.5, 19.5)];
      final three = _model(image(clip: poly)).first as CadStroke;
      expect(three.points, hasLength(6));
      final whole = _model(image(clip: box, clipped: false)).first;
      expect((whole as CadStroke).points, hasLength(8));
      expect(whole.points[3], 40);
    });

    test('without a name or a size show only the outline', () {
      expect(_model(image(path: '')), hasLength(1));
      expect(_model(image(height: 0)), hasLength(1));
    });
  });
}
