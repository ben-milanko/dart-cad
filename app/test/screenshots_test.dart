// Store screenshots of the real app (app/lib), rendered headlessly by the
// Flutter test engine at the exact store sizes. Skipped unless
// SCREENSHOTS=1, so normal `flutter test` runs stay fast:
//
//   cd app && SCREENSHOTS=1 fvm flutter test test/screenshots_test.dart
//
// Environment:
//   SCREENSHOT_PLATFORMS  comma list of ios, ipad, macos, android (default all)
//   SCREENSHOT_LOCALE     app locale to capture in, e.g. de, ja, zh_Hant
//                         (default en). Non-English sets land in a
//                         <locale>/ subfolder of each platform.
//   SCREENSHOT_OUT        output root (default ../doc/screenshots/app)
//
// Writes <out>/<platform>[/<locale>]/NN-name.png; tool/compose_marketing.dart
// frames them for the stores. The drawing is a fictional house plan built in
// code (test/screenshots/house_plan.dart), never a real file. See
// doc/screenshots/README.md.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_localizations.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'screenshots/house_plan.dart';
import 'support.dart';

final _env = Platform.environment;
final _enabled = _env['SCREENSHOTS'] == '1';
final _locale = _env['SCREENSHOT_LOCALE'] ?? 'en';
final _out = _env['SCREENSHOT_OUT'] ?? '../doc/screenshots/app';
final _platforms = (_env['SCREENSHOT_PLATFORMS'] ?? 'ios,ipad,macos,android')
    .split(',')
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toSet();

/// A store capture size: physical pixels, device pixel ratio, and the
/// platform the app should adapt to.
class _Device {
  const _Device(this.name, this.width, this.height, this.dpr, this.platform);
  final String name;
  final int width, height;
  final double dpr;
  final TargetPlatform platform;

  Size get logical => Size(width / dpr, height / dpr);
  bool get compact => logical.width < 720;
}

const _devices = [
  // App Store 6.9" (iPhone Pro Max): 440 x 956 points.
  _Device('ios', 1320, 2868, 3, TargetPlatform.iOS),
  // App Store 13" iPad: 1032 x 1376 points.
  _Device('ipad', 2064, 2752, 2, TargetPlatform.iOS),
  // Mac App Store 2880 x 1800 (a 1440 x 900 window at 2x).
  _Device('macos', 2880, 1800, 2, TargetPlatform.macOS),
  // Play phone, 16:9 portrait: 432 x 768 dp.
  _Device('android', 1080, 1920, 2.5, TargetPlatform.android),
];

const _boundary = ValueKey('screenshot');

/// Parses `de`, `pt_BR`, `zh_Hant` into a [Locale].
Locale _parseLocale(String s) {
  final parts = s.split(RegExp('[-_]'));
  if (parts.length == 1) return Locale(parts[0]);
  final second = parts[1];
  return second.length == 4
      ? Locale.fromSubtags(languageCode: parts[0], scriptCode: second)
      : Locale(parts[0], second);
}

/// Real fonts instead of the test engine's Ahem boxes: Roboto and the
/// Material icon font, from the Flutter SDK cache, registered under every
/// family name the app's themes ask for on each platform (so the iOS and
/// macOS captures use Roboto too: reproducible on any host, no Apple font
/// files needed). Extra fonts for scripts Roboto lacks (CJK, Arabic, Thai,
/// Devanagari) can be added with SCREENSHOT_FONTS=path1,path2; they are
/// registered as fallbacks.
Future<void> _loadFonts() async {
  final sdk = _flutterRoot();
  final material = '$sdk/bin/cache/artifacts/material_fonts';
  Future<ByteData> bytes(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());

  final roboto = [
    for (final w in ['Regular', 'Medium', 'Bold', 'Light'])
      '$material/Roboto-$w.ttf',
  ];
  final extra = (_env['SCREENSHOT_FONTS'] ?? '')
      .split(',')
      .where((p) => p.trim().isNotEmpty)
      .toList();
  for (final family in [
    'Roboto',
    // The house plan's DXF text style asks for Arial. Mobile test surfaces
    // don't have desktop fonts, so register the bundled face under that name.
    'Arial',
    '.SF UI Text',
    '.SF UI Display',
    '.SF Pro Text',
    '.SF Pro Display',
    'CupertinoSystemText',
    'CupertinoSystemDisplay',
    '.AppleSystemUIFont',
    'Segoe UI',
    'Ubuntu',
  ]) {
    final loader = FontLoader(family);
    for (final f in [...roboto, ...extra]) {
      loader.addFont(bytes(f));
    }
    await loader.load();
  }
  // The command line asks for 'monospace' (then Menlo, Consolas, Courier):
  // Roboto Mono ships in the Dart SDK's DevTools resources.
  final monoDir =
      '$sdk/bin/cache/dart-sdk/bin/resources/devtools/assets/fonts/Roboto_Mono';
  final mono = [
    for (final w in ['Regular', 'Medium', 'Bold'])
      if (File('$monoDir/RobotoMono-$w.ttf').existsSync())
        '$monoDir/RobotoMono-$w.ttf',
  ];
  for (final family in ['monospace', 'Menlo', 'Consolas', 'Courier']) {
    final loader = FontLoader(family);
    for (final f in [...(mono.isEmpty ? roboto : mono), ...extra]) {
      loader.addFont(bytes(f));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('$material/MaterialIcons-Regular.otf'));
  await icons.load();
}

String _flutterRoot() {
  final env = _env['FLUTTER_ROOT'];
  if (env != null && Directory(env).existsSync()) return env;
  // flutter_tester lives in <root>/bin/cache/artifacts/engine/<host>/.
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.parent.path != dir.path) {
    if (Directory('${dir.path}/bin/cache/artifacts/material_fonts')
        .existsSync()) {
      return dir.path;
    }
    dir = dir.parent;
  }
  throw StateError('Flutter SDK not found; set FLUTTER_ROOT');
}

void main() {
  late Directory tmp;
  late String planPath;

  setUpAll(() async {
    if (!_enabled) return;
    await _loadFonts();
    // Text with no family always draws as test boxes in the test engine, so
    // point the canvas text (room labels, snap and measure labels) at the
    // loaded font.
    CadView.defaultFontFamily = 'Roboto';
    tmp = Directory.systemTemp.createTempSync('dartcad_shots');
    planPath = '${tmp.path}/House plan.dxf';
    File(planPath).writeAsBytesSync(encodeDxf(housePlan()));
  });

  tearDownAll(() {
    if (!_enabled) return;
    CadView.defaultFontFamily = null;
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  for (final device in _devices) {
    final skip = !_enabled || !_platforms.contains(device.name);
    testWidgets(
      '${device.name} screenshots ($_locale)',
      (t) => _Run(t, device, planPath).all(),
      skip: skip,
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}

/// One device's scenes.
class _Run {
  _Run(this.t, this.device, this.planPath);

  final WidgetTester t;
  final _Device device;
  final String planPath;

  late CadViewController c;

  String get _dir => _locale == 'en'
      ? '$_out/${device.name}'
      : '$_out/${device.name}/$_locale';

  Future<void> all() async {
    debugDefaultTargetPlatformOverride = device.platform;
    t.view.physicalSize = Size(
      device.width.toDouble(),
      device.height.toDouble(),
    );
    t.view.devicePixelRatio = device.dpr;
    t.platformDispatcher.localesTestValue = [_parseLocale(_locale)];
    addTearDown(() {
      t.view.reset();
      t.platformDispatcher.clearAllTestValues();
      debugDefaultTargetPlatformOverride = null;
    });
    Directory(_dir).createSync(recursive: true);

    // Desktop startup checks for interrupted saves in the support directory.
    // Keep it inside the fixture and off the host platform channel.
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      pathProvider,
      (_) async => File(planPath).parent.path,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
    await _open(Brightness.light);
    await _drawing();
    await _command();
    await _layers();

    await _open(Brightness.light);
    await _edit();

    await _open(Brightness.dark);
    await _measure();

    await t.pumpWidget(const SizedBox());
    await t.pump();
  }

  /// Launches the app on the house plan, in [brightness].
  Future<void> _open(Brightness brightness) async {
    t.platformDispatcher.platformBrightnessTestValue = brightness;
    await t.pumpWidget(const SizedBox());
    await t.pump();
    await t.pumpWidget(
      RepaintBoundary(
        key: _boundary,
        child: DartCadApp(recents: RecentFiles.memory(), startupFile: planPath),
      ),
    );
    await waitFor(t, find.byType(CadView));
    await settle(t);
    c = controllerOf(t);
    c.darkBackground = brightness == Brightness.dark;
    c.zoomExtents();
    await settle(t);
  }

  /// Zooms so the world rectangle [r] fills the view.
  Future<void> _zoomTo(Rect r) async {
    c.zoomToRect(
      Rect.fromPoints(
        c.toScreen(Offset(r.left, r.top)),
        c.toScreen(Offset(r.right, r.bottom)),
      ),
    );
    await settle(t);
  }

  Offset _at(double x, double y) => onCanvas(t, c, Offset(x, y));

  Future<void> _shot(String name) async {
    await settle(t);
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(_boundary),
    );
    final png = await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: device.dpr);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    final path = '$_dir/$name.png';
    File(path).writeAsBytesSync(png!);
    // ignore: avoid_print
    print('[screenshots] $path');
  }

  /// 01: the plan on white paper, tools and properties alongside.
  Future<void> _drawing() async {
    c.darkBackground = false;
    if (device.compact) {
      // A portrait phone shows the west half of the plan, as you'd zoom in.
      // Keep the plan title above the view compass at both phone ratios.
      const frame = Rect.fromLTRB(-950, -2550, 8900, 8500);
      await _zoomTo(
        device.logical.aspectRatio > .5
            ? frame.shift(const Offset(0, -1350))
            : frame,
      );
    }
    await _shot('01-drawing');
  }

  /// 02: LINE in progress, rubber band to an endpoint snap.
  Future<void> _command() async {
    c.darkBackground = true;
    if (device.compact) {
      await _zoomTo(const Rect.fromLTRB(3300, 4300, 9000, 8300));
    } else {
      await _zoomTo(const Rect.fromLTRB(1500, 2600, 10500, 8400));
    }
    c.runCommand('LINE');
    await settle(t);
    // First point on the hall/bath wall corner, then hover near the bath
    // door jamb so the endpoint marker and the preview show.
    final first = _at(4050, 5850);
    final target = _at(6935, 7720);
    // A mouse on every device: a touch capture would hide the cursor
    // under the finger.
    final g = await t.createGesture(kind: PointerDeviceKind.mouse);
    await g.addPointer(location: first);
    await g.down(first);
    await g.up();
    await t.pump(const Duration(milliseconds: 500));
    await g.moveTo(target + const Offset(-40, -30));
    await t.pump(const Duration(milliseconds: 50));
    await g.moveTo(target + const Offset(-6, 4));
    await t.pump(const Duration(milliseconds: 50));
    await g.moveTo(target + const Offset(-3, 3));
    await _shot('02-command');
    await g.removePointer();
    c.cancel();
    c.cancel();
    c.history.clear();
    await settle(t);
  }

  /// 03: the layer list, on the A3 sheet layout (wide) or the plan (phone).
  Future<void> _layers() async {
    c.darkBackground = false;
    c.setLayerVisible('A-FURN', false);
    if (device.compact) {
      c.zoomExtents();
      t.state<ScaffoldState>(find.byType(Scaffold).first).openEndDrawer();
    } else {
      c.space = c.spaces.firstWhere((s) => s is CadLayoutSpace);
      await settle(t);
      c.zoomExtents();
      await t.tap(
        // The ribbon also has a Layers label before the panel tabs.
        find.text(lookupAppLocalizations(_parseLocale(_locale)).layersTab).last,
      );
    }
    await settle(t);
    await t.pump(const Duration(seconds: 1));
    await _shot('03-layers');
    c.setLayerVisible('A-FURN', true);
  }

  /// 04: a selection with grips and the properties panel.
  Future<void> _edit() async {
    c.darkBackground = true;
    if (device.compact) {
      await _zoomTo(const Rect.fromLTRB(-300, 300, 7200, 4300));
    } else {
      await _zoomTo(const Rect.fromLTRB(-800, -1700, 13600, 8800));
    }
    // The sofa, picked like a user would.
    final at = _at(1300, 2000);
    final g = await t.createGesture(
      kind: device.compact ? PointerDeviceKind.touch : PointerDeviceKind.mouse,
    );
    if (!device.compact) await g.addPointer(location: at);
    await g.down(at);
    await g.up();
    await t.pump(const Duration(milliseconds: 500));
    if (c.selection.isEmpty) {
      throw TestFailure('sofa not picked');
    }
    if (!device.compact) {
      // Park the cursor away from the drawing so no hover highlight shows.
      await g.moveTo(const Offset(2, 2));
    }
    await _shot('04-edit');
    if (!device.compact) await g.removePointer();
    c.clearSelection();
  }

  /// 05: dark theme, a measurement across the living room.
  Future<void> _measure() async {
    if (device.compact) {
      await _zoomTo(const Rect.fromLTRB(-300, -1800, 7600, 4300));
    }
    c.tool = CadTool.measure;
    await settle(t);
    final view = t.getTopLeft(find.byType(CadView));
    c.measureTap(_at(250, 250) - view);
    c.measureTap(_at(6950, 3950) - view);
    await settle(t);
    await _shot('05-measure');
    c.cancel();
  }
}
