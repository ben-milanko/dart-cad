import 'dart:io';
import 'dart:ui' as ui;

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/agent/person_only.dart';
import 'package:dartcad/src/dwg_copy.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/viewer_page.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _selector = MethodChannel('plugins.flutter.io/file_selector');
const _paths = MethodChannel('plugins.flutter.io/path_provider');
const _share = MethodChannel('dev.fluttercommunity.plus/share');
const _copy = 'Save a copy…';
const _menu = 'Save as DWG…';

Future<void> chooseDwg(WidgetTester t) async {
  await t.tap(find.byTooltip('File'));
  await settle(t);
  expect(find.text('Save as DXF…'), findsOneWidget);
  await t.tap(find.text(_menu));
  await settle(t);
}

void main() {
  final out = Platform.environment['DWG_PNG'];
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dwg_copy');
    messenger.setMockMethodCallHandler(_paths, (_) async => dir.path);
  });
  tearDown(() {
    for (final ch in [_selector, _paths, _share]) {
      messenger.setMockMethodCallHandler(ch, null);
    }
    dir.deleteSync(recursive: true);
  });
  testWidgets(
    'DWG copy protects the opened file, remembers the warning and leaves Save on DXF',
    (t) async {
      setWindow(t, const Size(1400, 900));
      final source = File('${dir.path}/plan.dwg');
      final drawing = CadDrawing(modelSpace: [line(1, 2, 3, 4)]);
      final bytes = encodeDwg(drawing).bytes;
      source.writeAsBytesSync(bytes);
      final other = File('${dir.path}/earlier.dwg')..writeAsBytesSync(bytes);
      final shared = SharedTools();
      await t.pumpWidget(
        DartCadApp(
          shared: shared,
          recents: RecentFiles.memory(),
          openFiles: [other.path, source.path],
        ),
      );
      await waitFor(t, find.byType(CadView));
      final c = controllerOf(t);
      c.addEntities([line(2, 2, 5, 5)]);
      await settle(t);
      final choices = <String>[];
      messenger.setMockMethodCallHandler(_selector, (call) async {
        choices.add((call.arguments as Map)['suggestedName'] as String);
        return switch (choices.length) {
          1 || 2 => source.path,
          3 => other.path,
          4 => '${dir.path}/out',
          5 => null,
          _ => '${dir.path}/other.dxf',
        };
      });
      await chooseDwg(t);
      expect(choices, isEmpty);
      expect(PersonOnly.question, isNotNull);
      expect(find.text('Save a DWG copy?'), findsOneWidget);
      expect(find.textContaining('Saving as DWG is new'), findsOneWidget);
      expect(find.textContaining('Left out'), findsNothing);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(choices, isEmpty);
      expect(c.session.dirty, isTrue);
      await chooseDwg(t);
      await t.tap(find.text(_copy));
      Future<void> expectConflict(String name, int calls) async {
        await settle(t);
        expect(find.text('This file is open'), findsOneWidget);
        expect(PersonOnly.question, isNotNull);
        expect(
          find.descendant(
            of: find.byType(CadAlertDialog),
            matching: find.text(name),
          ),
          findsOneWidget,
        );
        expect(choices, hasLength(calls));
      }

      await expectConflict('plan.dwg', 1);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(choices, hasLength(1));
      expect(c.session.dirty, isTrue);
      expect(source.readAsBytesSync(), bytes);
      expect(find.text('This file is open'), findsNothing);
      expect(PersonOnly.question, isNull);

      await chooseDwg(t);
      await expectConflict('plan.dwg', 2);
      await t.tap(find.text('Choose another name'));
      await expectConflict('earlier.dwg', 3);
      await t.tap(find.text('Choose another name'));
      await waitFor(t, find.text('Saved out.dwg'));
      await settle(t);
      expect(find.textContaining('This file is open'), findsNothing);
      expect(PersonOnly.question, isNull);
      expect(choices, ['plan-2.dwg', 'plan-2.dwg', 'plan-2.dwg', 'plan-3.dwg']);
      expect(other.readAsBytesSync(), bytes);
      expect(source.readAsBytesSync(), bytes);
      expect(
        readDwg(File('${dir.path}/out.dwg').readAsBytesSync()).modelSpace,
        hasLength(2),
      );
      expect(shared.files.map((f) => f.path), contains(source.path));
      expect(tab('plan.dwg'), findsOneWidget);
      expect(c.session.dirty, isFalse);
      await chooseDwg(t);
      expect(choices, hasLength(5));
      expect(find.text(_copy), findsNothing);
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text('Save'));
      await waitFor(t, find.text('Saved other.dxf'));
      expect(choices.last, 'plan.dxf');
      expect(
        readDxf(File('${dir.path}/other.dxf').readAsBytesSync()).modelSpace,
        hasLength(2),
      );
    },
    variant: TargetPlatformVariant.only(.macOS),
  );

  testWidgets(
    'losses and damage share the first prompt and keep the tab dirty after download',
    (t) async {
      final shared = SharedTools();
      setWindow(t, const Size(1400, 900));
      await t.pumpWidget(
        DartCadApp(shared: shared, recents: RecentFiles.memory()),
      );
      await t.tap(find.text('New drawing'));
      await settle(t);
      final c = controllerOf(t);
      c.drawing.omitted.addAll({
        'XRECORD': 80,
        'IMAGE': 2,
        'LAYER OVERRIDE': 2,
        'XDATA': 3,
      });
      c.drawing.simplified.addAll({'NAME': 1, '3DSOLID': 1});
      c.drawing.simplified['SPLINE'] = 1;
      c.drawing.blocks['Link'] = CadBlock(
        'Link',
        isXref: true,
        xrefPath: r'parts\image.dwg',
      );
      c.drawing.diagnostics.add(
        CadDiagnostic(CadDiagnosticLevel.warning, 'damage'),
      );
      c.addEntities([
        const CadPoint(
          CadEntityProps(color: CadTrueColor(0x4433aa)),
          position: CadVec3(1, 2),
        ),
      ]);
      String? name;
      shared.download = (file, downloadName) async {
        name = downloadName;
        expect(file.mimeType, 'image/vnd.dwg');
        expect(
          readDwg(await file.readAsBytes()).block('Link')!.xrefPath,
          r'parts\image.dwg',
        );
        expect(
          readDwg(await file.readAsBytes()).modelSpace.single,
          isA<CadPoint>(),
        );
      };
      await chooseDwg(t);
      for (final message in [
        'Saving as DWG is new',
        'Image ×2',
        'Spline ×1',
        'nearest of 255 standard colors ×1',
        'Viewport layer settings ×2',
        'Renamed items ×1',
        '3D solids kept as edges only ×1',
        'could not be read',
      ]) {
        expect(find.textContaining(message), findsOneWidget, reason: message);
      }
      final text = t
          .widget<Text>(find.textContaining('Saving as DWG is new'))
          .data!;
      expect(
        text,
        endsWith("Data stored by other programs that DartCAD doesn't show ×83"),
      );
      expect(name, isNull);
      await t.tap(find.text(_copy));
      await settle(t);
      expect(name, 'Untitled.dwg');
      expect(c.session.dirty, isTrue);
      await chooseDwg(t);
      expect(find.textContaining('Saving as DWG is new'), findsNothing);
      expect(find.textContaining('Image ×2'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await settle(t);
    },
  );

  for (final (folder, expected) in [
    ('job/out', r'..\parts\frame.dwg'),
    ('other', r'..\job\parts\frame.dwg'),
  ]) {
    testWidgets('a DWG copy in $folder rebases only its own links', (t) async {
      setWindow(t, const Size(1400, 900));
      final part = File('${dir.path}/job/parts/frame.dwg')
        ..createSync(recursive: true);
      part.writeAsBytesSync(
        encodeDwg(CadDrawing(modelSpace: [line(1, 2, 3, 4)])).bytes,
      );
      const stored = r'parts\frame.dwg';
      final host = File('${dir.path}/job/input.dwg');
      final bytes = encodeDwg(
        CadDrawing(
          blocks: {
            'Frame': CadBlock(
              'Frame',
              isXref: true,
              isOverlay: true,
              xrefPath: stored,
            ),
          },
          modelSpace: [
            const CadInsert(
              CadEntityProps(),
              block: 'Frame',
              position: CadVec3(10, 20),
            ),
          ],
        ),
      ).bytes;
      host.writeAsBytesSync(bytes);
      final shared = SharedTools();
      await t.pumpWidget(
        DartCadApp(
          shared: shared,
          recents: RecentFiles.memory(),
          startupFile: host.path,
        ),
      );
      await waitFor(t, find.byType(CadView));
      await drain(t);
      final c = controllerOf(t);
      final original = c.drawing.block('Frame')!;
      final view = c.drawing.modelView;
      c.addEntities([line(5, 6, 7, 8)]);
      await settle(t);
      final revision = c.session.revision;
      final destination = File('${dir.path}/$folder/copy.dwg');
      destination.parent.createSync(recursive: true);
      messenger.setMockMethodCallHandler(
        _selector,
        (_) async => destination.path,
      );
      await chooseDwg(t);
      await t.tap(find.text(_copy));
      await waitFor(t, find.text('Saved copy.dwg'));
      final copy = readDwg(destination.readAsBytesSync());
      final link = copy.block('Frame')!;
      expect(link.xrefPath, expected);
      expect(link.isOverlay, isTrue);
      expect(link.entities, isEmpty);
      expect(copy.modelSpace, hasLength(2));
      expect(c.drawing.block('Frame'), same(original));
      expect(original.xrefPath, stored);
      expect(c.drawing.modelView, same(view));
      expect(host.readAsBytesSync(), bytes);
      expect(shared.files.single.path, host.path);
      expect(c.session.revision, revision);
      expect(c.session.dirty, isFalse);
      expect(c.undo(), isTrue);
      expect(c.drawing.modelSpace, hasLength(1));
      await t.pumpWidget(const SizedBox());
    }, variant: TargetPlatformVariant.only(.macOS));
  }

  testWidgets('missing DWG links are reported after writing the copy', (
    t,
  ) async {
    setWindow(t, const Size(1400, 900));
    final host = File('${dir.path}/main.dwg');
    host.writeAsBytesSync(
      encodeDwg(
        CadDrawing(
          blocks: {
            'Gone': CadBlock('Gone', isXref: true, xrefPath: 'missing.dwg'),
          },
          modelSpace: [
            const CadInsert(
              CadEntityProps(),
              block: 'Gone',
              position: CadVec3.zero,
            ),
          ],
        ),
      ).bytes,
    );
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), startupFile: host.path),
    );
    await waitFor(t, find.byType(CadView));
    await drain(t);
    final c = controllerOf(t);
    c.addEntities([line(1, 2, 3, 4)]);
    await settle(t);
    final dest = File('${dir.path}/out/copy.dwg');
    dest.parent.createSync();
    messenger.setMockMethodCallHandler(_selector, (_) async => dest.path);
    await chooseDwg(t);
    await t.tap(find.text(_copy));
    await waitFor(
      t,
      find.textContaining(
        'Saved copy.dwg\nCould not verify these reference paths in the copy\nGone',
      ),
    );
    expect(
      readDwg(dest.readAsBytesSync()).block('Gone')!.xrefPath,
      r'..\missing.dwg',
    );
    expect(c.drawing.block('Gone')!.xrefPath, 'missing.dwg');
    expect(c.session.dirty, isTrue);
    await t.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(.macOS));

  testWidgets('DXF in, DWG copy out keeps model geometry and layer names', (
    t,
  ) async {
    final input = File('${dir.path}/in.dxf');
    input.writeAsBytesSync(
      encodeDxf(
        CadDrawing(
          modelSpace: [line(11, 12, 31, 32, 'Grid')],
          layers: {'Grid': const CadLayer('Grid')},
        ),
      ),
    );
    final shared = SharedTools();
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(
      DartCadApp(
        shared: shared,
        recents: RecentFiles.memory(),
        startupFile: input.path,
      ),
    );
    await waitFor(t, find.byType(CadView));
    final target = File('${dir.path}/copy.dwg');
    messenger.setMockMethodCallHandler(_selector, (_) async => target.path);
    await chooseDwg(t);
    await t.tap(find.text(_copy));
    await waitFor(t, find.text('Saved copy.dwg'));
    final drawing = readDwg(target.readAsBytesSync());
    final e = drawing.modelSpace.single as CadLine;
    expect(e.props.layer, 'Grid');
    expect(e.start, const CadVec3(11, 12));
    expect(e.end, const CadVec3(31, 32));
    expect(shared.files.single.path, input.path);
  }, variant: TargetPlatformVariant.only(.macOS));

  testWidgets('phone shares an AC1015 file', (t) async {
    final c = await newDrawing(t, size: const Size(390, 844));
    c.addEntities([line(0, 0, 1, 1)]);
    c.drawing.blocks['Link'] = CadBlock(
      'Link',
      isXref: true,
      xrefPath: 'parts/phone.dwg',
    );
    var sent = false;
    messenger.setMockMethodCallHandler(_share, (call) async {
      final paths = (call.arguments as Map)['paths'] as List;
      final data = File(paths.single as String).readAsBytesSync();
      expect(readDwg(data).block('Link')!.xrefPath, 'parts/phone.dwg');
      sent = readDwg(data).modelSpace.length == 1;
      return 'com.example.saved';
    });
    await chooseDwg(t);
    await t.tap(find.text(_copy));
    await waitUntil(t, () => sent);
    await settle(t);
    expect(c.session.dirty, isFalse);
  });

  if (out != null) {
    setUpAll(() async {
      final fonts =
          '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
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
    for (final width in [1440, 390]) {
      for (final theme in ['light', 'dark']) {
        testWidgets(
          'pictures $theme $width',
          (t) async {
            setWindow(t, Size(width.toDouble(), width == 390 ? 844 : 960));
            const key = ValueKey('picture');
            await t.pumpWidget(
              RepaintBoundary(
                key: key,
                child: DartCadApp(
                  recents: RecentFiles.memory(),
                  preferences: Preferences.memory({themeModeKey: theme}),
                ),
              ),
            );
            await t.tap(find.text('New drawing'));
            await settle(t);
            final c = controllerOf(t);
            c.drawing.omitted.addAll({
              'XRECORD': 80,
              'IMAGE': 2,
              'LAYER OVERRIDE': 2,
              'XDATA': 3,
            });
            c.drawing.simplified.addAll({'NAME': 1, '3DSOLID': 1});
            c.addEntities([
              line(0, 0, 100, 0),
              const CadCircle(
                CadEntityProps(color: CadTrueColor(0x3486db)),
                center: CadVec3(50, 30),
                radius: 20,
              ),
            ]);
            await settle(t);
            Future<void> capture(String label) => t.runAsync(() async {
              final image = await t
                  .renderObject<RenderRepaintBoundary>(find.byKey(key))
                  .toImage(pixelRatio: 1);
              final png = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              File('$out/$theme-$width-$label.png')
                ..parent.createSync(recursive: true)
                ..writeAsBytesSync(png!.buffer.asUint8List());
              image.dispose();
            });
            await t.tap(find.byTooltip('File'));
            await settle(t);
            await capture('menu');
            await t.tap(find.text(_menu));
            await settle(t);
            await capture('dialog');
            await t.tap(find.text('Cancel'));
            await settle(t);
            final answer = chooseAnotherDwgName(
              t.element(find.byType(CadView)),
              'bracket.dwg',
            );
            await settle(t);
            await capture('open');
            await t.tap(find.text('Cancel'));
            await settle(t);
            expect(await answer, isFalse);
          },
          variant: TargetPlatformVariant.only(
            width == 390 ? TargetPlatform.android : TargetPlatform.linux,
          ),
        );
      }
    }
  }
}
