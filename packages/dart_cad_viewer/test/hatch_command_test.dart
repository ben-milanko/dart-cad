import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

CadLine _line(double x0, double y0, double x1, double y1, [String l = '0']) =>
    CadLine(
      CadEntityProps(layer: l),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

List<CadEntity> _triangle({double gap = 0}) => [
  _line(0, 0, 100, 0),
  _line(100, 0, 50, 80),
  _line(50 - gap, 80, 0, 0),
];

void main() {
  Future<CadViewController> pump(WidgetTester t, List<CadEntity> es) async {
    final c = CadViewController(
      CadDrawing(
        layers: {'0': const CadLayer('0'), 'Off': const CadLayer('Off')},
        modelSpace: es,
      ),
      editable: true,
    );
    addTearDown(c.dispose);
    await t.pumpWidget(MaterialApp(home: CadView(controller: c)));
    await t.pump();
    return c;
  }

  void click(CadViewController c, double x, double y) =>
      c.tapAt(c.toScreen(Offset(x, y)));

  CadHatch last(CadViewController c) => c.entities.whereType<CadHatch>().last;

  testWidgets('a click hatches the area around it, and the next another', (
    t,
  ) async {
    final c = await pump(t, [
      ..._triangle(),
      const CadCircle(CadEntityProps(), center: CadVec3(50, 25), radius: 10),
      _line(50, -10, 50, 90, 'Off'),
    ]);
    c.setLayerVisible('Off', false);
    c.runCommand('H');
    expect(c.command!.selecting, isFalse);
    expect(c.command!.prompt, contains('inside'));
    c.commandInput('L');
    // Snaps would move the click to the end of the line.
    c.hover(c.toScreen(const Offset(3, 1)));
    expect(c.pointer.value!.snap, isNull);
    expect(c.pointer.value!.hover, isNull);
    click(c, 3, 1);
    final h = last(c);
    expect(h.patternLines, hasLength(1));
    expect(h.loops, hasLength(2));
    expect(h.boundary, hasLength(4));
    expect(areaOf(h)!.area, closeTo(4000 - 314.159, 1e-2));
    click(c, 50, 25);
    expect(areaOf(last(c))!.area, closeTo(314.159, 1e-2));
    c.enter();
    expect(c.command, isNull);

    // Behind what is around it, so that nothing gets covered.
    expect(c.entities.indexOf(h), 0);
    final hole = c.entities.whereType<CadCircle>().single;
    expect(c.entities.indexOf(last(c)), c.entities.indexOf(hole) - 1);

    // Dragging a corner takes the hatch with it.
    c.select([hole, h]);
    c.replaceEntity(
      hole,
      const CadCircle(CadEntityProps(), center: CadVec3(50, 25), radius: 5),
    );
    expect(c.selection, hasLength(2));
    expect(areaOf(c.selection.last)!.area, closeTo(4000 - 78.54, 1e-2));
    c.clearSelection();
    // Typed points work too, and layers count again once shown.
    c.setLayerVisible('Off', true);
    c.runCommand('H');
    c.commandInput('20,5');
    final third = c.entities.whereType<CadHatch>().elementAt(1);
    expect(third.boundary, contains(same(c.entities.last)));
  });

  testWidgets('says where the gap is', (t) async {
    final c = await pump(t, _triangle(gap: 2));
    c.runCommand('H');
    click(c, 50, 30);
    expect(c.entities, hasLength(3));
    expect(c.command!.result, contains('gap of 2'));
    expect(c.command!.result, contains('49'));
    expect(c.history.last, c.command!.result);
    expect(c.command!.preview(Offset.zero), hasLength(4));
    c.hover(c.toScreen(const Offset(50, 30)));
    await t.pump();
    // Nowhere near closed.
    click(c, -20, 60);
    expect(c.command!.result, contains('No closed area'));
    expect(c.command!.preview(Offset.zero), isEmpty);
    click(c, 50, 30);
    c.commandInput('O');
    expect(c.command!.result, isNull);
    expect(c.command!.selecting, isTrue);
    c.enter();
    expect(c.command, isNull);
  });

  testWidgets('fills the larger area when the gap is in a smaller one', (
    t,
  ) async {
    final c = await pump(t, [
      ..._triangle(gap: 0.5),
      const CadPolyline(
        CadEntityProps(),
        vertices: [
          CadPolylineVertex(-50, -50),
          CadPolylineVertex(150, -50),
          CadPolylineVertex(150, 150),
          CadPolylineVertex(-50, 150),
        ],
        closed: true,
      ),
    ]);
    c.runCommand('H');
    click(c, 50, 30);
    expect(areaOf(last(c))!.area, closeTo(40000, 1));
    expect(c.command!.result, contains('gap of 0.5'));
  });

  testWidgets('fills selected objects', (t) async {
    final c = await pump(t, [
      ..._triangle(),
      const CadCircle(CadEntityProps(), center: CadVec3(50, 25), radius: 10),
    ]);
    c.runCommand('H');
    c.commandInput('O');
    c.selectAll();
    c.enter();
    expect(c.command, isNull);
    expect(c.entities, hasLength(5));
    expect(last(c).loops, hasLength(2));
    expect(last(c).boundary, hasLength(4));
  });

  testWidgets('a hatch still follows after saving and reopening', (t) async {
    final c = await pump(t, [
      ..._triangle(),
      const CadCircle(CadEntityProps(), center: CadVec3(50, 25), radius: 10),
    ]);
    c.runCommand('H');
    click(c, 10, 5);
    c.enter();
    final d = readDxf(encodeDxf(c.drawing));
    final s = CadEditSession(d);
    double area() => areaOf(d.modelSpace.first)!.area;
    expect(area(), closeTo(4000 - 314.159, 1e-2));
    s.change(
      d.modelSpace,
      replace: {
        d.modelSpace.last: const CadCircle(
          CadEntityProps(),
          center: CadVec3(50, 25),
          radius: 5,
        ),
      },
    );
    expect(area(), closeTo(4000 - 78.54, 1e-2));
  });
}
