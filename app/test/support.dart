import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_pdf_tabs/dart_pdf_tabs.dart'
    show DocumentTabStrip, MiddleEllipsisText;
import 'package:dartcad/main.dart';
import 'package:dartcad/src/document_tab.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:dartcad/src/property_grid.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/ribbon.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Sets the test window to [size] logical pixels for this test.
void setWindow(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// Pumps the app, starts a new drawing and returns its controller.
Future<CadViewController> newDrawing(
  WidgetTester t, {
  Size size = const Size(1400, 900),
  RecentFiles? recents,
  Preferences? preferences,
}) async {
  setWindow(t, size);
  await t.pumpWidget(
    DartCadApp(
      recents: recents ?? RecentFiles.memory(),
      preferences: preferences,
    ),
  );
  await t.tap(find.text('New drawing'));
  await settle(t);
  return controllerOf(t);
}

CadViewController controllerOf(WidgetTester t) =>
    t.widget<CadView>(find.byType(CadView)).controller;

/// Opens the ribbon's tab called [label].
Future<void> ribbonTab(WidgetTester t, String label) async {
  await t.tap(
    find.descendant(of: find.byType(Ribbon), matching: find.text(label)).first,
  );
  // Longer than a double tap.
  await settle(t);
}

/// The document tab named [title].
Finder tab(String title) => find.byWidgetPredicate(
  (w) => w is MiddleEllipsisText && w.data == title,
  description: 'tab $title',
);

/// Whether the document tab named [title] shows changes that aren't saved.
bool isUnsaved(WidgetTester t, String title) => t
    .widget<DocumentTabStrip<DocumentTab>>(
      find.byType(DocumentTabStrip<DocumentTab>),
    )
    .tabs
    .singleWhere((tab) => tab.title == title)
    .isDirty;

/// Pumps a few frames (pumpAndSettle can spin on a blinking cursor).
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Lets real async work (plugin calls, file IO) run for a while.
Future<void> drain(WidgetTester t, [int rounds = 10]) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Pumps until [done] holds, letting real async work run in between.
Future<void> waitUntil(WidgetTester t, bool Function() done) async {
  for (var i = 0; i < 200; i++) {
    await t.pump(const Duration(milliseconds: 20));
    if (done()) return;
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  throw TestFailure('timed out');
}

/// Pumps until [finder] matches, letting real async work (file reads,
/// the parse isolate) run in between.
Future<void> waitFor(WidgetTester t, Finder finder) async {
  for (var i = 0; i < 200; i++) {
    await t.pump(const Duration(milliseconds: 20));
    if (finder.evaluate().isNotEmpty) return;
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  throw TestFailure('timed out waiting for $finder');
}

CadLine line(double x0, double y0, double x1, double y1, [String l = '0']) =>
    CadLine(
      CadEntityProps(layer: l),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

/// Global position of world point [w] on the canvas.
Offset onCanvas(WidgetTester t, CadViewController c, Offset w) =>
    t.getTopLeft(find.byType(CadView)) + c.toScreen(w);

/// A mouse click at [at].
Future<void> click(
  WidgetTester t,
  Offset at, {
  int buttons = kPrimaryButton,
}) async {
  final g = await t.startGesture(
    at,
    kind: PointerDeviceKind.mouse,
    buttons: buttons,
  );
  await g.up();
  await t.pump(const Duration(milliseconds: 500));
}

/// The [T] in the row called [label] of a panel or a dialog.
Finder inRow<T extends Widget>(String label) => find.descendant(
  of: find.widgetWithText(PropertyRow, label),
  matching: find.byType(T),
);
