import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

CadLine line(CadEntityProps p) =>
    CadLine(p, start: CadVec3.zero, end: const CadVec3(1, 0));

CadInsert insert(String block, {List<CadText> attributes = const []}) =>
    CadInsert(
      p0,
      block: block,
      position: const CadVec3(5, 5),
      rotation: 1,
      attributes: attributes,
    );

CadDrawing drawing(List<CadEntity> entities, List<CadBlock> blocks) =>
    CadDrawing(
      layers: {
        '0': const CadLayer('0'),
        'Doors': const CadLayer(
          'Doors',
          color: CadIndexColor(1),
          linetype: 'Dashed',
        ),
        'Unused': const CadLayer('Unused'),
      },
      linetypes: {
        'Dashed': const CadLinetype('Dashed', pattern: [2, -1]),
        'Dots': const CadLinetype('Dots', pattern: [0, -1]),
        'Unused': const CadLinetype('Unused'),
      },
      textStyles: {
        'Notes': const CadTextStyle('Notes', font: 'romans'),
        'Tags': const CadTextStyle('Tags', font: 'arial'),
        'Unused': const CadTextStyle('Unused'),
      },
      modelSpace: entities,
      blocks: {for (final b in blocks) b.name: b},
    );

CadDrawing empty() => CadDrawing(layers: {'0': const CadLayer('0')});

void main() {
  (List<CadEntity>, CadDefinitions) paste(CadDrawing from, CadDrawing to) =>
      CadClipboard(from, from.modelSpace).pasteInto(to);

  test('brings nested blocks and the tables they use, and nothing else', () {
    const attribute = CadAttribute(
      CadEntityProps(layer: 'Doors'),
      tag: 'NO',
      text: '1',
      position: CadVec3.zero,
      height: 1,
      style: 'Tags',
    );
    final from = drawing(
      [
        insert('door', attributes: const [attribute]),
        insert('Door'),
      ],
      [
        CadBlock(
          'Door',
          basePoint: const CadVec3(1, 2),
          entities: [insert('Handle'), CadAttributeDefinition.of(attribute)],
        ),
        CadBlock(
          'Handle',
          entities: [
            line(
              const CadEntityProps(
                layer: 'doors',
                linetype: CadLinetypeRef.named('DOTS'),
              ),
            ),
            const CadText(
              p0,
              text: 'x',
              position: CadVec3.zero,
              height: 1,
              style: 'notes',
            ),
          ],
        ),
        CadBlock('Other'),
      ],
    );
    final (es, define) = paste(from, empty());
    expect(es, hasLength(2));
    expect({for (final b in define.blocks) b.name}, {'Door', 'Handle'});
    final door = define.blocks.firstWhere((b) => b.name == 'Door');
    expect(door.basePoint.y, 2);
    expect(door.attributeDefinitions, hasLength(1));
    expect({for (final l in define.layers) l.name}, {'Doors'});
    expect({for (final l in define.linetypes) l.name}, {'Dashed', 'Dots'});
    expect({for (final s in define.textStyles) s.name}, {'Notes', 'Tags'});
  });

  test('names the target has keep its definitions', () {
    final from = drawing(
      [insert('Door'), line(const CadEntityProps(layer: 'Doors'))],
      [
        CadBlock('Door', entities: [insert('Handle')]),
        CadBlock('Handle'),
      ],
    );
    final own = CadBlock('DOOR');
    final to = drawing([], [own]);
    final (es, define) = paste(from, to);
    expect(to.block((es.first as CadInsert).block), same(own));
    expect(define.blocks, isEmpty, reason: 'its Handle is not needed');
    expect(define.layers, isEmpty);
    expect(define.linetypes, isEmpty);
  });

  test('anonymous blocks are renamed when the name is taken', () {
    final from = drawing(
      [insert('*D1'), insert('*D1'), insert('*Shared_Bolt'), insert('Group')],
      [
        CadBlock('*D1', entities: [line(p0)]),
        CadBlock('*Shared_Bolt', entities: [line(p0)]),
        CadBlock('Group', entities: [insert('*D1')]),
      ],
    );
    final to = drawing([], [CadBlock('*D1'), CadBlock('*Shared_Bolt')]);
    final (es, define) = paste(from, to);
    final names = [for (final e in es) (e as CadInsert).block];
    expect(names[0], startsWith('*D'));
    expect(names[0], isNot('*D1'));
    expect(names[1], names[0], reason: 'one block, one name');
    expect(names[2], startsWith('*U'));
    expect(names[3], 'Group');
    expect((es.first as CadInsert).rotation, 1);
    final added = {for (final b in define.blocks) b.name: b};
    expect(added.keys, unorderedEquals({names[0], names[2], 'Group'}));
    expect((added['Group']!.entities.single as CadInsert).block, names[0]);
  });

  test('a new name is not one still to be pasted', () {
    // *D1 is taken and *D2 would be next, but *D2 comes along too.
    final from = drawing(
      [insert('*D1'), insert('*D2')],
      [
        CadBlock('*D1', entities: [line(p0)]),
        CadBlock('*D2', entities: [line(p0), line(p0)]),
      ],
    );
    final to = drawing([], [CadBlock('*D1'), CadBlock('Other')]);
    final (es, define) = paste(from, to);
    final added = {for (final b in define.blocks) b.name: b.entities.length};
    expect(added, hasLength(2));
    expect([for (final e in es) added[(e as CadInsert).block]], [1, 2]);
  });

  test('pasting into the same drawing shares its blocks', () {
    final d = drawing(
      [insert('*D1'), insert('Door')],
      [CadBlock('*D1'), CadBlock('Door')],
    );
    final (es, define) = paste(d, d);
    expect(es, d.modelSpace);
    expect(define.blocks, isEmpty);
  });

  group('parts', () {
    CadBlock part(String name, String id, [String data = '']) =>
        CadBlock(name, entities: [line(p0)], source: '"$id" $data');
    (List<CadEntity>, CadDefinitions) paste(CadDrawing from, CadDrawing to) =>
        CadClipboard(from, from.modelSpace).pasteInto(to, designs: _Designs());
    String nameOf(CadEntity e) => (e as CadInsert).block;

    test('a copy becomes a part of its own, once for all its references', () {
      final d = drawing(
        [insert('PART1'), insert('part1'), insert('Tray')],
        [part('PART1', 'a', 'x'), part('PART2', 'b'), part('Tray', 'c')],
      );
      final (es, define) = paste(d, d);
      expect(es.map(nameOf), ['PART3', 'PART3', 'Tray_2']);
      expect(
        [for (final b in define.blocks) (b.name, b.source)],
        [('PART3', '"new1" x'), ('Tray_2', '"new2" ')],
      );
      expect(define.blocks.first.entities, hasLength(1));
    });

    test('is the same part again once the original is gone', () {
      final d = drawing([insert('PART1')], [part('PART1', 'a')]);
      final clip = CadClipboard(d, d.modelSpace.toList());
      d.modelSpace.clear();
      final (es, define) = clip.pasteInto(d, designs: _Designs());
      expect(nameOf(es.single), 'PART1');
      expect(define.blocks, isEmpty);
    });

    test('comes along where another part has its name', () {
      final from = drawing([insert('PART1')], [part('PART1', 'a')]);
      final to = drawing([insert('PART1')], [part('PART1', 'b')]);
      final (es, define) = paste(from, to);
      expect(nameOf(es.single), 'PART2');
      expect(define.blocks.single.source, '"a" ', reason: 'keeps its id');
    });

    test('with an id the drawing has gets another, also in what names it', () {
      final from = drawing(
        [insert('Rack')],
        [
          CadBlock('Rack', entities: [insert('PART1')], source: '"r" "a"'),
          part('PART1', 'a', 'changed'),
        ],
      );
      final to = drawing([insert('PART1')], [part('PART1', 'a')]);
      final (es, define) = paste(from, to);
      expect(nameOf(es.single), 'Rack');
      final added = {for (final b in define.blocks) b.name: b};
      expect(added['PART2']!.source, '"new1" changed');
      expect(added['Rack']!.source, '"r" "new1"');
      expect(nameOf(added['Rack']!.entities.single), 'PART2');
    });

    test('in a block is shared as the block is', () {
      final d = drawing(
        [insert('Rack')],
        [
          CadBlock('Rack', entities: [insert('PART1')]),
          part('PART1', 'a'),
        ],
      );
      final (es, define) = paste(d, d);
      expect(nameOf(es.single), 'Rack');
      expect(define.blocks, isEmpty);
    });

    test("another program's solid, with a name of its kind", () {
      final d = drawing(
        [insert('*U1')],
        [CadBlock('*U1', readSurfaces: () => const [])],
      );
      final (es, define) = paste(d, d);
      expect(nameOf(es.single), isNot('*U1'));
      expect(nameOf(es.single), startsWith('*U'));
      expect(define.blocks.single.hasSurfaces, isTrue);
    });
  });

  test('a block erased since the copy comes back', () {
    final d = drawing([insert('*D1')], [CadBlock('*D1')]);
    final clip = CadClipboard(d, d.modelSpace);
    d.blocks.clear();
    expect(clip.pasteInto(d).$2.blocks.single.name, '*D1');
  });

  test('recursive and undefined blocks are left as they are', () {
    final from = drawing(
      [insert('Loop'), insert('Missing')],
      [
        CadBlock('Loop', entities: [insert('Loop')]),
      ],
    );
    final (es, define) = paste(from, empty());
    expect((es.last as CadInsert).block, 'Missing');
    expect(define.blocks.single.name, 'Loop');
  });

  test('undo takes the definitions away again', () {
    final from = drawing(
      [
        insert('Door'),
        const CadText(
          p0,
          text: 'x',
          position: CadVec3.zero,
          height: 1,
          style: 'Notes',
        ),
      ],
      [
        CadBlock(
          'Door',
          entities: [line(const CadEntityProps(layer: 'Doors'))],
        ),
      ],
    );
    final to = empty();
    final s = CadEditSession(to);
    final (es, define) = paste(from, to);
    s.change(to.modelSpace, add: es, define: define);
    void present() {
      expect(to.modelSpace, hasLength(2));
      expect(to.block('DOOR')?.entities, hasLength(1));
      expect(to.layer('doors')?.color, const CadIndexColor(1));
      expect(to.linetypes.keys, ['Dashed']);
      expect(to.textStyles.keys, ['Notes']);
      expect(s.lastChange, isNull, reason: 'needs a full redraw');
    }

    present();
    s.undo();
    expect(to.modelSpace, isEmpty);
    expect(to.block('Door'), isNull);
    expect(to.layer('Doors'), isNull);
    expect(to.linetypes, isEmpty);
    expect(to.textStyles, isEmpty);
    s.redo();
    present();
  });

  test('markSaved with the revision that was written', () {
    final d = empty();
    final s = CadEditSession(d);
    s.change(d.modelSpace, add: [line(p0)]);
    final written = s.revision;
    s.change(d.modelSpace, add: [line(p0)]);
    s.markSaved(written);
    expect(s.dirty, isTrue);
    s.undo();
    expect(s.dirty, isFalse);
  });
}

/// Sources here are the id in quotes, and whatever else.
class _Designs extends CadDesigns {
  int _made = 0;

  @override
  bool isPart(CadBlock block) =>
      block.hasSurfaces || block.source != null && block.name != 'Rack';

  @override
  String? idOf(String source) => source.split('"')[1];

  @override
  String newId() => 'new${++_made}';

  @override
  String withIds(String source, Map<String, String> ids) => ids.entries.fold(
    source,
    (s, id) => s.replaceAll('"${id.key}"', '"${id.value}"'),
  );
}
