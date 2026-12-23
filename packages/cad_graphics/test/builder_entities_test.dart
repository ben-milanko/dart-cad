import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadDrawing _drawing(
  List<CadEntity> model, {
  Map<String, CadBlock>? blocks,
  Map<String, CadLayer>? layers,
  Map<String, CadLinetype>? linetypes,
  Map<String, CadTextStyle>? textStyles,
  List<CadLayout>? layouts,
}) => CadDrawing(
  modelSpace: model,
  blocks: blocks,
  layouts: layouts,
  linetypes: linetypes,
  textStyles: textStyles,
  layers:
      layers ??
      {
        '0': const CadLayer('0'),
        'RED': const CadLayer('RED', color: CadIndexColor(1), lineweight: 35),
        'TRUE': const CadLayer('TRUE', color: CadTrueColor(0x123456)),
        'DASH': const CadLayer('DASH', linetype: 'dashed'),
      },
);

List<CadPrimitive> _model(
  List<CadEntity> model, {
  Map<String, CadBlock>? blocks,
  Map<String, CadLinetype>? linetypes,
  Map<String, CadTextStyle>? textStyles,
}) => CadDisplayListBuilder(
  _drawing(model, blocks: blocks, linetypes: linetypes, textStyles: textStyles),
).buildModel().primitives;

Matcher _closeXY(double x, double y) => isA<CadTextRun>()
    .having((t) => t.x, 'x', closeTo(x, 1e-9))
    .having((t) => t.y, 'y', closeTo(y, 1e-9));

void main() {
  group('colours and lineweights', () {
    test('every colour kind resolves', () {
      final prims = _model([
        const CadPoint(
          CadEntityProps(color: CadTrueColor(0xABCDEF)),
          position: CadVec3(1, 1),
        ),
        const CadPoint(
          CadEntityProps(color: CadIndexColor(7)),
          position: CadVec3(1, 1),
        ),
        const CadPoint(
          CadEntityProps(color: CadIndexColor(5)),
          position: CadVec3(1, 1),
        ),
        const CadPoint(CadEntityProps(layer: 'TRUE'), position: CadVec3.zero),
        const CadPoint(CadEntityProps(layer: 'NONE'), position: CadVec3.zero),
        // ByBlock at the top level takes the foreground.
        const CadPoint(
          CadEntityProps(color: CadColor.byBlock),
          position: CadVec3.zero,
        ),
      ]);
      expect(prims.map((p) => p.color).toList(), [
        0xABCDEF,
        foregroundColor,
        0x0000FF,
        0x123456,
        foregroundColor,
        foregroundColor,
      ]);
      expect((prims.first as CadStroke).length, 1);
    });

    test('opacity, own and by layer and block', () {
      const point = CadPoint(
        CadEntityProps(opacity: CadOpacity.byBlock),
        position: CadVec3.zero,
      );
      final d = _drawing(
        [
          const CadPoint(CadEntityProps(opacity: 38), position: CadVec3.zero),
          const CadPoint(CadEntityProps(layer: 'F'), position: CadVec3.zero),
          const CadPoint(CadEntityProps(), position: CadVec3.zero),
          point, // nothing around it
          const CadInsert(
            CadEntityProps(opacity: 100),
            block: 'B',
            position: CadVec3.zero,
          ),
          const CadSolid(
            CadEntityProps(opacity: 38),
            corners: [
              CadVec3.zero,
              CadVec3(1, 0),
              CadVec3(1, 1),
              CadVec3(1, 1),
            ],
          ),
          const CadWipeout(
            CadEntityProps(opacity: 38),
            boundary: [CadVec3.zero, CadVec3(1, 0), CadVec3(1, 1)],
            frame: false,
          ),
        ],
        layers: {
          '0': const CadLayer('0'),
          'F': const CadLayer('F', opacity: 64),
        },
        blocks: {
          'B': CadBlock(
            'B',
            entities: [
              point,
              const CadPoint(CadEntityProps(), position: CadVec3.zero),
            ],
          ),
        },
      );
      final list = CadDisplayListBuilder(d).buildModel().primitives;
      int of(int i) =>
          list.firstWhere((p) => identical(p.source, d.modelSpace[i])).opacity;
      expect(
        [for (var i = 0; i < 7; i++) of(i)],
        [38, 64, 255, 255, 100, 38, 255],
      );
      expect(
        [
          for (final p in list)
            if (identical(p.source, d.modelSpace[4])) p.opacity,
        ],
        [100, 255],
      );
    });

    test('logical lineweights', () {
      final prims = _model([
        const CadLine(
          CadEntityProps(layer: 'RED'),
          start: CadVec3.zero,
          end: CadVec3(1, 0),
        ),
        const CadLine(
          CadEntityProps(layer: 'NONE'),
          start: CadVec3.zero,
          end: CadVec3(1, 0),
        ),
        const CadLine(
          CadEntityProps(lineweight: 50),
          start: CadVec3.zero,
          end: CadVec3(1, 0),
        ),
        const CadLine(
          CadEntityProps(lineweight: CadLineweight.byBlock),
          start: CadVec3.zero,
          end: CadVec3(1, 0),
        ),
      ]);
      expect(prims.map((p) => (p as CadStroke).lineweight).toList(), [
        35,
        0,
        50,
        0,
      ]);
    });

    test('viewports nested in blocks draw nothing', () {
      final prims = _model(
        [const CadInsert(_p, block: 'V', position: CadVec3.zero)],
        blocks: {
          'V': CadBlock(
            'V',
            entities: [
              const CadViewport(
                _p,
                center: CadVec3.zero,
                width: 1,
                height: 1,
                viewCenter: CadVec3.zero,
                viewHeight: 1,
              ),
            ],
          ),
        },
      );
      expect(prims, isEmpty);
    });

    test('invisible entities and model-space viewports draw nothing', () {
      final prims = _model([
        const CadLine(
          CadEntityProps(visible: false),
          start: CadVec3.zero,
          end: CadVec3(1, 0),
        ),
        const CadViewport(
          _p,
          center: CadVec3.zero,
          width: 1,
          height: 1,
          viewCenter: CadVec3.zero,
          viewHeight: 1,
        ),
      ]);
      expect(prims, isEmpty);
    });
  });

  group('curves', () {
    test('circle is closed and follows its normal', () {
      final s =
          _model([
                const CadCircle(
                  _p,
                  center: CadVec3(1, 0),
                  radius: 1,
                  normal: CadVec3(0, 0, -1),
                ),
              ]).single
              as CadStroke;
      expect(s.closed, isTrue);
      // OCS (1,0) under a -Z normal is WCS (-1,0).
      expect(s.bounds.minX, closeTo(-2, 1e-9));
      expect(s.bounds.maxX, closeTo(0, 1e-9));
    });

    test('arc', () {
      final s =
          _model([
                const CadArc(
                  _p,
                  center: CadVec3.zero,
                  radius: 2,
                  startAngle: 0,
                  endAngle: math.pi,
                ),
              ]).single
              as CadStroke;
      expect(s.closed, isFalse);
      expect(s.bounds.minY, closeTo(0, 1e-9));
      expect(s.bounds.maxY, closeTo(2, 1e-9));
    });

    test('ellipses: full, zero-length params and partial', () {
      final prims = _model([
        const CadEllipse(
          _p,
          center: CadVec3.zero,
          majorAxis: CadVec3(2, 0),
          ratio: 0.5,
        ),
        const CadEllipse(
          _p,
          center: CadVec3.zero,
          majorAxis: CadVec3(2, 0),
          ratio: 0.5,
          startParam: 1,
          endParam: 1,
        ),
        const CadEllipse(
          _p,
          center: CadVec3.zero,
          majorAxis: CadVec3(2, 0),
          ratio: 0.5,
          startParam: 0,
          endParam: math.pi,
        ),
      ]).cast<CadStroke>();
      expect(prims.map((s) => s.closed).toList(), [true, true, false]);
      expect(prims[0].bounds.maxY, closeTo(1, 1e-9));
      expect(prims[2].bounds.minY, closeTo(0, 1e-9));
    });

    test('closed spline', () {
      final s =
          _model([
                const CadSpline(
                  _p,
                  degree: 1,
                  controlPoints: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(0, 1)],
                  knots: [0, 0, 1, 2, 2],
                  closed: true,
                ),
              ]).single
              as CadStroke;
      expect(s.closed, isTrue);
      expect(s.bounds.maxX, closeTo(1, 1e-9));
    });
  });

  group('polylines', () {
    test('empty polyline draws nothing', () {
      expect(_model([const CadPolyline(_p, vertices: [])]), isEmpty);
    });

    test('3D polyline keeps WCS vertices and ignores bulges', () {
      final s =
          _model([
                const CadPolyline(
                  _p,
                  is3d: true,
                  closed: true,
                  vertices: [
                    CadPolylineVertex(0, 0, z: 5, bulge: 1),
                    CadPolylineVertex(3, 4, z: 6),
                  ],
                ),
              ]).single
              as CadStroke;
      expect(s.length, 2);
      expect(s.closed, isTrue);
    });

    test('closed 2D polyline with bulge and elevation', () {
      final s =
          _model([
                const CadPolyline(
                  _p,
                  closed: true,
                  elevation: 3,
                  vertices: [
                    CadPolylineVertex(0, 0),
                    CadPolylineVertex(2, 0, bulge: 1),
                  ],
                ),
              ]).single
              as CadStroke;
      expect(s.closed, isTrue);
      // The closing segment bulges: a semicircle from (2,0) back to (0,0)
      // counter-clockwise, through (1,1).
      expect(s.bounds.maxY, closeTo(1, 1e-9));
    });

    test('constant width becomes filled quads', () {
      final prims = _model([
        const CadPolyline(
          _p,
          constantWidth: 2,
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(10, 0),
            CadPolylineVertex(10, 0), // zero-length segment is skipped
          ],
        ),
      ]);
      expect(prims, hasLength(1));
      final f = prims.single as CadFill;
      expect(f.bounds.minY, closeTo(-1, 1e-9));
      expect(f.bounds.maxY, closeTo(1, 1e-9));
    });

    test('tapered, bulged, closed wide polyline', () {
      final prims = _model([
        const CadPolyline(
          _p,
          closed: true,
          vertices: [
            CadPolylineVertex(0, 0, startWidth: 1, endWidth: 3, bulge: 0.5),
            CadPolylineVertex(10, 0),
          ],
        ),
      ]);
      expect(prims, hasLength(2));
      expect(prims.every((p) => p is CadFill), isTrue);
    });

    test('a band knows how thick it is, also in a block', () {
      const line = CadPolyline(
        _p,
        constantWidth: 0.5,
        vertices: [CadPolylineVertex(5000, 0), CadPolylineVertex(5100, 0)],
      );
      final own = _model([line]).single as CadFill;
      expect(own.isBand, isTrue);
      expect(own.thickness, closeTo(0.5, 0.01));
      const ring = CadPolyline(
        _p,
        closed: true,
        constantWidth: 0.5,
        vertices: [
          CadPolylineVertex(0, 0, bulge: 1),
          CadPolylineVertex(100, 0, bulge: 1),
        ],
      );
      final whole = _model([ring]).single as CadFill;
      expect(whole.isBand, isTrue);
      expect(whole.thickness, closeTo(0.5, 0.01));
      expect(
        CadFill('0', 0, [
          Float64List.fromList([1, 1, 1, 1]),
        ]).thickness,
        0,
      );
    });

    test('a wide arc is one band whose edges stay on their circles', () {
      List<CadFill> arc(double width) => _model([
        CadPolyline(
          _p,
          constantWidth: width,
          vertices: const [
            CadPolylineVertex(10, 0, bulge: 1),
            CadPolylineVertex(-10, 0),
          ],
        ),
      ]).cast<CadFill>();
      final r = arc(4).single.rings.single;
      final n = r.length ~/ 2;
      for (var k = 0; k < n; k++) {
        final d = math.sqrt(r[2 * k] * r[2 * k] + r[2 * k + 1] * r[2 * k + 1]);
        expect(d, closeTo(k < n ~/ 2 ? 8 : 12, 1e-3));
      }
      // Its ends are square to the arc.
      expect(r[1], closeTo(0, 1e-3));
      expect(r[2 * n - 1], closeTo(0, 1e-3));
      // Wider than its radius it would cross itself: a fill per piece.
      expect(arc(30).length, greaterThan(2));
    });

    group('corners of wide polylines', () {
      /// The fills over the corners of a polyline, after its bands.
      List<List<double>> joints(
        List<CadPolylineVertex> v, {
        bool closed = false,
        double width = 2,
      }) {
        final fills = _model([
          CadPolyline(_p, constantWidth: width, vertices: v, closed: closed),
        ]).cast<CadFill>();
        final bands = [
          for (var i = 0; i < (closed ? v.length : v.length - 1); i++)
            if (v[i].x != v[(i + 1) % v.length].x ||
                v[i].y != v[(i + 1) % v.length].y)
              i,
        ];
        return [for (final f in fills.skip(bands.length)) f.rings.single];
      }

      Matcher has(double x, double y) => predicate<List<double>>((r) {
        for (var i = 0; i < r.length; i += 2) {
          if ((r[i] - x).abs() < 1e-5 && (r[i + 1] - y).abs() < 1e-5) {
            return true;
          }
        }
        return false;
      }, 'has the corner $x,$y');

      test('are filled to where the edges meet', () {
        const v = [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0),
          CadPolylineVertex(10, 0), // twice
          CadPolylineVertex(10, 10),
          CadPolylineVertex(20, 10),
        ];
        final [left, right] = joints(v);
        expect(left, has(11, -1));
        expect(right, has(9, 11));
        expect(left, hasLength(10));
        const square = [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0),
          CadPolylineVertex(10, 10),
          CadPolylineVertex(0, 10),
        ];
        final round = joints(square, closed: true);
        expect(round, hasLength(4));
        expect(round.first, has(-1, -1));
      });

      test('of two widths meet too, and sharp ones are cut straight', () {
        final sharp = joints(const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0),
          CadPolylineVertex(0, 1),
        ]).single;
        expect(sharp, hasLength(8));
        expect(sharp, has(10, -1));
        final wider = joints(const [
          CadPolylineVertex(0, 0, startWidth: 1, endWidth: 1),
          CadPolylineVertex(10, 0, startWidth: 3, endWidth: 3),
          CadPolylineVertex(10, 10),
        ]).single;
        expect(wider, hasLength(10));
        expect(wider, has(11.5, -0.5));
        // The edges meet before the corner.
        final slight = joints(const [
          CadPolylineVertex(0, 0, startWidth: 1, endWidth: 1),
          CadPolylineVertex(10, 0, startWidth: 3, endWidth: 3),
          CadPolylineVertex(20, 5),
        ]).single;
        expect(slight, hasLength(8));
      });

      test('where nothing is missing only hide the seam', () {
        // Straight on, and an arc that carries on smoothly.
        final patches = joints(const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(5, 0),
          CadPolylineVertex(10, 0, bulge: 0.41421356237),
          CadPolylineVertex(15, 5),
          CadPolylineVertex(15, 10),
        ]);
        expect(patches, hasLength(3));
        for (final (i, (x, y)) in const [
          (5.0, 1.0),
          (10.0, -1.0),
          (14.0, 5.0),
        ].indexed) {
          expect(patches[i], hasLength(8));
          expect(patches[i], has(x, y));
        }
        // To a point.
        expect(
          joints(const [
            CadPolylineVertex(0, 0, startWidth: 2),
            CadPolylineVertex(10, 0, endWidth: 2),
            CadPolylineVertex(10, 10),
          ], width: 0),
          isEmpty,
        );
        // Square to the start of an arc.
        expect(
          joints(const [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(10, 0, bulge: 1),
            CadPolylineVertex(20, 0),
          ]).single,
          has(11, 1),
        );
      });
    });

    test('a ring of two half circles is one fill without seams', () {
      List<CadFill> ring(double width, [double end = 0]) => _model([
        CadPolyline(
          _p,
          closed: true,
          constantWidth: width,
          vertices: [
            CadPolylineVertex(-4, 1, bulge: 1, endWidth: end),
            const CadPolylineVertex(6, 1, bulge: 1),
          ],
        ),
      ]).cast<CadFill>();
      void circle(List<double> r, double radius) {
        for (var i = 0; i < r.length; i += 2) {
          final x = r[i] - 1, y = r[i + 1] - 1;
          expect(math.sqrt(x * x + y * y), closeTo(radius, 1e-3));
        }
      }

      final [outer, inner] = ring(4).single.rings;
      circle(outer, 7);
      circle(inner, 3);
      // As wide as it is round: a disc.
      circle(ring(10).single.rings.single, 10);
      // Tapered ones stay two bands, with a patch over each seam.
      expect(ring(4, 2), hasLength(4));
    });
  });

  group('solids and faces', () {
    test('triangle and quad solids are fills', () {
      final prims = _model([
        const CadSolid(
          _p,
          corners: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(0, 1), CadVec3(0, 1)],
        ),
        const CadSolid(
          _p,
          corners: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(0, 1), CadVec3(1, 1)],
        ),
      ]).cast<CadFill>();
      expect(prims[0].rings.single.length, 6);
      expect(prims[1].rings.single.length, 8);
      // Drawing order 1, 2, 4, 3.
      expect(prims[1].rings.single.sublist(4, 6), [1, 1]);
    });

    test('face edges skip hidden and degenerate ones', () {
      final prims = _model([
        const CadFace(
          _p,
          corners: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(1, 1), CadVec3(1, 1)],
          hiddenEdges: 1,
        ),
      ]);
      // Edge 0 hidden, edge 2 degenerate: edges 1 and 3 remain.
      expect(prims, hasLength(2));
    });
  });

  group('text', () {
    CadTextRun one(CadText t, {Map<String, CadTextStyle>? styles}) =>
        _model([t], textStyles: styles).single as CadTextRun;

    test('blank text is dropped, codes are converted', () {
      expect(
        _model([
          const CadText(_p, text: '  ', position: CadVec3.zero, height: 1),
        ]),
        isEmpty,
      );
      final t = one(
        const CadText(_p, text: '90%%d', position: CadVec3.zero, height: 2),
      );
      expect(t.text, '90°');
      expect(t.height, 2);
      expect(t.font, '');
    });

    test('font comes from the text style', () {
      final t = one(
        const CadText(
          _p,
          text: 'A',
          position: CadVec3.zero,
          height: 1,
          style: 'S',
          widthFactor: 0.8,
          oblique: 0.2,
        ),
        styles: {'S': const CadTextStyle('S', font: 'romans.shx')},
      );
      expect(t.font, 'romans.shx');
      expect(t.widthFactor, 0.8);
      expect(t.oblique, 0.2);
    });

    test('horizontal alignments use the alignment point', () {
      const pos = CadVec3(1, 1), al = CadVec3(5, 1);
      CadTextRun aligned(
        CadTextHAlign h, [
        CadTextVAlign v = CadTextVAlign.baseline,
      ]) => one(
        CadText(
          _p,
          text: 'A',
          position: pos,
          alignPoint: al,
          height: 1,
          hAlign: h,
          vAlign: v,
        ),
      );
      final c = aligned(CadTextHAlign.center);
      expect(c, _closeXY(5, 1));
      expect(c.anchorX, CadTextAnchorX.center);
      expect(c.anchorY, CadTextAnchorY.baseline);
      final r = aligned(CadTextHAlign.right);
      expect(r.anchorX, CadTextAnchorX.right);
      final m = aligned(CadTextHAlign.middle, CadTextVAlign.top);
      expect(m.anchorX, CadTextAnchorX.center);
      expect(m.anchorY, CadTextAnchorY.middle);
      expect(
        aligned(CadTextHAlign.left, CadTextVAlign.bottom).anchorY,
        CadTextAnchorY.bottom,
      );
      expect(
        aligned(CadTextHAlign.left, CadTextVAlign.middle),
        isA<CadTextRun>()
            .having((t) => t.anchorY, 'anchorY', CadTextAnchorY.middle)
            .having((t) => t.x, 'x', 5),
      );
      expect(
        aligned(CadTextHAlign.right, CadTextVAlign.top).anchorY,
        CadTextAnchorY.top,
      );
    });

    test('aligned and fit text span the two points', () {
      final a = one(
        const CadText(
          _p,
          text: 'A',
          position: CadVec3(0, 0),
          alignPoint: CadVec3(0, 4),
          height: 1,
          hAlign: CadTextHAlign.aligned,
        ),
      );
      expect(a.fitWidth, closeTo(4, 1e-9));
      expect(a.rotation, closeTo(math.pi / 2, 1e-9));
      // Coincident points: no fit, rotation unchanged.
      final f = one(
        const CadText(
          _p,
          text: 'A',
          position: CadVec3(0, 0),
          height: 1,
          rotation: 0.3,
          hAlign: CadTextHAlign.fit,
        ),
      );
      expect(f.fitWidth, 0);
      expect(f.rotation, closeTo(0.3, 1e-9));
    });

    test('text under a -Z normal mirrors its position', () {
      final t = one(
        const CadText(
          _p,
          text: 'A',
          position: CadVec3(2, 0),
          height: 1,
          normal: CadVec3(0, 0, -1),
        ),
      );
      expect(t, _closeXY(-2, 0));
    });

    test('mtext attachments and wrapping', () {
      final prims = _model(
        [
          for (var a = 1; a <= 9; a++)
            CadMText(
              _p,
              text: r'{\fArial;line}\Pnext',
              position: const CadVec3(1, 2),
              height: 2,
              width: 30,
              attachment: a,
              xAxis: const CadVec3(0, 1, 0),
              style: 'S',
            ),
          const CadMText(_p, text: r'\P', position: CadVec3.zero, height: 1),
        ],
        textStyles: {'S': const CadTextStyle('S', font: 'arial.ttf')},
      ).cast<CadTextRun>();
      expect(prims, hasLength(9));
      expect(prims.first.text, 'line\nnext');
      expect(prims.first.wrapWidth, 30);
      expect(prims.first.font, 'arial.ttf');
      expect(prims.first.rotation, closeTo(math.pi / 2, 1e-9));
      expect(
        [for (final t in prims) t.anchorX],
        [for (var r = 0; r < 3; r++) ...CadTextAnchorX.values],
      );
      expect(
        [for (final t in prims) t.anchorY],
        [
          for (final y in [
            CadTextAnchorY.top,
            CadTextAnchorY.middle,
            CadTextAnchorY.bottom,
          ]) ...[y, y, y],
        ],
      );
    });
  });

  group('inserts', () {
    final square = CadBlock(
      'SQ',
      entities: [
        const CadLine(_p, start: CadVec3(0, 0), end: CadVec3(1, 0)),
        const CadLine(
          CadEntityProps(color: CadColor.byBlock, lineweight: -2),
          start: CadVec3(0, 0),
          end: CadVec3(0, 1),
        ),
      ],
    );

    test('arrays repeat the block', () {
      final prims = _model(
        [
          const CadInsert(
            CadEntityProps(layer: 'RED', lineweight: 70),
            block: 'sq',
            position: CadVec3(10, 10),
            columns: 3,
            rows: 2,
            columnSpacing: 5,
            rowSpacing: 7,
          ),
        ],
        blocks: {'SQ': square},
      );
      expect(prims, hasLength(12));
      // Layer-0 entities take the insert's layer and colour.
      expect(prims.every((p) => p.layer == 'RED'), isTrue);
      expect(prims[1].color, 0xFF0000);
      expect((prims[1] as CadStroke).lineweight, 70);
      final b = CadBounds();
      for (final p in prims) {
        b.addBounds(p.bounds);
      }
      expect([b.minX, b.minY, b.maxX, b.maxY], [10, 10, 21, 18]);
    });

    test('attributes draw as WCS text, missing and xref blocks skip', () {
      final prims = _model(
        [
          const CadInsert(
            CadEntityProps(layer: 'RED'),
            block: 'MISSING',
            position: CadVec3(100, 0),
            attributes: [
              CadText(
                CadEntityProps(color: CadColor.byBlock),
                text: 'TAG',
                position: CadVec3(1, 2),
                height: 1,
              ),
            ],
          ),
          const CadInsert(_p, block: 'XR', position: CadVec3.zero),
        ],
        blocks: {'XR': CadBlock('XR', isXref: true)},
      );
      final t = prims.single as CadTextRun;
      expect(t, _closeXY(1, 2));
      // Attributes keep their own layer (they are not block content).
      expect(t.layer, '0');
      expect(t.color, foregroundColor);
    });

    test('hidden attributes draw nothing', () {
      const hidden = CadEntityProps(visible: false);
      final prims = _model([
        const CadInsert(
          _p,
          block: 'MISSING',
          position: CadVec3.zero,
          attributes: [
            CadText(hidden, text: 'A', position: CadVec3.zero, height: 1),
            CadAttribute(
              _p,
              tag: 'T',
              text: 'B',
              position: CadVec3.zero,
              height: 1,
              hidden: true,
            ),
          ],
        ),
      ]);
      expect(prims, isEmpty);
    });

    test('maxDepth stops deep nesting', () {
      final blocks = {
        for (var i = 0; i < 5; i++)
          'B$i': CadBlock(
            'B$i',
            entities: [
              const CadPoint(_p, position: CadVec3.zero),
              if (i < 4)
                CadInsert(_p, block: 'B${i + 1}', position: CadVec3.zero),
            ],
          ),
      };
      final d = _drawing([
        const CadInsert(_p, block: 'B0', position: CadVec3.zero),
      ], blocks: blocks);
      expect(CadDisplayListBuilder(d).buildModel().primitives, hasLength(5));
      expect(
        CadDisplayListBuilder(d, maxDepth: 2).buildModel().primitives,
        hasLength(2),
      );
    });

    test('a clip polygon wraps the block content in a clip group', () {
      final prims = _model(
        [
          const CadPoint(_p, position: CadVec3(-50, -50)),
          const CadInsert(
            _p,
            block: 'SQ',
            position: CadVec3(10, 0),
            normal: CadVec3(0, 0, -1),
            clip: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(1, 1)],
          ),
        ],
        blocks: {'SQ': square},
      );
      expect(prims, hasLength(2));
      final g = prims[1] as CadClipGroup;
      expect(g.children, hasLength(2));
      // Clip is mapped through the insert's OCS (mirrored by -Z).
      expect(g.clip.sublist(0, 4), [-0.0, 0.0, -1.0, 0.0]);
      expect(prims[0], isA<CadStroke>());
    });

    test('a clipped insert of an empty block adds nothing', () {
      final prims = _model(
        [
          const CadInsert(
            _p,
            block: 'E',
            position: CadVec3.zero,
            clip: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(1, 1)],
          ),
        ],
        blocks: {'E': CadBlock('E')},
      );
      expect(prims, isEmpty);
    });

    test('hatches in a clipped block keep their back layer', () {
      final prims = _model(
        [
          const CadInsert(
            _p,
            block: 'H',
            position: CadVec3.zero,
            clip: [CadVec3(0, 0), CadVec3(5, 0), CadVec3(5, 5)],
          ),
        ],
        blocks: {
          'H': CadBlock(
            'H',
            entities: [
              const CadLine(_p, start: CadVec3.zero, end: CadVec3(1, 1)),
              const CadHatch(
                _p,
                solid: true,
                loops: [
                  [
                    CadPolylineVertex(0, 0),
                    CadPolylineVertex(1, 0),
                    CadPolylineVertex(1, 1),
                  ],
                ],
              ),
            ],
          ),
        },
      );
      final g = prims.single as CadClipGroup;
      expect(g.children.first, isA<CadFill>());
      expect(g.children.last, isA<CadStroke>());
    });
  });

  group('hatches', () {
    const loop = [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(10, 0),
      CadPolylineVertex(10, 10),
      CadPolylineVertex(0, 10),
    ];

    test('solid and pattern-less fills go behind other geometry', () {
      final prims = _model([
        const CadLine(_p, start: CadVec3.zero, end: CadVec3(1, 1)),
        const CadHatch(
          CadEntityProps(color: CadIndexColor(1)),
          loops: [loop],
          solid: true,
        ),
        const CadHatch(_p, loops: [loop], pattern: 'ANSI31'),
        const CadHatch(CadEntityProps(color: CadIndexColor(3)), loops: [loop]),
      ]);
      expect(prims.map((p) => p.runtimeType).toList(), [
        CadFill,
        CadFill,
        CadFill,
        CadStroke,
      ]);
      expect(prims[0].color, 0xFF0000);
      expect(prims[1].color, foregroundTranslucent);
      expect(prims[2].color, 0x00FF00 | translucentBit);
    });

    test('pattern lines become segments in WCS', () {
      final prims = _model([
        const CadHatch(
          _p,
          loops: [loop],
          elevation: 2,
          normal: CadVec3(0, 0, -1),
          patternLines: [
            CadHatchLine(
              angle: 0,
              base: CadVec3(0, 0.5),
              offset: CadVec3(0, 1),
            ),
          ],
        ),
      ]);
      final s = prims.single as CadSegments;
      expect(s.points.length ~/ 4, 10);
      expect(s.bounds.maxX, closeTo(0, 1e-9));
      expect(s.bounds.minX, closeTo(-10, 1e-9));
    });

    test('pattern lines carry the lineweight', () {
      CadSegments hatch(CadEntityProps props) =>
          _model([
                CadHatch(
                  props,
                  loops: const [loop],
                  patternLines: const [
                    CadHatchLine(
                      angle: 0,
                      base: CadVec3(0, 0.5),
                      offset: CadVec3(0, 1),
                    ),
                  ],
                ),
              ]).single
              as CadSegments;
      expect(hatch(const CadEntityProps(lineweight: 50)).lineweight, 50);
      expect(hatch(const CadEntityProps(layer: 'RED')).lineweight, 35);
      expect(hatch(_p).lineweight, 0, reason: 'default is a hairline');
    });

    test('too-dense patterns fall back to a translucent fill', () {
      final prims = _model([
        const CadHatch(
          _p,
          loops: [loop],
          patternLines: [
            CadHatchLine(
              angle: 0,
              base: CadVec3.zero,
              offset: CadVec3(0, 1e-5),
            ),
          ],
        ),
      ]);
      expect(prims.single, isA<CadFill>());
      expect(prims.single.color, foregroundTranslucent);
    });

    test('degenerate loops draw nothing', () {
      expect(
        _model([
          const CadHatch(
            _p,
            solid: true,
            loops: [
              [CadPolylineVertex(0, 0)],
              [],
            ],
          ),
        ]),
        isEmpty,
      );
    });
  });

  group('linetypes', () {
    final lts = {
      'DASHED': const CadLinetype('Dashed', pattern: [1, -1]),
      'dot': const CadLinetype('dot', pattern: [0, -1]),
      'Short': const CadLinetype('Short', pattern: [1]),
      'Mixed': const CadLinetype('MixedCase', pattern: [2, -2]),
    };

    test('ByLayer, named, case-insensitive and ByBlock linetypes', () {
      final prims = _model([
        // Layer DASH has linetype "dashed": found by upper-casing.
        const CadLine(
          CadEntityProps(layer: 'DASH'),
          start: CadVec3.zero,
          end: CadVec3(10, 0),
        ),
        // Found by scanning names case-insensitively.
        const CadLine(
          CadEntityProps(linetype: CadLinetypeRef.named('mixedcase')),
          start: CadVec3.zero,
          end: CadVec3(10, 0),
        ),
        const CadLine(
          CadEntityProps(linetype: CadLinetypeRef.byBlock),
          start: CadVec3.zero,
          end: CadVec3(10, 0),
        ),
        const CadLine(
          CadEntityProps(linetype: CadLinetypeRef.named('Short')),
          start: CadVec3.zero,
          end: CadVec3(10, 0),
        ),
        const CadLine(
          CadEntityProps(linetype: CadLinetypeRef.named('nope')),
          start: CadVec3.zero,
          end: CadVec3(10, 0),
        ),
        // Missing layer: ByLayer resolves to no linetype.
        const CadLine(
          CadEntityProps(layer: 'NONE'),
          start: CadVec3.zero,
          end: CadVec3(10, 0),
        ),
      ], linetypes: lts);
      expect(prims[0], isA<CadSegments>());
      expect((prims[0] as CadSegments).points.length ~/ 4, 5);
      expect((prims[1] as CadSegments).points.length ~/ 4, 3);
      expect(prims.skip(2).every((p) => p is CadStroke), isTrue);
    });

    test('linetype scale stretches the pattern, 0 means 1', () {
      final prims = _model([
        const CadLine(
          CadEntityProps(
            linetype: CadLinetypeRef.named('DASHED'),
            linetypeScale: 2.5,
          ),
          start: CadVec3.zero,
          end: CadVec3(10, 0),
        ),
        const CadLine(
          CadEntityProps(
            linetype: CadLinetypeRef.named('DASHED'),
            linetypeScale: 0,
          ),
          start: CadVec3.zero,
          end: CadVec3(10, 0),
        ),
      ], linetypes: lts);
      expect((prims[0] as CadSegments).points.length ~/ 4, 2);
      expect((prims[1] as CadSegments).points.length ~/ 4, 5);
    });

    test('the drawing scales every pattern, on top of the entity', () {
      int dashes(double all, double own) {
        final d = CadDrawing(
          linetypes: lts,
          linetypeScale: all,
          modelSpace: [
            CadLine(
              CadEntityProps(
                linetype: const CadLinetypeRef.named('DASHED'),
                linetypeScale: own,
              ),
              start: CadVec3.zero,
              end: const CadVec3(100, 0),
            ),
          ],
        );
        final p = CadDisplayListBuilder(d).buildModel().primitives.single;
        return (p as CadSegments).points.length ~/ 4;
      }

      expect(dashes(1, 1), 50);
      expect(dashes(5, 1), 10);
      expect(dashes(5, 2), 5);
      expect(dashes(0, 1), 50, reason: '0 means 1');
    });

    test('dots, closed shapes and zero-length segments', () {
      final prims = _model([
        const CadPolyline(
          CadEntityProps(linetype: CadLinetypeRef.named('dot')),
          closed: true,
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(4, 0),
            CadPolylineVertex(4, 0),
            CadPolylineVertex(4, 4),
          ],
        ),
      ], linetypes: lts);
      final s = prims.single as CadSegments;
      // Perimeter 4 + 4 + 4*sqrt2 with a period of 1: one dot per unit.
      expect(s.points.length ~/ 4, inInclusiveRange(12, 15));
      for (var i = 0; i < s.points.length; i += 4) {
        final dx = s.points[i + 2] - s.points[i];
        final dy = s.points[i + 3] - s.points[i + 1];
        expect(math.sqrt(dx * dx + dy * dy), lessThanOrEqualTo(0.02 + 1e-9));
      }
    });

    test('patterns finer than maxDashes draw solid', () {
      final prims = _model([
        const CadLine(
          CadEntityProps(linetype: CadLinetypeRef.named('DASHED')),
          start: CadVec3.zero,
          end: CadVec3(1e6, 0),
        ),
      ], linetypes: lts);
      expect(prims.single, isA<CadStroke>());
    });

    test('a pattern made only of gaps draws nothing', () {
      final prims = _model(
        [
          const CadLine(
            CadEntityProps(linetype: CadLinetypeRef.named('GAPS')),
            start: CadVec3.zero,
            end: CadVec3(10, 0),
          ),
        ],
        linetypes: {
          'GAPS': const CadLinetype('GAPS', pattern: [-1, -1]),
        },
      );
      expect(prims, isEmpty);
    });

    test('single points are never dashed', () {
      final prims = _model([
        const CadPoint(
          CadEntityProps(linetype: CadLinetypeRef.named('DASHED')),
          position: CadVec3(1, 1),
        ),
      ], linetypes: lts);
      expect(prims.single, isA<CadStroke>());
    });

    test('ByBlock takes the linetype of the insert, through nesting', () {
      const byBlock = CadEntityProps(linetype: CadLinetypeRef.byBlock);
      final blocks = {
        'L': CadBlock(
          'L',
          entities: [
            const CadLine(byBlock, start: CadVec3.zero, end: CadVec3(10, 0)),
          ],
        ),
        'OUTER': CadBlock(
          'OUTER',
          entities: [
            const CadInsert(byBlock, block: 'L', position: CadVec3.zero),
          ],
        ),
      };
      CadPrimitive one(CadEntityProps props, [String block = 'L']) => _model(
        [CadInsert(props, block: block, position: CadVec3.zero)],
        blocks: blocks,
        linetypes: lts,
      ).single;
      const named = CadEntityProps(linetype: CadLinetypeRef.named('DASHED'));
      expect((one(named) as CadSegments).points.length ~/ 4, 5);
      expect((one(named, 'OUTER') as CadSegments).points.length ~/ 4, 5);
      // The insert's own ByLayer linetype.
      expect(one(const CadEntityProps(layer: 'DASH')), isA<CadSegments>());
      expect(one(_p), isA<CadStroke>());
      expect(one(byBlock), isA<CadStroke>());
    });

    test('dashes scale with the insert', () {
      final prims = _model(
        [
          const CadInsert(
            _p,
            block: 'L',
            position: CadVec3.zero,
            scale: CadVec3(2, 2, 1),
          ),
        ],
        blocks: {
          'L': CadBlock(
            'L',
            entities: [
              const CadLine(
                CadEntityProps(linetype: CadLinetypeRef.named('DASHED')),
                start: CadVec3.zero,
                end: CadVec3(10, 0),
              ),
            ],
          ),
        },
        linetypes: lts,
      );
      expect((prims.single as CadSegments).points.length ~/ 4, 5);
    });
  });

  group('layouts', () {
    CadViewport vp({
      double width = 10,
      double height = 10,
      double viewHeight = 100,
      bool on = true,
      List<String> frozen = const [],
      Map<String, CadLayerLook> looks = const {},
      double twist = 0,
      CadVec3 viewDirection = CadVec3.unitZ,
      CadVec3 viewCenter = CadVec3.zero,
      CadVec3 viewTarget = CadVec3.zero,
    }) => CadViewport(
      const CadEntityProps(layer: 'VP', lineweight: 60),
      center: const CadVec3(50, 50),
      width: width,
      height: height,
      viewCenter: viewCenter,
      viewHeight: viewHeight,
      viewTarget: viewTarget,
      viewDirection: viewDirection,
      twist: twist,
      frozenLayers: frozen,
      layerLooks: looks,
      on: on,
    );

    CadDisplayList layout(List<CadEntity> paper, List<CadEntity> model) {
      final d = _drawing(
        model,
        blocks: {'*Paper_Space': CadBlock('*Paper_Space', entities: paper)},
        layouts: [const CadLayout('L', block: '*Paper_Space', unitsPerMm: 1)],
      );
      return CadDisplayListBuilder(d).buildLayout(d.layouts.single);
    }

    final model = <CadEntity>[
      const CadLine(
        CadEntityProps(layer: 'RED'),
        start: CadVec3(0, 0),
        end: CadVec3(10, 0),
      ),
      const CadHatch(
        _p,
        solid: true,
        loops: [
          [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(1, 0),
            CadPolylineVertex(1, 1),
          ],
        ],
      ),
    ];

    test('a missing layout block draws nothing', () {
      final d = _drawing([]);
      final dl = CadDisplayListBuilder(d)
          .buildLayout(const CadLayout('X', block: 'NOPE'));
      expect(dl.primitives, isEmpty);
      expect(dl.unitsPerMm, isNull);
    });

    test('a viewport can show a layer in its own way', () {
      final d = _drawing(
        [
          const CadLine(
            CadEntityProps(layer: 'RED'),
            start: CadVec3(0, 0),
            end: CadVec3(10, 0),
          ),
        ],
        linetypes: {
          'GAPS': const CadLinetype('GAPS', pattern: [1, -1]),
        },
        blocks: {
          '*Paper_Space': CadBlock(
            '*Paper_Space',
            entities: [
              vp(),
              vp(
                looks: {
                  'red': const CadLayerLook(
                    color: CadIndexColor(5),
                    linetype: 'GAPS',
                    lineweight: 70,
                    opacity: 100,
                  ),
                },
              ),
              vp(looks: {'Missing': const CadLayerLook(lineweight: 70)}),
              vp(),
            ],
          ),
        },
        layouts: [const CadLayout('L', block: '*Paper_Space', unitsPerMm: 1)],
      );
      final views = CadDisplayListBuilder(d)
          .buildLayout(d.layouts.single)
          .primitives
          .whereType<CadClipGroup>()
          .map((g) => g.children.single)
          .toList();
      final red = d.layer('RED')!;
      expect(views, hasLength(3));
      expect(views[0], isA<CadSegments>());
      expect(views[0].color, const CadIndexColor(5).rgb);
      expect((views[0] as CadSegments).lineweight, 70);
      expect(views[0].opacity, 100);
      for (final other in views.skip(1)) {
        expect(other, isA<CadStroke>());
        expect(other.color, red.color.rgb);
        expect(other.opacity, 255);
      }
      // As seen while working inside it.
      final inside = CadDisplayListBuilder(
        d,
        layerLooks: const {'Red': CadLayerLook(color: CadIndexColor(5))},
      ).buildModel();
      expect(inside.primitives.single.color, const CadIndexColor(5).rgb);
    });

    test('a block on its own shows the tags it asks for', () {
      final block = CadBlock(
        'B',
        entities: [
          ...model,
          const CadAttributeDefinition(
            _p,
            tag: 'NO',
            text: '7',
            position: CadVec3(1, 1),
            height: 1,
          ),
        ],
      );
      final b = CadDisplayListBuilder(_drawing([], blocks: {'B': block}));
      final dl = b.buildBlock(block);
      expect(dl.bounds.maxX, 10);
      expect(dl.primitives.whereType<CadTextRun>().single.text, 'NO');
      expect(b.buildModel().primitives, isEmpty);
    });

    test('the first viewport is the sheet; later ones show model space', () {
      final dl = layout([
        vp(),
        const CadLine(_p, start: CadVec3(0, 0), end: CadVec3(1, 0)),
        vp(viewCenter: const CadVec3(5, 0)),
      ], model);
      expect(dl.unitsPerMm, 1);
      expect(dl.primitives, hasLength(3));
      final g = dl.primitives[1] as CadClipGroup;
      // Its border goes round the window, on its own layer.
      final border = dl.primitives[2] as CadStroke;
      expect((border.layer, border.closed), ('VP', true));
      expect(border.lineweight, 0);
      expect(border.points.take(8), [45, 45, 55, 45, 55, 55, 45, 55]);
      expect(border.source, same(g.source));
      expect(g.layer, 'VP');
      expect(g.bounds.minX, 45);
      expect(g.bounds.maxY, 55);
      // Scale 0.1: the 10-unit line is 1 unit on paper, centred.
      final line = g.children.whereType<CadStroke>().single;
      expect(line.points, [49.5, 50, 50.5, 50]);
      expect(g.children.first, isA<CadFill>());
    });

    test('off, empty and degenerate viewports show only their border', () {
      final dl = layout([
        vp(),
        vp(on: false),
        vp(width: 0),
        vp(viewHeight: 0),
        vp(frozen: ['red', '0']),
      ], model);
      expect(dl.primitives, hasLength(3), reason: 'none has no width');
      expect(dl.primitives, everyElement(isA<CadStroke>()));
    });

    test('frozen layers are hidden only in their viewport', () {
      final dl = layout([
        vp(),
        vp(frozen: ['red']),
        vp(),
      ], model);
      final groups = dl.primitives.whereType<CadClipGroup>();
      expect(groups.first.children.whereType<CadStroke>(), isEmpty);
      expect(groups.last.children.whereType<CadStroke>(), hasLength(1));
    });

    test('twist and view direction rotate the view', () {
      final dl = layout([
        vp(),
        vp(twist: math.pi / 2, viewTarget: const CadVec3(0, 0, 0)),
        vp(viewDirection: const CadVec3(0, -1, 0)),
      ], model);
      final twisted = (dl.primitives[0] as CadClipGroup).children
          .whereType<CadStroke>()
          .single;
      expect(twisted.points[2], closeTo(50, 1e-9));
      // Counter-clockwise, as nanoCAD plots it.
      expect(twisted.points[3], closeTo(51, 1e-9));
      // Looking along +Y at the XZ plane the line still runs along X.
      final side = (dl.primitives[2] as CadClipGroup).children
          .whereType<CadStroke>()
          .single;
      expect((side.points[2] - side.points[0]).abs(), closeTo(1, 1e-9));
    });

    test('model space is unaffected by a layout build', () {
      final d = _drawing(model);
      final b = CadDisplayListBuilder(d);
      final dl = b.buildModel();
      expect(dl.layers, ['RED', '0']);
      expect(dl.primitives.first, isA<CadFill>());
    });

    test('attributes on a layer frozen in the viewport are hidden', () {
      final dl = layout(
        [
          vp(),
          vp(frozen: ['red']),
        ],
        [
          const CadInsert(
            _p,
            block: 'NONE',
            position: CadVec3.zero,
            attributes: [
              CadText(
                CadEntityProps(layer: 'RED'),
                text: 'HIDDEN',
                position: CadVec3.zero,
                height: 1,
              ),
              CadText(_p, text: 'SHOWN', position: CadVec3.zero, height: 1),
            ],
          ),
        ],
      );
      final g = dl.primitives.first as CadClipGroup;
      expect((g.children.single as CadTextRun).text, 'SHOWN');
    });
  });

  group('inserts on frozen layers', () {
    CadLine line(String layer, double y) => CadLine(
      CadEntityProps(layer: layer),
      start: CadVec3(0, y),
      end: CadVec3(10, y),
    );
    CadInsert insert(String layer, String block, {List<CadVec3>? clip}) =>
        CadInsert(
          CadEntityProps(layer: layer),
          block: block,
          position: CadVec3.zero,
          clip: clip ?? const [],
        );
    CadDrawing frozen(List<CadEntity> model) => _drawing(
      model,
      layers: {
        for (final n in ['0', 'A', 'B']) n: CadLayer(n),
        'ICE': const CadLayer('ICE', frozen: true),
        'OFF': const CadLayer('OFF', on: false),
      },
      blocks: {
        'L': CadBlock('L', entities: [line('A', 0), line('0', 1)]),
        'NEST': CadBlock('NEST', entities: [insert('ICE', 'L'), line('B', 2)]),
        '*Paper_Space': CadBlock(
          '*Paper_Space',
          entities: [
            for (var i = 0; i < 2; i++)
              const CadViewport(
                _p,
                center: CadVec3.zero,
                width: 10,
                height: 10,
                viewCenter: CadVec3.zero,
                viewHeight: 10,
              ),
          ],
        ),
      },
      layouts: [const CadLayout('L', block: '*Paper_Space')],
    );
    CadDisplayList build(CadEntity e) =>
        CadDisplayListBuilder(frozen([e])).buildModel();
    bool Function(String) shows(CadDrawing d) =>
        (l) => d.layer(l)?.visible ?? true;
    final visible = shows(frozen(const []));

    test('hide everything in the block, whatever its layer', () {
      final dl = build(insert('ICE', 'L'));
      expect(dl.primitives, hasLength(2));
      expect(dl.primitives.where((p) => p.isShown(visible)), isEmpty);
      expect(dl.layers, containsAll(['A', 'ICE']));
      expect(dl.boundsWhere(visible).isEmpty, isTrue);
      // Showing the layer brings the block back without a rebuild.
      expect(dl.primitives.every((p) => p.isShown((_) => true)), isTrue);
    });

    test('a layer that is only off hides just what is on it', () {
      final dl = build(insert('OFF', 'L'));
      final shown = dl.primitives.where((p) => p.isShown(visible));
      expect(shown.single.layer, 'A');
    });

    test('nested: only the frozen insert goes', () {
      final dl = build(insert('0', 'NEST'));
      final shown = dl.primitives.where((p) => p.isShown(visible));
      expect(shown.single.layer, 'B');
    });

    test('clipped blocks and viewports pass it on', () {
      const clip = [CadVec3(0, 0), CadVec3(9, 0), CadVec3(9, 9)];
      final g =
          build(insert('ICE', 'L', clip: clip)).primitives.single
              as CadClipGroup;
      expect(g.children.where((p) => p.isShown(visible)), isEmpty);

      final d = frozen([insert('ICE', 'L'), line('B', 3)]);
      final dl = CadDisplayListBuilder(d).buildLayout(d.layouts.single);
      final vp = dl.primitives.first as CadClipGroup;
      expect(vp.children, hasLength(3));
      expect(vp.children.where((p) => p.isShown(visible)).single.layer, 'B');
    });

    test('snaps leave the block out', () {
      final index = CadSnapIndex(build(insert('ICE', 'L')));
      expect(index.nearest(0, 0, 0.5, include: visible), isNull);
      expect(index.nearest(0, 0, 0.5)!.layer, 'A');
    });
  });

  test('attribute definitions show their tag where they are drawn', () {
    CadAttributeDefinition define(
      String tag, {
      bool constant = false,
      bool hidden = false,
    }) => CadAttributeDefinition(
      _p,
      tag: tag,
      text: 'default of $tag',
      position: CadVec3.zero,
      height: 1,
      constant: constant,
      hidden: hidden,
    );
    final all = [
      define('ASKED'),
      define('FIXED', constant: true),
      define('SECRET', constant: true, hidden: true),
      define(''),
    ];
    Iterable<String> texts(List<CadPrimitive> prims) =>
        prims.whereType<CadTextRun>().map((t) => t.text);
    expect(texts(_model(all)), ['ASKED', 'FIXED', 'SECRET', 'default of ']);
    // A reference only shows what has the same value everywhere.
    expect(
      texts(
        _model(
          const [CadInsert(_p, block: 'B', position: CadVec3.zero)],
          blocks: {'B': CadBlock('B', entities: all)},
        ),
      ),
      ['default of FIXED'],
    );
  });
}
