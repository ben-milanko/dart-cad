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

  test('attribute definitions are among the entities of their block', () {
    const definition = CadAttributeDefinition(
      CadEntityProps(layer: 'Tags'),
      tag: 'NO',
      text: '1',
      position: CadVec3(2, 3),
      height: 4,
      prompt: 'Number?',
      hidden: true,
      preset: true,
    );
    final block = CadBlock(
      'B',
      entities: [
        const CadPoint(CadEntityProps(), position: CadVec3.zero),
        definition,
      ],
    );
    expect(block.attributeDefinitions, [definition]);
    final value = definition.value('7');
    expect(value, isNot(isA<CadAttributeDefinition>()));
    expect((value.tag, value.text, value.height), ('NO', '7', 4));
    expect((value.hidden, value.preset, value.verify), (true, true, false));
    expect(definition.value().text, '1');
    final again = CadAttributeDefinition.of(value, prompt: 'Which?');
    expect((again.text, again.prompt), ('7', 'Which?'));
    expect((again.position, again.props.layer), (const CadVec3(2, 3), 'Tags'));
  });

  test('cutting a viewport keeps how it shows parts', () {
    const v = CadViewport(
      CadEntityProps(),
      center: CadVec3.zero,
      width: 1,
      height: 1,
      viewCenter: CadVec3.zero,
      viewHeight: 1,
      style: CadViewStyle.shaded,
    );
    const shape = CadCircle(CadEntityProps(), center: CadVec3.zero, radius: 1);
    expect(v.withBoundary(shape).boundary, shape);
    expect(v.withBoundary(shape).style, CadViewStyle.shaded);
  });
}
