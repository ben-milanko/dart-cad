import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CadLine _line(String layer, double x0, double y0, double x1, double y1) =>
    CadLine(
      CadEntityProps(layer: layer),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

CadDrawing _drawing() => CadDrawing(
  units: CadUnits.millimeters,
  modelSpace: [
    _line('A', 0, 0, 100, 0),
    _line('A', 100, 0, 100, 50),
    _line('FAR', 1000, 1000, 2000, 1000),
  ],
);

Future<CadViewController> _pump(WidgetTester tester, CadDrawing d) async {
  final c = CadViewController(d);
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: SizedBox(width: 400, height: 300, child: CadView(controller: c)),
      ),
    ),
  );
  return c;
}

/// Screen point of a world point, in global coordinates.
Offset _global(WidgetTester tester, CadViewController c, Offset world) =>
    tester.getTopLeft(find.byType(CadView)) + c.toScreen(world);

void main() {
  testWidgets('zoom extents fits only the visible layers', (tester) async {
    final c = await _pump(tester, _drawing());
    expect(c.center.dx, greaterThan(500)); // both groups
    c.setLayerVisible('FAR', false);
    c.zoomExtents();
    expect(c.center, const Offset(50, 25));
  });

  testWidgets('measuring snaps to vertices and reports the distance', (
    tester,
  ) async {
    final c = await _pump(tester, _drawing());
    c.setLayerVisible('FAR', false);
    c.zoomExtents();
    c.tool = CadTool.measure;
    await tester.pump();

    // Slightly off both corners: snapping pulls them onto the vertices.
    await tester.tapAt(_global(tester, c, const Offset(1, 1)));
    await tester.pump();
    expect(c.measureFrom, Offset.zero);
    await tester.tapAt(_global(tester, c, const Offset(99, 49)));
    await tester.pump();
    final m = c.measurement!;
    expect(m.to, const Offset(100, 50));
    expect(m.distance, closeTo(111.803, 1e-3));
    expect(c.formatLength(m.distance), '111.8 mm');

    // Escape clears the measurement, then leaves the tool.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.measurement, isNull);
    expect(c.tool, CadTool.measure);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.tool, CadTool.select);
  });

  testWidgets('zoom window zooms to the dragged box', (tester) async {
    final c = await _pump(tester, _drawing());
    c.setLayerVisible('FAR', false);
    c.zoomExtents();
    c.tool = CadTool.zoomWindow;
    await tester.pump();
    final from = _global(tester, c, const Offset(0, 50));
    final to = _global(tester, c, const Offset(50, 0));
    final g = await tester.startGesture(from);
    await g.moveTo(Offset.lerp(from, to, 0.5)!);
    await g.moveTo(to);
    await g.up();
    await tester.pump();
    expect(c.center.dx, closeTo(25, 0.5));
    expect(c.center.dy, closeTo(25, 0.5));
    expect(c.tool, CadTool.select);
  });

  testWidgets('keys zoom and fit', (tester) async {
    final c = await _pump(tester, _drawing());
    final s = c.scale;
    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    expect(c.scale, closeTo(s * 1.25, 1e-9));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    expect(c.scale, closeTo(s, 1e-9));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    expect(c.tool, CadTool.measure);
  });

  testWidgets('layer list filters and solos', (tester) async {
    final d = CadDrawing(
      modelSpace: [
        for (var i = 0; i < 12; i++) _line('L$i', i * 1.0, 0, i + 1.0, 1),
      ],
    );
    final c = CadViewController(d);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 300, child: CadLayerList(controller: c)),
        ),
      ),
    );
    expect(find.textContaining('12/12', findRichText: true), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'L1');
    await tester.pump();
    // L1, L10, L11
    expect(find.byType(Checkbox), findsNWidgets(3));
    await tester.longPress(find.text('L10'));
    await tester.pump();
    expect(c.visibleLayerCount, 1);
    expect(c.isLayerVisible('L10'), isTrue);
    expect(find.textContaining('1/12', findRichText: true), findsOneWidget);
  });
}
