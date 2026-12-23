import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dartcad/src/sheet_metal_model.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:dartcad/src/sketch_model.dart';
import 'package:dartcad/src/sketch_page.dart';
import 'package:dartcad/src/sketch_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

SketchModel _rectangle([double w = 100, double h = 60]) =>
    SketchModel(Sketch.fromLoops([rectangleLoop(0, 0, w, h)]));

int _side(SketchModel m, int i) => m.sketch.loops().first.curves[i];

SketchConstraint _last(SketchModel m) => m.sketch.constraints.last;

void main() {
  group('model', () {
    test('lines join, close and stay level', () {
      final m = SketchModel(Sketch.empty)..tool = SketchTool.line;
      for (final (x, y) in [
        (0.4, 0.3), // the origin
        (50.0, 0.5), // level
        (50.5, 30.0), // upright
        (20.0, 42.0),
        (0.3, -0.4), // closes
      ]) {
        m.tap(x, y, 1);
      }
      expect(m.pending, isEmpty);
      expect(m.sketch.loops().single.curves, hasLength(4));
      expect(
        [for (final c in m.sketch.constraints) c.rule],
        [SketchRule.horizontal, SketchRule.vertical],
      );
      expect(m.freedom, 4);
      // The same place twice draws nothing.
      m
        ..tap(80, 0, 1)
        ..tap(80, 0, 1);
      expect(m.sketch.curves, hasLength(4));
      expect(m.cancel(), isTrue);
      expect(m.tool, SketchTool.line);
      expect(m.cancel(), isTrue);
      expect(m.tool, SketchTool.select);
      expect(m.cancel(), isFalse);

      m.undo();
      expect(m.sketch.curves, hasLength(3));
      m.redo();
      expect(m.sketch.curves, hasLength(4));
      for (var i = 0; i < 5; i++) {
        m.undo();
      }
      expect(m.sketch.curves, isEmpty);
      expect(m.dirty, isFalse);
    });

    test('rectangles, circles and arcs', () {
      final m = SketchModel(Sketch.empty)..tool = SketchTool.rectangle;
      m
        ..tap(0, 0, 1)
        ..tap(40, 0, 1); // no height
      expect(m.sketch.curves, isEmpty);
      m.tap(100, 60, 1);
      expect(m.freedom, 2);

      m.tool = SketchTool.circle;
      m
        ..tap(50, 30, 1)
        ..tap(50, 40, 1);
      final circle = m.sketch.curves.last as SketchCircle;
      expect(circle.radius, 10);
      // One that touches a side, and one through a corner.
      m
        ..tap(20, 20, 1)
        ..tap(20, 0.4, 1);
      expect(_last(m).rule, SketchRule.tangent);
      m
        ..tap(80, 40, 1)
        ..tap(100, 60, 1);
      expect(_last(m).rule, SketchRule.coincident);

      m.tool = SketchTool.arc;
      for (final (third, sweep) in [
        ((210.0, 3.0), lessThan(math.pi)),
        ((210.0, -30.0), greaterThan(math.pi)),
      ]) {
        m
          ..tap(200, 0, 1)
          ..tap(220, 0, 1)
          ..tap(210, 0, 1); // in line: asks again
        expect(m.pending, hasLength(2));
        m.tap(third.$1, third.$2, 1);
        final arc = m.sketch.curves.last as SketchArc;
        expect(m.sketch.sweepOf(arc.id), sweep);
        final (x, y) = SketchModel.nearestOn(m.sketch, arc, third.$1, third.$2);
        expect(x, closeTo(third.$1, 1e-6));
        expect(y, closeTo(third.$2, 1e-6));
        m.undo();
      }
      m
        ..tap(100, 0, 1)
        ..tap(140, 0, 1)
        ..tap(120, 20, 1);
      final arc = m.sketch.curves.last as SketchArc;
      expect(m.hit(100.5, -8, 9), isNot(arc.id), reason: 'past its end');
      m
        ..tap(100, 60, 1)
        ..tap(140, 60, 1)
        ..tap(120, 20, 1);
      expect(m.sketch.curves, hasLength(9));
    });

    test('constraints go between what is selected', () {
      final m = SketchModel(
        Sketch.fromLoops([
          rectangleLoop(0, 0, 100, 60),
          circleLoop(20, 30, 5),
          circleLoop(50, 32, 6),
          circleLoop(80, 28, 7),
        ]),
      );
      final circles = [
        for (final c in m.sketch.curves.whereType<SketchCircle>()) c,
      ];
      expect(m.canConstrain(SketchRule.equal), isFalse);
      for (final c in circles) {
        m.select(c.id, add: true);
      }
      expect(m.canConstrain(SketchRule.equal), isTrue);
      expect(m.canConstrain(SketchRule.tangent), isFalse);
      m.constrain(SketchRule.equal);
      expect(m.selected, isEmpty);
      expect({for (final c in circles) m.sketch.radiusOf(c.id)}, hasLength(1));
      for (final c in circles) {
        m.select(c.center, add: true);
      }
      expect(m.canConstrain(SketchRule.horizontal), isFalse);
      m
        ..select(null)
        ..select(circles[0].center)
        ..select(circles[1].center, add: true)
        ..constrain(SketchRule.horizontal);
      expect(m.refusal, isNull);
      m
        ..select(circles[0].center)
        ..select(circles[1].center, add: true)
        ..constrain(SketchRule.horizontal);
      expect(m.refusal, SketchRefusal.needless);
      for (final c in circles) {
        m.select(c.id, add: c != circles.first);
      }
      m.constrain(SketchRule.equal);
      expect(m.refusal, SketchRefusal.needless);
      // Each on its own.
      m
        ..select(circles[0].center)
        ..select(circles[1].center, add: true)
        ..select(circles[2].center, add: true)
        ..constrain(SketchRule.fixed)
        ..constrain(SketchRule.symmetric);
      expect(
        m.sketch.constraints.where((c) => c.rule == SketchRule.fixed),
        hasLength(3),
      );
      m
        ..select(circles[0].center)
        ..select(circles[2].center, add: true)
        ..constrain(SketchRule.coincident);
      expect(m.refusal, SketchRefusal.conflict);
    });

    test('dimensions by where they are put', () {
      final m = _rectangle()..tool = SketchTool.dimension;
      final sides = [for (var i = 0; i < 4; i++) _side(m, i)];
      void click(double x, double y) => m.tap(x, y, 1);
      m.tap(300, 300, 1);
      expect(m.measured, isEmpty);
      // A side.
      click(50, 0);
      click(50, -10);
      expect(_last(m).rule, SketchRule.distance);
      expect(_last(m).of, [sides[0]]);
      expect(_last(m).value, 100);
      expect(m.selected, {_last(m).id});
      // Two sides that are parallel, though that is known already.
      click(50, 0);
      click(50, 60);
      click(110, 30);
      expect(_last(m).of, [sides[0], sides[2]]);
      click(100, 30);
      click(120, 30);
      expect(m.refusal, SketchRefusal.needless);
      expect(m.freedom, 0);

      // A slope, three ways.
      final slope = SketchModel(Sketch.empty)..tool = SketchTool.line;
      slope
        ..tap(10, 10, 1)
        ..tap(40, 50, 1)
        ..tool = SketchTool.dimension;
      for (final (x, y, rule, value) in [
        (25.0, 80.0, SketchRule.distanceX, 30.0),
        (80.0, 30.0, SketchRule.distanceY, 40.0),
        (20.0, 40.0, SketchRule.distance, 50.0),
      ]) {
        slope
          ..tap(25, 30, 1)
          ..tap(x, y, 1);
        expect(_last(slope).rule, rule);
        expect(_last(slope).value, closeTo(value, 1e-9));
        slope.undo();
      }
      // An angle, a circle, an arc, and centres.
      slope
        ..tool = SketchTool.line
        ..tap(10, 10, 1)
        ..tap(60, 10, 1)
        ..tool = SketchTool.dimension
        ..tap(25, 30, 1)
        ..tap(40, 10, 1)
        ..tap(40, 20, 1);
      expect(_last(slope).rule, SketchRule.angle);
      expect(_last(slope).value, closeTo(math.atan2(4, 3), 1e-9));

      final round = SketchModel(
        Sketch.fromLoops([circleLoop(0, 0, 5), circleLoop(30, 0, 8)]),
      );
      round
        ..tool = SketchTool.dimension
        ..tap(5, 0, 1)
        ..tap(12, 12, 1);
      expect(_last(round).rule, SketchRule.diameter);
      round
        ..tap(5, 0, 1)
        ..tap(38, 0, 1)
        ..tap(15, 20, 1);
      expect(_last(round).value, 30);
      round
        ..tap(38, 0, 1)
        ..tap(30, 0, 1); // its own centre says nothing: starts again
      expect(round.measured, hasLength(1));
      round.tap(50, 50, 1);
      expect(round.measured, isEmpty);
      round
        ..tool = SketchTool.arc
        ..tap(100, 0, 1)
        ..tap(120, 0, 1)
        ..tap(110, 5, 1)
        ..tool = SketchTool.dimension
        ..tap(110, 5, 1)
        ..tap(110, 20, 1);
      expect(_last(round).rule, SketchRule.radius);
    });

    test('sizes, corners, construction and deleting', () {
      final m = _rectangle();
      m
        ..tool = SketchTool.fillet
        ..tap(50, 30, 1);
      expect(m.sketch.curves, hasLength(4));
      m.tap(100, 60, 1);
      expect(m.sketch.curves, hasLength(5));
      final radius = m.selected.single;
      expect(m.sketch.constraint(radius).value, 5);
      m.setValue(radius, 12);
      expect(m.sketch.constraint(radius).value, 12);
      m.setValue(radius, -1);
      expect(m.error, contains('more than zero'));
      // A free point has no corner.
      m
        ..tool = SketchTool.line
        ..tap(200, 0, 1)
        ..tap(250, 10, 1)
        ..tool = SketchTool.fillet
        ..tap(200, 0, 1);
      expect(m.error, contains('corner'));

      final stray = m.sketch.curves.last.id;
      m
        ..tool = SketchTool.select
        ..toggleConstruction()
        ..deleteSelected()
        ..tap(225, 5, 1)
        ..toggleConstruction();
      expect(m.sketch.curve(stray).construction, isTrue);
      m.toggleConstruction();
      expect(m.sketch.curve(stray).construction, isFalse);
      m.deleteSelected();
      expect(m.sketch.hasCurve(stray), isFalse);
      m.remove(radius);
      expect(m.sketch.hasConstraint(radius), isFalse);
    });

    test('dragging is one step to undo', () {
      final m = SketchModel(
        Sketch.fromLoops([rectangleLoop(0, 0, 100, 60), circleLoop(50, 30, 5)]),
      );
      final corner = (m.sketch.curve(_side(m, 1)) as SketchLine).end;
      expect(m.startDrag(Sketch.origin, 0, 0), isFalse);
      m.drag(5, 5);
      m
        ..startDrag(corner, 100, 60)
        ..drag(110, 65)
        ..drag(120, 70)
        ..endDrag();
      expect(loopArea(m.sketch.loops().first.loop), closeTo(120 * 70, 1e-3));
      m.undo();
      expect(loopArea(m.sketch.loops().first.loop), 6000);
      m
        ..startDrag(_side(m, 1), 100, 30)
        ..drag(90, 40)
        ..endDrag();
      expect(loopArea(m.sketch.loops().first.loop), closeTo(90 * 70, 1));
      final c = m.sketch.curves.last as SketchCircle;
      m
        ..startDrag(c.id, 55, 30)
        ..drag(50, 30)
        ..drag(59, 30)
        ..endDrag();
      expect(m.sketch.radiusOf(c.id), 9);
      m
        ..startDrag(c.id, 59, 30)
        ..endDrag();
      m.undo();
      expect(m.sketch.radiusOf(c.id), 5);
      expect(m.bounds.maxX, closeTo(90, 0.1));
    });

    test('shapes the part, whose flanges follow', () {
      final part = SheetMetalModel.fromSketch(
        _rectangle().sketch,
        CadUnits.millimeters,
      );
      expect(part.dirty, isTrue);
      expect(part.part.thickness, 2);
      part.addFlange(const [], 1);
      final s = SketchModel(part.sketch)
        ..tool = SketchTool.circle
        ..tap(30, 10, 1)
        ..tap(33, 10, 1);
      expect(part.applySketch(s.sketch), isTrue);
      expect(part.part.flangeAt([0]).cutouts, hasLength(1));
      part.updateSelected((f) => f.copyWith(length: 40));
      final frame = part.sketch.point(part.sketch.frame[2]);
      expect(frame.y, closeTo(part.part.outlineAt([0])[2].y, 1e-9));
      part.selected = const [];
      expect(part.applySketch(Sketch.empty), isFalse);
      expect(part.error, contains('no closed outline'));
      expect(
        () => SheetMetalModel.fromSketch(Sketch.empty, CadUnits.inches),
        throwsA(isA<SheetMetalException>()),
      );
    });
  });

  test('dimensions are drawn clear of what they measure', () {
    var s = Sketch.fromLoops([
      rectangleLoop(0, 0, 100, 60),
      circleLoop(30, 30, 10),
    ]);
    final sides = s.loops().first.curves;
    final circle = s.curves.last as SketchCircle;
    Offset to(double x, double y) => Offset(x * 2, -y * 2);
    (double, double) from(Offset p) => (p.dx / 2, -p.dy / 2);
    DimensionShape shape(
      SketchRule rule,
      List<int> of, [
      (double, double)? at,
    ]) {
      final (n, id) = s.constrain(rule, of, label: at)!;
      return DimensionShape.of(n, n.constraint(id), to, from);
    }

    // Without a place of its own, the text is outside the sides.
    for (final i in [0, 1, 2, 3]) {
      final d = shape(SketchRule.distance, [sides[i]]);
      expect(d.arrows, hasLength(2));
      final box = Rect.fromPoints(to(0, 0), to(100, 60));
      expect(box.contains(d.text), isFalse, reason: 'side $i');
    }
    var d = shape(SketchRule.distance, [sides[0]], (50, -20));
    expect(d.text, to(50, -20));
    expect(d.lines.last, (to(0, -20), to(100, -20)));
    d = shape(SketchRule.distance, [sides[0]], (150, -20));
    expect(d.lines.last, (to(0, -20), to(150, -20)));
    d = shape(SketchRule.distance, [sides[0]], (-50, -20));
    expect(d.lines.last, (to(-50, -20), to(100, -20)));
    d = shape(SketchRule.distance, [circle.center, sides[1]], (60, 40));
    expect(d.arrows.first.$1.dx, closeTo(60, 1e-9));
    expect(d.arrows.last.$1.dx, closeTo(200, 1e-9));
    d = shape(SketchRule.distance, [sides[0], sides[2]]);
    expect(d.arrows, hasLength(2));
    final corners = [
      (s.curve(sides[0]) as SketchLine).start,
      (s.curve(sides[1]) as SketchLine).end,
    ];
    d = shape(SketchRule.distanceX, corners, (50, 80));
    expect(d.arrows.first.$1, to(0, 80));
    d = shape(SketchRule.distanceY, corners, (120, 30));
    expect(d.arrows.first.$1, to(120, 0));
    d = shape(SketchRule.radius, [circle.id], (30, 32));
    expect(d.arrows.single.$1, to(30, 40));
    d = shape(SketchRule.radius, [circle.id]);
    expect((d.text - to(30, 30)).distance, greaterThan(20));
    d = shape(SketchRule.diameter, [circle.id], (30, 60));
    expect(d.lines.single, (to(30, 20), to(30, 60)));
    d = shape(SketchRule.angle, [sides[0], sides[1]], (90, 10));
    expect(d.arc!.$1, to(100, 0));
    expect(d.arc!.$4, closeTo(-math.pi / 2, 1e-9));
    expect(shape(SketchRule.angle, [sides[0], sides[1]]).arc, isNotNull);
  });

  group('page', () {
    Future<void> pump(
      WidgetTester t,
      SketchModel m, {
      String? Function(Sketch)? onFinish,
      Size size = const Size(1200, 800),
    }) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      SketchPage(model: m, onFinish: onFinish ?? (_) => null),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    Offset at(WidgetTester t, double x, double y) {
      final view = t.state<SketchViewState>(find.byType(SketchView));
      return t.getTopLeft(find.byType(SketchView)) + view.toScreen(x, y);
    }

    testWidgets('draws a plate and gives it sizes', (t) async {
      final m = SketchModel(Sketch.empty);
      Sketch? done;
      await pump(
        t,
        m,
        onFinish: (s) {
          done = s;
          return null;
        },
      );
      await t.tap(find.byTooltip('Rectangle'));
      await t.pump();
      expect(find.text('Click two opposite corners.'), findsOneWidget);
      await t.tapAt(at(t, 0, 0));
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: at(t, 30, 30));
      await mouse.moveTo(at(t, 60, 40));
      await t.pump();
      await t.tapAt(at(t, 60, 40));
      await t.pump();
      expect(m.sketch.curves, hasLength(4));
      expect(find.text('2 sizes or positions still open'), findsOneWidget);

      await t.tap(find.byTooltip('Dimension'));
      await t.pump();
      await t.tapAt(at(t, 30, 0));
      await mouse.moveTo(at(t, 30, -12));
      await t.pump();
      await t.tapAt(at(t, 30, -12));
      await t.pump();
      await t.pump();
      // The new size waits to be typed over.
      await t.enterText(find.byType(TextField), '80');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(_last(m).value, 80);
      expect(find.text('1 size or position still open'), findsOneWidget);

      await t.tapAt(at(t, 0, 20));
      await t.pump();
      await t.tapAt(at(t, -12, 20));
      await t.pump();
      expect(find.text('Fully defined'), findsOneWidget);
      // The other side as well is one too many.
      await t.tapAt(at(t, 80, 20));
      await t.pump();
      await t.tapAt(at(t, 95, 20));
      await t.pump();
      expect(find.textContaining('already does that'), findsOneWidget);

      await t.tap(find.text('Finish'));
      await t.pumpAndSettle();
      expect(loopArea(done!.loops().single.loop), greaterThan(80 * 39));
      expect(find.byType(SketchPage), findsNothing);
      await mouse.removePointer();
    });

    testWidgets('trims a notch into a side', (t) async {
      final m = _rectangle();
      m.tool = SketchTool.rectangle;
      m
        ..tap(40, 45, 1)
        ..tap(60, 75, 1);
      m.tool = SketchTool.select;
      await pump(t, m);
      await t.tap(find.byTooltip('Trim'));
      await t.pump();
      expect(find.textContaining('to cut away'), findsOneWidget);
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: at(t, 50, 50));
      await mouse.moveTo(at(t, 50, 60));
      await t.pump();
      final view = find.byType(SketchView);
      expect(
        t.renderObject(
          find.descendant(of: view, matching: find.byType(CustomPaint)),
        ),
        paints..something(
          (method, args) =>
              method == #drawPath &&
              (args[1] as Paint).strokeWidth == 4 &&
              (args[1] as Paint).color.toARGB32() ==
                  Theme.of(t.element(view)).colorScheme.error.toARGB32(),
        ),
      );
      // Beside everything it does nothing.
      await t.tapAt(at(t, 20, 30));
      expect(m.dirty, isTrue);
      expect(m.sketch.curves, hasLength(8));
      for (final (x, y) in [(50.0, 60.0), (40.0, 68.0), (60.0, 68.0)]) {
        await t.tapAt(at(t, x, y));
        await t.pump();
      }
      await t.tapAt(at(t, 50, 75));
      await t.pump();
      final loop = m.sketch.loops().single;
      expect(loop.curves, hasLength(8));
      expect(loopArea(loop.loop), closeTo(6000 - 300, 1e-6));
      await mouse.removePointer();
      m.undo();
      expect(m.sketch.curves, hasLength(9));
    });

    testWidgets('selects, constrains, drags and deletes', (t) async {
      final m = SketchModel(Sketch.empty)..tool = SketchTool.line;
      for (final (x, y) in [
        (0.0, 0.0),
        (60.0, 8.0),
        (50.0, 50.0),
        (0.0, 0.0),
      ]) {
        m.tap(x, y, 1);
      }
      m.tool = SketchTool.select;
      await pump(t, m);
      await t.tapAt(at(t, 30, 4), kind: PointerDeviceKind.mouse);
      await t.pump();
      expect(m.selected, hasLength(1));
      await t.tap(find.textContaining('Horizontal'));
      await t.pump();
      expect(m.sketch.constraints, hasLength(1));

      // Its row marks what it is about, and removes it.
      final line = m.sketch.constraints.single.of.single;
      m.select(line);
      await t.pump();
      await t.tap(find.widgetWithText(ListTile, 'Horizontal'));
      await t.pump();
      expect(m.selected, {m.sketch.constraints.single.id});
      await t.tap(find.byTooltip('Delete').first);
      await t.pump();
      expect(m.sketch.constraints, isEmpty);

      final corner = (m.sketch.curve(line) as SketchLine).end;
      final p = m.sketch.point(corner);
      await t.dragFrom(
        at(t, p.x, p.y),
        const Offset(60, 0),
        kind: PointerDeviceKind.mouse,
      );
      await t.pump();
      expect(m.sketch.point(corner).x, greaterThan(p.x));
      // Beside everything, the view moves instead.
      final before = at(t, 0, 0);
      await t.dragFrom(at(t, 0, 40), const Offset(50, 20));
      await t.pump();
      expect(at(t, 0, 0) - before, const Offset(50, 20));

      await t.sendKeyEvent(LogicalKeyboardKey.home);
      await t.pump();
      // Shift adds to the selection.
      final lines = m.sketch.curves.toList();
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (final l in lines.take(2)) {
        final a = m.sketch.point((l as SketchLine).start);
        final b = m.sketch.point(l.end);
        await t.tapAt(
          at(t, (a.x + b.x) / 2, (a.y + b.y) / 2),
          kind: PointerDeviceKind.mouse,
        );
      }
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pump();
      expect(m.selected, hasLength(2));
      await t.tap(find.text('Construction'));
      await t.pump();
      expect(m.sketch.curve(lines[0].id).construction, isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.delete);
      await t.pump();
      expect(m.sketch.curves, hasLength(1));
      await t.sendKeyEvent(LogicalKeyboardKey.keyA);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);

      await t.sendKeyDownEvent(LogicalKeyboardKey.control);
      await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await t.sendKeyUpEvent(LogicalKeyboardKey.control);
      await t.pump();
      expect(m.sketch.curves, hasLength(3));

      // Leaving asks first.
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Cancel'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.byType(SketchPage), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.byType(FilledButton).last);
      await t.pumpAndSettle();
      expect(find.byType(SketchPage), findsNothing);
    });

    testWidgets('says why a sketch can\'t be used, on a phone too', (t) async {
      final m = SketchModel(Sketch.empty);
      await pump(
        t,
        m,
        size: const Size(400, 800),
        onFinish: (_) => 'The outline is open',
      );
      await t.tap(find.text('Finish'));
      await t.pump();
      expect(find.textContaining('The outline is open'), findsOneWidget);
      m.tool = SketchTool.line;
      await t.pump();
      expect(find.textContaining('The outline is open'), findsNothing);
      // A finger adds with each tap, and clears beside everything.
      m
        ..tap(0, 0, 1)
        ..tap(40, 0, 1)
        ..tap(40, 30, 1)
        ..tool = SketchTool.select;
      await t.tap(find.byTooltip('Zoom extents'));
      await t.pump();
      await t.tapAt(at(t, 20, 0));
      await t.tapAt(at(t, 40, 15));
      await t.pump();
      expect(m.selected, hasLength(2));
      await t.tapAt(at(t, 10, 25));
      await t.pump();
      expect(m.selected, isEmpty);
      // Two fingers spread to zoom in.
      final apart = at(t, 40, 0) - at(t, 0, 0);
      final one = await t.startGesture(at(t, 10, 20));
      final two = await t.startGesture(at(t, 30, 20));
      await one.moveBy(const Offset(-60, 0));
      await two.moveBy(const Offset(60, 0));
      await one.moveBy(const Offset(-20, 0));
      await t.pump();
      await one.up();
      await two.up();
      expect((at(t, 40, 0) - at(t, 0, 0)).dx, greaterThan(apart.dx * 1.2));
      // The wheel zooms about the pointer.
      final view = t.state<SketchViewState>(find.byType(SketchView));
      final still = view.toScreen(20, 10);
      final wide = (view.toScreen(1, 0) - view.toScreen(0, 0)).dx;
      final mouse = TestPointer(9, PointerDeviceKind.mouse);
      await t.sendEventToBinding(mouse.hover(at(t, 20, 10)));
      await t.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
      await t.pump();
      expect((view.toScreen(20, 10) - still).distance, lessThan(1e-6));
      expect(
        (view.toScreen(1, 0) - view.toScreen(0, 0)).dx,
        greaterThan(wide * 1.5),
      );
    });

    testWidgets('every kind of curve, constraint and dimension is drawn', (
      t,
    ) async {
      final m = SketchModel(
        Sketch.fromLoops([
          rectangleLoop(0, 0, 120, 70),
          circleLoop(30, 35, 8),
          circleLoop(80, 35, 8),
        ]),
      );
      m
        ..tool = SketchTool.fillet
        ..tap(120, 70, 1);
      final sides = m.sketch.loops().first.curves;
      final [a, b] = m.sketch.curves.whereType<SketchCircle>().toList();
      void size(double x, double y, List<(double, double)> of) {
        m.tool = SketchTool.dimension;
        for (final (x, y) in of) {
          m.tap(x, y, 1);
        }
        m.tap(x, y, 1);
        expect(m.refusal, isNull);
      }

      size(60, -14, [(60, 0)]);
      size(-14, 35, [(0, 35)]);
      size(30, 14, [(22, 35)]);
      m
        ..tool = SketchTool.select
        ..select(a.id)
        ..select(b.id, add: true)
        ..constrain(SketchRule.equal)
        ..select(a.center)
        ..select(b.center, add: true)
        ..constrain(SketchRule.horizontal);
      size(55, 55, [(30, 35), (80, 35)]);
      m
        ..tool = SketchTool.line
        ..tap(0, 0, 1)
        ..tap(60, 25, 1)
        ..cancel()
        ..tool = SketchTool.select
        ..tap(30, 12.5, 1)
        ..toggleConstruction();
      size(40, 8, [(20, 0), (48, 20)]);
      final angle = _last(m);
      m.tool = SketchTool.select;
      m.select(sides[0]);
      final shot = Platform.environment['SHOT'];
      if (shot != null) {
        final fonts =
            '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
            'material_fonts';
        for (final (family, file) in [
          ('Roboto', 'Roboto-Regular.ttf'),
          ('MaterialIcons', 'MaterialIcons-Regular.otf'),
        ]) {
          final bytes = File('$fonts/$file').readAsBytesSync();
          await t.runAsync(
            (FontLoader(
              family,
            )..addFont(Future.value(ByteData.sublistView(bytes)))).load,
          );
        }
      }
      final key = GlobalKey();
      t.view
        ..physicalSize = const Size(1200, 800)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: key,
            child: SketchPage(model: m, onFinish: (_) => null),
          ),
        ),
      );
      await t.pumpAndSettle();
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: at(t, 60, 0));
      for (final (tool, clicks) in [
        (SketchTool.circle, [(100.0, 20.0)]),
        (SketchTool.arc, [(100.0, 20.0), (110.0, 30.0)]),
        (SketchTool.arc, [(100.0, 20.0), (110.0, 20.0)]),
        (SketchTool.line, [(100.0, 20.0)]),
        (SketchTool.dimension, [(60.0, 70.0)]),
      ]) {
        m.tool = tool;
        for (final (x, y) in clicks) {
          m.tap(x, y, 1);
        }
        for (final (x, y) in [(105.0, 20.0), (108.0, 52.0), (120.0, 40.0)]) {
          await mouse.moveTo(at(t, x, y));
          await t.pump();
        }
      }
      await mouse.removePointer();
      m.tool = SketchTool.select;
      // A dimension's text selects it and can be moved.
      await t.tapAt(at(t, 40, 8), kind: PointerDeviceKind.mouse);
      await t.pumpAndSettle();
      expect(m.selected, {angle.id});
      await t.enterText(find.byType(TextField).last, '25');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(
        m.sketch.constraint(angle.id).value,
        closeTo(25 * math.pi / 180, 1e-9),
      );
      await t.dragFrom(
        at(t, 40, 8),
        at(t, 45, 10) - at(t, 40, 8),
        kind: PointerDeviceKind.mouse,
      );
      await t.pump();
      expect(m.sketch.constraint(angle.id).label!.$1, closeTo(45, 0.1));
      await t.tap(find.byTooltip('Delete').last);
      await t.pump();
      expect(m.sketch.hasConstraint(angle.id), isFalse);
      await t.sendKeyDownEvent(LogicalKeyboardKey.control);
      await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await t.sendKeyUpEvent(LogicalKeyboardKey.control);
      m.select(sides[0]);
      await t.tap(find.byTooltip('Zoom extents'));
      await t.pump();
      // Every mark there is.
      for (final rule in SketchRule.values) {
        expect(sketchGlyph(rule), isNotEmpty);
      }
      if (shot != null) {
        await t.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File(shot).writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
    });
  });

  testWidgets('from the sheet metal page', (t) async {
    t.view
      ..physicalSize = const Size(1200, 900)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final part = SheetMetalModel.fromSketch(
      _rectangle().sketch,
      CadUnits.millimeters,
    );
    await t.pumpWidget(
      MaterialApp(
        home: SheetMetalPage(
          model: part,
          name: 'part',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    await t.tap(find.text('Edit sketch').first);
    await t.pumpAndSettle();
    final m = t.widget<SketchPage>(find.byType(SketchPage)).model;
    m
      ..select(_side(m, 0))
      ..deleteSelected();
    await t.tap(find.text('Finish'));
    await t.pump();
    expect(find.textContaining('The outline is open'), findsOneWidget);
    m
      ..undo()
      ..tool = SketchTool.circle
      ..tap(50, 30, 1)
      ..tap(60, 30, 1);
    await t.tap(find.text('Finish'));
    await t.pumpAndSettle();
    expect(part.part.cutouts, hasLength(1));
    expect(find.byType(SketchPage), findsNothing);
  });

  testWidgets('a notch in a flange', (t) async {
    t.view
      ..physicalSize = const Size(1200, 2400)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final part = SheetMetalModel.fromSketch(
      _rectangle().sketch,
      CadUnits.millimeters,
    )..addFlange(const [], 2);
    expect(part.selected, [0]);
    final whole = loopArea(part.part.outlineAt([0]));
    await t.pumpWidget(
      MaterialApp(
        home: SheetMetalPage(
          model: part,
          name: 'part',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    await t.tap(find.text('Edit sketch').first);
    await t.pumpAndSettle();
    final m = t.widget<SketchPage>(find.byType(SketchPage)).model;
    final top = m.sketch.point(m.sketch.frame[2]).y;
    // The flange's outline is there to go on from, over its frame.
    expect(m.sketch.loops(), hasLength(1));
    expect(m.sketch.frameLines, isNot(contains(m.hit(50, top, 1))));
    m
      ..tool = SketchTool.rectangle
      ..tap(40, top - 5, 1)
      ..tap(60, top + 5, 1)
      ..tool = SketchTool.trim;
    for (final (x, y) in [
      (50.0, top),
      (40.0, top + 3),
      (60.0, top + 3),
      (50.0, top + 5),
    ]) {
      m.tap(x, y, 1);
    }
    m.tool = SketchTool.fillet;
    m.tap(100, top, 1);
    await t.tap(find.text('Finish'));
    await t.pumpAndSettle();
    expect(find.byType(SketchPage), findsNothing);
    expect(part.part.flangeAt([0]).outline, isNotNull);
    expect(
      loopArea(part.part.outlineAt([0])),
      inInclusiveRange(whole - 106, whole - 100),
    );
    // Its length can still be typed. The notch's floor isn't dimensioned, so
    // it stays where it is.
    part.updateSelected((f) => f.withLength(f.length + 10));
    expect(part.error, isNull);
    expect(loopArea(part.part.outlineAt([0])), closeTo(whole + 1000 - 300, 6));
  });

  testWidgets('a part folded from its side view', (t) async {
    t.view
      ..physicalSize = const Size(1200, 2400)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final drawn = SketchModel(Sketch.empty)..tool = SketchTool.line;
    for (final (x, y) in [
      (0.0, 40.0),
      (0.0, 0.0),
      (100.0, 0.0),
      (100.0, 30.0),
    ]) {
      drawn.tap(x, y, 1);
    }
    final part = SheetMetalModel.fromSketch(drawn.sketch, CadUnits.millimeters);
    expect(part.dirty, isTrue);
    await t.pumpWidget(
      MaterialApp(
        home: SheetMetalPage(
          model: part,
          name: 'part',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    expect(part.part.flanges, hasLength(2));
    await t.enterText(find.widgetWithText(TextField, '100').first, '250');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(part.part.profile!.width, 250);
    final before = part.part.outline[1].x;
    await t.tap(find.text('Sheet on the other side of the line'));
    await settle(t);
    expect(part.part.profile!.flip, isTrue);
    expect(part.part.outline[1].x, greaterThan(before));

    // What the profile sets can't be typed.
    expect(find.text('The profile sets its length and bend.'), findsNothing);
    await t.tap(find.text('Flange 1'));
    await settle(t);
    expect(find.text('The profile sets its length and bend.'), findsOneWidget);
    expect(find.text('Direction'), findsNothing);
    expect(find.text('Radius'), findsWidgets);

    await t.tap(find.text('Edit profile'));
    await t.pumpAndSettle();
    final m = t.widget<SketchPage>(find.byType(SketchPage)).model;
    final base = part.part.profile!.base;
    m
      ..select(base)
      ..deleteSelected();
    await t.tap(find.text('Finish'));
    await t.pump();
    expect(find.textContaining('more than one piece'), findsOneWidget);
    m.undo();
    expect(m.sketch.curves, hasLength(3));
    m
      ..tool = SketchTool.fillet
      ..tap(0, 0, 1);
    await t.tap(find.text('Finish'));
    await t.pumpAndSettle();
    expect(find.byType(SketchPage), findsNothing);
    final round = part.part.flanges.singleWhere((f) => f.radius != null);
    expect(round.radius, closeTo(5, 1e-9));

    // Deleting a flange takes its line out of the profile.
    part.selected = [part.part.flanges.indexOf(round)];
    await settle(t);
    part.deleteSelected();
    await settle(t);
    expect(part.part.flanges, hasLength(1));
    expect(part.part.profile!.sketch.chain(), hasLength(2));
  });

  testWidgets('an empty sketch says what can start from it', (t) async {
    final m = SketchModel(Sketch.empty)..tool = SketchTool.rectangle;
    await t.pumpWidget(
      MaterialApp(
        home: SketchPage(
          model: m,
          onFinish: (_) => null,
          startHint: 'Draw a plate',
        ),
      ),
    );
    expect(find.text('Draw a plate'), findsOneWidget);
    m
      ..tap(0, 0, 1)
      ..tap(20, 10, 1);
    await t.pump();
    expect(find.text('Draw a plate'), findsNothing);
  });

  test('what is drawn goes to round places', () {
    final m = SketchModel(Sketch.empty)..tool = SketchTool.line;
    var s = m.snap(12.37, -4.44, 3);
    expect((s.x, s.y), (12, -4));
    s = m.snap(12.37, -4.44, 0.7);
    expect((s.x, s.y), (12.4, -4.4));
    s = m.snap(123, 456, 40);
    expect((s.x, s.y), (120, 460));
    m.tool = SketchTool.circle;
    m.tap(0, 0, 3);
    s = m.snap(6.1, 8.2, 3);
    expect(math.sqrt(s.x * s.x + s.y * s.y), closeTo(10, 1e-12));
    s = m.snap(20, 0, 3);
    expect(s.x, 20);
  });

  test('a line that ends at a point is upright if it nearly was', () {
    final m = SketchModel(Sketch.empty)..tool = SketchTool.line;
    m
      ..tap(1, 30, 3)
      ..tap(0, 0.5, 3)
      ..tap(80, 1, 3);
    final s = m.sketch;
    expect(s.constraints.map((c) => c.rule), [
      SketchRule.vertical,
      SketchRule.horizontal,
    ]);
    final first = s.curves.first as SketchLine;
    expect(s.point(first.start).x, closeTo(0, 1e-9));
  });

  test('what has no size of its own moves along with a new one', () {
    final m = SketchModel(Sketch.empty)..tool = SketchTool.line;
    m
      ..tap(0, 30, 3)
      ..tap(0, 0, 3)
      ..tap(80, 0, 3)
      ..tap(80, 40, 3)
      ..tap(100, 40, 3)
      ..tool = SketchTool.dimension
      ..tap(40, 0, 3)
      ..tap(40, -20, 3)
      ..setValue(m.sketch.constraints.last.id, 400);
    final s = m.sketch;
    final lip = s.curves.last as SketchLine;
    expect(s.point(lip.start).x, closeTo(400, 1e-6));
    expect(s.point(lip.end).x, closeTo(420, 1e-6));
    expect(s.point(lip.end).y, closeTo(40, 1e-6));
    expect(s.constraints.where((c) => c.rule.isDimension), hasLength(1));
    expect(m.freedom, 3);
  });

  testWidgets('signs are clicked, and larger sizes stay in view', (t) async {
    final m = SketchModel(Sketch.fromLoops([rectangleLoop(0, 0, 60, 40)]));
    await t.pumpWidget(
      MaterialApp(
        home: SketchPage(model: m, onFinish: (_) => null),
      ),
    );
    final view = t.state<SketchViewState>(find.byType(SketchView));
    final corner = t.getTopLeft(find.byType(SketchView));
    final line = m.sketch.curves.whereType<SketchLine>().first;
    await t.tapAt(
      corner + view.toScreen(30, 0) + const Offset(12, -12),
      kind: PointerDeviceKind.mouse,
    );
    await t.pump(const Duration(milliseconds: 400));
    final sign = m.selected.single;
    expect(m.sketch.constraint(sign).of, [line.id]);
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    expect(m.sketch.hasConstraint(sign), isFalse);
    m.undo();

    m
      ..tool = SketchTool.dimension
      ..tap(60, 20, 1)
      ..tap(70, 20, 1);
    final size = m.sketch.constraints.last.id;
    m.setValue(size, 400);
    await t.pump();
    final box = Offset.zero & t.getSize(find.byType(SketchView));
    expect(box.contains(view.toScreen(0, 400)), isTrue);
    // Not when it was zoomed in on.
    await t.sendEventToBinding(
      PointerScrollEvent(
        position: corner + view.toScreen(0, 0),
        scrollDelta: const Offset(0, -900),
      ),
    );
    await t.pump();
    m.setValue(size, 500);
    await t.pump();
    expect(box.contains(view.toScreen(0, 500)), isFalse);
  });
}
