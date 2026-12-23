import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _part = CadInsert(
  CadEntityProps(),
  block: 'Part',
  position: CadVec3(0, 0),
);

const _face = CadFace(
  CadEntityProps(),
  corners: [
    CadVec3(0, 0, 10),
    CadVec3(100, 0, 10),
    CadVec3(100, 50, 10),
    CadVec3(0, 50, 10),
  ],
);

/// Lets the engine finish the pictures of the turned view.
Future<void> _draw(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

/// Presses [key] with [hold] down. As on a Mac, the key still comes with the
/// letter it would type.
Future<void> _press(
  WidgetTester t,
  LogicalKeyboardKey key, {
  LogicalKeyboardKey? hold,
  bool shift = false,
}) async {
  if (hold != null) await t.sendKeyDownEvent(hold);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyDownEvent(
    key,
    character: hold == null ? null : key.keyLabel.toLowerCase(),
  );
  await t.sendKeyUpEvent(key);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  if (hold != null) await t.sendKeyUpEvent(hold);
  await _draw(t);
}

void main() {
  for (final (name, hold) in [
    ('Cmd', LogicalKeyboardKey.metaLeft),
    ('Ctrl', LogicalKeyboardKey.controlLeft),
  ]) {
    testWidgets('$name shortcuts work on a part in the turned view', (t) async {
      final c = await newDrawing(t);
      c.session.change(
        c.entities,
        add: [_part],
        blocks: [
          CadBlock('Part', entities: const [_face]),
        ],
        label: 'x',
      );
      await settle(t);
      c.runCommand('3DO');
      await _draw(t);
      final view = find.byType(CadSceneView);
      expect(view, findsOne);

      Future<void> select() async {
        await t.tapAt(t.getCenter(view));
        await _draw(t);
        expect(c.selection, hasLength(1));
      }

      await select();
      await _press(t, LogicalKeyboardKey.escape);
      expect(c.selection, isEmpty);

      await select();
      await _press(t, LogicalKeyboardKey.delete);
      expect(c.entities, isEmpty);
      await _press(t, LogicalKeyboardKey.keyZ, hold: hold);
      expect(c.entities, hasLength(1), reason: 'undo');
      await _press(t, LogicalKeyboardKey.keyZ, hold: hold, shift: true);
      expect(c.entities, isEmpty, reason: 'redo');
      await _press(t, LogicalKeyboardKey.keyZ, hold: hold);
      await _press(t, LogicalKeyboardKey.keyY, hold: hold);
      expect(c.entities, isEmpty, reason: 'redo with Y');
      await _press(t, LogicalKeyboardKey.keyZ, hold: hold);

      await select();
      await _press(t, LogicalKeyboardKey.keyC, hold: hold);
      await _press(t, LogicalKeyboardKey.keyV, hold: hold);
      expect(c.command?.name, 'PASTECLIP');
      await t.tapAt(t.getCenter(view));
      await _draw(t);
      expect(c.entities, hasLength(2), reason: 'paste');
      await _press(t, LogicalKeyboardKey.keyA, hold: hold);
      expect(c.selection, hasLength(2), reason: 'select all');
      await _press(t, LogicalKeyboardKey.keyX, hold: hold);
      expect(c.entities, isEmpty, reason: 'cut');
      expect(view, findsOne);
    });
  }
}
