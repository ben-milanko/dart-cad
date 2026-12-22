import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const x = CadVec3(1, 0, 0);

void main() {
  final tray = const Assembly()
      .add(source: 'tray')
      .add(block: 'BOLT', name: 'Bolt M6')
      .repeatInLine([2], 4, x);
  final rack = const Assembly()
      .add(source: 'frame')
      .add(source: 'trays')
      .repeatInLine([2], 3, x)
      .add(block: 'BOLT');

  PartDetails? details(AssemblyPart p) => switch (p.design) {
    'frame' => const PartDetails(
      name: 'Frame',
      material: 'Steel',
      thickness: 2,
      flatSize: (100, 50),
      mass: 1.5,
    ),
    'trays' => PartDetails(name: 'Tray with bolts', assembly: tray),
    'tray' => const PartDetails(name: 'Tray', mass: 2),
    _ => null,
  };

  test('counts parts with their copies', () {
    final list = partsList(rack, details);
    expect(
      [for (final r in list) (r.number, r.details.name, r.quantity)],
      [(1, 'Frame', 1), (2, 'Tray with bolts', 3), (3, 'BOLT', 1)],
    );
    expect(list[0].totalMass, 1.5);
    expect(list[2].totalMass, isNull);
  });

  test('counts what assemblies within it are made of', () {
    final list = partsList(rack, details, deep: true);
    expect(
      [for (final r in list) (r.details.name, r.quantity)],
      [('Frame', 1), ('Tray', 3), ('Bolt M6', 13)],
    );
    expect(list[1].totalMass, 6);
  });

  test('ends when an assembly holds itself', () {
    final loop = const Assembly().add(source: 'loop').add(source: 'part');
    final list = partsList(
      loop,
      (p) => PartDetails(assembly: p.source == 'loop' ? loop : null),
      deep: true,
    );
    expect([for (final r in list) r.quantity], [1, 2]);
  });
}
