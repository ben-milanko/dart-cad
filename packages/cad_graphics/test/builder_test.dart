import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  CadDrawing drawing(List<CadEntity> model, {Map<String, CadBlock>? blocks}) =>
      CadDrawing(
        modelSpace: model,
        blocks: blocks,
        layers: {
          '0': const CadLayer('0'),
          'RED': const CadLayer('RED', color: CadIndexColor(1)),
        },
      );

  test('line resolves ByLayer colour and ACI 7 to foreground', () {
    final d = drawing([
      const CadLine(
        CadEntityProps(layer: 'RED'),
        start: CadVec3(0, 0),
        end: CadVec3(10, 0),
      ),
      const CadLine(
        CadEntityProps(),
        start: CadVec3(0, 0),
        end: CadVec3(0, 10),
      ),
    ]);
    final dl = CadDisplayListBuilder(d).buildModel();
    expect(dl.primitives, hasLength(2));
    expect(dl.primitives[0].color, 0xFF0000);
    expect(dl.primitives[1].color, foregroundColor);
    expect(dl.bounds.maxX, 10);
    expect(dl.bounds.maxY, 10);
  });

  test('insert applies base point, scale, rotation and ByBlock colour', () {
    final block = CadBlock(
      'B',
      basePoint: const CadVec3(1, 0),
      entities: [
        const CadLine(
          CadEntityProps(color: CadColor.byBlock),
          start: CadVec3(1, 0),
          end: CadVec3(2, 0),
        ),
      ],
    );
    final d = drawing(
      [
        const CadInsert(
          CadEntityProps(layer: 'RED', color: CadIndexColor(3)),
          block: 'B',
          position: CadVec3(5, 5),
          scale: CadVec3(2, 2, 1),
          rotation: math.pi / 2,
        ),
      ],
      blocks: {'B': block},
    );
    final s =
        CadDisplayListBuilder(d).buildModel().primitives.single as CadStroke;
    // (1,0)-(2,0) minus base -> (0,0)-(1,0), x2 -> (0,0)-(2,0),
    // rotated 90 -> (0,0)-(0,2), moved -> (5,5)-(5,7).
    expect(s.points[0], closeTo(5, 1e-9));
    expect(s.points[1], closeTo(5, 1e-9));
    expect(s.points[2], closeTo(5, 1e-9));
    expect(s.points[3], closeTo(7, 1e-9));
    expect(s.color, 0x00FF00);
    // Layer-0 entities inside a block take the insert's layer.
    expect(s.layer, 'RED');
  });

  test('self-referencing blocks do not recurse forever', () {
    final block = CadBlock(
      'LOOP',
      entities: [
        const CadInsert(
          CadEntityProps(),
          block: 'LOOP',
          position: CadVec3.zero,
        ),
        const CadLine(
          CadEntityProps(),
          start: CadVec3.zero,
          end: CadVec3(1, 1),
        ),
      ],
    );
    final d = drawing(
      [
        const CadInsert(
          CadEntityProps(),
          block: 'LOOP',
          position: CadVec3.zero,
        ),
      ],
      blocks: {'LOOP': block},
    );
    expect(CadDisplayListBuilder(d).buildModel().primitives, hasLength(1));
  });

  test('bulge of 1 is a semicircle', () {
    final pts = bulgeSegment(const CadVec3(0, 0), const CadVec3(2, 0), 1.0);
    expect(pts.last.x, closeTo(2, 1e-9));
    expect(pts.last.y, closeTo(0, 1e-9));
    // Positive bulge turns counter-clockwise: the arc dips below the chord
    // going left to right... its midpoint is at (1, -1).
    final mid = pts[pts.length ~/ 2 - 1];
    expect(mid.y, lessThan(0));
    for (final p in pts) {
      expect(math.sqrt(math.pow(p.x - 1, 2) + p.y * p.y), closeTo(1, 1e-9));
    }
  });

  test('arbitrary axis algorithm maps a -Z extrusion to a mirror', () {
    final m = CadMatrix.ocs(const CadVec3(0, 0, -1));
    final p = m.map(const CadVec3(1, 2, 0));
    expect(p.x, closeTo(-1, 1e-12));
    expect(p.y, closeTo(2, 1e-12));
  });

  test('clamped cubic B-spline passes through its end points', () {
    const s = CadSpline(
      CadEntityProps(),
      degree: 3,
      knots: [0, 0, 0, 0, 1, 1, 1, 1],
      controlPoints: [
        CadVec3(0, 0),
        CadVec3(1, 2),
        CadVec3(3, 2),
        CadVec3(4, 0),
      ],
    );
    final pts = splinePoints(s);
    expect(pts.first.x, closeTo(0, 1e-9));
    expect(pts.last.x, closeTo(4, 1e-9));
    expect(pts.last.y, closeTo(0, 1e-9));
    // Midpoint of this symmetric Bezier is (2, 1.5).
    final mid = pts[pts.length ~/ 2];
    expect(mid.x, closeTo(2, 1e-9));
    expect(mid.y, closeTo(1.5, 1e-9));
  });

  test('MTEXT and TEXT codes become plain text', () {
    expect(plainMText(r'{\fArial|b0;Hello}\PWorld'), 'Hello\nWorld');
    expect(plainMText(r'\S1/2;"'), '1/2"');
    expect(plainMText(r'Ø\~10'), 'Ø 10');
    expect(plainText('45%%d %%p0.1 %%c20'), '45° ±0.1 ⌀20');
  });

  test('hatch lines are clipped to the boundary with even-odd holes', () {
    final square = [
      const CadVec3(0, 0),
      const CadVec3(10, 0),
      const CadVec3(10, 10),
      const CadVec3(0, 10),
    ];
    final hole = [
      const CadVec3(4, 4),
      const CadVec3(6, 4),
      const CadVec3(6, 6),
      const CadVec3(4, 6),
    ];
    // Horizontal lines every 1 unit, continuous.
    const lines = [
      CadHatchLine(angle: 0, base: CadVec3(0, 0.5), offset: CadVec3(0, 1)),
    ];
    final segs = hatchSegments([square, hole], lines)!;
    // 10 lines; the two through the hole (y = 4.5, 5.5) split in two.
    expect(segs.length ~/ 4, 12);
    for (var i = 0; i < segs.length; i += 4) {
      final y = segs[i + 1];
      if (y > 4 && y < 6) {
        final x0 = segs[i], x1 = segs[i + 2];
        expect(x1 <= 4 + 1e-9 || x0 >= 6 - 1e-9, isTrue);
      }
    }
  });

  test('outlines on top of each other leave no crumbs of hatch', () {
    List<CadVec3> outline(double by) => [
      CadVec3(by, by),
      CadVec3(100 + by, by),
      CadVec3(100 + by, 100 + by),
      CadVec3(by, 100 + by),
    ];
    const lines = [
      CadHatchLine(angle: 0.7, base: CadVec3.zero, offset: CadVec3(0, 3)),
    ];
    expect(hatchSegments([outline(0)], lines), isNotEmpty);
    expect(hatchSegments([outline(0), outline(1e-7)], lines), isEmpty);
  });

  test('dashes follow the pattern period', () {
    final square = [
      const CadVec3(0, 0),
      const CadVec3(10, 0),
      const CadVec3(10, 1),
      const CadVec3(0, 1),
    ];
    const lines = [
      CadHatchLine(
        angle: 0,
        base: CadVec3(0, 0.5),
        offset: CadVec3(0, 10),
        dashes: [1, -1],
      ),
    ];
    final segs = hatchSegments([square], lines)!;
    expect(segs.length ~/ 4, 5);
    expect(segs[0], closeTo(0, 1e-9));
    expect(segs[2], closeTo(1, 1e-9));
  });

  test('dashed rows are staggered once, at any angle', () {
    const square = [
      CadVec3(-20, -20),
      CadVec3(20, -20),
      CadVec3(20, 20),
      CadVec3(-20, 20),
    ];
    for (final angle in [0.0, math.pi / 6]) {
      final c = math.cos(angle), s = math.sin(angle);
      // Brick joints: rows 1 apart, each shifted by half the period of 2.
      final segs = hatchSegments(
        [square],
        [
          CadHatchLine(
            angle: angle,
            base: CadVec3.zero,
            offset: CadVec3(c - s, s + c),
            dashes: const [1, -1],
          ),
        ],
      )!;
      final rows = <int>{};
      for (var i = 0; i < segs.length; i += 4) {
        // Back into the pattern's frame.
        final along = segs[i] * c + segs[i + 1] * s;
        final end = segs[i + 2] * c + segs[i + 3] * s;
        final row = (segs[i + 1] * c - segs[i] * s).round();
        if (end - along < 1 - 1e-6) continue; // cut by the boundary
        rows.add(row);
        final phase = (along - row) / 2;
        expect(phase, closeTo(phase.roundToDouble(), 1e-6), reason: 'row $row');
      }
      expect(rows, containsAll([-3, -2, -1, 0, 1, 2, 3]));
    }
  });

  test('hidden entities are left out, also in viewports', () {
    CadLine line(double y) => CadLine(
      const CadEntityProps(),
      start: CadVec3(0, y),
      end: CadVec3(10, y),
    );
    CadViewport viewport() => CadViewport(
      const CadEntityProps(),
      center: const CadVec3(5, 5),
      width: 10,
      height: 10,
      viewCenter: const CadVec3(5, 5),
      viewHeight: 10,
    );
    final gone = line(1), noted = line(2), off = viewport();
    final d = CadDrawing(
      modelSpace: [gone, line(3)],
      blocks: {
        'P': CadBlock('P', entities: [viewport(), viewport(), off, noted]),
      },
      layouts: const [CadLayout('Sheet', block: 'P')],
    );
    addTearDown(() => CadDisplayListBuilder.planViewportCache = true);
    for (final cache in [true, false]) {
      CadDisplayListBuilder.planViewportCache = cache;
      final b = CadDisplayListBuilder(d, hidden: {gone, noted, off});
      expect(b.buildModel().primitives, hasLength(1));
      // The shown viewport and its border; the hidden one leaves neither.
      final sheet = b.buildLayout(d.layouts.single).primitives;
      expect(sheet, hasLength(2));
      final group = sheet.whereType<CadClipGroup>().single;
      expect(group.children, hasLength(1));
    }
  });

  test('a fill in the colour of the background hides what is under it', () {
    CadHatch fill(CadColor color, {String layer = '0'}) => CadHatch(
      CadEntityProps(layer: layer, color: color),
      solid: true,
      loops: const [
        [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(9, 0),
          CadPolylineVertex(9, 9),
        ],
      ],
    );
    const line = CadLine(
      CadEntityProps(color: CadTrueColor(1)),
      start: CadVec3.zero,
      end: CadVec3(9, 9),
    );
    final list = CadDisplayListBuilder(
      CadDrawing(
        layers: {'Paper': const CadLayer('Paper', color: CadColor.background)},
        modelSpace: [
          line,
          fill(const CadTrueColor(2)),
          fill(CadColor.background),
          fill(const CadTrueColor(3)),
          fill(CadColor.byLayer, layer: 'Paper'),
        ],
      ),
    ).buildModel();
    // Ordinary fills go to the back, unless a mask would hide them there.
    expect(
      [for (final p in list.primitives) p.color],
      [2, 1, backgroundColor, 3, backgroundColor],
    );
  });
}
