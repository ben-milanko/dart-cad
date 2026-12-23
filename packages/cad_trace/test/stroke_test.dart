import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_trace/cad_trace.dart';
import 'package:test/test.dart';

import 'support/ink.dart';

String _show(Stroke s) {
  // Either end first, the same way each time.
  final ends = [s.from, s.to]
    ..sort((a, b) => (a.x + a.y * 3).compareTo(b.x + b.y * 3));
  // To the nearest 2, as open ends are half a pixel out.
  int even(double v) => (v / 2).round() * 2;
  String at(Pt p) => '${even(p.x)},${even(p.y)}';
  if (s.circle case (:final center, :final radius)?) {
    return 'circle ${at(center)} ${radius.round()}';
  }
  final what = s.dashed
      ? 'dashed'
      : s.bulge == 0
      ? 'line'
      : 'arc';
  return '$what ${at(ends[0])} ${at(ends[1])}';
}

/// [photo] seen from aslant, on a dark table.
Photo _onTable(Photo photo, List<Pt> corners, int width, int height) {
  // Straightening it from a frame about it that has the photo's corners where
  // these are would need the sum the other way round, which is what this is.
  final out = Uint16List(width * height)..fillRange(0, width * height, 5000);
  final [a, b, c, d] = corners;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      // Where along its sides, by halving.
      var u = 0.5, v = 0.5;
      for (var i = 0; i < 12; i++) {
        final px =
            (a.x * (1 - u) + b.x * u) * (1 - v) + (d.x * (1 - u) + c.x * u) * v;
        final py =
            (a.y * (1 - u) + b.y * u) * (1 - v) + (d.y * (1 - u) + c.y * u) * v;
        final xu = (b.x - a.x) * (1 - v) + (c.x - d.x) * v;
        final yu = (b.y - a.y) * (1 - v) + (c.y - d.y) * v;
        final xv = (d.x - a.x) * (1 - u) + (c.x - b.x) * u;
        final yv = (d.y - a.y) * (1 - u) + (c.y - b.y) * u;
        final det = xu * yv - xv * yu;
        u += ((x - px) * yv - (y - py) * xv) / det;
        v += ((y - py) * xu - (x - px) * yu) / det;
      }
      if (u < 0 || v < 0 || u > 1 || v > 1) continue;
      out[y * width + x] = photo
          .at(u * (photo.width - 1), v * (photo.height - 1))
          .round();
    }
  }
  return Photo(width, height, out);
}

void main() {
  test('a drawing becomes lines, arcs and circles that meet', () {
    for (final pen in [3.0, 5.0, 8.0]) {
      final ink = Ink(900, 700)
        ..line(100, 100, 700, 100, pen: pen)
        ..line(700, 100, 700, 500, pen: pen)
        ..line(700, 500, 160, 500, pen: pen)
        ..arc(160, 440, 60, from: math.pi / 2, to: math.pi, pen: pen)
        ..line(100, 440, 100, 100, pen: pen)
        // Right across, one that ends on it, and one that touches nothing.
        ..line(400, 50, 400, 600, pen: pen)
        ..line(400, 300, 700, 300, pen: pen)
        ..line(450, 350, 600, 450, pen: pen)
        ..arc(250, 280, 80, pen: pen)
        // A letter.
        ..line(800, 600, 803, 610, pen: pen / 2)
        ..line(803, 610, 806, 600, pen: pen / 2);
      final t = traceStrokes(ink.take());
      expect(
        t.strokes.map(_show),
        unorderedEquals([
          'line 100,100 700,100',
          'line 700,100 700,500',
          'line 160,500 700,500',
          'arc 100,440 160,500',
          'line 100,100 100,440',
          'line 400,50 400,600',
          'line 400,300 700,300',
          'line 450,350 600,450',
          'circle 250,280 80',
        ]),
        reason: 'pen $pen',
      );
      expect(t.width, closeTo(pen, 1));
      expect(t.marks, isNotEmpty);
      expect(t.angle.abs(), lessThan(0.001));
      final p = t.back((x: 100, y: 100));
      expect(p.x, closeTo(100, 0.5));
      expect(p.y, closeTo(599, 0.5));
    }
  });

  test('a slot closes, and dashes become one line', () {
    final ink = Ink(700, 400)
      ..line(150, 100, 350, 100)
      ..line(150, 200, 350, 200)
      ..arc(150, 150, 50, from: math.pi / 2, to: 3 * math.pi / 2)
      ..arc(350, 150, 50, from: -math.pi / 2, to: math.pi / 2);
    for (var x = 100.0; x < 600; x += 40) {
      ink.line(x, 300, x + 25, 300, pen: 3);
    }
    final t = traceStrokes(ink.take());
    expect(
      t.strokes.where((s) => !s.dashed).map(_show),
      unorderedEquals([
        'line 150,100 350,100',
        'line 150,200 350,200',
        'arc 150,100 150,200',
        'arc 350,100 350,200',
      ]),
    );
    final dashed = t.strokes.singleWhere((s) => s.dashed);
    expect(dashed.from.x, closeTo(100, 2));
    expect(dashed.to.x, closeTo(605, 2));
    final arc = t.strokes.firstWhere((s) => s.bulge != 0);
    expect(arc.bulge.abs(), closeTo(1, 0.01));
    expect(t.marks, isEmpty);
  });

  test('a crooked drawing is set upright', () {
    const a = 0.03;
    Pt turned(double x, double y) => (
      x: 80 + x * math.cos(a) - y * math.sin(a),
      y: 60 + x * math.sin(a) + y * math.cos(a),
    );
    final ink = Ink(700, 500);
    final corners = [
      turned(0, 0),
      turned(500, 0),
      turned(500, 300),
      turned(0, 300),
    ];
    for (var i = 0; i < 4; i++) {
      final p = corners[i], q = corners[(i + 1) % 4];
      ink.line(p.x, p.y, q.x, q.y);
    }
    final t = traceStrokes(ink.take());
    expect(t.angle, closeTo(-a, 0.001));
    expect(t.strokes, hasLength(4));
    for (final s in t.strokes) {
      final dx = (s.to.x - s.from.x).abs(), dy = (s.to.y - s.from.y).abs();
      expect(math.min(dx, dy), lessThan(1e-6));
      expect(math.max(dx, dy), anyOf(closeTo(500, 0.5), closeTo(300, 0.5)));
    }
    final as = traceStrokes(ink.take(), const StrokeOptions(square: false));
    expect(as.angle, 0);
  });

  test('a line by hand is straight when wobbles are allowed for', () {
    final ink = Ink(900, 300);
    for (var x = 100; x < 800; x += 10) {
      double y(int x) => 150 + 4 * math.sin(x / 40);
      ink.line(x.toDouble(), y(x), x + 10.0, y(x + 10));
    }
    expect(traceStrokes(ink.take()).strokes.length, greaterThan(3));
    final t = traceStrokes(ink.take(), const StrokeOptions(wobble: 6));
    expect(t.strokes, hasLength(1));
    expect(t.strokes.single.bulge, 0);
    expect(t.strokes.single.from.y, closeTo(t.strokes.single.to.y, 1e-6));
  });

  test('a blank sheet has nothing on it', () {
    final t = traceStrokes(Ink(300, 200).take());
    expect(t.strokes, isEmpty);
    expect(t.marks, isEmpty);
  });

  test('paper on a table is found and straightened', () {
    final drawn =
        (Ink(840, 594)
              ..line(100, 100, 700, 100)
              ..line(700, 100, 700, 500)
              ..line(700, 500, 100, 500)
              ..line(100, 500, 100, 100)
              ..arc(400, 300, 100))
            .take();
    const corners = <Pt>[
      (x: 130, y: 90),
      (x: 1010, y: 60),
      (x: 1070, y: 720),
      (x: 80, y: 690),
    ];
    final photo = _onTable(drawn, corners, 1150, 800);
    final found = findPaper(photo);
    for (final (i, p) in found.indexed) {
      expect(p.x, closeTo(corners[i].x, 1.5));
      expect(p.y, closeTo(corners[i].y, 1.5));
    }
    // Put near by hand, they go to the edges.
    final near = snapToPaper(photo, [
      for (final p in corners) (x: p.x + 5, y: p.y - 4),
    ], 12);
    for (final (i, p) in near.indexed) {
      expect(p.x, closeTo(corners[i].x, 1.5));
      expect(p.y, closeTo(corners[i].y, 1.5));
    }
    final flat = straighten(photo, found, ratio: 840 / 594);
    expect(flat.width / flat.height, closeTo(840 / 594, 0.005));
    expect(straighten(photo, found).width, greaterThan(950));
    final t = traceStrokes(flat, const StrokeOptions(margin: 8));
    expect(t.strokes, hasLength(5));
  });

  test('a scan is all paper', () {
    final scan = (Ink(840, 594)..line(100, 100, 700, 100)).take();
    expect(findPaper(scan), [
      (x: 0.0, y: 0.0),
      (x: 839.0, y: 0.0),
      (x: 839.0, y: 593.0),
      (x: 0.0, y: 593.0),
    ]);
  });
}
