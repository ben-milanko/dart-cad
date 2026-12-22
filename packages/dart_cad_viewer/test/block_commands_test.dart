import 'dart:ui' show Offset, Size;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart' show Directionality, TextDirection;
import 'package:flutter_test/flutter_test.dart';

CadViewController _controller([CadDrawing? drawing]) {
  final c = CadViewController(
    drawing ?? CadDrawing(units: CadUnits.millimeters),
  );
  addTearDown(c.dispose);
  c.attachViewport(const Size(800, 600));
  return c;
}

void _type(CadViewController c, List<String> lines) =>
    lines.forEach(c.commandInput);

void main() {
  group('ATTDEF', () {
    test('asks for a tag, a question and a default, then a place', () {
      final c = _controller();
      c.runCommand('ATT');
      final cmd = c.command!;
      expect(cmd.prompt, startsWith("Enter the attribute's tag"));
      // Clicks do nothing while it wants text.
      cmd.point(const Offset(1, 1));
      expect(cmd.preview(Offset.zero), isEmpty);
      c.commandInput(' door  no ');
      expect(cmd.prompt, startsWith('Enter the question'));
      c.commandInput('Which door?');
      expect(cmd.prompt, startsWith('Enter the default'));
      c.commandInput('12');
      expect(
        (cmd.preview(const Offset(3, 4)).single as CadText).position,
        const CadVec3(3, 4),
      );
      _type(c, ['10,20', '2.5', '90']);
      expect(c.command, isNull);
      final d = c.entities.single as CadAttributeDefinition;
      expect((d.tag, d.prompt, d.text), ('DOOR_NO', 'Which door?', '12'));
      expect((d.position, d.height), (const CadVec3(10, 20), 2.5));
      expect(d.rotation, closeTo(1.5708, 1e-4));
      expect(entityTypeLabel(d, cadEnglish), 'Attribute Definition');
      expect(c.session.undoLabel, 'Attribute');
    });

    test('Enter takes the height and angle offered, and points give them', () {
      final c = _controller()..textHeight = 3;
      c.runCommand('ATTDEF');
      _type(c, ['A', '', '', '0,0', '', '']);
      final a = c.entities.single as CadAttributeDefinition;
      expect((a.prompt, a.text, a.height, a.rotation), ('', '', 3, 0));

      c.runCommand('ATTDEF');
      _type(c, ['B', '', '', '0,0', '0,5', '0,9']);
      final b = c.entities.last as CadAttributeDefinition;
      expect((b.tag, b.height), ('B', 5));
      expect(b.rotation, closeTo(1.5708, 1e-4));
    });

    test('ends without a tag', () {
      final c = _controller();
      c.runCommand('ATTDEF');
      c.commandInput('');
      expect(c.command, isNull);
      expect(c.entities, isEmpty);
    });
  });

  group('BLOCK', () {
    CadLine line(double x0, double y0, double x1, double y1) => CadLine(
      const CadEntityProps(),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

    test('puts the selection into a block and a reference in its place', () {
      final c = _controller();
      final a = line(0, 0, 10, 0),
          b = line(0, 0, 0, 10),
          other = line(9, 9, 8, 8);
      c.addEntities([a, b, other]);
      c.runCommand('ATTDEF');
      _type(c, ['NO', '', '7', '2,3', '1', '0']);
      final tag = c.entities.last;

      c.runCommand('B');
      expect(c.command!.selecting, isTrue);
      c.select([tag, b, a]);
      c.enter();
      final cmd = c.command!;
      expect(cmd.prompt, 'Enter a name for the block');
      // A click isn't a base point yet.
      cmd.point(const Offset(1, 1));
      c.commandInput('A|B');
      expect(c.history.last, contains("can't be a block's name"));
      c.commandInput(' Door ');
      expect(cmd.prompt, 'Specify base point');
      c.commandInput('10,0');

      expect(c.command, isNull);
      final block = c.drawing.block('Door')!;
      // In the order they were drawn in, not picked.
      expect(block.entities, [a, b, tag]);
      expect(block.basePoint, const CadVec3(10, 0));
      expect(c.entities, hasLength(2));
      expect(c.entities.first, same(other));
      final ref = c.selection.single as CadInsert;
      expect((ref.block, ref.position), ('Door', const CadVec3(10, 0)));
      final value = ref.attributes.single as CadAttribute;
      expect((value.tag, value.text), ('NO', '7'));
      expect(value.position, const CadVec3(2, 3));

      expect(c.session.undoLabel, 'Block');
      c.undo();
      expect(c.entities, hasLength(4));
      expect(c.drawing.block('Door'), isNull);
    });

    test('asks before replacing a block, and undo brings it back', () {
      final old = CadBlock('Door', entities: [line(0, 0, 1, 1)]);
      final c = _controller(
        CadDrawing(
          blocks: {'Door': old, '*D1': CadBlock('*D1')},
          modelSpace: [line(0, 0, 5, 5)],
        ),
      );
      c.select(c.entities);
      c.runCommand('BLOCK');
      final cmd = c.command!;
      c.commandInput('door');
      expect(cmd.prompt, startsWith('Block "Door" already exists'));
      expect(cmd.keywords, ['Yes', 'No']);
      cmd.point(Offset.zero);
      expect(cmd.keyword('X'), isFalse);
      // No and Enter ask for another name.
      c.commandInput('N');
      expect(cmd.prompt, 'Enter a name for the block');
      c.commandInput('door');
      c.enter();
      expect(cmd.prompt, 'Enter a name for the block');
      c.commandInput('door');
      c.commandInput('Y');
      c.commandInput('0,0');
      expect(c.drawing.block('DOOR')!.entities, isNot(same(old.entities)));
      expect(c.drawing.blocks, hasLength(2));
      c.undo();
      expect(c.drawing.block('Door'), same(old));
      c.redo();
      expect(c.drawing.block('Door'), isNot(same(old)));
    });

    test('refuses names it must not take, and ends without one', () {
      const ref = CadInsert(
        CadEntityProps(),
        block: 'Outer',
        position: CadVec3.zero,
      );
      final c = _controller(
        CadDrawing(
          blocks: {
            'Outer': CadBlock(
              'Outer',
              entities: [
                const CadInsert(
                  CadEntityProps(),
                  block: 'Inner',
                  position: CadVec3.zero,
                ),
              ],
            ),
            'Inner': CadBlock('Inner'),
            'SITE': CadBlock('SITE', isXref: true, xrefPath: 'site.dwg'),
          },
          modelSpace: [ref],
        ),
      );
      c.select([ref]);
      c.runCommand('BLOCK');
      c.commandInput('inner');
      expect(c.history.last, 'Block "inner" can\'t contain itself.');
      c.commandInput('site');
      expect(c.history.last, contains("can't be a block's name"));
      c.commandInput('');
      expect(c.command, isNull);
      expect(c.entities, [ref]);
    });
  });

  group('INSERT', () {
    CadAttributeDefinition define(
      String tag, {
      String prompt = '',
      String text = '',
      bool preset = false,
      bool constant = false,
    }) => CadAttributeDefinition(
      const CadEntityProps(),
      tag: tag,
      prompt: prompt,
      text: text,
      position: const CadVec3(2, 1),
      height: 1,
      preset: preset,
      constant: constant,
    );

    CadDrawing drawing() => CadDrawing(
      blocks: {
        'Window': CadBlock('Window'),
        'Door': CadBlock(
          'Door',
          basePoint: const CadVec3(1, 1),
          entities: [
            define('NO', prompt: 'Number?', text: '1'),
            define('MAKER'),
            define('SIZE', text: '900', preset: true),
            define('KIND', text: 'door', constant: true),
          ],
        ),
        '*U1': CadBlock('*U1'),
      },
    );

    test('needs a block', () {
      final c = _controller();
      c.runCommand('INSERT');
      expect(c.command!.prompt, contains('no blocks'));
      c.enter();
      expect(c.command, isNull);
    });

    test('offers the blocks, then asks for the attribute values', () {
      final c = _controller(drawing());
      c.runCommand('I');
      final cmd = c.command!;
      expect(cmd.options, ['Door', 'Window']);
      expect(cmd.keyword('S'), isFalse);
      expect(cmd.preview(Offset.zero), isEmpty);
      c.commandInput('Gate');
      expect(c.history.last, 'There is no block "Gate".');
      c.commandInput('door');
      expect(cmd.prompt, 'Specify insertion point');
      expect(cmd.options, ['Scale', 'Rotate']);
      c.commandInput('S');
      expect(cmd.prompt, 'Specify scale factor <1>');
      expect(c.commandInput('0'), isFalse);
      cmd.point(Offset.zero);
      c.commandInput('2.5');
      c.commandInput('S');
      expect(cmd.prompt, 'Specify scale factor <2.5>');
      c.commandInput('');
      c.commandInput('rotate');
      expect(cmd.prompt, 'Specify rotation angle <0>');
      c.commandInput('90');
      expect(cmd.value(4), isFalse);
      final shown = cmd.preview(const Offset(3, 3)).single as CadInsert;
      expect(shown.position, const CadVec3(3, 3));
      c.commandInput('10,20');
      expect(cmd.prompt, 'Number? <1>');
      cmd.point(Offset.zero);
      c.commandInput('');
      expect(cmd.prompt, 'MAKER');
      c.commandInput('Acme Co');

      expect(c.command, isNull);
      final e = c.entities.single as CadInsert;
      expect((e.block, e.position), ('Door', const CadVec3(10, 20)));
      expect(e.scale, const CadVec3(2.5, 2.5, 2.5));
      expect(
        [for (final a in e.attributes.cast<CadAttribute>()) (a.tag, a.text)],
        [('NO', '1'), ('MAKER', 'Acme Co'), ('SIZE', '900')],
      );
      final p = e.attributes.first.position;
      expect(p.x, closeTo(10, 1e-9));
      expect(p.y, closeTo(22.5, 1e-9));
      expect(e.attributes.first.height, closeTo(2.5, 1e-9));
      expect(c.session.undoLabel, 'Insert block');

      // Enter repeats it, with the same block on offer first.
      c.commandInput('');
      expect(c.command!.prompt, endsWith('insert <Door>'));
      expect(c.command!.options.first, 'Door');
      c.commandInput('');
      expect(c.command!.prompt, 'Specify insertion point');
      c.enter();
      expect(c.command, isNull);
    });

    test('a block without questions goes in with one click', () {
      final c = _controller(drawing());
      c.runCommand('INSERT');
      _type(c, ['Window', '1,2']);
      expect(c.command, isNull);
      expect((c.entities.single as CadInsert).attributes, isEmpty);
      c.runCommand('INSERT');
      c.lastInserted = null;
      c.commandInput('');
      expect(c.command, isNull);
      expect(c.entities, hasLength(1));
    });
  });

  group('the block editor', () {
    CadLine line(double x0, double y0, double x1, double y1) => CadLine(
      const CadEntityProps(),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );
    CadInsert ref(String block, [double x = 0]) => CadInsert(
      const CadEntityProps(),
      block: block,
      position: CadVec3(x, 0),
    );

    /// Two houses, each with a door in it.
    CadViewController houses() => _controller(
      CadDrawing(
        blocks: {
          'Door': CadBlock('Door', entities: [line(0, 0, 10, 0)]),
          'House': CadBlock(
            'House',
            entities: [line(0, 0, 0, 50), ref('Door')],
          ),
          'Site': CadBlock('Site', isXref: true, xrefPath: 'site.dwg'),
        },
        modelSpace: [ref('House'), ref('House', 100)],
      ),
    );

    test('changes a block wherever it is, and goes back to the view', () {
      final c = houses()
        ..zoomExtents()
        ..zoomBy(3);
      final (center, scale) = (c.center, c.scale);
      final width = c.displayList.bounds.maxX;
      expect(c.editBlock('house'), isTrue);
      expect(c.space, const CadBlockSpace('HOUSE'));
      expect(c.space.hashCode, const CadBlockSpace('HOUSE').hashCode);
      expect('${c.space}', 'House');
      expect(spaceLabel(c.space, cadEnglish), 'Block: House');
      expect(c.editedBlock, same(c.drawing.block('House')));
      expect(c.layout, isNull);
      expect(c.entities, hasLength(2));
      // The same one again changes nothing.
      expect(c.editBlock('House'), isTrue);

      // One inside it, then back out by one each time.
      expect(c.editBlock('Door'), isTrue);
      c.addEntities([line(0, 0, 40, 0)]);
      c.closeBlock();
      expect(c.editedBlock!.name, 'House');
      c.closeBlock();
      expect(c.space, const CadModelSpace());
      expect((c.center, c.scale), (center, scale));
      expect(c.displayList.bounds.maxX, closeTo(width + 30, 1e-6));
      c.closeBlock();
      expect(c.space, const CadModelSpace());
      c.undo();
      expect(c.displayList.bounds.maxX, closeTo(width, 1e-6));
    });

    test("opens only this drawing's own blocks", () {
      final c = houses();
      expect(c.editBlock('Gate'), isFalse);
      expect(c.editBlock('Site'), isFalse);
      expect(c.canEditBlock(ref('door')), isTrue);
      expect(c.canEditBlock(ref('Site')), isFalse);
      expect(c.canEditBlock(ref('Gate')), isFalse);
      expect(c.canEditBlock(line(0, 0, 1, 1)), isFalse);
      expect(c.space, const CadModelSpace());
      // Shown some other way, closing goes to the model.
      c.space = const CadBlockSpace('Door');
      c.closeBlock();
      expect(c.space, const CadModelSpace());
    });

    test('BEDIT takes the selected block or a name, BCLOSE leaves', () {
      final c = houses();
      c.select([c.entities.first]);
      c.runCommand('BE');
      expect(c.command, isNull);
      expect(c.editedBlock!.name, 'House');
      expect(c.history, isNot(contains(cadEnglish.historyCancel)));
      c.runCommand('BC');
      expect(c.command, isNull);
      expect(c.editedBlock, isNull);

      c.select([]);
      c.runCommand('BEDIT');
      expect(c.command!.prompt, 'Enter the name of the block to edit');
      expect(c.command!.options, ['Door', 'House']);
      c.commandInput('Gate');
      expect(c.history.last, 'There is no block "Gate".');
      c.commandInput('door');
      expect(c.command, isNull);
      expect(c.editedBlock!.name, 'Door');
      c.runCommand('BCLOSE');
      expect(c.space, const CadModelSpace());
    });

    test('undo that takes the block away leaves the editor', () {
      final c = _controller();
      c.addEntities([line(0, 0, 10, 0)], select: true);
      c.makeBlock('Door', CadVec3.zero);
      c.addEntities([line(0, 0, 5, 5)], select: true);
      c.makeBlock('Lock', CadVec3.zero);
      // The lock is opened from the door, which goes with it.
      c.editBlock('Door');
      c.editBlock('Lock');
      while (c.session.canUndo) {
        c.undo();
      }
      expect(c.drawing.blocks, isEmpty);
      expect(c.space, const CadModelSpace());
      expect(c.entities, isEmpty);
    });

    test('a block never gets into itself', () {
      final c = houses();
      final clip = CadClipboard(c.drawing, [c.entities.first]);
      c.editBlock('Door');
      c.paste(clip, CadMatrix.identity);
      expect(c.history.last, 'Block "Door" can\'t contain itself.');
      expect(c.entities, hasLength(1));

      c.runCommand('INSERT');
      expect(c.command!.options, isEmpty);
      c.enter();

      c.select(c.entities);
      c.runCommand('BLOCK');
      c.commandInput('door');
      expect(c.history.last, 'Block "door" can\'t contain itself.');
      c.commandInput('');

      // The other way round is fine.
      c
        ..closeBlock()
        ..editBlock('House')
        ..runCommand('INSERT');
      expect(c.command!.options, ['Door']);
      _type(c, ['Door', '5,5']);
      expect(c.entities, hasLength(3));
    });

    test('ATTSYNC gives placed blocks the attributes there are now', () {
      final c = houses();
      c.select([c.entities.first]);
      c.runCommand('ATTSYNC');
      expect(c.history.last, 'Nothing to update.');

      c.editBlock('House');
      c.runCommand('ATTDEF');
      _type(c, ['NO', 'Number?', '7', '2,3', '1', '0']);
      c.runCommand('ATTSYNC');
      expect(c.history.last, '2 placed blocks updated.');
      expect(c.session.undoLabel, 'Update attributes');
      c.closeBlock();
      expect(
        [
          for (final e in c.entities.cast<CadInsert>())
            (e.attributes.single.text, e.attributes.single.position.x),
        ],
        [('7', 2.0), ('7', 102.0)],
      );

      // The selection carries on with the new versions.
      c.select([c.entities.last]);
      c.updateAttributes(c.drawing.block('House')!);
      expect(c.selection.single, same(c.entities.last));

      c.select([]);
      c.runCommand('ATTSYNC');
      expect(
        c.command!.prompt,
        startsWith('Enter the name of the block whose'),
      );
      c.commandInput('');
      expect(c.command, isNull);
    });

    testWidgets('marks the base point', (t) async {
      final c = houses();
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: CadView(controller: c),
        ),
      );
      c.editBlock('Door');
      await t.pump();
      expect(t.takeException(), isNull);
      expect(c.editedBlock, isNotNull);
    });
  });
}
