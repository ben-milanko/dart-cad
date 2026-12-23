import 'dart:convert';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _block = SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: 30, SolidSize.width: 20, SolidSize.height: 10},
);

/// The block with a hole of [diameter] through its middle.
SolidFeature _drilled(double diameter) => SolidFeature(
  kind: SolidKind.subtraction,
  sizes: const {},
  parts: [
    _block,
    SolidFeature(
      kind: SolidKind.cylinder,
      sizes: {SolidSize.radius: diameter / 2, SolidSize.height: 20},
      position: const CadVec3(15, 10, -5),
    ),
  ],
);

/// The halves of the round edge of [s] at height [z].
List<SolidEdge> _rim(Solid s, double z) => [
  for (final e in s.edges)
    if (e.curve is EllipseCurve && (e.middle.z - z).abs() < 1e-9) e,
];

SolidFeature _thread(
  SolidFeature part,
  double diameter,
  double pitch, {
  double? length,
  double at = 10,
}) => SolidFeature(
  kind: SolidKind.thread,
  sizes: {
    SolidSize.diameter: diameter,
    SolidSize.pitch: pitch,
    SolidSize.length: ?length,
  },
  parts: [part],
  edges: [for (final e in _rim(part.build(), at)) EdgeMark.of(part.build(), e)],
);

Matcher _refuses(String words) =>
    throwsA(isA<SolidException>().having((e) => e.message, 'message', words));

void main() {
  test('sizes have the names they are known by', () {
    expect(ThreadSize.of(6, 1)!.name, 'M6');
    expect(ThreadSize.of(1.6, 0.35)!.name, 'M1.6');
    expect(ThreadSize.of(10, 1.25)!.name, 'M10x1.25');
    expect(ThreadSize.of(6, 1)!.drill, 5);
    expect(ThreadSize.of(6, 2), isNull);
    final names = {for (final t in ThreadSize.metric) t.name};
    expect(names, hasLength(ThreadSize.metric.length));
  });

  test('a hole takes the size it was drilled for', () {
    ThreadSeat seat(double d) {
      final s = _drilled(d).build();
      return ThreadSeat.at(s, _rim(s, 10).first);
    }

    final five = seat(5);
    expect(five.inside, isTrue);
    expect(five.radius, 2.5);
    expect(five.length, closeTo(10, 1e-9));
    expect(five.sizes(1).first.name, 'M6');
    expect(seat(4.2).sizes(1).first.name, 'M5');
    // Drawn at the size of the thread itself.
    expect(seat(8).sizes(1).first.name, 'M8');
    expect(seat(8.5).sizes(1).first.name, 'M10');
    expect(five.sizes(25.4), isEmpty);
    final bar = cylinderSolid(4, 30);
    final on = ThreadSeat.at(bar, _rim(bar, 0).first);
    expect(on.inside, isFalse);
    expect([for (final t in on.sizes(1)) t.name], ['M8', 'M8x1']);
    expect(
      () =>
          ThreadSeat.at(bar, bar.edges.firstWhere((e) => e.curve is LineCurve)),
      _refuses('A thread starts at a round edge of a hole or a bar.'),
    );
  });

  test('a thread is drawn on its face and leaves the shape alone', () {
    final part = _drilled(5);
    final f = _thread(part, 6, 1).fitted();
    expect(f.problem, isNull);
    expect(f.build().bounds.hi, part.build().bounds.hi);
    expect(f.volume, closeTo(part.volume, 1e-9));
    final line = f.threads.single.lines.single;
    expect(line.first.z, closeTo(10, 1e-9));
    expect(line.last.z, closeTo(0, 1e-9));
    for (final p in line) {
      expect((p - CadVec3(15, 10, p.z)).length, closeTo(2.5, 1e-9));
    }
    final short = f.withNumber('length', 4);
    expect(short.extra, SolidSize.length);
    expect(short.fitted().threads.single.lines.single.last.z, closeTo(6, 1e-9));
    expect(
      f
          .copyWith(position: const CadVec3(0, 0, 5))
          .threads
          .single
          .lines
          .single
          .first
          .z,
      closeTo(15, 1e-9),
    );
    expect(f.scaled(2).threads.single.lines.single.first.z, closeTo(20, 1e-9));
    final back = SolidFeature.fromJson(jsonDecode(jsonEncode(short.toJson())));
    expect(back.sizes, short.sizes);
    expect(f.copyWith(suppressed: true).threads, isEmpty);
  });

  test('a thread follows its hole, and says when it no longer fits', () {
    final f = _thread(_drilled(5), 6, 1).fitted();
    expect(f.copyWith(parts: [_drilled(5.1)]).fitted().problem, isNull);
    final wide = f.copyWith(parts: [_drilled(7)]).fitted();
    expect(wide.problem, 'That thread does not fit a hole of this diameter.');
    expect(wide.threads, isEmpty);
    expect(wide.isOut, isFalse);
    const bar = SolidFeature(
      kind: SolidKind.cylinder,
      sizes: {SolidSize.radius: 4, SolidSize.height: 10},
    );
    expect(_thread(bar, 8, 1.25).build, returnsNormally);
    expect(
      _thread(bar, 10, 1.5).build,
      _refuses('That thread does not fit a bar of this diameter.'),
    );
    for (final (d, p, l) in [
      (8.0, 0.0, 1.0),
      (1.0, 2.0, 1.0),
      (8.0, 1.0, 0.0),
    ]) {
      expect(
        _thread(bar, d, p, length: l).build,
        _refuses(
          'A thread needs a pitch, a larger diameter and a length above zero.',
        ),
      );
    }
  });

  test('sizes are chosen among those that fit', () {
    final f = _thread(_drilled(8), 8, 1.25);
    expect([for (final t in f.threadSizes(1)) t.name], ['M8', 'M8x1']);
    expect(f.threadSize(1)!.name, 'M8');
    final fine = f.withThreadSize(ThreadSize.of(8, 1)!, 1);
    expect(fine.threadSize(1)!.name, 'M8x1');
    expect(fine.withNumber('pitch', 0.9).threadSize(1), isNull);
    final short = fine.withThreadLength(3);
    expect(short.sizes, {
      SolidSize.diameter: 8,
      SolidSize.pitch: 1,
      SolidSize.length: 3,
    });
    expect(short.withThreadLength(null).sizes, fine.sizes);
  });

  test('only what is left of a thread is drawn', () {
    final f = _thread(_drilled(5), 6, 1);
    SolidFeature slot(double from, double to) => SolidFeature(
      kind: SolidKind.subtraction,
      sizes: const {},
      parts: [
        f,
        SolidFeature(
          kind: SolidKind.box,
          sizes: {
            SolidSize.length: 50,
            SolidSize.width: 40,
            SolidSize.height: to - from,
          },
          position: CadVec3(-10, -10, from),
        ),
      ],
    );
    final low = slot(6, 12).threads.single.lines.single;
    expect(low.first.z, closeTo(6, 0.05));
    expect(low.last.z, closeTo(0, 1e-9));
    final halves = slot(4, 6).threads.single;
    expect(halves.lines, hasLength(2));
    // From its start at the top.
    expect([for (final (a, _) in halves.spans) a.round()], [0, 6]);
    expect(slot(5, 5.5).threads.single.spans, hasLength(1));
    // A thread put on after it is whole.
    final both = _thread(slot(6, 12), 6, 1, at: 6);
    expect(both.threads, hasLength(2));
  });

  test('a part in a drawing has its threads as lines', () {
    final f = _thread(_drilled(5), 6, 1);
    final block = PartSource.solids([f]).block('P')!;
    final line = block.entities.whereType<CadPolyline>().single;
    expect(line.is3d, isTrue);
    expect(line.vertices.first.z, closeTo(10, 1e-9));
  });
}
