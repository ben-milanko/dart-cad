import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

const _tag = CadAttribute(
  _p,
  tag: 'NO',
  text: '7',
  position: CadVec3(12, 5),
  height: 1,
);

const _door = CadInsert(
  _p,
  block: 'DOOR',
  position: CadVec3(10, 5),
  columns: 2,
  columnSpacing: 30,
  attributes: [
    _tag,
    CadText(_p, text: 'plain', position: CadVec3(10, 6), height: 1),
  ],
  clip: [CadVec3(10, 5), CadVec3(12, 5), CadVec3(12, 7)],
);

Matcher _at(double x, double y) => isA<CadVec3>()
    .having((p) => p.x, 'x', closeTo(x, 1e-9))
    .having((p) => p.y, 'y', closeTo(y, 1e-9));

void main() {
  group('placeInsert', () {
    test('moves the attributes and clip along', () {
      final e = placeInsert(_door, x: 100, y: 50);
      expect(e.position, _at(100, 50));
      expect(e.attributes.first.position, _at(102, 50));
      expect(e.clip.last, _at(102, 52));
      expect(e.columnSpacing, 30);
    });

    test('turns about the insertion point', () {
      final e = placeInsert(_door, rotation: math.pi / 2);
      expect(e.position, _at(10, 5));
      expect(e.rotation, math.pi / 2);
      expect(e.attributes.first.position, _at(10, 7));
      expect(e.attributes.first.rotation, closeTo(math.pi / 2, 1e-9));
    });

    test('scales along the axes of a turned block', () {
      final turned = placeInsert(_door, rotation: math.pi / 2);
      final e = placeInsert(turned, scaleX: 3);
      expect(e.scale, const CadVec3(3, 1, 1));
      expect(e.attributes.first.position, _at(10, 11));
      expect(e.attributes.first.height, closeTo(1, 1e-9));
      expect(e.attributes.first.widthFactor, closeTo(3, 1e-9));
      expect(placeInsert(e, scaleX: 1).attributes.first.position, _at(10, 7));
      expect(placeInsert(turned, scaleY: 2).attributes[1].position, _at(8, 5));
    });

    test('a negative scale mirrors and keeps the text readable', () {
      final e = placeInsert(_door, scaleX: -1);
      expect(e.scale.x, -1);
      final a = e.attributes.first;
      expect(a.hAlign, CadTextHAlign.right);
      expect(a.alignPoint, _at(8, 5));
      expect(a.rotation, closeTo(0, 1e-9));
    });

    test('ignores a zero scale, and gives one to a flat block', () {
      expect(placeInsert(_door, scaleX: 0, scaleY: 0).scale, _door.scale);
      const flat = CadInsert(
        _p,
        block: 'B',
        position: CadVec3.zero,
        scale: CadVec3(0, 0, 1),
      );
      expect(
        placeInsert(flat, scaleX: 2, scaleY: 2).scale,
        const CadVec3(2, 2, 1),
      );
    });

    test('leaves blocks outside the drawing plane alone', () {
      const e = CadInsert(
        _p,
        block: 'B',
        position: CadVec3.zero,
        normal: CadVec3(1, 0, 0),
      );
      expect(placeInsert(e, x: 5), same(e));
    });
  });

  test('withAttributeValues replaces by position', () {
    final e = withAttributeValues(_door, [null, 'other']);
    expect(e.attributes.first, same(_tag));
    expect(e.attributes.last.text, 'other');
    final f = withAttributeValues(_door, ['8']);
    final a = f.attributes.first as CadAttribute;
    expect((a.tag, a.text), ('NO', '8'));
    expect(f.attributes.last.text, 'plain');
    expect(f.block, 'DOOR');
  });

  group('attribute definitions', () {
    const definition = CadAttributeDefinition(
      _p,
      tag: 'NO',
      text: '1',
      prompt: 'Number?',
      position: CadVec3(1, 0),
      height: 2,
      verify: true,
    );

    test('stay definitions when moved, copied or given properties', () {
      final moved = transformEntity(definition, CadTransforms.move(5, 5));
      final d = moved as CadAttributeDefinition;
      expect(d.position, _at(6, 5));
      expect((d.tag, d.text, d.prompt, d.verify), ('NO', '1', 'Number?', true));
      final onLayer = withProps(d, const CadEntityProps(layer: 'Tags'));
      expect((onLayer as CadAttributeDefinition).props.layer, 'Tags');
      expect(entityTypeName(d), 'Attribute Definition');
    });

    test('copyDefinition replaces what it is given', () {
      final d = copyDefinition(
        definition,
        tag: 'ID',
        prompt: 'Which?',
        hidden: true,
        constant: true,
      );
      expect(
        (d.tag, d.prompt, d.hidden, d.constant),
        ('ID', 'Which?', true, true),
      );
      expect((d.text, d.height, d.verify), ('1', 2, true));
      expect(copyDefinition(definition).prompt, 'Number?');
    });

    test('exploding keeps values, not definitions', () {
      final d = CadDrawing(
        blocks: {
          'B': CadBlock(
            'B',
            entities: [
              definition,
              copyDefinition(definition, tag: 'MAKER', constant: true),
              copyDefinition(definition, constant: true, hidden: true),
            ],
          ),
        },
      );
      final parts = explodeEntity(
        CadInsert(
          _p,
          block: 'B',
          position: const CadVec3(10, 0),
          attributes: [definition.value('12')],
        ),
        d,
      )!.cast<CadAttribute>();
      expect(parts.map((a) => (a.tag, a.text)), [('MAKER', '1'), ('NO', '12')]);
      expect(parts.first, isNot(isA<CadAttributeDefinition>()));
      expect(parts.first.position, _at(11, 0));
    });
  });

  test('blockNameOf takes what files can hold', () {
    expect(blockNameOf('  Door 900 '), 'Door 900');
    for (final bad in ['', ' ', '*D1', 'A|B', 'a/b', r'a\b', 'x' * 256]) {
      expect(blockNameOf(bad), isNull, reason: bad);
    }
  });

  test('insertableBlocks leaves out what has no name of its own', () {
    final model = <CadEntity>[];
    final d = CadDrawing(
      modelSpace: model,
      layouts: [const CadLayout('Sheet', block: 'Sheet1')],
      blocks: {
        for (final b in [
          CadBlock('window'),
          CadBlock('Door'),
          CadBlock('*U1'),
          CadBlock('Sheet1'),
          CadBlock('Model', entities: model),
          CadBlock('View', viewOf: 'Model'),
          CadBlock('SITE', isXref: true),
          CadBlock('SITE|Door', fromXref: true),
        ])
          b.name: b,
      },
    );
    expect(insertableBlocks(d).map((b) => b.name), ['Door', 'window']);
  });
}
