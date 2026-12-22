import 'dart:io';

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart' as app;
import 'package:dartcad/src/cad_icons.dart';
import 'package:dartcad/src/info_dialog.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/text_prompt.dart';
import 'package:dartcad/src/tool_palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
// The app only depends on shared_preferences; its platform interface
// (resolved through the workspace) provides the in-memory test store.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/types.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('every glyph paints, and repaints on change', (t) async {
    for (final color in [Colors.black, Colors.red]) {
      await t.pumpWidget(
        _host(
          IconTheme(
            data: IconThemeData(color: color),
            child: Wrap(
              children: [for (final g in CadGlyph.values) CadIcon(g, size: 32)],
            ),
          ),
        ),
      );
    }
    expect(find.byType(CadIcon), findsNWidgets(CadGlyph.values.length));
    // Same glyph and colour: no repaint needed.
    await t.pumpWidget(
      _host(
        const IconTheme(
          data: IconThemeData(color: Colors.red),
          child: CadIcon(CadGlyph.line, size: 32),
        ),
      ),
    );
    await t.pumpWidget(
      _host(
        const IconTheme(
          data: IconThemeData(color: Colors.red),
          child: CadIcon(CadGlyph.line, size: 32),
        ),
      ),
    );
    // No icon colour: falls back to the theme.
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => IconTheme(
            data: const IconThemeData(),
            child: const CadIcon(CadGlyph.arc),
          ),
        ),
      ),
    );
  });

  testWidgets('palette items build glyph and Material icons', (t) async {
    await t.pumpWidget(
      _host(
        Wrap(
          children: [
            for (final it in [...drawItems, ...modifyItems]) it.iconWidget(),
          ],
        ),
      ),
    );
    expect(find.byType(CadIcon), findsNWidgets(13));
  });

  testWidgets('drawing info lists facts and every message level', (t) async {
    final d = CadDrawing(
      format: CadFormat.dwg,
      version: 'AC1015',
      layers: {'0': const CadLayer('0')},
      diagnostics: [
        const CadDiagnostic(CadDiagnosticLevel.info, 'just so you know'),
        const CadDiagnostic(CadDiagnosticLevel.error, 'broken'),
        for (var i = 0; i < 205; i++)
          CadDiagnostic(CadDiagnosticLevel.warning, 'odd $i'),
      ],
    );
    final c = CadViewController(d);
    addTearDown(c.dispose);
    expect(problemCount(d), 206);
    await t.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showDrawingInfo(context, 'x.dwg', c),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('x.dwg'), findsOneWidget);
    expect(find.text('AC1015'), findsOneWidget);
    expect(find.text('Not set'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);
    expect(find.text('Reader messages (207)'), findsOneWidget);
    expect(find.text('broken'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('…and 7 more'),
      500,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('…and 7 more'), findsOneWidget);
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();
  });

  testWidgets('drawing info shows info-level messages', (t) async {
    final c = CadViewController(
      CadDrawing(
        diagnostics: [
          const CadDiagnostic(CadDiagnosticLevel.info, 'just so you know'),
        ],
      ),
    );
    addTearDown(c.dispose);
    expect(problemCount(c.drawing), 0);
    await t.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showDrawingInfo(context, 'y.dxf', c),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('just so you know'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
  });

  test('recent files load from preferences, dropping missing files', () async {
    final dir = Directory.systemTemp.createTempSync('dartcad_recent');
    addTearDown(() => dir.deleteSync(recursive: true));
    final kept = File('${dir.path}/kept.dwg')..writeAsBytesSync([0]);
    final prefs = InMemorySharedPreferencesAsync.withData({
      'recentFiles': [kept.path, '${dir.path}/gone.dwg'],
    });
    SharedPreferencesAsyncPlatform.instance = prefs;
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final r = await RecentFiles.load();
    expect(r.paths, [kept.path]);
    r.add('/new.dwg');
    await Future<void>.delayed(Duration.zero);
    expect(
      await prefs.getStringList(
        'recentFiles',
        const SharedPreferencesOptions(),
      ),
      ['/new.dwg', kept.path],
    );
  });

  testWidgets('text prompt returns the text, or null when cancelled', (
    t,
  ) async {
    final results = <String?>[];
    await t.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await promptText(
                context,
                title: 'Name',
                initial: 'a',
                hint: 'hint',
                maxLines: 3,
                keyboardType: TextInputType.text,
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('Name'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'b');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(results, ['b', null]);
  });

  test('recent files load falls back to an empty list', () async {
    final r = await RecentFiles.load();
    expect(r.paths, isEmpty);
    expect(r.supported, isTrue);
    r
      ..add('/a.dwg')
      ..add('/b.dwg');
    r.remove('/a.dwg');
    r.remove('/missing.dwg');
    expect(r.paths, ['/b.dwg']);
    r.clear();
    expect(r.paths, isEmpty);
  });

  test('path labels for Windows and short paths', () {
    expect(parentLabel(r'C:\work\a.dwg'), r'C:\work');
    expect(parentLabel('/a.dwg'), '/');
    expect(parentLabel('a.dwg'), '');
  });

  testWidgets('clearing recents from the start view', (t) async {
    final recents = RecentFiles.memory(['/x/a.dwg']);
    await t.pumpWidget(app.DartCadApp(recents: recents));
    await t.tap(find.text('Clear'));
    await t.pump();
    expect(recents.paths, isEmpty);
    expect(find.text('Recent'), findsNothing);
  });

  testWidgets('main starts the app', (t) async {
    await t.runAsync(app.main);
    await t.pump();
    expect(find.text('Open drawing'), findsOneWidget);
  });
}
