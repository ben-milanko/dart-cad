// Selecting click by click and by typed option, and grips by click.
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CadLine _line(double x0, double y0, double x1, double y1) => CadLine(
  const CadEntityProps(),
  start: CadVec3(x0, y0),
  end: CadVec3(x1, y1),
);

/// A line along the bottom, one up the right, and a circle in the middle.
CadDrawing _drawing() => CadDrawing(
  layers: {'0': const CadLayer('0')},
  modelSpace: [
    _line(0, 0, 100, 0),
    _line(100, 0, 100, 50),
    const CadCircle(CadEntityProps(), center: CadVec3(50, 25), radius: 10),
  ],
);

CadViewController _ctl() => CadViewController(_drawing())
  ..attachViewport(const Size(400, 300))
  ..osnapOn = false
  ..polarOn = false;

void _click(CadViewController c, double x, double y, {bool shift = false}) {
  final at = c.toScreen(Offset(x, y));
  c.hover(at);
  c.tapAt(at, shift: shift);
}

void _type(CadViewController c, String words) {
  for (final w in words.split(' ')) {
    expect(c.commandInput(w), isTrue, reason: w);
  }
}

Future<CadViewController> _pump(WidgetTester t) async {
  final c = CadViewController(_drawing());
  await t.pumpWidget(
    MaterialApp(
      home: Center(
        child: SizedBox(width: 400, height: 300, child: CadView(controller: c)),
      ),
    ),
  );
  c.zoomExtents();
  await t.pump();
  return c;
}

Offset _at(WidgetTester t, CadViewController c, double x, double y) =>
    t.getTopLeft(find.byType(CadView)) + c.toScreen(Offset(x, y));

Future<void> _mouse(WidgetTester t, Offset at, {int wait = 500}) async {
  final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
  await g.up();
  await t.pump(Duration(milliseconds: wait));
}

void main() {
  group('two clicks', () {
    test(
      'left to right takes what is inside, right to left what it touches',
      () {
        final c = _ctl();
        final [bottom, _, circle] = c.entities;
        _click(c, 35, 45);
        expect(c.placingWindow, isTrue);
        expect(c.pointer.value!.hover, isNull);
        expect(c.selectionPrompt, contains('other corner'));
        expect(c.selectionPreview(const Offset(65, -5)), [circle]);
        _click(c, 65, -5);
        expect(c.selection, [circle]);
        expect(c.placingSelection, isFalse);
        c.clearSelection();
        _click(c, 65, 45);
        _click(c, 35, -5);
        expect(c.selection, [bottom, circle]);
      },
    );

    test('add to the selection, and Shift takes out', () {
      final c = _ctl();
      final [bottom, _, circle] = c.entities;
      _click(c, 20, 0);
      _click(c, 35, 45);
      expect(c.selection, [bottom]);
      _click(c, 65, 5);
      expect(c.selection, [bottom, circle]);
      _click(c, 35, 45);
      _click(c, 65, 5, shift: true);
      expect(c.selection, [bottom]);
    });

    test('follow a pan and zoom between them', () {
      final c = _ctl();
      _click(c, 35, 45);
      c
        ..panBy(const Offset(40, -30))
        ..zoomBy(0.5);
      _click(c, 65, 5);
      expect(c.selection, [c.entities[2]]);
    });

    test('Escape or Enter drops half a window; so does a command', () {
      final c = _ctl();
      _click(c, 20, 0);
      _click(c, 35, 45);
      c.cancel();
      expect(c.placingSelection, isFalse);
      expect(c.selection, hasLength(1));
      _click(c, 35, 45);
      c.enter();
      expect(c.placingSelection, isFalse);
      expect(c.command, isNull);
      _click(c, 35, 45);
      _type(c, '65,5');
      expect(c.selection, hasLength(2));
      _click(c, 35, 45);
      c.runCommand('LINE');
      expect(c.placingSelection, isFalse);
    });

    test('work while a command collects objects', () {
      final c = _ctl();
      c.runCommand('MOVE');
      _click(c, 35, 45);
      expect(c.command!.prompt, contains('other corner'));
      expect(c.command!.options, isEmpty);
      _click(c, 65, 5);
      c.enter();
      _type(c, '0,0 5,0');
      expect((c.entities[2] as CadCircle).center.x, 55);
    });
  });

  group('typed options', () {
    late CadViewController c;
    late CadEntity bottom, right, circle;
    setUp(() {
      c = _ctl();
      [bottom, right, circle] = c.entities;
      c.runCommand('MOVE');
    });

    test('All, Last and Previous', () {
      expect(c.command!.options, ['ALL', 'Last', 'Fence']);
      _type(c, 'all');
      expect(c.selection, c.entities);
      c.clearSelection();
      _type(c, 'L');
      expect(c.selection, [circle]);
      c.enter();
      _type(c, '0,0 5,0');
      final moved = c.entities[2];
      c.clearSelection();

      // Previous is what was moved, as it is now.
      c.runCommand('COPY');
      expect(c.command!.options, contains('Previous'));
      _type(c, 'P');
      expect(c.selection, [moved]);
      c.cancel();
      c.clearSelection();
      // Undone, it is the object as it was.
      c.undo();
      c.runCommand('COPY');
      _type(c, 'p');
      expect(c.selection, [circle]);
      // Erased, it is nothing.
      c.cancel();
      c.eraseSelection();
      c.runCommand('COPY');
      expect(c.command!.options, isNot(contains('Previous')));
    });

    test('Previous follows grips, stretching and exploding', () {
      c
        ..cancel()
        ..runCommand('STRETCH');
      _type(c, '90,-5 110,5 0,0 10,0');
      final now = c.entities.take(2).toList();
      c.clearSelection();
      c.runCommand('MOVE');
      _type(c, 'P');
      expect(c.selection, now);
    });

    test('Fence', () {
      _type(c, 'F');
      expect(c.command!.prompt, contains('first point'));
      expect(c.command!.options, isEmpty);
      expect(c.commandInput('U'), isFalse);
      _click(c, 20, -10); // Clicks on objects are points too.
      _click(c, 20, 0);
      _type(c, 'U');
      expect(c.selectionPath, [isA<Offset>()]);
      expect(c.command!.options, ['Undo']);
      _type(c, '20,10');
      expect(c.selectionPreview(const Offset(30, 12)), [bottom]);
      _type(c, '@20,0 @30,20');
      expect(c.selection, isEmpty);
      c.enter();
      expect(c.selection, [bottom, circle]);
      expect(c.command!.selecting, isTrue);
      // One point is no fence.
      _type(c, 'fence 0,-10');
      c.enter();
      expect(c.placingSelection, isFalse);
    });

    test('Window, Crossing and Box', () {
      _type(c, 'W');
      expect(c.command!.prompt, contains('first corner'));
      _type(c, '65,45 35,-5'); // Right to left, but still a window.
      expect(c.selection, [circle]);
      _type(c, 'R C 35,-5 65,45');
      expect(c.selection, isEmpty);
      _type(c, 'A c 35,-5 65,45');
      expect(c.selection, [bottom, circle]);
      c.clearSelection();
      // BOX starts on an object without picking it.
      _type(c, 'BOX');
      _click(c, 30, 0);
      expect(c.selection, isEmpty);
      _type(c, '110,60');
      expect(c.selection, [right, circle]);
      _type(c, 'W AU');
      expect(c.command!.prompt, 'Select objects');
    });

    test('polygons', () {
      _type(c, 'WP 30,-5 120,-5 120,90');
      c.enter();
      expect(c.selection, [right]);
      c.clearSelection();
      _type(c, 'cpolygon 30,-5 120,-5 120,90');
      expect(c.placingPolygon, isTrue);
      c.enter();
      expect(c.selection, [bottom, right, circle]);
    });

    test('Remove takes out until Add', () {
      _type(c, 'ALL R');
      expect(c.command!.prompt, contains('remove'));
      _click(c, 20, 0);
      _type(c, 'L');
      expect(c.selection, [right]);
      _type(c, 'A');
      _click(c, 20, 0);
      expect(c.selection, [right, bottom]);
    });

    test('a command keeps its own letters', () {
      c
        ..cancel()
        ..runCommand('HATCH');
      // It starts by clicking inside an area; Object asks for a selection.
      _type(c, 'O');
      _type(c, 'L');
      expect(c.hatchPattern.name, 'lines');
      expect(c.selection, isEmpty);
      _type(c, 'LAST');
      expect(c.selection, [circle]);
      expect(c.command!.options, [
        'Solid',
        'Lines',
        'Cross',
        'ALL',
        'Last',
        'Fence',
      ]);
    });
  });

  group('grips by click', () {
    test('click, then where it goes', () {
      final c = _ctl();
      _click(c, 20, 0);
      _click(c, 100, 0);
      final cmd = c.command! as GripCommand;
      expect(cmd.prompt, 'Specify stretch point');
      expect(cmd.options, ['Base', 'Copy', 'eXit']);
      expect(c.grips, hasLength(3));
      expect(c.hotGrip!.$2.x, 100);
      expect(c.lastCommand, isNull);
      expect(cmd.preview(const Offset(120, 10)), hasLength(2));
      expect(cmd.readout(const Offset(120, 0)), contains('<'));
      _click(c, 120, 10);
      expect(c.command, isNull);
      expect(c.hotGrip, isNull);
      final end = (c.entities.first as CadLine).end;
      expect(end.x, closeTo(120, 1e-9));
      expect(end.y, closeTo(10, 1e-9));
      expect(c.selection, [c.entities.first]);
      c.undo();
      expect((c.entities.first as CadLine).end.x, 100);
    });

    test('a typed distance goes towards the cursor', () {
      final c = _ctl();
      _click(c, 20, 0);
      _click(c, 100, 0);
      c.hover(c.toScreen(const Offset(130, 0)));
      _type(c, '12.5');
      expect((c.entities.first as CadLine).end.x, 112.5);
      _click(c, 112.5, 0);
      _type(c, '@0,7');
      expect((c.entities.first as CadLine).end.y, 7);
    });

    test('a typed number is the radius of a circle', () {
      final c = _ctl();
      c.select([c.entities[2]]);
      _click(c, 60, 25);
      expect(c.command!.readout(const Offset(70, 25)), startsWith('R 20'));
      expect(c.commandInput('0'), isFalse);
      _type(c, '15');
      final circle = c.entities[2] as CadCircle;
      expect(circle.radius, closeTo(15, 1e-9));
      expect(circle.center.x, 50);
    });

    test('Base and Copy', () {
      final c = _ctl();
      _click(c, 20, 0);
      _click(c, 50, 0); // The middle moves the line.
      _type(c, 'B');
      expect(c.command!.prompt, 'Specify base point');
      expect(c.command!.options, isEmpty);
      expect(c.command!.preview(Offset.zero), isEmpty);
      _type(c, '0,0 C 0,10 0,20');
      expect(c.entities, hasLength(5));
      expect((c.entities.last as CadLine).start, const CadVec3(0, 20));
      expect((c.entities.first as CadLine).start, CadVec3.zero);
      _type(c, 'U');
      expect(c.entities, hasLength(4));
      expect(c.commandInput('Q'), isFalse);
      _type(c, 'X');
      expect(c.command, isNull);
    });

    test('Escape leaves the object as it was; so does the same spot', () {
      final c = _ctl();
      _click(c, 20, 0);
      final before = c.entities.first;
      _click(c, 100, 0);
      c.cancel();
      expect(c.command, isNull);
      expect(c.selection, [before]);
      _click(c, 100, 0);
      _type(c, '100,0');
      expect(c.command, isNull);
      expect(c.entities.first, same(before));
      expect(c.session.canUndo, isFalse);
    });
  });

  testWidgets('window and fence draw as they are placed', (t) async {
    final c = await _pump(t);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: _at(t, c, 5, 45));
    for (final (x, y) in [(35.0, 45.0), (65.0, 45.0)]) {
      await _mouse(t, _at(t, c, x, y));
      await mouse.moveTo(_at(t, c, 50, 5));
      await t.pump();
      expect(c.placingWindow, isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      expect(c.placingSelection, isFalse);
    }
    c.runCommand('ERASE');
    for (final way in ['F', 'WP', 'CP']) {
      _type(c, way);
      await _mouse(t, _at(t, c, 35, 45));
      await _mouse(t, _at(t, c, 70, 45));
      await mouse.moveTo(_at(t, c, 50, 20));
      await t.pump();
      expect(c.selectionPath, hasLength(2));
      c.enter();
    }
  });

  testWidgets('a drag from the second corner places it', (t) async {
    final c = await _pump(t);
    await _mouse(t, _at(t, c, 35, 45));
    final g = await t.startGesture(
      _at(t, c, 80, 45),
      kind: PointerDeviceKind.mouse,
    );
    for (var i = 1; i <= 5; i++) {
      await g.moveTo(Offset.lerp(_at(t, c, 80, 45), _at(t, c, 65, 5), i / 5)!);
      await t.pump();
    }
    await g.up();
    await t.pump();
    expect(c.selection, [c.entities[2]]);
  });

  testWidgets('double-clicking takes back what the first click began', (
    t,
  ) async {
    final c = await _pump(t);
    Future<void> twice(double x, double y) async {
      await _mouse(t, _at(t, c, x, y), wait: 50);
      await _mouse(t, _at(t, c, x, y));
    }

    await twice(20, 40);
    expect(c.placingSelection, isFalse);
    c.select([c.entities.first]);
    await twice(100, 0);
    expect(c.command, isNull);
    expect(c.selection, hasLength(1));
  });
}
