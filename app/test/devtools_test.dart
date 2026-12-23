// The developer tools. DEVTOOLS=dir also writes pictures of them there.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/devtools.dart';
import 'package:dartcad/src/devtools_panel.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _out = Platform.environment['DEVTOOLS'];
final _desktop = TargetPlatformVariant.only(.linux);

/// A frame that starts at [at] and takes this long, all in milliseconds.
ui.FrameTiming _frame(
  double at, {
  double build = 4,
  double raster = 3,
  int number = -1,
}) {
  int us(double ms) => (ms * 1000).round();
  return ui.FrameTiming(
    vsyncStart: us(at),
    buildStart: us(at),
    buildFinish: us(at + build),
    rasterStart: us(at + build),
    rasterFinish: us(at + build + raster),
    rasterFinishWallTime: us(at + build + raster),
    frameNumber: number,
  );
}

Future<void> _picture(WidgetTester t, String name) async {
  if (_out == null) return;
  final box = t.renderObject<RenderRepaintBoundary>(
    find
        .descendant(
          of: find.byType(MaterialApp),
          matching: find.byType(RepaintBoundary),
        )
        .first,
  );
  await t.runAsync(() async {
    final image = await box.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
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

  group('frames', () {
    test('counts the last movement, not the pauses', () {
      final tools = DevTools();
      // 5 at 10 a second, then after a pause 7 at 50 a second.
      tools.addTimings([
        for (var i = 0; i < 5; i++) _frame(i * 100, build: 95),
        for (var i = 0; i < 7; i++) _frame(3000 + i * 20),
        // A button lights up.
        _frame(5000),
      ]);
      final s = tools.lastMovement();
      expect(s.frames, hasLength(7));
      expect(s.perSecond, closeTo(50, 0.01));
      expect(s.build, closeTo(4, 0.01));
      expect(s.worstRaster, closeTo(3, 0.01));
      expect(s.late, 0);
    });

    test('a frame is late when building or drawing takes too long', () {
      final tools = DevTools()
        ..addTimings([
          _frame(0, build: 12, raster: 12),
          _frame(24, build: 30),
          _frame(60, raster: 30),
        ]);
      expect(tools.lastMovement().late, 2);
    });

    test('tells nothing of frames before there are any', () {
      final s = DevTools().lastMovement();
      expect(s.perSecond, isNull);
      expect(s.build, 0);
    });

    test('keeps only so many', () {
      final tools = DevTools()
        ..addTimings([for (var i = 0; i < 1000; i++) _frame(i * 16)]);
      expect(tools.frames, hasLength(240));
      for (var i = 0; i < 1500; i++) {
        tools.add('$i');
      }
      expect(tools.log, hasLength(1000));
      expect(tools.log.last.text, '1499');
    });
  });

  test('finds lines by words, and errors with where they came from', () {
    final tools = DevTools()
      ..add('Command: LINE')
      ..addError(StateError('no layer'), StackTrace.current, 'saving');
    expect(tools.find('line').single.text, 'Command: LINE');
    final error = tools.find('LAYER saving').single;
    expect(error.isError, isTrue);
    expect(error.text, contains('devtools_test.dart'));
    expect(tools.find('', errorsOnly: true), [error]);
    expect(tools.find('no such'), isEmpty);
  });

  testWidgets('F12 opens it beside the drawing and closes it', (t) async {
    final c = await newDrawing(t);
    c.session.change(
      c.entities,
      add: [for (var i = 0; i < 40; i++) line(i * 5, 0, 200, i * 4)],
    );
    c.zoomExtents();
    final tools = DevTools.instance;
    tools.addTimings([
      for (var i = 0; i < 90; i++)
        _frame(
          i * 17,
          build: i == 60 ? 38 : 5 + i % 7,
          raster: i == 61 ? 21 : 3 + i % 4,
        ),
    ]);
    await settle(t);
    expect(find.byType(DevToolsPanel), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.f12);
    await settle(t);
    expect(find.byType(DevToolsPanel), findsOneWidget);
    expect(find.text('59 a second'), findsOneWidget);
    expect(find.text('2 of 90'), findsOneWidget);
    expect(find.text('2D picture'), findsOneWidget);
    await _picture(t, 'speed');

    // What changes shows without anything being pressed.
    expect(inRow<Text>('Objects'), findsWidgets);
    c.session.change(c.entities, add: [line(0, 0, 1, 1)]);
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('41'), findsWidgets);

    await t.sendKeyEvent(LogicalKeyboardKey.f12);
    await settle(t);
    expect(find.byType(DevToolsPanel), findsNothing);
  }, variant: _desktop);

  testWidgets('the log is searched, copied and cleared', (t) async {
    final c = await newDrawing(t);
    final tools = DevTools.instance..clearLog();
    c.runCommand('DEVTOOLS');
    await settle(t);
    await t.tap(find.text('Log').last);
    await settle(t);
    expect(find.text('Nothing yet.'), findsOneWidget);
    tools
      ..add('Opened plan.dwg, 812 KB, in 340 ms')
      ..add('Command: LINE')
      ..add('Drawing list, whole took 180 ms')
      ..addError(StateError('the font is broken'), StackTrace.current);
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.textContaining('Command: LINE'), findsOneWidget);
    await _picture(t, 'log');

    final panel = find.byType(DevToolsPanel);
    await t.enterText(
      find.descendant(of: panel, matching: find.byType(TextField)),
      'plan',
    );
    await settle(t);
    expect(find.textContaining('Command: LINE'), findsNothing);
    expect(find.textContaining('Opened plan.dwg'), findsOneWidget);

    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await t.tap(find.byTooltip('Copy report'));
    await settle(t);
    // All of it, whatever is searched for.
    expect(copied, contains('Command: LINE'));
    expect(copied, contains('the font is broken'));
    expect(copied, contains('Format: '));

    await t.tap(find.byTooltip('Clear the log'));
    await settle(t);
    expect(tools.log, isEmpty);
    await t.tap(find.text('Speed'));
    await settle(t);
  }, variant: _desktop);

  testWidgets('is there without a drawing, and on a phone', (t) async {
    for (final size in const [Size(1200, 800), Size(400, 800)]) {
      setWindow(t, size);
      await t.pumpWidget(
        DartCadApp(key: UniqueKey(), recents: RecentFiles.memory()),
      );
      await settle(t);
      await t.sendKeyEvent(LogicalKeyboardKey.f12);
      await settle(t);
      expect(find.byType(DevToolsPanel), findsOneWidget);
      expect(find.text('Drawing'), findsWidgets);
      if (size.width < 500) {
        await t.tap(find.text('New drawing'));
        await settle(t);
        expect(find.byType(DevToolsPanel), findsOneWidget);
        expect(find.byType(CadView), findsOneWidget);
        await _picture(t, 'phone');
      }
      await t.tap(find.byTooltip('Close').last);
      await settle(t);
      expect(find.byType(DevToolsPanel), findsNothing);
    }
  });

  testWidgets('shows the frame rate over the window', (t) async {
    await newDrawing(t);
    addTearDown(() => DevTools.instance.showMeter.value = false);
    expect(find.byType(FrameMeter), findsNothing);
    DevTools.instance.showMeter.value = true;
    await settle(t);
    expect(find.byType(FrameMeter), findsOneWidget);
    await _picture(t, 'meter');
  }, variant: _desktop);

  test('the viewer counts its own work, and logs what is slow', () {
    final said = <String>[];
    CadDiagnostics.log = said.add;
    addTearDown(() => CadDiagnostics.log = null);
    CadViewController(CadDrawing(modelSpace: [line(0, 0, 1, 1)])).dispose();
    final t = CadDiagnostics.timings['Drawing list, whole']!;
    expect(t.count, greaterThan(0));
    expect(t.worst, greaterThanOrEqualTo(t.average));
    expect(said, isEmpty);
    CadDiagnostics.time('A test', () => sleep(CadDiagnostics.slow * 1.2));
    expect(said.single, startsWith('A test took 1'));
  });
}
