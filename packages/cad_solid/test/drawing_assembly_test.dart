import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const props = CadEntityProps();

PartSource plate(String id, {double width = 80, double hole = 20}) =>
    PartSource.sheetMetal(
      SheetMetalPart(
        outline: rectangleLoop(0, 0, width, 60),
        thickness: 5,
        holes: [circleLoop(hole, 20, 6)],
      ),
      id: id,
    );

PartSource pin() => PartSource.sheetMetal(
  SheetMetalPart(outline: circleLoop(0, 0, 6), thickness: 30),
  id: 'pin',
);

CadInsert at(String block, double x, double y, double z) =>
    CadInsert(props, block: block, position: CadVec3(x, y, z));

CadInsert mover(CadInsert e, Frame3 from, Frame3 to) =>
    insertAt(e.props, e.block, to);

/// A pin in the hole of a plate, resting on nothing, and a loose pin.
CadDrawing drawing({bool pinned = true}) {
  final d = CadDrawing(
    units: CadUnits.millimeters,
    modelSpace: [at('A', 0, 0, 0), at('P', 20, 20, 0), at('P', 200, 0, 0)],
  );
  for (final (n, s) in [('A', plate('plate')), ('P', pin())]) {
    d.blocks[n] = s.block(n)!;
  }
  if (!pinned) return d;
  var (a, p) = DrawingAssembly.of(d).having(d, d.modelSpace[1] as CadInsert);
  final (b, q) = a.having(d, d.modelSpace[0] as CadInsert);
  final now = b.withAssembly(
    b.assembly.addMate(
      MateKind.touch,
      MateEnd(p, const MateAnchor.axis(CadVec3.zero, CadVec3.unitZ, radius: 6)),
      MateEnd(
        q,
        const MateAnchor.axis(CadVec3(20, 20), CadVec3.unitZ, radius: 6),
      ),
    ),
  );
  final block = now.block(d)!;
  d.blocks[block.name] = block;
  return d;
}

/// [d] after [by] took the place of its model space.
CadDrawing having(CadDrawing d, List<CadEntity> by) =>
    CadDrawing(units: d.units, modelSpace: by, blocks: d.blocks);

void main() {
  test('nothing to keep', () {
    final d = drawing(pinned: false);
    final none = DrawingAssembly.of(d);
    expect(none.assembly.parts, isEmpty);
    expect(none.block(d), isNull);
    // Without mates, and neither fixed: nothing worth keeping.
    expect(none.having(d, d.modelSpace[0] as CadInsert).$1.block(d), isNull);
    expect(
      () => none.having(
        d,
        const CadInsert(
          props,
          block: 'A',
          position: CadVec3.zero,
          scale: CadVec3(2, 2, 2),
        ),
      ),
      throwsArgumentError,
    );
  });

  test('is kept in a block with loose copies of its parts', () {
    final d = drawing();
    final a = DrawingAssembly.of(d);
    expect(a.assembly.parts, hasLength(3));
    expect(a.assembly.mates, hasLength(1));
    expect(a.inserts.values.toSet(), d.modelSpace.toSet());
    final (_, s) = partsOf(d).firstWhere((p) => p.$2.kind == 'assembly');
    expect(s.uses.toSet(), {'plate', 'pin'});
    // The same block and id again.
    final again = a.block(d)!;
    expect(again.name, DrawingAssembly.blockName);
    expect(PartSource.decode(again.source)!.id, s.id);
  });

  test('a block it knows can be called something else', () {
    final d = drawing();
    final a = DrawingAssembly.of(d);
    expect(a.renaming('NONE', 'B'), isNull);
    expect(const DrawingAssembly(Assembly(), {}).renaming('P', 'B'), isNull);
    final now = a.renaming('p', 'Bolt')!;
    final kept = PartSource.decode(now.source)!;
    expect(kept.id, partsOf(d).last.$2.id);
    final again = Assembly.fromJson(kept.data);
    expect([for (final p in again.parts) p.block]..sort(), [
      'A',
      'Bolt',
      'Bolt',
    ]);
    expect(again.mates, hasLength(1));
  });

  test('parts moved by something else stay where they are', () {
    final d = drawing();
    final m = d.modelSpace;
    final moved = having(d, [m[0], at('P', 25, 20, 7), m[2]]);
    final a = DrawingAssembly.of(moved);
    expect(a.assembly.mates, hasLength(1));
    final p = a.assembly.part(a.assembly.mates.single.a.part)!;
    expect(p.place.origin, const CadVec3(25, 20, 7));
  });

  test('a part that is gone takes its mates along', () {
    final d = drawing();
    final m = d.modelSpace;
    // The loose pin is still known, so it isn't taken for the other.
    final a = DrawingAssembly.of(having(d, [m[0], m[2]]));
    expect(a.assembly.mates, isEmpty);
    expect(a.assembly.parts, hasLength(2));
    // Both gone at once.
    expect(DrawingAssembly.of(having(d, [m[0]])).assembly.parts, hasLength(1));
  });

  group('moving', () {
    Frame3 to(double x, double y, double z) => Frame3(
      CadVec3(x, y, z),
      Frame3.world.x,
      Frame3.world.y,
      Frame3.world.z,
    );

    test('takes along what is fitted, and lets slide what can', () {
      final d = drawing();
      final a = DrawingAssembly.of(d);
      final [plate, pin, loose] = d.modelSpace.cast<CadInsert>();
      // Along the hole the pin can stay.
      expect(a.moving({plate: to(0, 0, 9)})!.along, isEmpty);
      final m = a.moving({plate: to(30, 0, 0)})!;
      expect(m.solved, isTrue);
      expect(m.short, isFalse);
      expect(m.along.keys, [same(pin)]);
      expect(
        (m.along[pin]!.origin - const CadVec3(50, 20)).length,
        lessThan(1e-9),
      );
      // Both at once, a loose one, and none of them.
      expect(
        a.moving({plate: to(3, 0, 0), pin: to(23, 20, 0)})!.along,
        isEmpty,
      );
      expect(a.moving({loose: to(3, 0, 0)})!.along, isEmpty);
      expect(a.moving({at('A', 0, 0, 0): to(3, 0, 0)}), isNull);
      // Each its own way.
      final both = a.moving({plate: to(3, 0, 0), pin: to(23, 20, 8)})!;
      expect(both.solved, isTrue);
      expect(both.along, isEmpty);
    });

    test('something fixed keeps it where the fits allow', () {
      final d = drawing();
      var a = DrawingAssembly.of(d);
      final [plate, pin, _] = d.modelSpace.cast<CadInsert>();
      final fixed = a.assembly.part(a.idOf(plate)!)!.copyWith(held: true);
      a = a.withAssembly(a.assembly.replace(fixed));
      final m = a.moving({pin: to(30, 20, 7)})!;
      expect((m.solved, m.short), (true, true));
      final p = m.along[pin]!.origin;
      expect((p - CadVec3(20, 20, p.z)).length, lessThan(1e-6));
      // Itself it can be moved.
      expect(a.moving({plate: to(5, 0, 0)})!.along.keys, [same(pin)]);
    });

    test('what is no longer the same part loses its fits', () {
      final d = drawing();
      final a = DrawingAssembly.of(d);
      final [plate, _, loose] = d.modelSpace.cast<CadInsert>();
      final m = a.moving({plate: null, loose: null})!;
      expect(m.lost, 1);
      expect(m.along, isEmpty);
      expect(m.assembly.assembly.mates, isEmpty);
    });
  });

  test('another thing in its place is left alone', () {
    final d = drawing();
    final name = DrawingAssembly.blockName;
    d.blocks[name] = CadBlock(
      name,
      source: const PartSource(id: 'x', kind: 'assembly', data: {}).encode(),
    );
    expect(DrawingAssembly.of(d).assembly.parts, isEmpty);
    d.blocks[name] = CadBlock(
      name,
      source: const PartSource(
        id: 'x',
        kind: 'assembly',
        data: {'parts': 3},
      ).encode(),
    );
    expect(DrawingAssembly.of(d).assembly.parts, isEmpty);
    d.blocks[name] = CadBlock(name);
    final a = DrawingAssembly.of(d);
    final (b, id) = a.having(d, d.modelSpace[0] as CadInsert);
    final part = b.assembly.part(id)!;
    final kept = b.withAssembly(b.assembly.replace(part.copyWith(held: true)));
    expect(kept.block(d)!.name, '${name}2');
  });

  test('what is fitted to a part follows when it changes', () {
    final d = drawing();
    final made = changePart(
      d,
      plate('plate', width: 100, hole: 35),
      builders: assemblyBuilders(d, move: mover),
    );
    expect(made.blocks.map((b) => b.name), ['A', DrawingAssembly.blockName]);
    final swap = made.replace[d.modelSpace]!;
    expect(swap.keys.single, d.modelSpace[1]);
    final now = swap.values.single as CadInsert;
    expect(now.position.x, closeTo(35, 1e-6));
    expect(now.position.y, closeTo(20, 1e-6));
    final a = Assembly.fromJson(PartSource.decode(made.blocks[1].source)!.data);
    expect(a.mates.single.b.anchor.point.x, closeTo(35, 1e-6));
  });

  test('a moved part takes what is on it along, unless that is fixed', () {
    var a = DrawingAssembly.of(drawing()).assembly;
    final m = a.mates.single;
    final pin = m.a.part, plate = m.b.part;
    CadVec3 where(AssemblySolution s, int id) =>
        s.assembly.part(id)!.place.origin;
    const by = Frame3(
      CadVec3(5, 0),
      CadVec3(1, 0),
      CadVec3(0, 1),
      CadVec3.unitZ,
    );
    a = a.move({plate}, by);
    final s = a.solveAround({plate});
    expect(where(s, plate), const CadVec3(5, 0));
    expect(where(s, pin).x, closeTo(25, 1e-6));
    final back = a.solveMoving({plate});
    expect(where(back, plate).x, closeTo(0, 1e-6));
    expect(where(back, pin), const CadVec3(20, 20));

    a = a.replace(a.part(pin)!.copyWith(held: true));
    final t = a.solveAround({plate});
    expect(where(t, pin), const CadVec3(20, 20));
    expect(where(t, plate).x, closeTo(0, 1e-6));
    // Both fixed apart: it can't be.
    a = a.replace(a.part(plate)!.copyWith(held: true));
    expect(a.solveAround({plate}).solved, isFalse);
    expect(a.solveMoving({plate}).solved, isFalse);
  });

  test('parts are carried along as they are', () {
    var a = DrawingAssembly.of(drawing()).assembly;
    final m = a.mates.single;
    final pin = m.a.part, plate = m.b.part;
    Frame3 shift(double x, double z) => Frame3(
      CadVec3(x, 0, z),
      Frame3.world.x,
      Frame3.world.y,
      Frame3.world.z,
    );
    CadVec3 where(AssemblySolution s, int id) =>
        s.assembly.part(id)!.place.origin;
    // Along its hole the pin goes alone.
    expect(where(a.carry({pin}, shift(0, 4)), plate), CadVec3.zero);
    // Sideways the plate goes with it, not turning.
    var s = a.carry({pin}, shift(7, 0));
    expect(where(s, plate), const CadVec3(7, 0));
    expect(s.assembly.part(plate)!.place.x, const CadVec3(1, 0));
    // The loose pin isn't touched.
    expect(where(s, a.parts.last.id), const CadVec3(200, 0));
    // Not when it is fixed: then the pin stays in the hole.
    a = a.replace(a.part(plate)!.copyWith(held: true));
    s = a.carry({pin}, shift(7, 3));
    expect(where(s, plate), CadVec3.zero);
    expect(where(s, pin).x, closeTo(20, 1e-6));
    expect(where(s, pin).z, closeTo(3, 1e-6));
    // Two parts moved apart from each other's mates find their own.
    a = a.move({pin}, shift(1, 0));
    expect(where(a.carry({pin}, shift(1, 0)), pin).x, closeTo(20, 1e-6));
    a = a.replace(a.part(plate)!.copyWith(held: false));
    s = a.carry({pin}, shift(1, 0));
    expect(where(s, pin).x, closeTo(22, 1e-6));
    expect(where(s, plate).x, closeTo(2, 1e-6));
  });

  test('a mate on a hole that is gone is dropped', () {
    final d = drawing();
    final made = changePart(
      d,
      PartSource.sheetMetal(
        SheetMetalPart(outline: rectangleLoop(0, 0, 80, 60), thickness: 5),
        id: 'plate',
      ),
      builders: assemblyBuilders(d, move: mover),
    );
    expect(made.replace[d.modelSpace], isEmpty);
    final a = Assembly.fromJson(PartSource.decode(made.blocks[1].source)!.data);
    expect(a.mates, isEmpty);
    // A part that isn't in it changes nothing.
    final a2 = DrawingAssembly.of(d);
    expect(a2.follow(d, (_) => null, mover), isNull);
  });
}
