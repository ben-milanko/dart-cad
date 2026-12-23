import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartcad/src/file_access.dart';
import 'package:dartcad/src/open_session.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('dartcad/file_access');
  late Directory dir;
  late InMemorySharedPreferencesAsync prefs;

  String file(String name) =>
      (File('${dir.path}/$name')..writeAsBytesSync([0])).path;

  void stored(Map<String, Object> data) {
    prefs = InMemorySharedPreferencesAsync.withData(data);
    SharedPreferencesAsyncPlatform.instance = prefs;
  }

  Future<Object?> bookmarks() async => switch (await prefs.getString(
    'fileBookmarks',
    const SharedPreferencesOptions(),
  )) {
    final text? => jsonDecode(text),
    _ => null,
  };

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    dir = Directory.systemTemp.createTempSync('dartcad_access');
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
    SharedPreferencesAsyncPlatform.instance = null;
    dir.deleteSync(recursive: true);
  });

  test('files open again after a restart, also when moved', () async {
    final a = file('a.dwg'), moved = file('moved.dwg'), old = '${dir.path}/b';
    stored({
      'openWindows': [
        jsonEncode({
          'files': [a, old],
          'shown': old,
        }),
      ],
      'recentFiles': [old, a, '${dir.path}/gone.dwg'],
      'fileBookmarks': jsonEncode({a: 'A', old: 'B', '/unused.dwg': 'C'}),
    });
    final asked = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add(call.arguments);
      return switch (call.arguments) {
        'A' => {'path': a},
        'B' => {'path': moved, 'bookmark': 'B2'},
        _ => null,
      };
    });
    final access = await FileAccess.load();
    final recents = await RecentFiles.load(access);
    final session = await OpenSession.load(access);
    access.keepOnly([recents.paths, session.paths]);
    await pumpEventQueue();
    expect(recents.paths, [moved, a]);
    expect(session.paths, [a, moved]);
    expect(session.windows.single.active, moved);
    // Each once, though both lists have it.
    expect(asked, unorderedEquals(['A', 'B']));
    expect(await bookmarks(), {a: 'A', moved: 'B2'});

    // And the time after that, by its new name.
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => {'path': call.arguments == 'A' ? a : moved},
    );
    final again = await FileAccess.load();
    final recent = await RecentFiles.load(again);
    final next = await OpenSession.load(again);
    again.keepOnly([recent.paths, next.paths]);
    expect(recent.paths, [moved, a]);
    expect(next.paths, [a, moved]);
    expect(next.windows.single.active, moved);
  });

  test('an opened file is remembered, once', () async {
    stored({});
    var made = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'bookmark');
      if (call.arguments == '/no.dwg') throw PlatformException(code: 'no');
      made++;
      return 'new';
    });
    final recents = await RecentFiles.load(await FileAccess.load());
    recents
      ..add('/a.dwg')
      ..add('/a.dwg')
      ..add('/no.dwg');
    await pumpEventQueue();
    recents.add('/a.dwg');
    await pumpEventQueue();
    expect(made, 1);
    expect(await bookmarks(), {'/a.dwg': 'new'});
  });

  test('waits for a file that was just saved, but not for ever', () async {
    stored({});
    final made = Completer<String>();
    messenger.setMockMethodCallHandler(channel, (_) => made.future);
    final recents = await RecentFiles.load(await FileAccess.load());
    await recents.settled();
    recents.add('/a.dwg');
    var settled = false;
    final wait = recents.settled().then((_) => settled = true);
    await pumpEventQueue();
    expect(settled, isFalse);
    made.complete('new');
    await wait;
    expect(await bookmarks(), {'/a.dwg': 'new'});

    messenger.setMockMethodCallHandler(channel, (_) => Completer().future);
    recents.add('/slow.dwg');
    await recents.settled();
  });

  test('without a usable bookmark the path is tried', () async {
    final a = file('a.dwg');
    stored({
      'openWindows': [
        jsonEncode({
          'files': [a],
          'shown': null,
        }),
      ],
      'fileBookmarks': jsonEncode({a: 'A'}),
    });
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'file_access'),
    );
    expect((await OpenSession.load(await FileAccess.load())).paths, [a]);
    stored({
      'openWindows': [
        jsonEncode({
          'files': [a],
          'shown': null,
        }),
      ],
      'fileBookmarks': 'not JSON',
    });
    expect((await OpenSession.load(await FileAccess.load())).paths, [a]);
  });

  test('a file that can\'t be read just now is not forgotten', () async {
    final a = file('a.dwg');
    // Reading a folder fails otherwise than reading what isn't there.
    final odd = Directory('${dir.path}/odd.dwg')..createSync();
    final files = [a, odd.path, '${dir.path}/gone.dwg'];
    stored({
      'openWindows': [
        jsonEncode({'files': files, 'shown': odd.path}),
      ],
      'fileBookmarks': jsonEncode({for (final f in files) f: 'old'}),
    });
    var works = false, asked = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'bookmark') return 'new';
      asked++;
      if (!works) throw PlatformException(code: 'file_access');
      return {'path': a};
    });
    final access = await FileAccess.load();
    final recents = await RecentFiles.load(access);
    final session = await OpenSession.load(access);
    access.keepOnly([recents.paths, session.paths]);
    expect(session.paths, [a, odd.path]);
    expect(session.windows.single.active, odd.path);
    await pumpEventQueue();
    expect(await bookmarks(), {a: 'old', odd.path: 'old'});

    // Picked again, it gets a bookmark that works.
    await access.keep(odd.path);
    expect(await bookmarks(), {a: 'old', odd.path: 'new'});

    // Asked for again, it is tried again, until that works.
    asked = 0;
    works = true;
    await recents.restore(a);
    await recents.restore(a);
    expect(asked, 1);
    await access.keep(a);
    expect(await bookmarks(), {a: 'old', odd.path: 'new'});
  });

  test('other systems need none', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    messenger.setMockMethodCallHandler(channel, (_) => fail('asked'));
    final access = await FileAccess.load();
    await access.keep('/a.dwg');
    expect(await access.restore('/a.dwg'), '/a.dwg');
  });
}
