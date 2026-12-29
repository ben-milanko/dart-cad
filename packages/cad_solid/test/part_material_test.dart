import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _box = SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: 40, SolidSize.width: 30, SolidSize.height: 20},
);

void main() {
  test('a part weighs what its volume and density make', () {
    // A litre of steel, in millimetres and in inches.
    expect(massOf(1e6, CadUnits.millimeters, 7.85), closeTo(7.85, 1e-9));
    expect(
      massOf(1e6 / (25.4 * 25.4 * 25.4), CadUnits.inches, 7.85),
      closeTo(7.85, 1e-9),
    );
    CadBlock? none(String _) => null;
    final bare = PartSource.solids(const [_box]);
    expect(massOfBlock(bare.block('A')!, none), isNull);
    expect(massOfBlock(CadBlock('A', entities: const []), none), isNull);
    final block = bare.madeOf('Steel', density: 7.85).block('A')!;
    expect(massOfBlock(block, none), closeTo(24000 * 7.85e-6, 1e-9));
    // A new block of the same shape by another density.
    final light = block.copyWith(
      source: bare.madeOf('Aluminium', density: 2.7).encode(),
    );
    expect(massOfBlock(light, none), closeTo(24000 * 2.7e-6, 1e-9));
    // What isn't closed has no volume to go by.
    final open = CadBlock(
      'O',
      entities: block.entities.take(2).toList(),
      source: block.source,
    );
    expect(massOfBlock(open, none), isNull);
  });

  test('the look goes with the part', () {
    const look = CadMaterial(color: 0x123456, finish: CadFinish.brushed);
    final part = PartSource.solids(const [_box])
        .madeOf('Steel', density: 7.85, look: look);
    final back = PartSource.decode(part.encode())!;
    expect(back.look, look);
    expect(back.copyWith(name: 'New').look, look);
    expect(back.madeOf('').look, isNull);
    expect(back.madeOf('').density, isNull);
    expect(lookOf(part.block('A')!), look);
    expect(lookOf(CadBlock('A', entities: const [])), isNull);
    // Only shine.
    final shiny = part.madeOf(
      '',
      look: const CadMaterial(finish: CadFinish.glossy),
    );
    expect(PartSource.decode(shiny.encode())!.look, shiny.look);
  });

  test('parts of this drawing can be made of something', () {
    final block = PartSource.solids(const [_box]).block('A')!;
    expect(takesMaterial(block), isTrue);
    expect(takesMaterial(CadBlock('A', entities: const [])), isFalse);
    expect(
      takesMaterial(
        CadBlock(
          'A',
          entities: block.entities,
          source: block.source,
          fromXref: true,
        ),
      ),
      isFalse,
    );
  });

  test('materials have keys of their own', () {
    expect({for (final m in PartMaterial.all) m.key}, hasLength(10));
    expect(PartMaterial.all.every((m) => m.density > 0), isTrue);
  });
}
