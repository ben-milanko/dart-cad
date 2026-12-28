// The ribbon: every tool runs, tabs come and go, and it fits.
//
//   cd app && RIBBON=out fvm flutter test test/ribbon_test.dart
//
// also writes pictures of each tab, light and dark, to the folder out.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_localizations_en.dart';
import 'package:dartcad/src/cad_icons.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/ribbon.dart';
import 'package:dartcad/src/ribbon_layout.dart';
import 'package:dartcad/src/tools.dart';
import 'package:dartcad/src/viewport_panel.dart';
import 'package:dartcad/main.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _out = Platform.environment['RIBBON'];
final _en = AppLocalizationsEn();
final _desktop = TargetPlatformVariant.only(.linux);

Finder _inRibbon(Finder f) =>
    find.descendant(of: find.byType(Ribbon), matching: f);

/// Every command a tab has, those in menus included.
Iterable<String> _commands(RibbonTab tab) => [
  for (final g in tab.groups)
    for (final i in g.items) ...[i.command, ...i.more],
];

void main() {
  // Whether labels fit depends on the font.
  setUpAll(() async {
    final fonts =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
        'material_fonts';
    for (final (family, file) in [
      ('Roboto', 'Roboto-Regular.ttf'),
      ('monospace', 'Roboto-Regular.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final bytes = File('$fonts/$file').readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  test('every tool is on the ribbon, and every button is a tool', () {
    final shown = {for (final t in ribbonTabs) ..._commands(t)};
    expect(shown.difference(tools.keys.toSet()), isEmpty);
    expect(tools.keys.toSet().difference(shown), isEmpty);
    final glyphs = [for (final t in tools.values) t.glyph];
    // Copying objects and copying to the clipboard look alike.
    expect(glyphs.toSet().length, glyphs.length - 1);
  });

  testWidgets('every tool is known to the window or to the drawing', (t) async {
    final c = await newDrawing(t);
    final actions = t.widget<Ribbon>(find.byType(Ribbon)).actions();
    for (final tool in tools.values) {
      if (actions.containsKey(tool.command)) continue;
      expect(
        tool.command,
        isNot(startsWith('_')),
        reason: 'the window does not do ${tool.command}',
      );
      for (final name in [tool.command, if (tool.alias != '') tool.alias]) {
        final known =
            c.hostCommands.containsKey(name) ||
            commandFor(name, c) != null ||
            const {'MSPACE', 'MS', 'PSPACE', 'PS'}.contains(name);
        expect(known, isTrue, reason: '$name does nothing');
      }
    }
  });

  testWidgets('buttons run commands and show the running one', (t) async {
    final c = await newDrawing(t);
    await t.tap(_inRibbon(find.text('Line')));
    await settle(t);
    expect(c.command?.name, 'LINE');
    // What the window does leaves the command running.
    await ribbonTab(t, 'View');
    await t.tap(find.byTooltip('Zoom in (+)'));
    await settle(t);
    expect(c.command?.name, 'LINE');
    c.cancel();

    // From the menu beside a button.
    await ribbonTab(t, 'Home');
    await t.tap(_inRibbon(find.byIcon(Icons.arrow_drop_down)).first);
    await settle(t);
    await t.tap(find.text('Construction Line'));
    await settle(t);
    expect(c.command?.name, 'XLINE');
    c.cancel();
    await settle(t);
  });

  testWidgets('switching panels builds only the buttons it changes', (t) async {
    final c = await newDrawing(t);
    c.newLayout();
    await settle(t);
    await ribbonTab(t, 'Layout');
    final app = t.widget(find.byType(MaterialApp));
    final other = t.widget(_inRibbon(find.text('Viewport')));
    bool lit() => t
        .widgetList<Semantics>(_inRibbon(find.byType(Semantics)))
        .firstWhere((s) => s.properties.label == _en.ribbonViewports)
        .properties
        .selected!;
    expect(lit(), isFalse);
    await t.tap(find.text(_en.ribbonViewports).last);
    await t.pump();
    expect(find.byType(ViewportPanel), findsOneWidget);
    expect(lit(), isTrue);
    expect(t.widget(find.byType(MaterialApp)), same(app));
    expect(t.widget(_inRibbon(find.text('Viewport'))), same(other));
    await settle(t);
  }, variant: _desktop);

  testWidgets('copies by a point and pastes where it was', (t) async {
    final c = await newDrawing(t);
    c.runCommand('LINE');
    ['1,2', '5,6', ''].forEach(c.commandInput);
    c.selectAll();
    await settle(t);
    final before = c.entities.length;
    bool pastes() =>
        t.widget<Ribbon>(find.byType(Ribbon)).actions()['PASTEORIG']!.enabled;
    expect(pastes(), isFalse, reason: 'nothing is copied yet');
    await t.tap(find.byTooltip(RegExp('^Copy with base point')));
    await settle(t);
    expect(c.command?.name, 'COPYBASE');
    c.commandInput('0,0');
    await settle(t);
    expect(pastes(), isTrue);
    await t.tap(find.byTooltip(RegExp('^Paste to original')));
    await settle(t);
    expect(c.entities.length, before + 1);
    final line = c.entities.last as CadLine;
    expect((line.start.x, line.start.y), (1, 2));
  });

  testWidgets('tabs for layouts and blocks come and go', (t) async {
    final c = await newDrawing(t);
    expect(_inRibbon(find.text('Layout')), findsNothing);
    c.newLayout();
    await settle(t);
    await ribbonTab(t, 'Layout');
    await t.tap(find.text('Viewport'));
    await settle(t);
    expect(c.command?.name, 'MVIEW');
    c.cancel();
    c.space = const CadModelSpace();
    await settle(t);
    expect(_inRibbon(find.text('Layout')), findsNothing);
    expect(_inRibbon(find.text('Line')), findsOneWidget);
  });

  testWidgets('folds away, and shows a tab for one tool', (t) async {
    final c = await newDrawing(t);
    await t.tap(find.byTooltip('Collapse the ribbon'));
    await settle(t);
    expect(find.text('Rectangle'), findsNothing);
    await ribbonTab(t, 'Home');
    await t.tap(find.text('Rectangle'));
    await settle(t);
    expect(c.command?.name, 'RECTANG');
    expect(find.text('Rectangle'), findsNothing);
    c.cancel();
    await t.tap(find.byTooltip('Expand the ribbon'));
    await settle(t);
    expect(find.text('Rectangle'), findsOneWidget);
    // Twice on a tab does the same.
    final home = _inRibbon(find.text('Home'));
    await t.tap(home);
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(home);
    await settle(t);
    expect(find.text('Rectangle'), findsNothing);
  });

  testWidgets('groups without room become a button with a menu', (t) async {
    final c = await newDrawing(t, size: const Size(760, 700));
    expect(find.text('Area'), findsNothing);
    await t.tap(_inRibbon(find.text('Utilities')));
    await settle(t);
    await t.tap(find.text('Area'));
    await settle(t);
    expect(c.command?.name, 'AREA');
    expect(find.text('Area'), findsNothing);
    c.cancel();
    await settle(t);
  });

  testWidgets('views and styles from the ribbon', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 50)]);
    await settle(t);
    await ribbonTab(t, 'View');
    await t.tap(find.byTooltip('Southwest isometric'));
    await settle(t);
    expect(find.byType(CadSceneView), findsOneWidget);
    await t.tap(_inRibbon(find.text('Back\nto plan')));
    await settle(t);
    expect(find.byType(CadSceneView), findsNothing);
    final dark = c.darkBackground;
    await t.tap(find.byTooltip('Dark background'));
    await settle(t);
    expect(c.darkBackground, !dark);
  });

  testWidgets('tooltips say what a tool does', (t) async {
    await newDrawing(t);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(t.getCenter(_inRibbon(find.text('Rectangle'))));
    await t.pump(const Duration(seconds: 1));
    expect(
      find.text('Rectangle (REC)\nRectangle by two corners'),
      findsOneWidget,
    );
    expect(
      tools['_zoomIn']!.labelIn(t.element(find.byType(Ribbon))),
      'Zoom in',
    );
  });

  testWidgets('roomier for fingers', (t) async {
    await newDrawing(t);
    expect(
      t
          .getSize(find.byTooltip('Rectangle (REC)\nRectangle by two corners'))
          .height,
      CadDensity.of(t.element(find.byType(Ribbon))).row,
    );
  }, variant: const TargetPlatformVariant({.windows, .android}));

  testWidgets(
    'pictures',
    (t) async {
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      for (final b in Brightness.values) {
        for (final width in [1440.0, 1000.0]) {
          t.platformDispatcher.platformBrightnessTestValue = b;
          await t.pumpWidget(const SizedBox());
          t.view
            ..physicalSize = Size(width * 2, 1400)
            ..devicePixelRatio = 2;
          addTearDown(t.view.reset);
          await t.pumpWidget(
            RepaintBoundary(
              key: const ValueKey('picture'),
              child: DartCadApp(recents: RecentFiles.memory()),
            ),
          );
          await t.tap(find.text('New drawing'));
          await settle(t);
          final c = controllerOf(t);
          c.addEntities([
            line(0, 0, 200, 0),
            line(200, 0, 200, 120),
            CadCircle(
              const CadEntityProps(layer: '0'),
              center: const CadVec3(100, 60),
              radius: 40,
            ),
          ]);
          c.newLayout();
          await settle(t);
          Future<void> picture(String name) => t.runAsync(() async {
            final image = await t
                .renderObject<RenderRepaintBoundary>(
                  find.byKey(const ValueKey('picture')),
                )
                .toImage(pixelRatio: 2);
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$_out/${b.name}-${width.toInt()}-$name.png')
              ..parent.createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
            image.dispose();
          });

          for (final tab in ribbonTabs) {
            if (tab.context == .block) continue;
            c.space = tab.context == .layout
                ? c.spaces.last
                : const CadModelSpace();
            await settle(t);
            await ribbonTab(t, tab.labelIn(_en));
            await settle(t);
            await picture(tab.labelIn(_en));
          }
          await t.tap(find.byTooltip('Customize the ribbon'));
          await settle(t);
          await picture('Customize');
          await t.tap(find.text('Cancel'));
          await settle(t);
          c.space = const CadModelSpace();
          for (final page in ['SKETCH', 'SOLIDS']) {
            c.runCommand(page);
            await t.pumpAndSettle();
            await picture(page);
            // Sketching is in the main view, solids on a page.
            final cancel = find.text('Cancel');
            cancel.evaluate().isEmpty
                ? await t.pageBack()
                : await t.tap(cancel);
            await t.pumpAndSettle();
          }
        }
      }
    },
    skip: _out == null,
    variant: _desktop,
  );

  testWidgets('nothing but the drawing is built again while panning', (
    t,
  ) async {
    final c = await newDrawing(t);
    c.runCommand('LINE');
    ['1,2', '5,6', ''].forEach(c.commandInput);
    await settle(t);
    final built = <String>{};
    debugOnRebuildDirtyWidget = (e, _) => built.add('${e.widget.runtimeType}');
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    c.panBy(const Offset(20, 10));
    await t.pump();
    c.zoomBy(1.1);
    await t.pump();
    final moving = {...built};
    c.selectAll();
    await t.pump();
    debugOnRebuildDirtyWidget = null;
    expect(moving.length, lessThan(12), reason: '$moving');
    // Selecting changes some of its buttons, but not all of it.
    expect(built, isNot(contains('Ribbon')));
  }, variant: _desktop);

  testWidgets('icons take the size they are given', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Center(child: CadIcon(CadGlyph.line, size: CadIcon.large)),
      ),
    );
    expect(t.getSize(find.byType(CadIcon)), const Size.square(32));
  });
}
