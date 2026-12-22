import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const x = CadVec3(1, 0, 0), y = CadVec3(0, 1, 0), z = CadVec3.unitZ;
final down = z * -1;

MateEnd face(int part, CadVec3 p, CadVec3 n) =>
    MateEnd(part, MateAnchor.plane(p, n));
MateEnd line(int part, CadVec3 p, CadVec3 d) =>
    MateEnd(part, MateAnchor.axis(p, d));
MateEnd point(int part, CadVec3 p) => MateEnd(part, MateAnchor.point(p));

Frame3 at(double px, double py, double pz) =>
    Frame3(CadVec3(px, py, pz), x, y, z);

final throwsFormat = throwsA(isA<FormatException>());

void expectVec(CadVec3 a, CadVec3 b, [double tolerance = 1e-6]) =>
    expect((a - b).length, lessThan(tolerance), reason: '$a is not $b');

/// Fails unless every mate is obeyed and every place is a proper one.
void check(Assembly a) {
  for (final m in a.mates) {
    expect(
      m.error(a.part(m.a.part)!.place, a.part(m.b.part)!.place),
      lessThan(1e-6),
    );
  }
  for (final p in a.parts) {
    final f = p.place;
    expectVec(f.x.cross(f.y), f.z, 1e-9);
    expect(f.x.length, closeTo(1, 1e-9));
    expect(f.x.dot(f.y), closeTo(0, 1e-9));
  }
}

Assembly solved(Assembly a, {Set<int> moving = const {}}) {
  final s = a.solve(moving: moving);
  expect(s.broken, isEmpty);
  check(s.assembly);
  return s.assembly;
}

/// Two blocks, the first held at the origin.
Assembly two(Frame3 second) =>
    const Assembly().add(source: 'a').add(source: 'b', place: second);

void main() {
  group('places', () {
    test('undo and turn', () {
      final f = turnAbout(const CadVec3(1, 2, 3), const CadVec3(1, 1, 0), 0.7);
      const p = CadVec3(4, -5, 6);
      expectVec(f.inverse.movePoint(f.movePoint(p)), p, 1e-12);
      expectVec(f.movePoint(const CadVec3(2, 3, 3)), const CadVec3(2, 3, 3));
      expectVec(turnAbout(x, z, math.pi / 2).movePoint(x * 2), x + y, 1e-12);
    });

    test('are those of block inserts', () {
      const props = CadEntityProps();
      const base = CadVec3(3, 1, 2);
      final place = turnAbout(
        const CadVec3(5, 0, 1),
        const CadVec3(1, -2, 0.5),
        2.1,
      );
      final insert = insertAt(props, 'P', place, base);
      final back = placeOfInsert(insert, base)!;
      for (final p in const [CadVec3.zero, x, CadVec3(4, 5, 6)]) {
        expectVec(back.movePoint(p), place.movePoint(p), 1e-9);
      }
      expect(
        placeOfInsert(
          const CadInsert(
            props,
            block: 'P',
            position: CadVec3.zero,
            scale: CadVec3(-1, 1, 1),
          ),
          base,
        ),
        isNull,
      );
    });
  });

  group('mates', () {
    test('put a face flat on another, moving no more than needed', () {
      var a = two(turnAbout(CadVec3.zero, x, 0.3).moveFrame(at(7, 8, 30)));
      a = a.addMate(
        MateKind.touch,
        face(1, const CadVec3(5, 5, 10), z),
        face(2, const CadVec3(5, 5, 0), down),
      );
      a = solved(a);
      final b = a.part(2)!.place;
      expect(b.origin.z, closeTo(10, 1e-6));
      expect(b.z.z, closeTo(1, 1e-9));
      expect(b.x.x, closeTo(1, 1e-3));
      expect(a.freedom, {1: 0, 2: 3});
      // Held parts don't move.
      expect(a.part(1)!.place.origin, CadVec3.zero);
    });

    test('turn a face that looks exactly the wrong way', () {
      for (final aligned in [false, true]) {
        final a = solved(
          two(at(0, 0, 40)).addMate(
            MateKind.touch,
            face(1, const CadVec3(0, 0, 10), z),
            face(2, CadVec3.zero, aligned ? down : z),
            aligned: aligned,
          ),
        );
        expect(a.part(2)!.place.origin.z, closeTo(10, 1e-6));
        expect(a.part(2)!.place.z.z, closeTo(-1, 1e-9));
      }
    });

    test('keep a distance, on the side it says', () {
      for (final d in [5.0, -5.0]) {
        final a = solved(
          two(at(0, 0, 40)).addMate(
            MateKind.touch,
            face(2, CadVec3.zero, down),
            face(1, const CadVec3(0, 0, 10), z),
            value: d,
          ),
        );
        expect(a.part(2)!.place.origin.z, closeTo(10 + d, 1e-6));
      }
    });

    test('put a bolt in a hole', () {
      // Tilted, off to one side, and then head down on the plate.
      final start = turnAbout(
        CadVec3.zero,
        const CadVec3(1, 2, 0),
        0.8,
      ).moveFrame(at(50, -20, 30));
      var a = two(start).addMate(
        MateKind.touch,
        line(1, const CadVec3(20, 30, 0), z),
        line(2, CadVec3.zero, z),
      );
      a = solved(a, moving: {2});
      expect(a.freedom[2], 2);
      a = solved(
        a.addMate(
          MateKind.touch,
          face(1, const CadVec3(0, 0, 2), z),
          face(2, CadVec3.zero, down),
        ),
        moving: {2},
      );
      expectVec(a.part(2)!.place.origin, const CadVec3(20, 30, 2));
      expect(a.freedom[2], 1, reason: 'it still spins');
    });

    test('hold points on faces, lines and points', () {
      final start = turnAbout(CadVec3.zero, y, 0.2).moveFrame(at(9, 9, 9));
      final to = {
        3: point(1, const CadVec3(1, 2, 3)),
        4: line(1, const CadVec3(1, 2, 0), z),
        5: face(1, const CadVec3(0, 0, 3), z),
      };
      for (final MapEntry(key: left, value: end) in to.entries) {
        for (final value in [0.0, 2.0]) {
          final a = solved(
            two(start).addMate(
              MateKind.touch,
              point(2, const CadVec3(4, 0, 0)),
              end,
              value: value,
            ),
          );
          final p = a.part(2)!.place.movePoint(const CadVec3(4, 0, 0));
          final off = switch (left) {
            3 => (p - const CadVec3(1, 2, 3)).length,
            4 => (CadVec3(p.x, p.y) - const CadVec3(1, 2)).length,
            _ => p.z - 3,
          };
          expect(off, closeTo(value, 1e-6));
          expect(a.freedom[2], value == 0 || left == 5 ? left : 5);
        }
      }
    });

    test('lay a line in a face, whichever is given first', () {
      final start = turnAbout(CadVec3.zero, y, 0.4).moveFrame(at(1, 2, 9));
      for (final flip in [false, true]) {
        var ends = (line(2, CadVec3.zero, x), face(1, CadVec3.zero, z));
        final a = solved(
          flip
              ? two(start).addMate(MateKind.touch, ends.$2, ends.$1)
              : two(start).addMate(MateKind.touch, ends.$1, ends.$2),
        );
        expect(a.part(2)!.place.origin.z, closeTo(0, 1e-6));
        expect(a.part(2)!.place.x.z, closeTo(0, 1e-9));
        expect(a.freedom[2], 4);
      }
    });

    test('keep lines a distance apart', () {
      final a = solved(
        two(at(9, 1, 0)).addMate(
          MateKind.touch,
          line(1, CadVec3.zero, z),
          line(2, CadVec3.zero, z),
          value: 4,
        ),
      );
      final p = a.part(2)!.place.origin;
      expect(CadVec3(p.x, p.y).length, closeTo(4, 1e-6));
      expect(a.freedom[2], 3);
    });

    test('keep things parallel or at an angle', () {
      final start = turnAbout(CadVec3.zero, y, 0.4).moveFrame(at(1, 2, 9));
      var a = solved(
        two(start).addMate(
          MateKind.parallel,
          face(1, CadVec3.zero, z),
          face(2, CadVec3.zero, z),
        ),
      );
      expect(a.part(2)!.place.z.z, closeTo(1, 1e-9));
      expectVec(a.part(2)!.place.origin, start.origin);
      a = solved(
        two(start).addMate(
          MateKind.parallel,
          face(1, CadVec3.zero, z),
          line(2, CadVec3.zero, x),
        ),
      );
      expect(a.part(2)!.place.x.z, closeTo(0, 1e-9));
      for (final angle in [0.0, 1.0, math.pi / 2, math.pi]) {
        // Also from where the angle has no way to grow.
        for (final from in [start, at(1, 2, 9)]) {
          a = solved(
            two(from).addMate(
              MateKind.angle,
              face(1, CadVec3.zero, z),
              face(2, CadVec3.zero, z),
              value: angle,
            ),
          );
          expect(a.part(2)!.place.z.z, closeTo(math.cos(angle), 1e-6));
        }
      }
      a = solved(
        two(start).addMate(
          MateKind.angle,
          line(2, CadVec3.zero, x),
          face(1, CadVec3.zero, z),
          value: math.pi / 6,
        ),
      );
      expect(a.part(2)!.place.x.z, closeTo(0.5, 1e-6));
    });

    test('that contradict each other change nothing', () {
      final a = two(at(0, 0, 40))
          .addMate(
            MateKind.touch,
            face(1, const CadVec3(0, 0, 10), z),
            face(2, CadVec3.zero, down),
          )
          .addMate(
            MateKind.touch,
            face(1, const CadVec3(0, 0, 20), z),
            face(2, CadVec3.zero, down),
          );
      final s = a.solve();
      expect(s.solved, isFalse);
      expect(s.broken, {3, 4});
      expect(identical(s.assembly, a), isTrue);
      // Nothing can move here at all.
      final held = a.replace(a.part(2)!.copyWith(held: true));
      expect(held.solve().broken, {3, 4});
    });

    test('that say the same twice are fine', () {
      var a = two(at(3, 4, 40));
      for (var i = 0; i < 3; i++) {
        a = a.addMate(
          MateKind.touch,
          face(1, CadVec3(i * 9.0, 0, 10), z),
          face(2, CadVec3(0, i * 5.0, 0), down),
        );
      }
      expect(solved(a).freedom[2], 3);
    });

    test('move the part that was just added, not the rest', () {
      // Nothing is held: the frame should stay and the new part come to it.
      var a = const Assembly()
          .add(source: 'frame', held: false)
          .add(source: 'new', place: at(0, 0, 100));
      a = a.addMate(
        MateKind.touch,
        face(1, const CadVec3(0, 0, 10), z),
        face(2, CadVec3.zero, down),
      );
      final s = solved(a, moving: {2});
      expect(s.part(1)!.place.origin.length, lessThan(0.5));
      final t = a.solve(steady: {2}).assembly;
      expect(t.part(2)!.place.origin.z, closeTo(100, 0.5));
    });

    test('turn the part that gives way, whichever is named first', () {
      final a = const Assembly()
          .add(source: 'a', held: false)
          .add(source: 'b', place: at(0, 0, 40))
          .addMate(MateKind.touch, face(2, CadVec3.zero, z), face(1, z, z));
      final s = solved(a, moving: {2});
      expect(s.part(1)!.place.z.z, closeTo(1, 1e-3));
      expect(s.part(2)!.place.z.z, closeTo(-1, 1e-3));
    });

    test('pull a chain of parts along', () {
      // A hinged chain, each link pinned to the end of the one before.
      var a = const Assembly().add(source: 'link');
      for (var i = 0; i < 5; i++) {
        a = a
            .add(source: 'link', place: at(10.0 * (i + 1), 0, 0))
            .addMate(
              MateKind.touch,
              point(i == 0 ? 1 : i * 2, const CadVec3(10, 0, 0)),
              point(i * 2 + 2, CadVec3.zero),
            );
      }
      final last = a.parts.last.id;
      a = a.move({last}, at(-15, 12, 3));
      final s = a.solve(steady: {last});
      expect(s.solved, isTrue);
      check(s.assembly);
      expectVec(
        s.assembly.part(last)!.place.origin,
        const CadVec3(35, 12, 3),
        3,
      );
    });

    test('need two parts and directions', () {
      final a = two(Frame3.world);
      final p = point(1, CadVec3.zero);
      expect(
        () => a.addMate(MateKind.touch, p, point(1, x)),
        throwsArgumentError,
      );
      expect(
        () => a.addMate(MateKind.touch, p, point(9, x)),
        throwsArgumentError,
      );
      expect(
        () => a.addMate(MateKind.angle, p, face(2, x, x)),
        throwsArgumentError,
      );
    });
  });

  group('an assembly', () {
    test('repeats parts in lines and circles', () {
      var a = two(at(1, 0, 0));
      a = a.repeatInLine([2], 3, x * 10, rows: 2, rowStep: y * 5);
      final line = a.repeats.single;
      expect(a.placed, hasLength(2 + 5));
      expectVec(a.placed.last.place.origin, const CadVec3(21, 5, 0));
      expect(a.placed.last.copy, 5);
      expect(a.placed.last.repeat, line.id);
      a = a.replaceRepeat(
        AssemblyRepeat.line(
          id: line.id,
          parts: line.parts,
          count: 3,
          step: line.step,
          left: const {1},
        ),
      );
      expect(a.placed, hasLength(3));
      a = a.removeRepeat(line.id).repeatInCircle([2], 4, CadVec3.zero, z);
      expect(a.placed, hasLength(5));
      expectVec(a.placed[2].place.origin, y);
      expectVec(a.placed[2].place.x, y);
      // Copies follow what they copy.
      a = a.move({2}, at(0, 0, 7));
      expect(
        a.placed.every((p) => p.part.id == 1 || p.place.origin.z == 7),
        isTrue,
      );
    });

    test('drops what belongs to a part with it', () {
      var a = two(Frame3.world)
          .add(block: 'BOLT', name: 'Bolt')
          .addMate(MateKind.touch, point(1, x), point(3, x))
          .addMate(MateKind.touch, point(1, x), point(2, x))
          .repeatInLine([2, 3], 2, x)
          .repeatInLine([3], 2, x)
          .repeatInLine([2], 2, x);
      final keep = a.mates.last.id;
      a = a.remove(3);
      expect(a.parts, hasLength(2));
      expect(a.mates.single.id, keep);
      expect(
        [for (final r in a.repeats) r.parts],
        [
          [2],
          [2],
        ],
      );
      expect(a.removeMate(keep).mates, isEmpty);
      final before = a.nextId;
      expect(a.add(source: 'c').parts.last.id, before);
    });

    test('survives being saved', () {
      var a = two(turnAbout(x, y, 0.3))
          .add(block: 'BOLT', name: 'Bolt M6', held: true)
          .addMate(MateKind.touch, face(1, x, z), face(2, y, down), value: 2.5)
          .addMate(
            MateKind.parallel,
            const MateEnd(1, MateAnchor.axis(x, z, radius: 3)),
            line(3, x, z),
          )
          .addMate(MateKind.touch, point(2, x), point(3, y))
          .repeatInLine([2], 3, x, rows: 2, rowStep: y)
          .repeatInCircle([3], 6, x, z);
      a = a.replaceMate(a.mates.first.copyWith(aligned: true));
      a = a.replaceMate(a.mates.first.copyWith(value: 3, a: face(1, y, z)));
      final json = jsonEncode(a.toJson());
      final b = Assembly.fromJson(jsonDecode(json));
      expect(jsonEncode(b.toJson()), json);
      expect(b.placed, hasLength(a.placed.length));
      expect(b.parts[2].design, 'block:BOLT');
      expect(b.mates[1].a.anchor.radius, 3);
      expect(b.nextId, a.nextId);
    });

    test('refuses what is not one', () {
      Map<String, Object?> good() => jsonDecode(
        jsonEncode(
          two(Frame3.world)
              .addMate(MateKind.touch, face(1, x, z), face(2, x, z))
              .repeatInLine([1], 2, x)
              .toJson(),
        ),
      ) as Map<String, Object?>;
      Assembly.fromJson(good());
      Map<String, Object?> first(Map<String, Object?> m, String list) =>
          (m[list] as List).first as Map<String, Object?>;
      expect(() => Assembly.fromJson(3), throwsFormat);
      for (final spoil in <void Function(Map<String, Object?>)>[
        (m) => m['parts'] = 'x',
        (m) => (m['parts'] as List).add((m['parts'] as List).first),
        (m) => (m['parts'] as List).removeLast(),
        (m) => first(m, 'parts')['place'] = {
          'origin': [0, 0, 0],
          'x': [0, 0, 1],
          'z': [0, 0, 1],
        },
        (m) => first(m, 'parts')['place'] = {
          'origin': [0, 0],
        },
        (m) => first(m, 'mates')['kind'] = 'glue',
        (m) => first(m, 'mates')['value'] = double.nan,
        (m) => (first(m, 'mates')['a'] as Map)['direction'] = [0, 0, 0],
        (m) => first(m, 'repeats')['kind'] = 'spiral',
        (m) => first(m, 'repeats')['count'] = 1 << 40,
      ]) {
        final m = good();
        spoil(m);
        expect(() => Assembly.fromJson(m), throwsFormat);
      }
    });
  });
}
