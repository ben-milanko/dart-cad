// Object snap tracking, snaps for one point, polar steps, and zooming while
// a command runs.
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A line along the bottom, a circle above its right end and a point.
CadDrawing _drawing() => CadDrawing(
  modelSpace: [
    const CadLine(CadEntityProps(), start: CadVec3(0, 0), end: CadVec3(100, 0)),
    const CadCircle(CadEntityProps(), center: CadVec3(150, 80), radius: 20),
    const CadPoint(CadEntityProps(), position: CadVec3(20, 90)),
  ],
);

var _now = DateTime(2026);

CadViewController _ctl() => CadViewController(_drawing())
  ..clock = (() => _now)
  ..attachViewport(const Size(800, 600))
  ..zoomExtents();

void _move(CadViewController c, double x, double y) =>
    c.hover(c.toScreen(Offset(x, y)));

/// Rests on (x, y), then moves off it.
void _rest(CadViewController c, double x, double y) {
  _move(c, x, y);
  _now = _now.add(const Duration(milliseconds: 400));
  _move(c, x + 7, y + 11);
}

void _click(CadViewController c, double x, double y) {
  _move(c, x, y);
  c.tapAt(c.toScreen(Offset(x, y)));
}

void _type(CadViewController c, String words) {
  for (final w in words.split(' ')) {
    expect(c.commandInput(w), isTrue, reason: w);
  }
}

Matcher _near(double x, double y) => isA<Offset>()
    .having((o) => o.dx, 'x', closeTo(x, 1e-6))
    .having((o) => o.dy, 'y', closeTo(y, 1e-6));

CadLine _lastLine(CadViewController c) => c.entities.last as CadLine;

void main() {
  group('object snap tracking', () {
    test('a point rested on lines up what is level or upright with it', () {
      final c = _ctl();
      _type(c, 'LINE');
      _rest(c, 100, 0);
      expect(c.trackPoints, [const Offset(100, 0)]);
      _move(c, 100.5, 40);
      expect(c.pointer.value!.point, _near(100, 40));
      expect(c.pointer.value!.tracks.single.direction, const Offset(0, 1));
      _move(c, 120, 0.5);
      expect(c.pointer.value!.point, _near(120, 0));
      // Off the lines it does nothing.
      _move(c, 120, 30);
      expect(c.pointer.value!.tracks, isEmpty);
      expect(c.pointer.value!.point, _near(120, 30));
    });

    test('passing over a snap does not track from it', () {
      final c = _ctl();
      _type(c, 'LINE');
      _move(c, 100, 0);
      _move(c, 110, 20);
      expect(c.trackPoints, isEmpty);
    });

    test('two points cross, a typed distance runs from the point', () {
      final c = _ctl();
      _type(c, 'LINE');
      _rest(c, 100, 0);
      _rest(c, 20, 90);
      _move(c, 100.4, 89.5);
      expect(c.pointer.value!.tracks, hasLength(2));
      expect(c.pointer.value!.point, _near(100, 90));
      c.tapAt(c.toScreen(const Offset(100.4, 89.5)));
      // A click starts afresh.
      expect(c.trackPoints, isEmpty);
      _rest(c, 0, 0);
      _move(c, 0.3, 50);
      _type(c, '30');
      expect(_lastLine(c).start, const CadVec3(100, 90));
      expect(_lastLine(c).end, const CadVec3(0, 30));
    });

    test('a first point can be a distance from one tracked', () {
      for (final name in ['LINE', 'PLINE', 'RECTANG', 'CIRCLE']) {
        final c = _ctl();
        _type(c, name);
        expect(c.commandInput('5'), isFalse, reason: name);
        _rest(c, 100, 0);
        _move(c, 130, 0.2);
        _type(c, '5');
        expect(c.command!.base, _near(105, 0), reason: name);
      }
    });

    test('it meets polar and ortho lines from the base point', () {
      final c = _ctl();
      _type(c, 'LINE 40,40');
      _rest(c, 100, 0);
      _move(c, 100.5, 40.4);
      expect(c.pointer.value!.polarAngle, 0);
      expect(c.pointer.value!.point, _near(100, 40));
      _move(c, 99.4, 99.6);
      expect(c.pointer.value!.point, _near(100, 100));
      c.toggleOrtho();
      _move(c, 100.5, 55);
      expect(c.pointer.value!.point, _near(100, 40));
      expect(c.pointer.value!.tracks, hasLength(1));
      // Ortho still holds away from what is tracked.
      _move(c, 80, 55);
      expect(c.pointer.value!.point, _near(80, 40));
    });

    test('resting again lets go, F11 turns it off', () {
      final c = _ctl();
      _type(c, 'LINE');
      _rest(c, 100, 0);
      _rest(c, 100, 0);
      expect(c.trackPoints, isEmpty);
      _rest(c, 100, 0);
      c.toggleTrack();
      expect(c.trackOn, isFalse);
      expect(c.trackPoints, isEmpty);
      _rest(c, 100, 0);
      expect(c.trackPoints, isEmpty);
    });

    test('keeps seven points, none of them the base point', () {
      final c = CadViewController(
        CadDrawing(
          modelSpace: [
            for (var i = 0; i < 9; i++)
              CadPoint(const CadEntityProps(), position: CadVec3(i * 50, 0)),
          ],
        ),
      )..clock = (() => _now);
      c
        ..attachViewport(const Size(800, 600))
        ..zoomExtents();
      _type(c, 'LINE 0,0');
      _rest(c, 0, 0);
      expect(c.trackPoints, isEmpty);
      for (var i = 1; i < 9; i++) {
        _rest(c, i * 50, 0);
      }
      expect(c.trackPoints, hasLength(7));
      expect(c.trackPoints.first, const Offset(100, 0));
      c.cancel();
      expect(c.trackPoints, isEmpty);
    });
  });

  group('a snap for one point', () {
    test('is typed, and used from anywhere on the object', () {
      final c = _ctl();
      _type(c, 'LINE mid');
      expect(c.commandPrompt, endsWith('(Midpoint)'));
      _click(c, 90, 0.1);
      expect(c.command!.base, const Offset(50, 0));
      expect(c.commandPrompt, isNot(contains('Midpoint')));
      _type(c, 'CEN');
      _click(c, 170, 80);
      expect(_lastLine(c).end, const CadVec3(150, 80));
    });

    test('finds a tangent', () {
      final c = _ctl();
      _type(c, 'LINE 150,0 TANGENT');
      _click(c, 169, 74);
      final end = _lastLine(c).end;
      expect((end - const CadVec3(150, 80)).length, closeTo(20, 1e-9));
      expect(
        (end - const CadVec3(150, 80)).dot(end - const CadVec3(150, 0)),
        closeTo(0, 1e-9),
      );
      expect(end.x, greaterThan(150));
    });

    test('a click where there is none is refused, not misplaced', () {
      final c = _ctl();
      _type(c, 'LINE end');
      _click(c, 60, 50);
      expect(c.command!.base, isNull);
      expect(c.history.last, 'Not found here: Endpoint');
      expect(c.commandPrompt, endsWith('(Endpoint)'));
      // It works with object snap off, and none turns it off once.
      c.toggleOsnap();
      _click(c, 95, 0);
      expect(c.command!.base, const Offset(100, 0));
      c.toggleOsnap();
      _type(c, 'non');
      expect(c.commandPrompt, endsWith('(None)'));
      _click(c, 0.4, 0.3);
      expect(_lastLine(c).end.x, closeTo(0.4, 1e-6));
      _type(c, 'mid');
      c.cancel();
      expect(c.commandPrompt, isNull);
      expect(c.commandInput('mid'), isFalse);
    });

    test('works while measuring', () {
      final c = _ctl();
      _type(c, 'DIST MID');
      c.measureTap(c.toScreen(const Offset(50, 50)));
      expect(c.measureFrom, isNull);
      c.measureTap(c.toScreen(const Offset(80, 0)));
      expect(c.measureFrom, const Offset(50, 0));
    });
  });

  test('x,y,z is taken, saying that z is not used', () {
    final c = _ctl();
    _type(c, 'LINE 1,2,0');
    expect(c.history.last, isNot(contains('Z')));
    _type(c, '@3,4,5');
    expect(c.history, contains('The Z value was ignored'));
    expect(_lastLine(c).end, const CadVec3(4, 6));
    expect(parsePoint('1,2,x', null), isNull);
    expect(parsePoint('1,2,3,4', null), isNull);
  });

  test('polar tracking goes by the step chosen, for the next drawing too', () {
    final c = _ctl();
    c.toggleOrtho();
    c.setPolarStep(22.5);
    expect((c.polarOn, c.orthoOn), (true, false));
    _type(c, 'LINE 0,20');
    _move(c, 100, 20 + 41.5);
    expect(c.pointer.value!.polarAngle, closeTo(0.3927, 1e-4));
    c
      ..setOsnapMode(CadOsnapMode.tangent, true)
      ..toggleTrack()
      ..toggleGrid();
    final next = _ctl()..copyAidsFrom(c);
    expect(next.polarStep, closeTo(22.5, 1e-9));
    expect(next.osnapModes, c.osnapModes);
    expect((next.trackOn, next.gridOn), (false, false));
    next.copyAidsFrom(null);
    expect(next.trackOn, isFalse);
  });

  group('zooming during a command', () {
    test('keeps the command', () {
      final c = _ctl();
      _type(c, "LINE 0,0 'Z");
      expect(c.tool, CadTool.zoomWindow);
      expect(c.command!.name, 'LINE');
      // Points can still be typed.
      _type(c, '10,0');
      c.zoomToRect(const Rect.fromLTWH(100, 100, 200, 150));
      final close = c.scale;
      _type(c, 'P');
      expect(c.scale, lessThan(close));
      expect(c.tool, CadTool.select);
      _type(c, 'zoom 2x');
      final twice = c.scale;
      _type(c, 'ZE');
      expect(c.scale, closeTo(twice / 2, 1e-9));
      _type(c, 'PAN');
      expect(c.tool, CadTool.pan);
      // Escape goes back to the command, and then ends it.
      c.cancel();
      expect((c.tool, c.command?.name), (CadTool.select, 'LINE'));
      c.cancel();
      expect(c.command, isNull);
    });

    test('ZOOM takes its options', () {
      final c = _ctl();
      final all = c.scale;
      _type(c, 'Z W');
      expect(c.tool, CadTool.zoomWindow);
      expect(c.commandInput('0x'), isFalse);
      c.runCommand('Z');
      _type(c, '0.5X Z E');
      // E isn't ERASE here.
      expect(c.command, isNull);
      expect(c.scale, closeTo(all, 1e-9));
      _type(c, 'ZP');
      expect(c.scale, closeTo(all / 2, 1e-9));
      _type(c, 'Z');
      c.commandInput('');
      expect(c.tool, CadTool.select);
      while (c.zoomPrevious()) {}
      expect(c.zoomPrevious(), isFalse);
    });

    test('ZOOM says what it takes', () {
      final c = _ctl();
      while (c.zoomPrevious()) {}
      expect((c.commandName, c.commandPrompt), (null, null));
      _type(c, 'Z');
      expect(c.commandName, 'ZOOM');
      expect(c.commandPrompt, 'Drag a box, or type a scale such as 2x');
      expect(c.commandOptions, ['Extents', 'Object']);
      _type(c, '2x Z');
      expect(c.commandOptions, ['Extents', 'Previous', 'Object']);
      _type(c, 'P');
      expect(c.commandOptions, isEmpty);
      // During a command its options come back afterwards.
      _type(c, "LINE 0,0 10,0 'Z");
      expect(c.commandName, 'ZOOM');
      expect(c.commandOptions, ['Extents']);
      _type(c, 'E');
      expect(c.commandName, 'LINE');
      expect(c.commandOptions, ['Undo']);
    });

    test('DIST says what it takes', () {
      final c = _ctl();
      _type(c, 'DI');
      expect(c.commandName, 'DIST');
      expect(c.commandPrompt, 'Specify first point');
      expect(c.commandOptions, ['Area']);
      c.measureTap(const Offset(100, 100));
      expect(c.commandPrompt, 'Specify second point');
      // A isn't ARC here.
      _type(c, 'A');
      expect(c.command!.name, 'AREA');
    });

    test('to the selection', () {
      final c = _ctl();
      _type(c, 'ZE POINT 5,5');
      c.commandInput('');
      _type(c, 'LINE 20,20 30,24');
      c
        ..commandInput('')
        ..clearSelection();
      final line = c.entities.whereType<CadLine>().last;
      final point = c.entities.whereType<CadPoint>().last;
      expect(c.zoomToSelection(), isFalse);
      final all = c.scale;

      // Selected first.
      c.select([line]);
      _type(c, 'Z O');
      expect(c.tool, CadTool.select);
      expect(c.center, const Offset(25, 22));
      expect(c.scale, closeTo(c.viewportSize.width / 10 * 0.92, 1e-6));
      expect(c.selection, [line]);
      _type(c, 'ZP');
      expect(c.scale, closeTo(all, 1e-9));

      // Asked for.
      c.clearSelection();
      _type(c, 'ZO');
      expect((c.commandName, c.command!.selecting), ('ZOOM', true));
      c.select([line]);
      c.commandInput('');
      expect(c.command, isNull);
      expect(c.center, const Offset(25, 22));

      // A point has no size to fill the view with.
      final near = c.scale;
      c.select([point]);
      _type(c, 'ZO');
      expect(c.center, const Offset(5, 5));
      expect(c.scale, closeTo(near, 1e-9));

      // With nothing selected it can't ask during a command.
      c.clearSelection();
      _type(c, 'LINE 0,0 ZO');
      expect(c.command!.name, 'LINE');
      expect(c.history.last, 'Select objects');
      _type(c, "'Z");
      expect(c.commandInput('O'), isFalse);
    });
  });

  testWidgets('the view draws tracking and offers the snap menu', (t) async {
    final c = CadViewController(_drawing())..clock = (() => _now);
    Offset? menu;
    await t.pumpWidget(
      MaterialApp(
        home: CadView(controller: c, onSnapMenu: (at) => menu = at),
      ),
    );
    await t.pump();
    await t.tap(find.byType(CadView));
    await t.pump(const Duration(seconds: 1));
    _type(c, 'LINE');
    _rest(c, 100, 0);
    for (final (x, y) in [
      (100.2, 30.0),
      (100.2, -30.0),
      (130.0, 0.2),
      (-30.0, 0.2),
    ]) {
      _move(c, x, y);
      expect(c.pointer.value!.tracks, hasLength(1));
      await t.pump();
    }
    _rest(c, 20, 90);
    _move(c, 100, 90);
    await t.pump();
    _type(c, '150,0 tan');
    _move(c, 169.3, 75);
    expect(c.pointer.value!.snapMode, CadOsnapMode.tangent);
    await t.pump();

    await t.sendKeyEvent(LogicalKeyboardKey.f11);
    expect(c.trackOn, isFalse);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.tap(find.byType(CadView), buttons: kSecondaryButton);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(menu, isNotNull);
    expect(c.command, isNotNull);
  });
}
