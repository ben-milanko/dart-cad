// Layouts: the paper's edge, viewport borders and MVIEW.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart' show CadClipGroup;
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
    expect(c.command!.keywords, ['Fit', 'Object', 'Polygonal']);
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

  group('cut to another shape', () {
    const round = CadCircle(
      CadEntityProps(layer: 'Round'),
      center: CadVec3(200, 150),
      radius: 50,
    );
    CadViewport box() => const CadViewport(
      CadEntityProps(layer: 'VP'),
      center: CadVec3(200, 150),
      width: 120,
      height: 120,
      viewCenter: CadVec3(4500, 2500),
      viewHeight: 12000,
    );

    test('MVIEW takes a closed object', () {
      final c = _ctl(_drawing(sheet: [round, _line(300, 0, 300, 50)]));
      c.runCommand('MVIEW');
      expect(c.command!.keywords, ['Fit', 'Object', 'Polygonal']);
      c.commandInput('O');
      expect(c.command!.keywords, ['Fit', 'Polygonal']);
      expect(c.command!.picksObjects, isTrue);
      expect(c.command!.preview(Offset.zero), isEmpty);
      c.commandInput('0,280'); // Nothing there.
      c.commandInput('300,25');
      expect(c.history.last, contains('closed polyline'));
      c.commandInput('250,150');
      expect(c.command, isNull);
      final v = _viewports(c).last;
      expect(v.boundary, same(round));
      expect(v.center.x, closeTo(200, 1e-9));
      expect(v.width, closeTo(100, 1e-9));
      expect(v.props.layer, 'Round');
      expect(c.entities.whereType<CadCircle>(), isEmpty);
      expect(c.selection, [v]);
      c.undo();
      expect(c.entities, contains(same(round)));
      expect(_viewports(c), isEmpty);
    });

    test('MVIEW draws one corner by corner', () {
      final c = _ctl(_drawing());
      c.runCommand('MVIEW');
      c.commandInput('P');
      expect(c.command!.prompt, contains('first point'));
      c.commandInput('100,100');
      c.commandInput('100,100');
      expect(c.command!.keywords, ['Undo']);
      expect(c.command!.preview(const Offset(100, 100)), hasLength(1));
      c.commandInput('200,100');
      c.commandInput('300,100');
      expect(c.command!.keywords, ['Close', 'Undo']);
      c.commandInput('U');
      c.commandInput('150,200');
      expect(c.command!.prompt, contains('next point'));
      final shown = c.command!.preview(const Offset(100, 150)).single;
      expect((shown as CadPolyline).vertices, hasLength(4));
      expect(c.command!.readout(const Offset(100, 150)), isNotNull);
      c.commandInput('C');
      final v = _viewports(c).last;
      expect((v.boundary as CadPolyline).vertices, hasLength(3));
      expect((v.width, v.height), (100.0, 100.0));

      // Enter closes too, but not round nothing.
      final n = c.entities.length;
      for (final third in ['300,100', null]) {
        c.runCommand('MVIEW');
        c.commandInput('P');
        c.commandInput('100,100');
        c.commandInput('200,100');
        if (third != null) c.commandInput(third);
        c.commandInput('');
        expect(c.command, isNull);
        expect(c.entities, hasLength(n));
      }
    });

    test('VPCLIP cuts one, cuts it again and takes the shape away', () {
      final c = _ctl(_drawing(sheet: [box(), box(), round]));
      c.runCommand('VPCLIP');
      expect(c.command!.prompt, 'Select a viewport');
      expect(c.command!.keywords, isEmpty);
      c.commandInput('0,280'); // Not in one.
      expect(c.command!.prompt, 'Select a viewport');
      c.commandInput('150,100'); // Anywhere in it.
      expect(c.command!.prompt, contains('closed object'));
      expect(c.command!.keywords, ['Polygonal']);
      c.commandInput('250,150');
      var v = _viewports(c).last;
      expect(v.width, closeTo(100, 1e-9));
      expect(v.scale, box().scale);
      expect(v.boundary!.props.layer, 'VP');
      expect(c.entities.whereType<CadCircle>(), isEmpty);
      expect(c.selection, [v]);

      // The one selected, or being worked in.
      c.enterViewport(v);
      c.runCommand('VPCLIP');
      expect(c.activeViewport, isNull);
      expect(c.command!.keywords, ['Polygonal', 'Delete']);
      c.commandInput('P');
      expect(c.command!.keywords, ['Object', 'Delete']);
      for (final p in ['160,110', '240,110', '200,190']) {
        c.commandInput(p);
      }
      expect(c.command!.keywords, ['Close', 'Undo']);
      c.commandInput('');
      v = _viewports(c).last;
      expect(v.boundary, isA<CadPolyline>());
      expect(v.width, 80);

      c.runCommand('VPCLIP');
      c.commandInput('D');
      expect(_viewports(c).last.boundary, isNull);
      expect(_viewports(c).last.width, 80);
      c.undo();
      expect(_viewports(c).last.boundary, isA<CadPolyline>());

      c.space = const CadModelSpace();
      c.runCommand('VPCLIP');
      expect(c.command, isNull);
      expect(c.history.last, contains('layout'));
    });

    testWidgets('the model shows and is worked on in the shape only', (
      t,
    ) async {
      // A model that is one solid block of colour.
      final v = cutViewport(box(), round);
      final c = _ctl(
        CadDrawing(
          modelSpace: const [
            CadSolid(
              CadEntityProps(color: CadTrueColor(0xFF0000)),
              corners: [
                CadVec3(-9e4, -9e4),
                CadVec3(9e4, -9e4),
                CadVec3(-9e4, 9e4),
                CadVec3(9e4, 9e4),
              ],
            ),
          ],
          blocks: {
            '*Paper_Space': CadBlock('*Paper_Space', entities: [box(), v]),
          },
          layouts: const [
            CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1),
          ],
          initialLayout: 'Sheet',
        ),
      );
      addTearDown(c.dispose);
      const key = ValueKey('v');
      Future<int> red(Offset at) async {
        await t.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: RepaintBoundary(
              key: key,
              child: CadView(controller: c),
            ),
          ),
        );
        await t.pump();
        final shape = t.renderObject<RenderRepaintBoundary>(find.byKey(key));
        final image = (await t.runAsync(() => shape.toImage()))!;
        final data = (await t.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
        ))!;
        final i = at.dy.round() * image.width + at.dx.round();
        final rgba = data.getUint32(i * 4);
        return (rgba >> 24) - (rgba >> 16 & 255);
      }

      await red(Offset.zero);
      c.zoomExtents();
      final middle = c.toScreen(const Offset(200, 150));
      // In the box round the circle, but not in the circle.
      final corner = c.toScreen(const Offset(242, 192));
      expect(await red(middle), greaterThan(200));
      expect(await red(corner), lessThan(20));
      expect(c.activeViewportShape, isNull);
      expect(c.viewportAt(corner), isNull);
      c.enterViewport(c.viewportAt(middle)!);
      expect(c.activeViewportShape, hasLength(greaterThan(100)));
      expect(c.isInActiveViewport(corner), isFalse);
      expect(await red(middle), greaterThan(200));
      expect(await red(corner), lessThan(20));
      c.zoomAt(middle, 1.5);
      expect(await red(corner), lessThan(20));
    });
  });

  test('MVIEW without paper, and in model space', () {
    final c = _ctl(_drawing(page: null));
    c.runCommand('MVIEW');
    expect(c.command!.keywords, ['Object', 'Polygonal']);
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

  group('working in a viewport', () {
    CadViewport view(
      double x, {
      bool locked = false,
      double twist = 0,
      List<String> frozen = const [],
    }) => CadViewport(
      const CadEntityProps(),
      center: CadVec3(x, 100),
      width: 100,
      height: 100,
      viewCenter: const CadVec3(0, 0),
      viewTarget: const CadVec3(4000, 2000),
      viewHeight: 10000,
      twist: twist,
      locked: locked,
      frozenLayers: frozen,
    );
    CadViewController inside(CadViewport v, [CadViewport? other]) {
      final c = _ctl(
        _drawing(
          sheet: [
            const CadViewport(
              CadEntityProps(),
              center: CadVec3(200, 140),
              width: 420,
              height: 297,
              viewCenter: CadVec3(200, 140),
              viewHeight: 297,
            ),
            v,
            ?other,
          ],
        ),
      );
      c.enterViewport(v);
      return c;
    }

    List<CadEntity> sheet(CadViewController c) =>
        c.drawing.blocks['*Paper_Space']!.entities;

    test('points, new objects and picks are the model\'s', () {
      final c = inside(view(100));
      // The middle of the viewport is the point it looks at.
      final mid = c.activeViewportRect!.center;
      final at = c.toWorld(mid);
      expect(at.dx, closeTo(4000, 1e-6));
      expect(at.dy, closeTo(2000, 1e-6));
      expect((c.toScreen(at) - mid).distance, lessThan(1e-6));
      expect(c.scale, closeTo(c.sheetScale / 100, 1e-12));
      expect(c.unitLabel, 'mm');
      expect(c.paper!.sheet.width, 420);

      c.osnapOn = false;
      c.runCommand('L');
      c.tapAt(mid);
      c.commandInput('@1000,0');
      c.enter();
      final made = c.drawing.modelSpace.last as CadLine;
      expect(made.end.x - made.start.x, closeTo(1000, 1e-6));
      expect(made.start.x, closeTo(4000, 1e-6));
      expect(c.entityAt(const Offset(4500, 2000)), same(made));
      expect(c.entityAt(const Offset(9000, 4000)), isNotNull);
      // Outside its window nothing is picked.
      expect(c.entityAt(const Offset(9000, 2500)), isNotNull);
      expect(c.entityAt(const Offset(9000.0, 7100)), isNull);
      c.undo();
      expect(c.activeViewport, isNotNull);
      expect(c.drawing.modelSpace, hasLength(2));
    });

    test('zooming and panning change the view, as one step', () {
      final v = view(100), c = inside(v);
      final mid = c.activeViewportRect!.center;
      final sheetScale = c.sheetScale, version = c.contentVersion;
      final before = c.toWorld(mid + const Offset(10, 5));
      c.zoomAt(mid + const Offset(10, 5), 2);
      expect(c.activeViewport!.scale, closeTo(0.02, 1e-12));
      expect(
        (c.toWorld(mid + const Offset(10, 5)) - before).distance,
        lessThan(1e-6),
      );
      c.panBy(const Offset(7, 0), at: mid);
      expect(
        (c.toWorld(mid + const Offset(17, 5)) - before).distance,
        lessThan(1e-6),
      );
      expect(c.sheetScale, sheetScale);
      expect(c.contentVersion, version, reason: 'nothing to build again');
      expect(sheet(c)[2], same(c.activeViewport));
      c.undo();
      expect(c.activeViewport, same(v));
      expect(c.session.canUndo, isFalse);
      c.redo();
      expect(c.activeViewport!.scale, closeTo(0.02, 1e-12));

      // Beside it, the sheet moves.
      final now = c.activeViewport;
      c.zoomAt(const Offset(1, 1), 1.5);
      c.panBy(const Offset(5, 5), at: const Offset(1, 1));
      expect(c.sheetScale, closeTo(sheetScale * 1.5, 1e-9));
      expect(c.activeViewport, same(now));
    });

    test('a command goes on through a zoom, and can be taken back', () {
      final c = inside(view(100))..osnapOn = false;
      c.runCommand('L');
      c.commandInput('0,0');
      c.commandInput('100,0');
      c.zoomBy(2);
      c.commandInput('U');
      expect(c.command, isNotNull);
      expect(c.drawing.modelSpace, hasLength(2));
      expect(c.activeViewport!.scale, closeTo(0.02, 1e-12));
    });

    test('a locked view stays, and the sheet moves instead', () {
      final v = view(100, locked: true), c = inside(v);
      final sheetScale = c.sheetScale;
      expect(c.activeViewportLocked, isTrue);
      c.zoomBy(2);
      expect(c.sheetScale, closeTo(sheetScale * 2, 1e-9));
      c.activeViewportScale = 1;
      expect(c.activeViewport, same(v));
      c.zoomExtents();
      expect(c.sheetScale, closeTo(sheetScale, 1e-6));
      c.activeViewportLocked = false;
      c.activeViewportScale = 1 / 200;
      expect(c.activeViewportScale, closeTo(1 / 200, 1e-12));
    });

    test('zoom extents and window fit the viewport', () {
      final c = inside(view(100, twist: 0.4));
      c.zoomExtents();
      final window = c.activeViewportRect!.inflate(1e-6);
      for (final p in const [Offset(0, 0), Offset(9000, 5000)]) {
        expect(window.contains(c.toScreen(p)), isTrue);
      }
      final rect = Rect.fromCenter(
        center: window.center,
        width: 20,
        height: 10,
      );
      final corner = c.toWorld(rect.topLeft);
      c.zoomToRect(rect);
      expect(c.toScreen(corner).dx, closeTo(window.left, 1e-3));
    });

    test('zoom previous brings back what the viewport showed', () {
      final v = view(100), c = inside(v);
      final sheetScale = c.sheetScale;
      c.zoomExtents();
      c.zoomToRect(
        Rect.fromCenter(
          center: c.activeViewportRect!.center,
          width: 20,
          height: 20,
        ),
      );
      final near = c.activeViewport!.scale;
      expect(c.zoomPrevious(), isTrue);
      expect(c.activeViewport!.scale, lessThan(near));
      expect(c.zoomPrevious(), isTrue);
      expect(c.activeViewport!.scale, closeTo(v.scale, 1e-12));
      expect(c.activeViewport!.viewCenter, v.viewCenter);
      expect(c.sheetScale, sheetScale);
      expect(c.zoomPrevious(), isFalse);
      // The sheet doesn't go back through views of the viewport.
      c.zoomExtents();
      c.leaveViewport();
      expect(c.zoomPrevious(), isFalse);
    });

    test('snap tracking reaches as far on the screen as on the sheet', () {
      var now = DateTime(2026);
      final c = inside(view(100))..clock = () => now;
      c.runCommand('L');
      final corner = c.toScreen(Offset.zero);
      c.hover(corner);
      expect(c.pointer.value!.snap, Offset.zero);
      now = now.add(const Duration(seconds: 1));
      c.hover(corner + const Offset(30, -40));
      expect(c.trackPoints, [Offset.zero]);
      // Five pixels off the line is near enough, twelve is not.
      c.hover(corner + const Offset(5, -60));
      expect(c.pointer.value!.tracks, hasLength(1));
      expect(c.pointer.value!.point.dx, 0);
      c.hover(corner + const Offset(12, -60));
      expect(c.pointer.value!.tracks, isEmpty);
      c.leaveViewport();
      expect(c.trackPoints, isEmpty);
    });

    test('a window in a turned view selects what it is drawn round', () {
      final c = inside(view(100, twist: math.pi / 4));
      final across = c.drawing.modelSpace.first, up = c.drawing.modelSpace.last;
      Rect round(CadEntity e) {
        final l = e as CadLine;
        return Rect.fromPoints(
          c.toScreen(Offset(l.start.x, l.start.y)),
          c.toScreen(Offset(l.end.x, l.end.y)),
        ).inflate(2);
      }

      c.selectBox(round(up).topLeft, round(up).bottomRight);
      expect(c.selection, [same(up)]);
      c.clearSelection();
      c.selectBox(round(across).topLeft, round(across).bottomRight);
      expect(c.selection, [same(across)]);
      c.clearSelection();
      final r = round(across);
      c.selectBox(r.center + const Offset(3, 3), r.center - const Offset(3, 3));
      expect(c.selection, [same(across)], reason: 'crossing');
    });

    test('layers can be frozen in it alone', () {
      final v = view(100), c = inside(v, view(250));
      c.setFrozenInViewport('0', true);
      expect(c.isFrozenInViewport('0'), isTrue);
      expect(c.displayList.primitives, isEmpty);
      expect(c.sheetList.primitives, isNotEmpty);
      c.addEntities([_line(0, 0, 1, 1)]);
      expect(c.displayList.primitives, isEmpty);
      c.setFrozenInViewport('0', false);
      expect(c.displayList.primitives, hasLength(3));
      expect(c.isLayerFrozen('0'), isFalse);
      c.leaveViewport();
      expect(c.isFrozenInViewport('0'), isFalse);
    });

    test('layers can have a color in it alone', () {
      final v = view(100), c = inside(v, view(250));
      List<int> colors() => [for (final p in c.displayList.primitives) p.color];
      final plain = colors();
      c.setLookInViewport('0', const CadLayerLook(color: CadIndexColor(1)));
      expect(colors(), everyElement(const CadIndexColor(1).rgb));
      expect(c.lookInViewport('0')!.color, const CadIndexColor(1));
      final other = c.sheetList.primitives.whereType<CadClipGroup>().single;
      expect(other.children.first.color, plain.first);
      c.undo();
      expect(colors(), plain);
      expect(c.lookInViewport('0'), isNull);
    });

    test('renaming a layer it freezes keeps it', () {
      final v = view(100, frozen: ['Walls']);
      final c = inside(v);
      c.addLayer('Walls');
      c.renameLayer('Walls', 'Masonry');
      expect(c.activeViewport!.frozenLayers, ['Masonry']);
      expect(sheet(c).any((e) => identical(e, c.activeViewport)), isTrue);
    });

    test('a block opened from it closes back into it', () {
      final v = view(100);
      final c = inside(v);
      c.drawing.blocks['Door'] = CadBlock(
        'Door',
        entities: [
          const CadLine(
            CadEntityProps(),
            start: CadVec3.zero,
            end: CadVec3(900, 0),
          ),
        ],
      );
      final (center, scale) = (c.center, c.scale);
      expect(c.editBlock('Door'), isTrue);
      expect(c.activeViewport, isNull);
      expect(c.entities, hasLength(1));
      c.closeBlock();
      expect(c.layout, isNotNull);
      expect(c.activeViewport, same(v));
      expect((c.center, c.scale), (center, scale));

      // Gone meanwhile, it leaves the sheet.
      c.editBlock('Door');
      sheet(c).remove(v);
      c.closeBlock();
      expect(c.layout, isNotNull);
      expect(c.activeViewport, isNull);
    });

    test('clicks and commands go in, across and out', () {
      final a = view(60), b = view(250);
      final c = inside(a, b);
      final other = c.toScreen(c.toWorld(c.activeViewportRect!.center));
      c.tapAt(const Offset(2, 2));
      expect(c.activeViewport, same(a));
      c.leaveViewport();
      final atB = c.toScreen(const Offset(250, 100));
      c.enterViewport(a);
      c.tapAt(atB);
      expect(c.activeViewport, same(b));
      expect(c.isInActiveViewport(other), isFalse);
      c.cancel();
      expect(c.activeViewport, isNull);

      c.runCommand('MS');
      expect(c.activeViewport, same(b));
      c.runCommand('PS');
      expect(c.activeViewport, isNull);
      c.runCommand('MSPACE');
      c.space = c.space;
      expect(c.activeViewport, isNull, reason: 'its tab again');
      c.runCommand('MSPACE');
      c.runCommand('MVIEW');
      expect(c.activeViewport, isNull, reason: 'viewports go on the sheet');
      c.cancel();
      c.space = const CadModelSpace();
      c.runCommand('MSPACE');
      expect(c.history.last, contains('no viewport'));
    });

    test('it is left when undo takes the viewport away', () {
      final c = _ctl(_drawing());
      c.runCommand('MV');
      c.commandInput('F');
      c.runCommand('MS');
      expect(c.activeViewport, isNotNull);
      c.undo();
      expect(c.activeViewport, isNull);
      expect(c.entities, hasLength(1));
      expect(c.sheetList, same(c.displayList));
    });

    testWidgets('it is drawn in its window, the sheet round it', (t) async {
      final v = view(100, twist: 0.2), c = inside(v, view(250));
      // Heavy lines, which must stay as heavy while they are edited.
      c.addEntities([
        const CadLine(
          CadEntityProps(layer: '0', lineweight: 200),
          start: CadVec3(1000, 1000),
          end: CadVec3(7000, 3000),
        ),
      ]);
      addTearDown(c.dispose);
      const key = ValueKey('v');
      Future<List<int>> shot() async {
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
        await t.pump();
        final box = t.renderObject<RenderRepaintBoundary>(find.byKey(key));
        final image = (await t.runAsync(() => box.toImage()))!;
        final data = (await t.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
        ))!;
        return [for (var i = 0; i < 120000; i++) data.getUint32(i * 4) >> 8];
      }

      final at = c.activeViewportRect!.deflate(4);
      final edited = await shot();
      c.leaveViewport();
      final whole = await shot();
      // The same picture either way, but for the heavy border.
      var ink = 0, different = 0;
      for (var y = 0; y < 300; y++) {
        for (var x = 0; x < 400; x++) {
          final i = y * 400 + x;
          if (!at.contains(Offset(x + 0.5, y + 0.5))) continue;
          if (whole[i] != whole[(at.top.ceil()) * 400 + at.left.ceil()]) ink++;
          if (((whole[i] & 255) - (edited[i] & 255)).abs() > 60) different++;
        }
      }
      expect(ink, greaterThan(50));
      expect(different, lessThan(ink ~/ 10));
    });
  });

  group('working in a view from the side', () {
    CadViewport turned({bool locked = false}) => CadViewport(
      const CadEntityProps(),
      center: const CadVec3(200, 140),
      width: 300,
      height: 200,
      viewCenter: const CadVec3(0, 0),
      viewTarget: const CadVec3(4500, 2500),
      viewHeight: 10000,
      viewDirection: const CadVec3(1, -1, 1),
      locked: locked,
    );

    /// The 3D view makes its pictures beside the test's own time.
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 4; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> shot(WidgetTester t, String name) async {
      final dir = Platform.environment['SHOTS'];
      if (dir == null) return;
      if (name != 'before' && name != 'entered') await settle(t);
      final box = t.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('shot')),
      );
      await t.runAsync(() async {
        final image = await box.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    Future<CadViewController> show(
      WidgetTester t, {
      bool locked = false,
    }) async {
      final c = CadViewController(
        _drawing(
          sheet: [
            // The sheet itself.
            const CadViewport(
              CadEntityProps(),
              center: CadVec3(200, 140),
              width: 400,
              height: 280,
              viewCenter: CadVec3.zero,
              viewHeight: 280,
            ),
            turned(locked: locked),
          ],
        ),
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 600,
              height: 450,
              child: RepaintBoundary(
                key: const Key('shot'),
                child: CadOrbitArea(
                  drawing: c,
                  turn: () => null,
                  onTurned: () {},
                  child: CadView(controller: c),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      c.zoomExtents();
      await t.pump();
      await shot(t, 'before');
      c.enterViewport(_viewports(c).last);
      await t.pump();
      await shot(t, 'entered');
      await settle(t);
      return c;
    }

    /// Where the sheet has a point of the model, on the screen.
    Offset on(CadViewController c, CadVec3 p) {
      final s = c.activeViewport!.toSheet(p);
      final size = c.viewportSize;
      return Offset(
        (s.x - c.sheetCenter.dx) * c.sheetScale + size.width / 2,
        -(s.y - c.sheetCenter.dy) * c.sheetScale + size.height / 2,
      );
    }

    void expectNear(Offset a, Offset b) =>
        expect((a - b).distance, lessThan(0.01), reason: '$a, $b');

    const corner = CadVec3(9000, 5000);

    testWidgets('it shows where the sheet has it', (t) async {
      final c = await show(t);
      expect(c.isViewportTilted, isTrue);
      expect(c.lens, isNotNull);
      expect(c.viewportPictured, isTrue);
      expectNear(c.lens!.project(corner), on(c, corner));
      await shot(t, 'inside');

      final sheet = (c.sheetCenter, c.sheetScale);
      final was = c.activeViewport!;
      final list = c.displayList;
      c.panBy(const Offset(20, -10));
      await t.pump();
      expectNear(c.lens!.project(corner), on(c, corner));
      expect(c.activeViewport!.viewCenter, isNot(was.viewCenter));
      final at = on(c, corner);
      c.zoomAt(at, 2);
      await t.pump();
      expect(c.activeViewport!.scale, closeTo(was.scale * 2, 1e-9));
      expectNear(on(c, corner), at);
      expectNear(c.lens!.project(corner), at);
      expect((c.sheetCenter, c.sheetScale), sheet);
      expect(c.displayList, same(list), reason: 'nothing to build again');

      c.zoomExtents();
      await t.pump();
      expectNear(c.lens!.project(corner), on(c, corner));
      expect(c.isInActiveViewport(on(c, corner)), isTrue);
      expect(c.isInActiveViewport(on(c, CadVec3.zero)), isTrue);

      final all = c.activeViewport!;
      expect(c.zoomToObjects([c.drawing.modelSpace.last]), isTrue);
      await t.pump();
      expect(c.activeViewport!.scale, greaterThan(all.scale));
      expectNear(
        on(c, const CadVec3(9000, 2500)),
        c.activeViewportRect!.center,
      );
      expect(c.zoomPrevious(), isTrue);
      expect(c.activeViewport!.scale, closeTo(all.scale, 1e-9));
      expect((c.sheetCenter, c.sheetScale), sheet);

      c.leaveViewport();
      await t.pump();
      await t.pump();
      expect(c.lens, isNull);
      expect(c.viewportPictured, isFalse);
      await shot(t, 'left');
    });

    testWidgets('it is drawn in and picked from', (t) async {
      final c = await show(t);
      final view = t.getTopLeft(find.byType(CadView));
      await t.tapAt(view + on(c, const CadVec3(4500, 0)));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.selection.single, isA<CadLine>());
      await shot(t, 'selected');
      c.clearSelection();
      c.runCommand('LINE');
      c.commandInput('0,0');
      c.commandInput('9000,5000');
      c.commandInput('');
      await t.pump();
      expect(c.drawing.modelSpace, hasLength(3));
      expectNear(c.lens!.project(corner), on(c, corner));
      // Beside the viewport there is nothing.
      expect(c.lens!.pick(Offset.zero), isNull);
    });

    testWidgets('Shift and the middle button turn it', (t) async {
      final c = await show(t);
      final view = t.getTopLeft(find.byType(CadView));
      final was = c.activeViewport!;
      final at = on(c, const CadVec3(4500, 0));
      Future<void> drag(Offset by) async {
        await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        final g = await t.startGesture(
          view + at,
          kind: PointerDeviceKind.mouse,
          buttons: kMiddleMouseButton,
        );
        await g.moveBy(by / 2);
        await t.pump();
        await g.moveBy(by / 2);
        await t.pump();
        await g.up();
        await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await t.pump();
        await t.pump();
      }

      await drag(const Offset(40, 20));
      final now = c.activeViewport!;
      expect(now.viewDirection, isNot(was.viewDirection));
      expect(now.scale, closeTo(was.scale, 1e-9));
      expectNear(c.lens!.project(corner), on(c, corner));
      await shot(t, 'turned');
      // Seen from the top again, it is the plan that shows.
      c.changeViewport(now, turnViewport(now, CadVec3.unitZ));
      await t.pump();
      await t.pump();
      expect(c.lens, isNull);
      expect(c.isViewportTilted, isFalse);
      // And that turns too.
      await drag(const Offset(60, -60));
      expect(c.isViewportTilted, isTrue);
      expect(c.lens, isNotNull);
      expectNear(c.lens!.project(corner), on(c, corner));
      c.undo();
      await t.pump();
      await t.pump();
      expect(c.isViewportTilted, isFalse);
    });

    testWidgets('locked, the sheet moves and it does not turn', (t) async {
      final c = await show(t, locked: true);
      final was = c.activeViewport!;
      final sheet = c.sheetScale;
      c.zoomAt(const Offset(300, 200), 2);
      await t.pump();
      expect(c.sheetScale, closeTo(sheet * 2, 1e-9));
      expect(c.activeViewport, same(was));
      expectNear(c.lens!.project(corner), on(c, corner));
      c.lens!.turnBy(const Offset(30, 0), const Offset(300, 200));
      await t.pump();
      expect(c.activeViewport, same(was));
    });
  });

  group('layouts', () {
    List<String> names(CadViewController c) => [
      for (final l in c.drawing.layouts) l.name,
    ];

    test('a new one shows the model, and undo goes back to it', () {
      final c = _ctl(_drawing())..space = const CadModelSpace();
      c.newLayout();
      expect(c.layout!.name, 'Layout1');
      expect(c.spaces.last, c.space);
      expect(_viewports(c), hasLength(2));
      expect(c.displayList.primitives, isNotEmpty);
      expect(c.paper!.sheet.width, 420);
      expect(c.session.undoLabel, 'New layout');
      // All of the sheet is in view.
      c.attachViewport(const Size(400, 300));
      expect(c.toScreen(const Offset(410, 287)).dx, lessThan(400));
      c.runCommand('MS');
      c.undo();
      expect(c.space, const CadModelSpace());
      expect(c.activeViewport, isNull);
      expect(names(c), ['Sheet']);
      c.redo();
      expect(names(c), ['Sheet', 'Layout1']);
      expect(c.space, const CadModelSpace());
    });

    test('a copy is its own', () {
      final c = _ctl(_drawing());
      c.copyOfLayout(c.layout!);
      expect(c.layout!.name, 'Sheet (2)');
      c.select(c.entities);
      c.eraseSelection();
      expect(c.entities, isEmpty);
      expect(c.spaces, hasLength(3), reason: 'the one shown stays');
      expect(c.drawing.blocks['*Paper_Space']!.entities, hasLength(1));
      c.space = const CadModelSpace();
      expect(c.spaces, hasLength(2));
    });

    test('renaming and paper keep it open', () {
      final c = _ctl(_drawing());
      expect(c.renameLayout(c.layout!, 'model'), isFalse);
      expect(c.renameLayout(c.layout!, 'Sheet'), isTrue);
      expect(c.session.canUndo, isFalse);
      expect(c.renameLayout(c.layout!, ' Ground '), isTrue);
      expect((c.layout!.name, c.space.toString()), ('Ground', 'Ground'));
      c.setPaper(c.layout!, 210, 297);
      expect(c.paper!.sheet.width, 210);
      expect(c.paper!.printable.minX, 0);
      // The view lays out again, and shows all of the new sheet.
      c.attachViewport(c.viewportSize);
      final sheet = c.paper!.sheet;
      final top = c.toScreen(Offset(sheet.minX, sheet.maxY));
      final bottom = c.toScreen(Offset(sheet.maxX, sheet.minY));
      expect(top.dy, greaterThan(0));
      expect(bottom.dy, lessThan(c.viewportSize.height));
      expect((top.dx + bottom.dx) / 2, closeTo(c.viewportSize.width / 2, 1));
      c
        ..undo()
        ..undo();
      expect((c.layout!.name, c.paper!.sheet.width), ('Sheet', 420));

      // Paper gives a sheet that had no scale one.
      final d = CadDrawing(
        blocks: {
          'S': CadBlock('S', entities: [_line(0, 0, 9, 9)]),
        },
        layouts: [const CadLayout('S', block: 'S')],
        initialLayout: 'S',
      );
      final bare = _ctl(d)..setPaper(d.layouts.single, 420, 297);
      expect(bare.paper!.sheet.minX, -10);
    });

    test('closing a block goes back to the layout as it is now', () {
      final c = _ctl(_drawing());
      final sheet = c.layout!;
      c.addEntities([_line(0, 0, 10, 0)], select: true);
      c.makeBlock('Door', CadVec3.zero);
      expect(c.editBlock('Door'), isTrue);
      c.renameLayout(sheet, 'Ground');
      expect(c.space, const CadBlockSpace('Door'));
      c.closeBlock();
      expect(c.layout, same(c.drawing.layouts.single));
      expect(c.layout!.name, 'Ground');

      c.editBlock('Door');
      c.deleteLayout(c.drawing.layouts.single);
      c.closeBlock();
      expect(c.space, const CadModelSpace());
    });

    test('deleting the one shown goes to the model', () {
      final c = _ctl(_drawing());
      c.select(c.entities);
      c.deleteLayout(c.layout!);
      expect(c.space, const CadModelSpace());
      expect(c.selection, isEmpty);
      expect(c.entities, hasLength(2));
      expect(names(c), isEmpty);
      c.undo();
      expect(names(c), ['Sheet']);
      expect(c.spaces, hasLength(2));
    });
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
    expect(at(const Offset(-15, 150)), 0xC3C7CD);
    expect(at(const Offset(-10, 150)), isNot(anyOf(0xFFFFFF, 0xC3C7CD)));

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

  test('dimensions over views from the side give the size of the model', () {
    CadViewport from(double x, CadVec3 direction) => CadViewport(
      const CadEntityProps(),
      center: CadVec3(x, 100),
      width: 90,
      height: 100,
      viewCenter: CadVec3.zero,
      viewHeight: 1000,
      viewDirection: direction,
    );
    final sheet = from(200, CadVec3.unitZ);
    final front = from(100, const CadVec3(0, -1, 0));
    final corner = from(200, const CadVec3(1, -1, 1));
    const edge = CadLine(
      CadEntityProps(),
      start: CadVec3(0, 0, -300),
      end: CadVec3(0, 0, 300),
    );
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [
          edge,
          const CadLine(
            CadEntityProps(),
            start: CadVec3(0, 0, 300),
            end: CadVec3(300, 0, 300),
          ),
        ],
        blocks: {
          '*Paper_Space': CadBlock(
            '*Paper_Space',
            entities: [sheet, front, corner],
          ),
        },
        layouts: const [
          CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1, page: _page),
        ],
        initialLayout: 'Sheet',
      ),
    )..osnapOn = false;
    c.polarOn = false;
    String shown() => (c.entities.last as CadDimension).picture
        .whereType<CadMText>()
        .single
        .text;
    void draw(String command, CadVec3 a, CadVec3 b) {
      String at(CadVec3 p) => '${p.x},${p.y}';
      for (final t in [command, at(a), at(b), '${b.x + 8},${b.y - 9}']) {
        c.commandInput(t);
      }
    }

    draw('DLI', front.toSheet(edge.start), front.toSheet(edge.end));
    expect(shown(), '600');
    draw('DAL', corner.toSheet(edge.start), corner.toSheet(edge.end));
    expect(shown(), '600');
    draw('DLI', corner.toSheet(edge.start), corner.toSheet(edge.end));
    expect(shown(), '600');
    expect((c.entities.last as CadDimension).links.nonNulls, hasLength(2));
    // The next one goes along the other edge.
    c.commandInput('DCO');
    final to = corner.toSheet(const CadVec3(300, 0, 300));
    c.commandInput('${to.x},${to.y}');
    c.commandInput('');
    expect(shown(), '300');
    // Beside the model nobody knows what it is.
    draw(
      'DAL',
      corner.toSheet(edge.start) + const CadVec3(-20, 0),
      corner.toSheet(edge.end),
    );
    expect(c.history.last, contains('true size'));
  });

  test('a dimension snaps to a part in a shaded isometric view', () {
    const p = CadEntityProps();
    final corners = [
      for (var i = 0; i < 8; i++)
        CadVec3((i & 1) * 40, (i & 2) * 20, (i & 4) * 10),
    ];
    final box = CadBlock(
      'BOX',
      entities: [
        for (var i = 0; i < 8; i++)
          for (final bit in [1, 2, 4])
            if (i & bit == 0)
              CadLine(p, start: corners[i], end: corners[i | bit]),
      ],
      readSurfaces: () => [
        CadSurface(
          p,
          points: corners,
          faces: const [
            [0, 1, 3, 2],
            [4, 5, 7, 6],
            [0, 1, 5, 4],
            [2, 3, 7, 6],
            [0, 2, 6, 4],
            [1, 3, 7, 5],
          ],
        ),
      ],
    );
    final view = CadViewport(
      p,
      center: const CadVec3(100, 100),
      width: 90,
      height: 90,
      viewCenter: CadVec3.zero,
      viewHeight: 180,
      viewDirection: const CadVec3(1, -1, 1),
      style: CadViewStyle.shaded,
    );
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: const [CadInsert(p, block: 'BOX', position: CadVec3.zero)],
        blocks: {
          'BOX': box,
          '*Paper_Space': CadBlock('*Paper_Space', entities: [view, view]),
        },
        layouts: const [
          CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1, page: _page),
        ],
        initialLayout: 'Sheet',
      ),
    );
    Offset near(CadVec3 q) {
      final s = view.toSheet(q);
      return c.toScreen(Offset(s.x, s.y)) + const Offset(2, 1);
    }

    c.runCommand('DIMALIGNED');
    final from = c.pointFor(near(corners[4]));
    c.commandInput('${from.dx},${from.dy}');
    final to = c.pointFor(near(corners[6]));
    c.commandInput('${to.dx},${to.dy}');
    c.commandInput('150,140');
    final d = c.entities.last as CadDimension;
    final top = view.toSheet(corners[4]);
    expect((d.points[0] - top).length, lessThan(1e-6));
    expect(d.picture.whereType<CadMText>().single.text, '40');
  });

  group('VPORTS', () {
    CadViewController box() {
      final c = _ctl(_drawing());
      c.drawing.modelSpace
        ..clear()
        ..addAll([
          _line(0, 0, 100, 0),
          _line(100, 0, 100, 60),
          const CadLine(
            CadEntityProps(),
            start: CadVec3.zero,
            end: CadVec3(0, 0, 30),
          ),
        ]);
      return c;
    }

    test('puts the front, top and side in line, at one scale', () {
      final c = box();
      c.runCommand('VPORTS');
      type(c, ['Fit']);
      expect(c.command, isNull);
      expect(c.viewports.map(CadStandardView.of), [
        CadStandardView.front,
        CadStandardView.top,
        CadStandardView.right,
        CadStandardView.southEast,
      ]);
      final [front, top, right, corner] = c.viewports;
      expect({front.scale, top.scale, right.scale}, hasLength(1));
      expect(corner.scale, lessThanOrEqualTo(front.scale));
      // A point of the model is straight above and beside itself.
      const p = CadVec3(100, 60, 30);
      expect(top.toSheet(p).x, closeTo(front.toSheet(p).x, 1e-9));
      expect(right.toSheet(p).y, closeTo(front.toSheet(p).y, 1e-9));
      expect(top.center.y, greaterThan(front.center.y));
      expect(c.selection, hasLength(4));
      c.undo();
      expect(c.viewports, isEmpty);
    });

    test('in first angle, between two corners', () {
      final c = box();
      c.runCommand('VPORTS');
      expect(c.command!.prompt, contains('Third'));
      type(c, ['FA', '0,0']);
      expect(c.command!.preview(const Offset(9, 9)), hasLength(1));
      type(c, ['200,160']);
      final [front, top, left, _] = c.viewports;
      expect(CadStandardView.of(left), CadStandardView.left);
      expect(top.center.y, lessThan(front.center.y));
      expect(left.center.x, greaterThan(front.center.x));
      // It is remembered, until changed back.
      c.runCommand('VPORTS');
      type(c, ['Third', '0,0', '1,1']);
      expect(c.history.last, contains('no room'));
      c.space = const CadModelSpace();
      c.runCommand('VPORTS');
      expect(c.command, isNull);
    });
  });

  group('lining up and matching', () {
    CadViewController pair() {
      final c = _ctl(_drawing());
      for (final at in ['0,0', '120,20', '0,120']) {
        c.runCommand('MVIEW');
        final [x, y] = at.split(',').map(double.parse).toList();
        type(c, [at, '${x + 100},${y + 80}']);
      }
      c.clearSelection();
      return c;
    }

    String mid(CadViewport v) => '${v.center.x},${v.center.y}';

    test('VPALIGN puts the model in line at one scale', () {
      final c = pair();
      final [a, b, over] = c.viewports;
      c.changeViewport(a, scaleViewport(a, a.scale / 2));
      final to = c.viewports.first;
      c.runCommand('VPALIGN');
      type(c, ['500,500', mid(a), mid(a), mid(b), mid(over), '']);
      expect(c.command, isNull);
      final [_, beside, above] = c.viewports;
      const p = CadVec3(12, 34);
      expect(beside.scale, closeTo(to.scale, 1e-12));
      expect(beside.toSheet(p).y, closeTo(to.toSheet(p).y, 1e-9));
      expect(above.toSheet(p).x, closeTo(to.toSheet(p).x, 1e-9));

      c.changeViewport(beside, c.viewportFrom(beside, .southWest));
      c.changeViewport(above, copyViewport(above, locked: true));
      final before = c.viewports;
      c.runCommand('VPALIGN');
      type(c, [mid(a), mid(b)]);
      expect(c.history.last, contains('no direction'));
      type(c, [mid(over)]);
      expect(c.history.last, contains('locked'));
      c.cancel();
      expect(c.viewports, before);
      c.space = const CadModelSpace();
      c.runCommand('VPALIGN');
      expect(c.command, isNull);
    });

    test('VPLAYER changes layers in one viewport', () {
      final c = pair();
      c.addLayer('Walls');
      c.addLayer('Water');
      c.runCommand('VPLAYER');
      type(c, [mid(c.viewports.first)]);
      CadViewport v() => c.viewports.first;
      type(c, ['nothing']);
      expect(c.history.last, contains('nothing'));
      type(c, ['wa*, 0', 'F']);
      expect(v().frozenLayers, unorderedEquals(['0', 'Walls', 'Water']));
      type(c, ['WATER', 'T', 'Water', 'C', 'dull']);
      expect(c.history.last, contains('dull'));
      type(c, ['10,20,30']);
      expect(isFrozenIn(v(), 'water'), isFalse);
      expect(
        layerLookIn(v(), 'WATER')!.color,
        const CadTrueColor(10 << 16 | 20 << 8 | 30),
      );
      type(c, ['0,walls', 'R', 'Walls', 'C', 'Blue', 'Water', 'R']);
      expect(v().frozenLayers, isEmpty);
      expect(v().layerLooks.keys, ['Walls']);
      expect(v().layerLooks['Walls']!.color, const CadIndexColor(5));
      // Enter goes a step back, and then ends it.
      type(c, ['Walls', '', '']);
      expect(c.command, isNull);
      expect(c.viewports.skip(1).every((v) => v.layerLooks.isEmpty), isTrue);
      expect(parseColor('200'), const CadIndexColor(200));
      expect(parseColor('256'), isNull);
      expect(parseColor('1,2,300'), isNull);

      c.space = const CadModelSpace();
      c.runCommand('VPLAYER');
      expect(c.command, isNull);
    });

    test('VPLAYER takes the layer of what is clicked', () {
      final c = pair();
      final v = c.viewports.first;
      c.select([v]);
      final line = c.drawing.modelSpace.whereType<CadLine>().first;
      final at = v.toSheet((line.start + line.end) * 0.5);
      c.runCommand('VPLAYER');
      c.command!.point(Offset(at.x, at.y));
      expect(c.command!.prompt, contains(line.props.layer));
      type(c, ['C', '3', '']);
      expect(c.command, isNull);
      expect(c.viewports.first.layerLooks.keys, [line.props.layer]);
      final w = c.viewports.first;
      c.enterViewport(w);
      c.runCommand('VPLAYER');
      final mid = (line.start + line.end) * 0.5;
      expect(c.layerIn(w, Offset(mid.x, mid.y)), line.props.layer);
      expect(c.layerIn(w, const Offset(1e6, 1e6)), isNull);
    });

    test('MATCHPROP makes a viewport show the model like another', () {
      final c = pair();
      final [a, b, _] = c.viewports;
      c.changeViewport(
        a,
        copyViewport(
          turnViewport(scaleViewport(a, a.scale / 2), const CadVec3(0, -1)),
          style: CadViewStyle.shaded,
          frozenLayers: ['Walls'],
          locked: true,
        ),
      );
      final from = c.viewports.first;
      c.runCommand('MATCHPROP');
      type(c, ['0,40', '220,60', '']);
      final next = c.viewports[1];
      expect(next.scale, closeTo(from.scale, 1e-12));
      expect(CadStandardView.of(next), CadStandardView.front);
      expect(
        (next.style, next.locked, next.frozenLayers.single),
        (CadViewStyle.shaded, true, 'Walls'),
      );
      expect(next.center, b.center);
      expect(matchViewport(next, from).viewCenter, next.viewCenter);
      expect(
        matchViewport(next, copyViewport(from, viewHeight: 9)).scale,
        next.scale,
        reason: 'locked',
      );
    });
  });

  group('VPSET', () {
    CadViewController sheet(int count) {
      final c = _ctl(_drawing());
      for (var i = 0; i < count; i++) {
        c.runCommand('MVIEW');
        type(c, ['${i * 120},0', '${i * 120 + 100},80']);
      }
      c.clearSelection();
      return c;
    }

    test('changes the only viewport, one setting after another', () {
      final c = sheet(1);
      expect(c.viewports, hasLength(1));
      c.runCommand('VPSET');
      type(c, ['Name', 'Plan', 'Scale', '1:100', 'View', 'Front']);
      type(c, ['Lock', 'View', 'Top', 'Unlock', 'Off', 'On', '']);
      expect(c.command, isNull);
      final v = c.viewports.single;
      expect((v.name, v.locked, v.on), ('Plan', false, true));
      expect(v.scale, closeTo(0.01, 1e-12));
      expect(CadStandardView.of(v), CadStandardView.front);
      expect(c.viewportOn(Offset(v.center.x, v.center.y)), same(v));
      expect(c.openViewport(c.toScreen(Offset(v.center.x, v.center.y))), true);
    });

    test('asks which where there are more, and does one thing by name', () {
      final c = sheet(2);
      final [a, b] = c.viewports;
      c.runCommand('VPVIEW');
      type(c, ['300,250', '${b.center.x},${b.center.y}', 'SW']);
      expect(c.command, isNull);
      expect(c.viewports.first, same(a));
      expect(CadStandardView.of(c.viewports.last), CadStandardView.southWest);
      c.select([c.viewports.first]);
      c.runCommand('VPSCALE');
      type(c, ['nothing', '1:20']);
      expect(c.viewports.first.scale, closeTo(1 / 20, 1e-12));
      c.runCommand('VPSCALE');
      type(c, ['']);
      expect(c.command, isNull);
      c.changeViewport(
        c.viewports.first,
        copyViewport(c.viewports.first, locked: true),
      );
      c.runCommand('VPSCALE');
      type(c, ['1:5']);
      expect(c.viewports.first.scale, closeTo(1 / 20, 1e-12));
      expect(c.command, isNull);
      c.runCommand('VPNAME');
      type(c, ['Detail']);
      expect(c.viewports.first.name, 'Detail');
      // Inside it as well.
      c.enterViewport(c.viewports.first);
      c.runCommand('VPNAME');
      type(c, ['Plan']);
      expect(c.activeViewport!.name, 'Plan');
      c.leaveViewport();
      c.undo();
      expect(c.viewports.first.name, 'Detail');
    });

    test('takes the view the model was last turned to, and fits it', () {
      final c = sheet(1);
      c.drawing.modelView = const CadModelView(
        direction: CadVec3(1, 2, 3),
        twist: 0.4,
        height: 9,
      );
      c.runCommand('VPVIEW');
      type(c, ['Current']);
      final v = c.viewports.single;
      expect((v.viewDirection, v.twist), (const CadVec3(1, 2, 3), 0.4));
      final fitted = c.viewportFitted(v)!;
      expect(fitted.viewDirection, v.viewDirection);
      for (final p in [CadVec3.zero, const CadVec3(9000, 5000)]) {
        final at = fitted.toSheet(p);
        expect(viewportHolds(fitted, at.x, at.y), isTrue);
      }
      c.space = const CadModelSpace();
      expect(c.viewports, isEmpty);
      c.runCommand('VPSET');
      expect(c.command, isNull);
    });
  });
}

void type(CadViewController c, List<String> input) =>
    input.forEach(c.commandInput);
