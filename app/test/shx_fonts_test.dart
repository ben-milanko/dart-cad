import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/shx_fonts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../packages/cad_graphics/test/shx_builder.dart';
import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');
const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('dartcad_fonts'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('keeps the fonts among the files for next time', () async {
    final fonts = ShxFonts(supportDirectory: () async => dir);
    expect(
      await fonts.add({
        'Romans.SHX': boxFont,
        'notes.shx': Uint8List(10),
        '../out.shx': boxFont,
        'a.ttf': boxFont,
      }),
      1,
    );
    final later = await ShxFonts(supportDirectory: () async => dir).loader();
    expect(later('romans.shx'), boxFont);
    for (final name in ['notes.shx', '../out.shx', 'a.ttf', 'x.shx']) {
      expect(later(name), isNull, reason: name);
    }
  });

  test('files beside the drawing come first', () async {
    final fonts = ShxFonts(supportDirectory: () async => dir);
    await fonts.add({'a.shx': boxFont});
    final own = Uint8List(1);
    final find = await fonts.loader((name) => name == 'a.shx' ? own : null);
    expect(find('a.shx'), same(own));
    expect((await fonts.loader((_) => null))('a.shx'), boxFont);
  });

  test('works without a folder until the app quits', () async {
    final fonts = ShxFonts(supportDirectory: () => throw UnsupportedError(''));
    expect(await fonts.add({'a.shx': boxFont}), 1);
    expect((await fonts.loader())('a.shx'), boxFont);
    expect((await fonts.loader())('b.shx'), isNull);
  });

  testWidgets('added from the File menu, for the open drawing too', (t) async {
    final drawing = File('${dir.path}/plan.dxf')
      ..writeAsBytesSync(
        encodeDxf(
          CadDrawing(
            textStyles: {'S': const CadTextStyle('S', font: 'romans.shx')},
            modelSpace: [line(0, 0, 10, 0)],
          ),
        ),
      );
    final picked = Directory('${dir.path}/picked')..createSync();
    final font = File('${picked.path}/romans.shx')..writeAsBytesSync(boxFont);
    final other = File('${picked.path}/other.shx')..writeAsBytesSync([1, 2]);
    var pick = [other.path];
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(_pathProvider, (call) async => dir.path);
    m.setMockMethodCallHandler(_fileSelector, (call) async => pick);
    addTearDown(() {
      m.setMockMethodCallHandler(_pathProvider, null);
      m.setMockMethodCallHandler(_fileSelector, null);
    });

    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), startupFile: drawing.path),
    );
    await waitFor(t, find.byType(CadView));
    await settle(t);
    final c = controllerOf(t);
    expect(c.drawing.fonts, isEmpty);

    Future<void> add() async {
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text('Add SHX fonts…'));
      await drain(t);
    }

    await add();
    expect(find.text('None of those files is an SHX font'), findsOneWidget);
    pick = [];
    await add();
    pick = [font.path, other.path];
    await add();
    await waitUntil(t, () => c.drawing.fonts.isNotEmpty);
    expect(c.drawing.fonts.keys, ['romans.shx']);
    expect(File('${dir.path}/fonts/romans.shx').existsSync(), isTrue);
    await t.pump(const Duration(seconds: 5));
    await settle(t);
    expect(find.text('1 SHX font added'), findsOneWidget);
  });
}
