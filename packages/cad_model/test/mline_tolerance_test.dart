import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(color: CadIndexColor(1));

/// A straight multiline from the origin to (10, 0), its lines [scale]
/// times their offset above it.
CadMLine _straight(
  CadMLineStyle style, {
  double scale = 1,
  List<double> cuts = const [0],
  bool startCap = true,
  bool endCap = true,
}) {
  CadMLineVertex at(double x) => CadMLineVertex(
    CadVec3(x, 0),
    direction: const CadVec3(1, 0),
    miter: const CadVec3(0, 1),
    params: [
      for (final l in style.elements) [l.offset * scale, ...cuts],
    ],
  );
  return CadMLine(
    _p,
    style: style,
    vertices: [at(0), at(10)],
    scale: scale,
    startCap: startCap,
    endCap: endCap,
  );
}

/// A square of side 10 with its lines mitred at the corners.
CadMLine _square({int flags = 0, bool closed = true}) {
  const corners = [
    CadVec3(0, 0),
    CadVec3(10, 0),
    CadVec3(10, 10),
    CadVec3(0, 10),
  ];
  final r = math.sqrt2;
  return CadMLine(
    _p,
    closed: closed,
    style: CadMLineStyle('S', flags: flags),
    vertices: [
      for (var i = 0; i < 4; i++)
        CadMLineVertex(
          corners[i],
          direction: (corners[(i + 1) % 4] - corners[i]).normalized(),
          miter: (const CadVec3(5, 5) - corners[i]).normalized(),
          params: [
            [r, 0],
            [-r, 0],
          ],
        ),
    ],
  );
}

Matcher _near(CadVec3 v) => predicate<CadVec3>(
  (a) => (a - v).length < 1e-9,
  'near (${v.x}, ${v.y}, ${v.z})',
);

void main() {
  group('multilines', () {
    test('draw one line per element, in its own colour and linetype', () {
      final style = CadMLineStyle(
        'Wall',
        elements: const [
          CadMLineElement(offset: 1, color: CadIndexColor(3)),
          CadMLineElement(linetype: CadLinetypeRef.named('Center')),
          CadMLineElement(offset: -1, color: CadTrueColor(0x102030)),
        ],
      );
      final [a, b, c] = _straight(style, scale: 2).toEntities().cast<CadLine>();
      expect((a.start, a.end), (const CadVec3(0, 2), const CadVec3(10, 2)));
      expect(a.props.color, const CadIndexColor(3));
      expect((b.start, b.props.linetype.name), (CadVec3.zero, 'Center'));
      expect(b.props.color, const CadIndexColor(1));
      expect(c.start, const CadVec3(0, -2));
      expect(c.props.color, const CadTrueColor(0x102030));
      expect(style.copyWith().name, 'Wall');
      expect(style.copyWith(name: 'X', elements: []).elements, isEmpty);
    });

    test('are cut where they cross another', () {
      List<(double, double)> spans(List<double> cuts) => [
        for (final l in _straight(
          const CadMLineStyle('S', elements: [CadMLineElement()]),
          cuts: cuts,
        ).toEntities().cast<CadLine>())
          (l.start.x, l.end.x),
      ];
      expect(spans([0]), [(0, 10)]);
      expect(spans([0, 4, 6]), [(0, 4), (6, 10)]);
      expect(spans([1, 4]), [(1, 4)]);
      expect(spans([0, 0, 6]), [(6, 10)]);
    });

    test('fill, joints and closing', () {
      final open = _square(
        flags: CadMLineStyle.filled | CadMLineStyle.joints,
        closed: false,
      ).toEntities();
      expect(open.whereType<CadSolid>(), hasLength(3));
      // Three segments of two lines, and two joints.
      expect(open.whereType<CadLine>(), hasLength(8));
      expect(open.first, isA<CadSolid>());
      final closed = _square(
        flags: CadMLineStyle.filled | CadMLineStyle.joints | 0x770,
      ).toEntities();
      expect(closed.whereType<CadSolid>(), hasLength(4));
      expect(closed.whereType<CadLine>(), hasLength(12));
      expect(closed.whereType<CadArc>(), isEmpty);
      expect(
        (closed.first as CadSolid).corners,
        [
          const CadVec3(-1, -1),
          const CadVec3(11, -1),
          const CadVec3(1, 1),
          const CadVec3(9, 1),
        ].map(_near),
      );
    });

    test('caps, unless the end has none', () {
      const style = CadMLineStyle(
        'S',
        flags:
            CadMLineStyle.startLine |
            CadMLineStyle.startArc |
            CadMLineStyle.endArc |
            CadMLineStyle.endInnerArcs,
        elements: [
          CadMLineElement(offset: 2),
          CadMLineElement(offset: 1),
          CadMLineElement(offset: -1),
          CadMLineElement(offset: -2),
        ],
      );
      final caps = _straight(style).toEntities().skip(4).toList();
      final [line as CadLine, start as CadArc, end as CadArc, inner as CadArc] =
          caps;
      expect((line.start.y, line.end.y), (-2, 2));
      double middle(CadArc a) =>
          a.center.x + a.radius * math.cos((a.startAngle + a.endAngle) / 2);
      expect([start.radius, middle(start)], [2, closeTo(-2, 1e-9)]);
      expect([end.radius, middle(end)], [2, closeTo(12, 1e-9)]);
      expect([inner.radius, middle(inner)], [1, closeTo(11, 1e-9)]);
      expect(
        _straight(style, startCap: false, endCap: false).toEntities(),
        hasLength(4),
      );
    });

    test('damaged ones draw what they can', () {
      const style = CadMLineStyle('S');
      expect(const CadMLine(_p, style: style, vertices: []).toEntities(), []);
      expect(
        _straight(const CadMLineStyle('S', elements: [])).toEntities(),
        isEmpty,
      );
      const bare = CadMLineVertex(
        CadVec3.zero,
        direction: CadVec3(1, 0),
        miter: CadVec3(0, 1),
        params: [],
      );
      expect(
        const CadMLine(_p, style: style, vertices: [bare, bare]).toEntities(),
        isEmpty,
      );
    });
  });

  group('tolerances', () {
    CadTolerance tolerance(
      String text, {
      CadVec3 xAxis = const CadVec3(1, 0, 0),
      CadColor lines = CadColor.byBlock,
      CadColor letters = CadColor.byBlock,
      double height = 2,
    }) => CadTolerance(
      _p,
      text: text,
      position: const CadVec3(10, 20),
      xAxis: xAxis,
      textHeight: height,
      gap: 1,
      lineColor: lines,
      textColor: letters,
    );
    List<String> texts(CadTolerance t) => [
      for (final e in t.toEntities().whereType<CadText>()) e.text,
    ];

    test('a box per value, symbols drawn as strokes', () {
      final t = tolerance(
        r'{\Fgdt;j}%%v{\Fgdt;n}0.05{\Fgdt;m}%%v%%vA%%vB{\Fgdt;m}%%v%%v',
        lines: const CadIndexColor(2),
        letters: const CadIndexColor(3),
      );
      expect(texts(t), ['0.05', 'M', 'A', 'B', 'M']);
      final parts = t.toEntities();
      // Position's circle, the diameter's, and one around each M.
      expect(parts.whereType<CadCircle>(), hasLength(4));
      final frame = parts
          .whereType<CadLine>()
          .where((l) => l.props.color == const CadIndexColor(2))
          .toList();
      // Three sides for each of the four boxes that hold something, and
      // the right end.
      expect(frame, hasLength(13));
      expect(t.rowHeight, 4);
      expect(frame.last.start, _near(CadVec3(10 + t.frameWidth, 18)));
      expect(frame.last.end, _near(CadVec3(10 + t.frameWidth, 22)));
      expect(
        parts.whereType<CadText>().every(
          (e) =>
              e.props.color == const CadIndexColor(3) &&
              e.hAlign == CadTextHAlign.fit,
        ),
        isTrue,
      );
    });

    test('rows go down, and turn with the axis', () {
      final t = tolerance('A^JB', xAxis: const CadVec3(0, 1, 0));
      final [a, b] = t.toEntities().whereType<CadText>().toList();
      expect(b.position, _near(a.position + const CadVec3(4, 0)));
      expect(a.rotation, closeTo(math.pi / 2, 1e-12));
      expect(a.props.color, const CadIndexColor(1));
      expect(texts(tolerance(r'A\PB')), ['A', 'B']);
      expect(texts(tolerance('A\nB')), ['A', 'B']);
      final arc = tolerance(
        r'{\Fgdt;k}',
        xAxis: const CadVec3(0, 1, 0),
      ).toEntities().whereType<CadArc>().single;
      expect(arc.startAngle, closeTo(math.pi / 2, 1e-12));
    });

    test('codes in the text', () {
      expect(texts(tolerance(r'1%%d%%p2')), ['1°±2']);
      expect(texts(tolerance(r'\H2x;\La\l\{b\}%x')), ['a{b}%x']);
      // A diameter sign on its own is a symbol; letters the symbol font
      // doesn't have stay letters.
      expect(texts(tolerance(r'%%c5')), ['5']);
      expect(texts(tolerance(r'{\fgdt|b0;z}}W.-')), ['zW.-']);
      expect(tolerance(' ^J%%v%%v').toEntities(), isEmpty);
      expect(tolerance('A', height: 0).toEntities(), isEmpty);
    });

    test('every symbol draws', () {
      for (final c in 'abcdefghijklmnprstu'.split('')) {
        final parts = tolerance('{\\Fgdt;$c}').toEntities();
        // More than the four sides of its box.
        expect(parts.length, greaterThan(4), reason: c);
      }
    });
  });

  test('clip boundaries count down from the top left pixel', () {
    expect(CadImage.clipCorners(const [], 40, 30), const [
      CadVec3.zero,
      CadVec3(40, 0),
      CadVec3(40, 30),
      CadVec3(0, 30),
    ]);
    expect(
      CadImage.clipCorners(
        const [CadVec3(-0.5, -0.5), CadVec3(9.5, 4.5)],
        40,
        30,
      ),
      const [CadVec3(0, 30), CadVec3(10, 30), CadVec3(10, 25), CadVec3(0, 25)],
    );
  });

  test('a mask covers its clip boundary, without repeating a corner', () {
    List<CadVec3> boundary(List<CadVec3> clip) => CadWipeout.imageBoundary(
      position: const CadVec3(100, 0),
      u: const CadVec3(10, 0),
      v: const CadVec3(0, 20),
      width: 1,
      height: 1,
      clip: clip,
    );
    const triangle = [
      CadVec3(-0.5, 0.5),
      CadVec3(0.5, 0.5),
      CadVec3(-0.5, -0.5),
    ];
    const at = [CadVec3(100, 0), CadVec3(110, 0), CadVec3(100, 20)];
    expect(boundary([...triangle, triangle.first]), at);
    expect(boundary(triangle), at);
    expect(boundary(const []), hasLength(4));
  });

  test('draw order: by rank, the unranked behind what they followed', () {
    final e = [
      for (var i = 0; i < 5; i++)
        CadPoint(const CadEntityProps(), position: CadVec3(i.toDouble(), 0)),
    ];
    final ranks = {e[0]: 30, e[2]: 10, e[3]: 30};
    final sorted = [...e];
    sortByDrawOrder(sorted, (x) => ranks[x]);
    expect(sorted, [e[2], e[0], e[1], e[3], e[4]]);
  });

  group('hatch boundaries', () {
    CadHatchPath arc(
      double rx,
      double ry,
      double start,
      double end, {
      bool ccw = true,
    }) => CadHatchPath()..addArc(0, 0, rx, ry, 0, start, end, ccw: ccw);

    test('keep circular arcs as arcs', () {
      final [a, b] = arc(5, 5, 0, math.pi / 2).vertices;
      expect((a.x, a.y), (5, 0));
      expect(a.bulge, closeTo(math.tan(math.pi / 8), 1e-12));
      expect([b.x, b.y, b.bulge], [closeTo(0, 1e-12), 5, 0]);
      // Clockwise angles are mirrored.
      final [c, d] = arc(5, 5, 0, math.pi / 2, ccw: false).vertices;
      expect(c.bulge, closeTo(-math.tan(math.pi / 8), 1e-12));
      expect(d.y, -5);
    });

    test('split more than a third of a turn', () {
      expect(arc(1, 1, 0, 0).vertices, hasLength(4));
      expect(arc(1, 1, 0, 40).vertices, hasLength(4));
      expect(arc(1, 1, 1, 0).vertices, hasLength(4));
      expect(arc(1, 1, 0, double.nan).vertices, isEmpty);
    });

    test('elliptical arcs become chords of a degree', () {
      final v = arc(10, 5, 0, math.pi / 2).vertices;
      expect(v, hasLength(91));
      expect(v.every((p) => p.bulge == 0), isTrue);
    });

    test('drop repeated corners, but not the arc that leaves them', () {
      final path = CadHatchPath()
        ..add(0, 0)
        ..add(0, 0)
        ..add(0, 0, 1)
        ..add(0, 2);
      expect([for (final v in path.vertices) v.bulge], [1, 0]);
    });
  });
}
