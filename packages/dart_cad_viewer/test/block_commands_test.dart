import 'dart:ui' show Offset, Size;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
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
}
