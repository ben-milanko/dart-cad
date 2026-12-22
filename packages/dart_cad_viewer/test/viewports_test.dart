// Layouts: the paper's edge, viewport borders and MVIEW.
import 'dart:ui' as ui;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadLine _line(double x0, double y0, double x1, double y1, [String l = '0']) =>
    CadLine(
      CadEntityProps(layer: l),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

const _page = CadPageSetup(
  width: 420,
  height: 297,
  left: 10,
  bottom: 10,
  right: 10,
  top: 10,
);

CadDrawing _drawing({
  CadPageSetup? page = _page,
  List<CadEntity> sheet = const [],
}) => CadDrawing(
  units: CadUnits.millimeters,
  modelSpace: [_line(0, 0, 9000, 0), _line(9000, 0, 9000, 5000)],
  blocks: {
    '*Paper_Space': CadBlock(
      '*Paper_Space',
      entities: [_line(0, 0, 100, 0), ...sheet],
    ),
  },
  layouts: [
    CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1, page: page),
  ],
  initialLayout: 'Sheet',
);

CadViewController _ctl(CadDrawing d) =>
    CadViewController(d)..attachViewport(const Size(400, 300));

List<CadViewport> _viewports(CadViewController c) =>
    c.entities.whereType<CadViewport>().toList();

void main() {
  test('the paper lies where the plot settings put it', () {
    final c = _ctl(_drawing());
    final paper = c.paper!;
    expect(c.paper, same(paper), reason: 'worked out once');
    expect((paper.sheet.minX, paper.sheet.minY), (-10.0, -10.0));
    expect((paper.sheet.maxX, paper.sheet.maxY), (410.0, 287.0));
    expect((paper.printable.minX, paper.printable.maxX), (0.0, 400.0));
    // All of it shows, though only a corner is drawn on.
    expect(c.toScreen(const Offset(410, 287)).dx, lessThan(400));
    expect(c.toScreen(const Offset(410, 287)).dy, greaterThan(0));

    c.space = const CadModelSpace();
    expect(c.layout, isNull);
    expect(c.paper, isNull);
    expect(_ctl(_drawing(page: null)).paper, isNull);
  });

  test('MVIEW shows the model between two corners', () {
    final c = _ctl(_drawing());
    c.runCommand('MV');
    expect(c.command!.prompt, 'Specify first corner');
    expect(c.command!.keywords, ['Fit']);
    c.commandInput('10,10');
    expect(c.command!.keywords, isEmpty);
    expect(c.command!.preview(const Offset(20, 20)), hasLength(1));
    expect(c.command!.readout(const Offset(30, 20)), contains('×'));
    expect(c.commandInput('50'), isFalse, reason: 'not a corner');
    c.commandInput('10,200');
    expect(c.command, isNotNull, reason: 'no width');
    c.commandInput('@190,190');
    expect(c.command, isNull);

    // The first is the sheet itself.
    final [sheet, v] = _viewports(c);
    expect(viewportBounds(sheet).maxX, closeTo(410, 1e-9));
    expect(v.scale, closeTo(1 / 50, 1e-12));
    expect(viewportBounds(v).maxX, 200);
    expect(c.selection, [same(v)]);
    expect(c.session.undoLabel, 'Viewport');

    // A second one needs no more sheets.
    c.runCommand('MVIEW');
    expect(c.commandInput('F'), isTrue);
    expect(_viewports(c), hasLength(3));
    expect(viewportBounds(_viewports(c).last).maxX, closeTo(400, 1e-9));
    c.undo();
    c.undo();
    expect(_viewports(c), isEmpty);
  });

  test('MVIEW without paper, and in model space', () {
    final c = _ctl(_drawing(page: null));
    c.runCommand('MVIEW');
    expect(c.command!.keywords, isEmpty);
    expect(c.command!.keyword('F'), isFalse);
    c.commandInput('0,50');
    c.commandInput('300,250');
    final sheet = viewportBounds(_viewports(c).first);
    expect((sheet.minX, sheet.minY, sheet.maxX, sheet.maxY), (0, 0, 300, 250));

    c.space = const CadModelSpace();
    c.runCommand('MVIEW');
    expect(c.command, isNull);
    expect(c.history.last, contains('Open a layout first'));
    expect(c.drawing.modelSpace, hasLength(2));
  });

  test('a viewport is picked by its border and resized by its corners', () {
    final c = _ctl(_drawing());
    c.runCommand('MV');
    c.commandInput('10,10');
    c.commandInput('210,110');
    final v = _viewports(c).last;
    c.clearSelection();
    expect(c.entityAt(const Offset(110, 60)), isNull, reason: 'inside');
    expect(c.entityAt(const Offset(110, 10)), same(v));
    expect(
      c.entitiesInBox(
        const Offset(220, 50),
        const Offset(200, 40),
        crossing: true,
      ),
      [same(v)],
    );

    c.select([v]);
    expect(c.grips, hasLength(5));
    final corner = c.grips[3].$2;
    expect((corner.x, corner.y), (210.0, 110.0));
    c.osnapOn = false;
    expect(c.beginGripDrag(c.toScreen(const Offset(210, 110))), isTrue);
    c.endGripDrag(c.toScreen(const Offset(310, 210)));
    final big = _viewports(c).last;
    expect(big.width, closeTo(300, 1e-6));
    expect(big.scale, closeTo(v.scale, 1e-12));
    expect(c.selection, [same(big)]);
  });

  test('pasting a viewport into an empty layout keeps it a viewport', () {
    final c = _ctl(_drawing());
    c.runCommand('MV');
    c.commandInput('F');
    final clip = CadClipboard(c.drawing, c.selection);
    final other = _ctl(_drawing());
    other.paste(clip, CadTransforms.move(5, 5));
    expect(_viewports(other), hasLength(2));
    expect(other.selection.single, same(_viewports(other).last));
  });

  testWidgets('paper is drawn on a desk, with the part that prints', (t) async {
    const key = ValueKey('view');
    final c = CadViewController(_drawing(), darkBackground: false);
    addTearDown(c.dispose);
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 400,
            height: 300,
            child: RepaintBoundary(
              key: key,
              child: CadView(controller: c),
            ),
          ),
        ),
      ),
    );
    Future<int Function(Offset)> pixels() async {
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(key));
      final image = (await t.runAsync(() => box.toImage()))!;
      final data = (await t.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      return (world) {
        final p = c.toScreen(world);
        return data.getUint32(
              (p.dy.floor() * image.width + p.dx.floor()) * 4,
            ) >>
            8;
      };
    }

    var at = await pixels();
    expect(at(const Offset(200, 150)), 0xFFFFFF);
    expect(at(const Offset(-15, 150)), 0xDFE2E6);
    expect(at(const Offset(-10, 150)), isNot(anyOf(0xFFFFFF, 0xDFE2E6)));

    // Zoomed far in, only paper and part of its margin are in view.
    c.zoomAt(c.toScreen(const Offset(399, 286)), 200);
    await t.pump();
    at = await pixels();
    expect(at(const Offset(399, 286)), 0xFFFFFF);

    c.space = const CadModelSpace();
    await t.pump();
    at = await pixels();
    expect(at(c.toWorld(const Offset(1, 1))), 0xFFFFFF);
  });
}
