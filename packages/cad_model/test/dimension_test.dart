import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _props = CadEntityProps(layer: 'DIMS');
const _plain = {
  CadDimVar.arrowSize: 2.0,
  CadDimVar.textHeight: 2.0,
  CadDimVar.gap: 0.5,
  CadDimVar.extensionOffset: 0.5,
  CadDimVar.extensionPast: 1.0,
  CadDimVar.levelInside: 0,
  CadDimVar.levelOutside: 0,
  CadDimVar.textAbove: 1,
  CadDimVar.decimals: 0,
};

CadDimension _dim(
  CadDimensionKind kind,
  List<CadVec3> points, {
  Map<int, Object> style = const {},
  double angle = 0,
  double oblique = 0,
  double horizontal = 0,
  String text = '',
  CadVec3? at,
  bool alongX = false,
  CadVec3 normal = CadVec3.unitZ,
}) => CadDimension(
  _props,
  kind: kind,
  points: points,
  style: CadDimStyle('S', {..._plain, ...style}),
  angle: angle,
  oblique: oblique,
  horizontal: horizontal,
  text: text,
  textPosition: at,
  textMoved: at != null,
  alongX: alongX,
  normal: normal,
);

CadDimension _linear(
  double length, {
  Map<int, Object> style = const {},
  String text = '',
  CadVec3? at,
  double oblique = 0,
}) => _dim(
  CadDimensionKind.linear,
  [CadVec3.zero, CadVec3(length, 0), CadVec3(length, 10)],
  style: style,
  text: text,
  at: at,
  oblique: oblique,
).redrawn()!;

Matcher _near(double x, double y) => predicate<CadVec3>(
  (p) => (p.x - x).abs() < 1e-6 && (p.y - y).abs() < 1e-6,
  'near ($x, $y)',
);

extension on CadDimension {
  CadMText get shown => picture.whereType<CadMText>().single;
  List<CadLine> get lines => picture.whereType<CadLine>().toList();
  List<CadArc> get arcs => picture.whereType<CadArc>().toList();
  List<CadVec3> get tips => [
    for (final s in picture.whereType<CadSolid>())
      ocsToWcs(normal, s.corners.first),
  ];

  /// The parts of the dimension line at y = 10, left to right.
  List<(double, double)> get spans => [
    for (final l in lines)
      if (l.start.y == 10 && l.end.y == 10)
        (
          double.parse(l.start.x.toStringAsFixed(3)),
          double.parse(l.end.x.toStringAsFixed(3)),
        ),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
}

void main() {
  group('lengths', () {
    String f(double v, Map<int, Object> values, [String symbol = '']) =>
        CadDimStyle('S', values).formatLength(v, symbol: symbol);

    test('defaults to four decimals', () {
      expect(f(12.5, {}), '12.5000');
      expect(f(-0.5, {}), '-0.5000');
    });

    test('decimals, zeros, separator, rounding and factor', () {
      expect(f(0.5, {CadDimVar.zeros: 12}), '.5');
      expect(f(20, {CadDimVar.zeros: 8}), '20');
      expect(f(2.5, {CadDimVar.decimals: 1, CadDimVar.separator: 44}), '2,5');
      expect(f(2.5, {CadDimVar.decimals: 1, CadDimVar.separator: 0}), '2.5');
      expect(f(12.3, {CadDimVar.rounding: 5.0, CadDimVar.decimals: 0}), '10');
      expect(
        f(2, {CadDimVar.lengthFactor: 25.4, CadDimVar.decimals: 1}),
        '50.8',
      );
      // Meant for layouts only.
      expect(f(2, {CadDimVar.lengthFactor: -5.0, CadDimVar.decimals: 0}), '2');
      expect(f(2, {CadDimVar.decimals: double.nan}), '2');
    });

    test('around the number', () {
      const mm = {CadDimVar.post: ' mm', CadDimVar.decimals: 0};
      expect(f(5, mm, 'R'), 'R5 mm');
      expect(f(5, {...mm, CadDimVar.post: '<> mm'}, 'R'), 'R5 mm');
      expect(f(5, {...mm, CadDimVar.post: 'about <>'}, 'R'), 'about 5');
    });

    test('scientific', () {
      const e = {CadDimVar.lengthUnit: 1, CadDimVar.decimals: 2};
      expect(f(1234, e), '1.23E+03');
      expect(f(0.012, {...e, CadDimVar.separator: 44}), '1,20E-02');
    });

    test('feet and inches', () {
      const ft = {CadDimVar.lengthUnit: 4, CadDimVar.decimals: 4};
      expect(f(15.5, ft), "1'-3 1/2\"");
      expect(f(-15, ft), "-1'-3\"");
      expect(f(24, ft), "2'");
      expect(f(0.75, ft), '3/4"');
      expect(f(0, ft), '0"');
      expect(f(24, {...ft, CadDimVar.zeros: 1}), "2'-0\"");
      expect(f(3, {...ft, CadDimVar.zeros: 1}), "0'-3\"");
      expect(f(3, {...ft, CadDimVar.zeros: 2}), "0'-3\"");
      expect(f(24, {...ft, CadDimVar.zeros: 2}), "2'");
      expect(f(24, {...ft, CadDimVar.zeros: 3}), "2'-0\"");
      expect(
        f(15.5, {CadDimVar.lengthUnit: 3, CadDimVar.decimals: 2}),
        "1'-3.50\"",
      );
    });

    test('fractions', () {
      const fr = {CadDimVar.lengthUnit: 5, CadDimVar.decimals: 3};
      expect(f(2.375, fr), '2 3/8');
      expect(f(-0.5, fr), '-1/2');
      expect(f(7, fr), '7');
    });

    test('tolerances, limits and alternate units', () {
      const t = {
        CadDimVar.decimals: 1,
        CadDimVar.toleranceDecimals: 1,
        CadDimVar.tolerances: 1,
        CadDimVar.tolerancePlus: 0.2,
        CadDimVar.toleranceMinus: 0.2,
        CadDimVar.toleranceHeight: 0.5,
      };
      expect(f(10, t), r'10.0{\H0.5x;±0.2}');
      expect(
        f(10, {...t, CadDimVar.toleranceMinus: 0.1}),
        r'10.0{\H0.5x;\S+0.2^ -0.1;}',
      );
      expect(
        f(10, {
          ...t,
          CadDimVar.tolerancePlus: -0.1,
          CadDimVar.toleranceMinus: -0.3,
        }),
        r'10.0{\H0.5x;\S-0.1^ +0.3;}',
      );
      expect(f(10, {...t, CadDimVar.limits: 1}), r'\S10.2^ 9.8;');
      expect(
        f(10, {
          CadDimVar.decimals: 0,
          CadDimVar.alternate: 1,
          CadDimVar.alternatePost: ' mm',
        }),
        '10 [254.00 mm]',
      );
    });
  });

  test('angles', () {
    String f(double degrees, Map<int, Object> values) =>
        CadDimStyle('S', values).formatAngle(degrees * math.pi / 180);
    expect(f(45, {}), '45°');
    expect(f(45.25, {CadDimVar.angleDecimals: 2}), '45.25°');
    expect(f(45.25, {CadDimVar.angleDecimals: -1}), '45.2500°');
    expect(
      f(0.5, {CadDimVar.angleDecimals: 2, CadDimVar.angleZeros: 3}),
      '.5°',
    );
    expect(f(90, {CadDimVar.angleUnit: 2}), '100g');
    expect(
      f(180, {CadDimVar.angleUnit: 3, CadDimVar.angleDecimals: 2}),
      '3.14r',
    );
    const dms = {CadDimVar.angleUnit: 1};
    expect(f(30.5, {...dms, CadDimVar.angleDecimals: 0}), '31°');
    expect(f(30.5, {...dms, CadDimVar.angleDecimals: 2}), "30°30'");
    expect(f(30.51, {...dms, CadDimVar.angleDecimals: 4}), "30°30'36\"");
    expect(f(30.51, {...dms, CadDimVar.angleDecimals: 5}), "30°30'36.0\"");
    expect(f(5, {CadDimVar.post: 'max <>'}), 'max 5°');
    expect(f(5, {CadDimVar.post: ' max'}), '5° max');
  });

  group('style', () {
    test('falls back on what AutoCAD starts with', () {
      const s = CadDimStyle('S');
      expect(
        (s.scale, s.textHeight, s.arrowSize, s.gap),
        (1, 0.18, 0.18, 0.09),
      );
      expect(s.textStyle, 'Standard');
      expect(s.color(CadDimVar.lineColor), CadColor.byBlock);
      expect(s.withValues(const {}), same(s));
      expect(const CadDimStyle('S', {CadDimVar.scale: 0.0}).scale, 1);
    });

    test('is found by any spelling', () {
      final d = CadDrawing(dimStyles: {'Site': const CadDimStyle('Site')});
      expect(d.dimStyle('SITE')!.name, 'Site');
      expect(d.dimStyle('Site')!.name, 'Site');
      expect(d.dimStyle('x'), isNull);
    });

    test('names an arrowhead for each end', () {
      const s = CadDimStyle('S', {
        CadDimVar.block: 'A',
        CadDimVar.block1: 'B',
        CadDimVar.block2: 'C',
      });
      expect(s.arrowBlock(second: true), 'A');
      final own = s.withValues({CadDimVar.separateArrows: 1});
      expect(own.arrowBlock(second: false), 'B');
      expect(own.arrowBlock(second: true), 'C');
    });
  });

  group('typed text', () {
    test('stays, with the number where it was asked for', () {
      expect(_linear(100, text: 'TBC').label, 'TBC');
      expect(_linear(100, text: '2 x <>').label, '2 x 100');
      expect(_linear(100, text: r'<>\Xmin').label, r'100\Pmin');
    });

    test('a space shows nothing', () {
      final d = _linear(100, text: ' ');
      expect(d.label, '');
      expect(d.picture.whereType<CadMText>(), isEmpty);
      expect(d.spans, [(2, 98)]);
    });
  });

  group('linear', () {
    test('text over the line, arrowheads at the ends', () {
      final d = _linear(100);
      expect(d.tips, [_near(0, 10), _near(100, 10)]);
      expect(d.shown.position, _near(50, 11.5));
      expect(d.spans, [(2, 98)]);
    });

    test('text in the line, which leaves room for it', () {
      final d = _linear(100, style: {CadDimVar.textAbove: 0});
      expect(d.shown.position, _near(50, 10));
      expect(d.spans, hasLength(2));
      expect(d.spans.first.$2, lessThan(49));
      expect(d.spans.last.$1, greaterThan(51));
    });

    test('text below, or at an end', () {
      expect(
        _linear(100, style: {CadDimVar.textAbove: 4}).shown.position,
        _near(50, 8.5),
      );
      final first = _linear(100, style: {CadDimVar.justify: 1});
      final second = _linear(100, style: {CadDimVar.justify: 2});
      expect(first.shown.position.x, lessThan(10));
      expect(
        second.shown.position.x,
        closeTo(100 - first.shown.position.x, 1e-6),
      );
    });

    test('too short for the text: it goes past the second end', () {
      for (final fit in [0, 1, 2, 3]) {
        final d = _linear(5, style: {CadDimVar.fit: fit}, text: 'long text');
        expect(d.shown.position.x, greaterThan(5), reason: 'fit $fit');
        // Arrowheads go outside only where the style moves them too.
        final inside = d.spans.any((s) => s.$1 >= 0 && s.$2 <= 5);
        expect(inside, fit >= 2, reason: 'fit $fit');
      }
    });

    test('room for the text alone puts the arrowheads outside', () {
      final d = _linear(5);
      expect(d.shown.position.x, closeTo(2.5, 1e-9));
      expect(d.spans, [(-4, -2), (7, 9)]);
      final line = _linear(5, style: {CadDimVar.lineInside: 1});
      expect(line.spans, [(-4, -2), (0, 5), (7, 9)]);
      final forced = _linear(
        5,
        text: 'long text',
        style: {CadDimVar.textInside: 1},
      );
      expect(forced.shown.position.x, closeTo(2.5, 1e-9));
    });

    test('tick marks, blocks, and no arrowheads', () {
      final ticks = _linear(
        100,
        style: {CadDimVar.tickSize: 2.0, CadDimVar.linePast: 1.0},
      );
      expect(ticks.tips, isEmpty);
      expect(ticks.spans, [(-1, 101)]);
      expect(ticks.lines, hasLength(5));
      final blocks = _linear(100, style: {CadDimVar.block: '_ArchTick'});
      final inserts = blocks.picture.whereType<CadInsert>().toList();
      expect(
        [for (final i in inserts) i.position],
        [_near(0, 10), _near(100, 10)],
      );
      expect(inserts.first.rotation, closeTo(math.pi, 1e-9));
      expect(blocks.spans, [(0, 100)]);
      expect(_linear(100, style: {CadDimVar.block: '_None'}).tips, isEmpty);
      expect(_linear(100, style: {CadDimVar.arrowSize: 0.0}).tips, isEmpty);
    });

    test('parts the style leaves out', () {
      final d = _linear(
        100,
        style: {CadDimVar.hideExtension1: 1, CadDimVar.hideLine2: 1},
      );
      expect(d.lines, hasLength(2));
      expect(d.spans, [(2, 50)]);
      expect(d.tips, hasLength(1));
      final other = _linear(
        100,
        style: {CadDimVar.hideExtension2: 1, CadDimVar.hideLine1: 1},
      );
      expect(other.spans, [(50, 98)]);
    });

    test('slanted extension lines', () {
      final d = _linear(100, oblique: math.pi / 4);
      expect(d.tips, [_near(10, 10), _near(110, 10)]);
      expect(d.label, '100');
    });

    test('text that was moved stays where it is', () {
      final beside = _linear(100, at: const CadVec3(120, 11.5));
      expect(beside.shown.position, _near(120, 11.5));
      expect(beside.spans.last.$2, greaterThan(118));
      final before = _linear(100, at: const CadVec3(-20, 11.5));
      expect(before.spans.first.$1, lessThan(-18));
      final short = _linear(3, at: const CadVec3(-20, 11.5));
      expect(short.spans.first.$1, lessThan(-18));
      final leader = _linear(
        100,
        at: const CadVec3(60, 30),
        style: {CadDimVar.textMove: 1},
      );
      expect(
        leader.lines.where((l) => l.start.x == 50 && l.start.y == 10),
        hasLength(1),
      );
      final left = _linear(
        100,
        at: const CadVec3(20, 30),
        style: {CadDimVar.textMove: 1},
      );
      expect(left.lines.last.end.x, greaterThan(20));
    });

    test('text keeps the height it had', () {
      final d = _linear(100, style: {CadDimVar.scale: 0.0});
      final big = d
          .copyWith(
            picture: [
              CadText(_props, text: '100', position: CadVec3.zero, height: 8),
            ],
          )
          .redrawn()!;
      expect(big.shown.height, 8);
      // Everything else is scaled as the text was.
      final head = big.picture.whereType<CadSolid>().first.corners;
      expect((head[1].x - head[0].x).abs(), closeTo(8, 1e-9));
    });

    test('text keeps its text style unless the dimension style has one', () {
      final d = _linear(100);
      final named = d.copyWith(
        picture: [
          CadMText(
            _props,
            text: '100',
            position: CadVec3.zero,
            height: 3,
            style: 'Notes',
          ),
        ],
      );
      expect(named.redrawn()!.shown.style, 'Notes');
      expect(named.redrawn()!.shown.height, 3);
      final other = named.copyWith(
        style: d.style.withValues({CadDimVar.textStyle: 'Title'}),
      );
      expect(other.redrawn()!.shown.style, 'Title');
      expect(other.picture, same(named.picture));
    });

    test('seen from below', () {
      final d = _dim(
        CadDimensionKind.linear,
        const [CadVec3(0, 0, 3), CadVec3(-10, 0, 3), CadVec3(-10, 9, 3)],
        normal: const CadVec3(0, 0, -1),
        style: {CadDimVar.block: 'Dot'},
      ).redrawn()!;
      expect(d.label, '10');
      expect(d.shown.position.z, 3);
      expect(d.shown.normal.z, -1);
    });
  });

  test('aligned', () {
    final d = _dim(CadDimensionKind.aligned, const [
      CadVec3(0, 0),
      CadVec3(30, 40),
      CadVec3(22, 46),
    ]).redrawn()!;
    expect(d.label, '50');
    expect(d.shown.xAxis, _near(0.6, 0.8));
    expect(d.tips, [_near(-8, 6), _near(22, 46)]);
  });

  group('radius and diameter', () {
    CadDimension radius(double r, {CadVec3? at, Map<int, Object>? style}) =>
        _dim(
          CadDimensionKind.radius,
          [CadVec3.zero, CadVec3(r, 0)],
          at: at,
          style: style ?? const {},
        ).redrawn()!;
    CadDimension diameter(double r, {CadVec3? at, Map<int, Object>? style}) =>
        _dim(
          CadDimensionKind.diameter,
          [CadVec3(-r, 0), CadVec3(r, 0)],
          at: at,
          style: style ?? const {},
        ).redrawn()!;

    test('inside', () {
      final r = radius(50);
      expect(r.label, 'R50');
      expect(r.tips, [_near(50, 0)]);
      expect(r.shown.position, _near(25, 1.5));
      final d = diameter(50);
      expect(d.label, 'Ø100');
      expect(d.tips, [_near(50, 0), _near(-50, 0)]);
      expect(d.lines.single.start, _near(-48, 0));
    });

    test('outside when it does not fit', () {
      final r = radius(4);
      expect(r.shown.position.x, greaterThan(8));
      expect(r.lines, isNotEmpty);
      final d = diameter(3, style: {CadDimVar.lineInside: 1});
      expect(d.tips, hasLength(2));
      expect(d.shown.position.x, greaterThan(7));
      final marked = radius(4, style: {CadDimVar.centerMark: -1.0});
      expect(marked.lines.length, greaterThan(r.lines.length));
      final none = radius(4, style: {CadDimVar.centerMark: 0.0});
      expect(none.lines.length, lessThan(marked.lines.length));
    });

    test('where the text was put', () {
      final along = radius(50, at: const CadVec3(30, 5));
      expect(along.shown.position, _near(30, 1.5));
      final free = radius(
        50,
        at: const CadVec3(30, 5),
        style: {CadDimVar.textMove: 2},
      );
      expect(free.shown.position, _near(30, 5));
      expect(diameter(50, at: const CadVec3(-70, 0)).tips.first, _near(-50, 0));
      final level = _dim(
        CadDimensionKind.radius,
        [CadVec3.zero, const CadVec3(30, 40)],
        at: const CadVec3(60, 70),
        style: {CadDimVar.levelOutside: 1},
      ).redrawn()!;
      expect(level.shown.xAxis, _near(1, 0));
      // The leader bends level before the text.
      expect(level.lines.last.start.y, closeTo(70, 1e-9));
      expect(level.lines.last.end.y, closeTo(70, 1e-9));
    });
  });

  group('angular', () {
    CadDimension corner(CadVec3 arc, {Map<int, Object>? style, CadVec3? at}) =>
        _dim(
          CadDimensionKind.angularPoints,
          [CadVec3.zero, const CadVec3(60, 0), const CadVec3(0, 60), arc],
          style: style ?? const {},
          at: at,
        ).redrawn()!;

    test('between two points, on the side of the arc', () {
      final d = corner(const CadVec3(30, 30));
      expect(d.label, '90°');
      expect(d.tips, [_near(math.sqrt(1800), 0), _near(0, math.sqrt(1800))]);
      expect(d.arcs, hasLength(1));
      expect(d.corner!.sweep, closeTo(math.pi / 2, 1e-9));
      expect(d.corner!.origin2, const CadVec3(0, 60));
      expect(_linear(5).corner, isNull);
      expect(corner(const CadVec3(-30, -30)).label, '270°');
      // On a side it could be either.
      expect(corner(const CadVec3(0, 40)).label, '90°');
      expect(corner(const CadVec3(40, 0)).label, '90°');
    });

    test('between two lines, in the corner with the arc', () {
      CadDimension lines(CadVec3 arc) => _dim(CadDimensionKind.angularLines, [
        const CadVec3(10, 0),
        const CadVec3(50, 0),
        const CadVec3(10, 10),
        const CadVec3(50, 50),
        arc,
      ]).redrawn()!;
      expect(lines(const CadVec3(40, 10)).label, '45°');
      expect(lines(const CadVec3(0, 40)).label, '135°');
      expect(lines(const CadVec3(-40, -10)).label, '45°');
    });

    test('no extension line over a line that the arc meets', () {
      List<CadLine> extensions(double r) =>
          _dim(CadDimensionKind.angularLines, [
            const CadVec3(20, 0),
            const CadVec3(50, 0),
            const CadVec3(0, 20),
            const CadVec3(0, 50),
            CadVec3(r * math.sqrt1_2, r * math.sqrt1_2),
          ]).redrawn()!.lines;
      expect(extensions(35), isEmpty);
      expect(extensions(10).first.start, _near(19.5, 0));
      expect(extensions(10).first.end, _near(9, 0));
      expect(extensions(70).first.start, _near(50.5, 0));
    });

    test('text inside the arc stays clear of it', () {
      final d = _dim(CadDimensionKind.angularPoints, const [
        CadVec3.zero,
        CadVec3(-20, -20),
        CadVec3(20, -20),
        CadVec3(0, -20),
      ], text: 'a long text').redrawn()!;
      final low = d.shown.position.y - 1; // half its height
      expect(math.sqrt(low * low + 25), lessThan(20));
      expect(d.shown.xAxis, _near(1, 0));
    });

    test('text in the arc, and outside a small one', () {
      final cut = corner(
        const CadVec3(30, 30),
        style: {CadDimVar.textAbove: 0},
      );
      expect(cut.arcs, hasLength(2));
      final small = corner(const CadVec3(1, 1));
      expect(small.arcs, isNotEmpty);
      final half = corner(
        const CadVec3(30, 30),
        style: {CadDimVar.hideLine1: 1},
      );
      expect(half.tips, hasLength(1));
      expect(
        corner(const CadVec3(30, 30), style: {CadDimVar.hideLine2: 1}).tips,
        hasLength(1),
      );
    });

    test('text that was moved stays where it is', () {
      for (final at in const [
        CadVec3(40, 20),
        CadVec3(40, -20),
        CadVec3(-20, 40),
      ]) {
        final d = corner(const CadVec3(30, 30), at: at);
        expect(d.shown.position, _near(at.x, at.y));
        expect(d.arcs, isNotEmpty);
      }
    });
  });

  group('ordinate', () {
    CadDimension ordinate(CadVec3 end, {bool alongX = false, CadVec3? at}) =>
        _dim(
          CadDimensionKind.ordinate,
          [CadVec3.zero, const CadVec3(12, 7), end],
          alongX: alongX,
          at: at,
        ).redrawn()!;

    test('a straight leader', () {
      final x = ordinate(const CadVec3(12, 30), alongX: true);
      expect(x.label, '12');
      expect(x.lines.single.end, _near(12, 30));
      final y = ordinate(const CadVec3(-20, 7));
      expect(y.label, '7');
      expect(y.shown.position.x, lessThan(-20));
      expect(y.shown.xAxis, _near(1, 0));
    });

    test('a leader with a jog, and moved text', () {
      final d = ordinate(const CadVec3(40, 12), at: const CadVec3(50, 14));
      expect(d.lines, hasLength(3));
      expect(d.shown.position, _near(50, 14));
      expect(ordinate(const CadVec3(12.2, 9)).lines, isEmpty);
    });
  });

  test('nothing to measure', () {
    const p = CadVec3(1, 1);
    for (final d in [
      _dim(CadDimensionKind.linear, const []),
      _dim(CadDimensionKind.aligned, const [p, p, CadVec3(5, 5)]),
      _dim(CadDimensionKind.radius, const [p, p]),
      _dim(CadDimensionKind.angularPoints, const [p, p, CadVec3.zero, p]),
      _dim(CadDimensionKind.angularPoints, const [
        p,
        CadVec3.zero,
        CadVec3(2, 1),
        p,
      ]),
      _dim(CadDimensionKind.angularLines, const [
        CadVec3(0, 0),
        CadVec3(5, 0),
        CadVec3(0, 1),
        CadVec3(5, 1),
        p,
      ]),
      _dim(
        CadDimensionKind.linear,
        const [p, CadVec3(5, 5), p],
        style: {CadDimVar.textHeight: 0.0},
      ),
      _dim(CadDimensionKind.linear, const [
        p,
        CadVec3(5, 5),
        CadVec3(double.infinity, 0),
      ]),
    ]) {
      expect(d.redrawn(), isNull, reason: '${d.kind}');
    }
    expect(_dim(CadDimensionKind.linear, const []).label, isNull);
  });

  test('pictures come from blocks, which go unless something uses them', () {
    CadDimension dim() => _dim(CadDimensionKind.aligned, const [
      CadVec3.zero,
      CadVec3(10, 0),
      CadVec3(10, 5),
    ]);
    CadBlock block(String name, {bool empty = false}) => CadBlock(
      name,
      entities: [if (!empty) const CadPoint(_props, position: CadVec3.zero)],
    );
    final own = dim(), shared = dim(), blank = dim(), nested = dim();
    final broken = _dim(CadDimensionKind.linear, const []);
    final d = CadDrawing(
      blocks: {
        for (final b in [
          block('*D1'),
          block('*D2'),
          block('*D3', empty: true),
          block('*D4'),
          CadBlock('Door', entities: [nested]),
        ])
          b.name: b,
      },
      modelSpace: [
        own,
        shared,
        blank,
        broken,
        const CadInsert(_props, block: '*d2', position: CadVec3.zero),
      ],
    );
    attachDimensionPictures(d, {
      own: '*D1',
      shared: '*D2',
      blank: '*D3',
      nested: '*D4',
    });
    expect(d.blocks.keys, ['*D2', 'Door']);
    List<CadEntity> picture(CadEntity e) => (e as CadDimension).picture;
    expect(picture(d.modelSpace[0]).single, isA<CadPoint>());
    expect(picture(d.modelSpace[1]).single, isA<CadPoint>());
    expect(picture(d.modelSpace[2]).length, greaterThan(3));
    expect(picture(d.modelSpace[3]), isEmpty);
    expect(picture(d.block('Door')!.entities.single).single, isA<CadPoint>());
  });

  test('what a style sets apart from another', () {
    const base = CadDimStyle('A', {
      CadDimVar.decimals: 2,
      CadDimVar.scale: 1.0,
    });
    final own = base.withValues({CadDimVar.decimals: 0, CadDimVar.post: ' m'});
    expect(own.differencesFrom(base), {
      CadDimVar.decimals: 0,
      CadDimVar.post: ' m',
    });
    expect(base.differencesFrom(base), isEmpty);
  });
}
