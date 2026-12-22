import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('a changed layer of a referenced drawing belongs to the host', () {
    const walls = CadLayer(
      'SITE|Walls',
      color: CadIndexColor(3),
      fromXref: true,
    );
    final hidden = walls.copyWith(on: false);
    expect(hidden.name, 'SITE|Walls');
    expect(hidden.color, const CadIndexColor(3));
    expect(hidden.on, isFalse);
    // Otherwise saving would leave the change out.
    expect(hidden.fromXref, isFalse);
  });

  test('replacing attribute definitions keeps where a block came from', () {
    final block = CadBlock(
      'SITE|Grid',
      isXref: true,
      xrefPath: 'grid.dwg',
      isOverlay: true,
      fromXref: true,
    ).withAttributeDefinitions(const []);
    expect(block.isXref, isTrue);
    expect(block.xrefPath, 'grid.dwg');
    expect(block.isOverlay, isTrue);
    expect(block.fromXref, isTrue);
  });
}
