import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/filter_dropdown.dart';
import 'package:dartcad/src/property_grid.dart';
import 'package:dartcad/src/viewport_panel.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// A new drawing with a layout of three viewports, open there.
Future<CadViewController> _sheet(WidgetTester t) async {
  final c = await newDrawing(t, size: const Size(1600, 1000));
  c.addEntities([line(0, 0, 900, 0), line(900, 0, 900, 500)]);
  await settle(t);
  c.newLayout();
  await settle(t);
  final first = c.viewports.single;
  c.replaceEntity(
    first,
    copyViewport(first, name: 'Plan', width: 90, height: 60),
  );
  for (final (i, name) in ['Side', ''].indexed) {
    c.addEntities([
      turnViewport(
        copyViewport(
          c.viewports.first,
          center: CadVec3(100, 40.0 + 70 * i),
          name: name,
        ),
        i == 0 ? CadStandardView.right.direction : const CadVec3(1, 2, 3),
      ),
    ]);
  }
  c.clearSelection();
  await settle(t);
  return c;
}

void main() {
  final panel = find.byType(ViewportPanel);
  Finder here(Finder f) => find.descendant(of: panel, matching: f);

  testWidgets('lists the viewports of a layout and finds one', (t) async {
    final c = await _sheet(t);
    expect(panel, findsNothing);
    c.runCommand('VIEWPORTS');
    await settle(t);
    expect(here(find.textContaining('Plan')), findsOneWidget);
    expect(here(find.textContaining('Side')), findsOneWidget);
    expect(here(find.text('Other view')), findsOneWidget);

    await t.enterText(here(find.byType(TextField)), 'right sid');
    await settle(t);
    expect(here(find.textContaining('Plan')), findsNothing);
    expect(here(find.textContaining('Side')), findsOneWidget);
    await t.enterText(here(find.byType(TextField)), 'nothing');
    await settle(t);
    expect(here(find.text('No viewport matches.')), findsOneWidget);

    c.space = const CadModelSpace();
    await settle(t);
    expect(panel, findsNothing);
  });

  testWidgets('a row and its viewport are chosen together', (t) async {
    final c = await _sheet(t);
    c.runCommand('VIEWPORTS');
    await settle(t);
    expect(here(find.byType(PropertyRow)), findsNothing);
    await t.tap(here(find.textContaining('Side')));
    await settle(t);
    expect(c.selection.single, same(c.viewports[1]));
    expect(here(find.byType(PropertyRow)), findsNWidgets(6));
    c.select([c.viewports[2]]);
    await settle(t);
    expect(here(find.text('Work inside')), findsOneWidget);
    c.select([c.viewports[0]]);
    await settle(t);
    await t.tap(here(find.text('Work inside')));
    await settle(t);
    expect(c.activeViewport, same(c.viewports[0]));
    await t.tap(here(find.textContaining('Side')));
    await settle(t);
    expect(c.activeViewport, isNull);
    expect(c.selection.single, same(c.viewports[1]));
  });

  testWidgets('a view from the side is worked in and turned', (t) async {
    final c = await _sheet(t);
    c.runCommand('VIEWPORTS');
    c.select([c.viewports[1]]);
    await settle(t);
    await t.tap(here(find.text('Work inside')));
    await settle(t);
    expect(c.isViewportTilted, isTrue);
    expect(c.lens, isNotNull);
    final scale = c.activeViewportScale;

    // The names of views turn the viewport, not the whole model.
    c.runCommand('FRONT');
    await settle(t);
    expect(c.space, isA<CadLayoutSpace>());
    expect(CadStandardView.of(c.activeViewport!), CadStandardView.front);
    expect(c.activeViewportScale, closeTo(scale!, 1e-9));
    c.runCommand('TOP');
    await settle(t);
    expect(CadStandardView.of(c.activeViewport!), CadStandardView.top);
    expect(c.lens, isNull);
    c.runCommand('SWISO');
    await settle(t);
    expect(c.lens, isNotNull);
    c.activeViewportLocked = true;
    c.runCommand('TOP');
    await settle(t);
    expect(c.isViewportTilted, isTrue);
    expect(c.history.last, contains('locked'));
    c.runCommand('PSPACE');
    await settle(t);
    expect(c.activeViewport, isNull);
    expect(c.lens, isNull);
  });

  testWidgets('changes name, view, scale, lock and visibility', (t) async {
    final c = await _sheet(t);
    c.runCommand('VIEWPORTS');
    c.select([c.viewports.first]);
    await settle(t);
    await t.enterText(here(find.byType(TextField)).at(1), 'Ground');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(c.viewports.first.name, 'Ground');
    expect(c.undoLabel, isNotNull);

    await t.tap(here(find.byType(FilterDropdown<(CadStandardView?,)>)));
    await settle(t);
    await t.tap(find.text('Front').last);
    await settle(t);
    expect(CadStandardView.of(c.viewports.first), CadStandardView.front);

    await t.tap(here(find.text('Show all of the model')));
    await settle(t);
    final fitted = c.viewports.first;
    expect(plotScales, contains(closeTo(fitted.scale, 1e-9)));

    await t.tap(here(find.byTooltip('View locked')).first);
    await settle(t);
    expect(c.viewports.first.locked, isTrue);
    expect(here(find.text('Show all of the model')), findsNothing);
    expect(
      here(find.byType(FilterDropdown<(CadStandardView?,)>)),
      findsNothing,
    );
    await t.tap(here(find.byTooltip('On')).first);
    await settle(t);
    expect(c.viewports.first.on, isFalse);
    expect(c.selection.single, same(c.viewports.first));
  });

  testWidgets('a layout without viewports says so', (t) async {
    final c = await _sheet(t);
    c.runCommand('VIEWPORTS');
    c.select(c.viewports);
    c.eraseSelection();
    await settle(t);
    expect(
      here(find.text('This layout has no viewports yet.')),
      findsOneWidget,
    );
  });

  testWidgets('a row lights up its viewport, two clicks zoom to it', (t) async {
    final c = await _sheet(t);
    c.runCommand('VIEWPORTS');
    await settle(t);
    final row = here(find.textContaining('Side')).first;
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(row));
    addTearDown(mouse.removePointer);
    await t.pump(CadHighlightRegion.delay * 2);
    expect(c.highlight.value!.objects.single, same(c.viewports[1]));
    // Also while another is being worked in.
    c.enterViewport(c.viewports[0]);
    await settle(t);
    await mouse.moveTo(t.getCenter(row));
    await t.pump(CadHighlightRegion.delay * 2);
    expect(
      find.byType(CadView),
      paints..path(color: const Color(0xFFFF9800), strokeWidth: 3),
    );
    c.leaveViewport();
    await settle(t);

    final scale = c.scale;
    await t.tap(row);
    await t.pump();
    expect(c.selection.single, same(c.viewports[1]));
    expect(c.scale, scale);
    await t.tap(row);
    await settle(t);
    expect(c.scale, greaterThan(scale));
    expect(c.center.dx, closeTo(100, 1));
  });

  testWidgets('two clicks on the tab of a layout rename it', (t) async {
    final c = await _sheet(t);
    final name = find.text(c.layout!.name).last;
    await t.tap(name);
    await t.pump();
    expect(find.text('Rename layout'), findsNothing);
    await t.tap(name);
    await settle(t);
    expect(find.text('Rename layout'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'Cover');
    await t.tap(find.text('OK'));
    await settle(t);
    expect(c.layout!.name, 'Cover');
  });
}
