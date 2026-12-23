import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// 100 x 60, 2 thick, with a hole of 8 in it and in its 40 flange.
final _history = SheetHistory.of(
  SheetMetalPart(
    outline: rectangleLoop(0, 0, 100, 60),
    thickness: 2,
    holes: [circleLoop(30, 20, 4), rectangleLoop(60, 20, 10, 10)],
    flanges: [
      SheetFlange(edge: 2, length: 40, holes: [circleLoop(30, 20, 4)]),
    ],
  ),
);

SheetHistory _with(
  SheetHistory h,
  Map<int, SheetShape Function(HoleShape)> f,
) => SheetHistory([
  for (final s in h.steps)
    f[s.id] == null ? s : s.copyWith(shape: f[s.id]!(s.shape as HoleShape)),
]);

/// M6 in both round holes.
SheetHistory tapped() => _with(_history, {
  for (final s in _history.steps)
    if (s.shape case HoleShape(:final outline) when outline.length == 2)
      s.id: (hole) => sizesOf(hole)['thread']!.apply(6),
});

Matcher _refused(String why) => throwsA(
  isA<SheetMetalException>().having((e) => e.message, 'message', contains(why)),
);

void main() {
  test('a thread makes the hole as large as is drilled for it', () {
    final made = tapped().build(), part = made.part;
    expect(made.errors, isEmpty);
    expect(part.taps, hasLength(2));
    expect(HoleSize.of(part.holes.first).width, closeTo(5, 1e-9));
    final flat = part.flatPattern();
    expect([for (final t in flat.threads) t.diameter], [6, 6]);
    for (final t in flat.threads) {
      expect(
        flat.holes.where(
          (h) =>
              h.length == 2 &&
              (CadVec3(h[0].x + h[1].x, h[0].y + h[1].y) * 0.5 - t.center)
                      .length <
                  1e-9,
        ),
        hasLength(1),
      );
    }
    final arcs = flat.entities().whereType<CadArc>();
    expect(arcs, hasLength(2));
    expect(arcs.first.radius, 3);
    expect(
      FlatPattern.layers.map((l) => l.name),
      contains(arcs.first.props.layer),
    );

    // Lines through the sheet, on the walls of the holes.
    final lines = [for (final t in part.threads) t.lines.single];
    expect(lines, hasLength(2));
    for (final p in lines.first) {
      expect(
        (CadVec3(p.x, p.y) - const CadVec3(30, 20)).length,
        closeTo(2.5, 1e-9),
      );
      expect(p.z, inInclusiveRange(0, 2));
    }
    final f = part.frameAt([0]);
    for (final p in lines.last) {
      final q = f.local(p);
      expect(
        (CadVec3(q.x, q.y) - const CadVec3(30, 20)).length,
        closeTo(2.5, 1e-9),
      );
    }
    expect(
      PartSource.sheetHistory(tapped())
          .block('S')!
          .entities
          .whereType<CadPolyline>(),
      hasLength(2),
    );
  });

  test('its sizes', () {
    final hole = HoleShape(circleLoop(0, 0, 4));
    expect(sizesOf(hole)['thread']!.value, 0);
    expect(sizesOf(hole).containsKey('pitch'), isFalse);
    final m10 = sizesOf(hole)['thread']!.apply(10) as HoleShape;
    expect(m10.thread, (diameter: 10.0, pitch: 1.5));
    final fine = sizesOf(m10)['pitch']!.apply(1) as HoleShape;
    expect(HoleSize.of(fine.outline).width, closeTo(9, 1e-9));
    final none = sizesOf(fine)['thread']!.apply(0) as HoleShape;
    expect(none.thread, isNull);
    expect(HoleSize.of(none.outline).width, closeTo(9, 1e-9));
    final inch = sizesOf(hole)['thread']!.apply(0.2362) as HoleShape;
    expect(inch.thread!.pitch, closeTo(1 / 25.4, 1e-9));
    expect(() => sizesOf(hole)['thread']!.apply(7.3), _refused('no metric'));
    expect(() => sizesOf(m10)['pitch']!.apply(0), _refused('pitch'));
    final square = HoleShape(rectangleLoop(0, 0, 5, 5));
    expect(sizesOf(square).containsKey('thread'), isFalse);
    expect(
      () => square.withThread((diameter: 6, pitch: 1)),
      _refused('round hole'),
    );
  });

  test('a hole changed until the thread is too large says so', () {
    final h = tapped();
    final id = h.steps[1].id;
    final wide = _with(h, {
      id: (hole) => sizesOf(hole)['width']!.apply(20) as HoleShape,
    }).build();
    expect(wide.errors[id], contains('doesn\'t fit'));
    // A little more than usual is fine.
    final some = _with(h, {
      id: (hole) => sizesOf(hole)['width']!.apply(5.1) as HoleShape,
    }).build();
    expect(some.errors, isEmpty);
  });

  test('it is kept when the part is changed or saved', () {
    final h = SheetHistory.fromJson(jsonDecode(jsonEncode(tapped().toJson())));
    final made = h.build();
    expect(made.part.taps, hasLength(2));
    final after = h.edited(
      made,
      made.part.copyWith(
        holes: [
          HoleSize.of(made.part.holes.first)
              .apply(made.part.holes.first, x: 40),
          made.part.holes.last,
        ],
      ),
    );
    final moved = after.build().part;
    expect([for (final t in moved.taps) t.x], [40, 30]);
    expect(moved.mirrored.taps, hasLength(2));

    final part = SheetMetalPart.fromJson(
      jsonDecode(jsonEncode(moved.toJson())),
    );
    expect(part.flatPattern().threads, hasLength(2));
    expect(SheetHistory.of(part).build().part.taps, hasLength(2));
    final json = part.toJson();
    json['taps'] = [
      {
        'thread': 6,
        'at': [0, 0],
      },
    ];
    expect(() => SheetMetalPart.fromJson(json), throwsFormatException);
  });

  test('a cut that takes the hole takes the thread', () {
    final part = tapped().build().part;
    SheetCut box(double x) => SheetCut(
      SolidFeature(
        kind: SolidKind.box,
        sizes: const {
          SolidSize.length: 10,
          SolidSize.width: 10,
          SolidSize.height: 10,
        },
        position: CadVec3(x, 15, -5),
      ),
    );
    expect(part.copyWith(cuts: [box(25)]).threads, hasLength(1));
    expect(part.copyWith(cuts: [box(80)]).threads, hasLength(2));
  });

  test('on the side of a bend across the piece', () {
    final h = SheetHistory.of(
      SheetMetalPart(
        outline: rectangleLoop(0, 0, 100, 60),
        thickness: 2,
        holes: [circleLoop(80, 30, 2.5), circleLoop(20, 30, 2.5)],
      ).addFold(const SheetFold(edge: 1, distance: 50, angle: math.pi / 2)),
    );
    final part = _with(h, {
      for (final s in h.steps)
        if (s.shape is HoleShape)
          s.id: (hole) => hole.withThread((diameter: 6, pitch: 1)),
    }).build().part;
    expect(part.flatPattern().threads, hasLength(2));
    final flat = [
      for (final line in part.threads.expand((t) => t.lines))
        (line.map((p) => p.z).reduce(math.max) -
            line.map((p) => p.z).reduce(math.min)),
    ]..sort();
    expect(flat.first, closeTo(2, 1e-6));
    expect(flat.last, closeTo(5, 0.1));
  });
}
