import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartcad/src/safe_save.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _bytes(String s) => utf8.encode(s);

void main() {
  late Directory dir;
  late Directory support;
  late SafeSaver saver;
  setUp(() {
    final root = Directory.systemTemp.createTempSync('dartcad_save');
    dir = Directory('${root.path}/drawings')..createSync();
    support = Directory('${root.path}/support')..createSync();
    saver = SafeSaver(supportDirectory: () async => support);
    addTearDown(() => root.deleteSync(recursive: true));
  });

  File file(String name, [String? content]) {
    final f = File('${dir.path}/$name');
    if (content != null) f.writeAsStringSync(content);
    return f;
  }

  List<String> names(Directory d) => [
    for (final f in d.listSync(recursive: true).whereType<File>())
      f.uri.pathSegments.last,
  ];

  /// Permissions the umask takes from a copy, so the swap isn't used.
  File openToAll(String name, String content) {
    final f = file(name, content);
    expect(Process.runSync('chmod', ['666', f.path]).exitCode, 0);
    return f;
  }

  test('writes a new file', () async {
    final f = file('new.dxf');
    await saver.write(f.path, _bytes('new'));
    expect(f.readAsStringSync(), 'new');
    expect(names(dir), ['new.dxf']);
  });

  test('replaces a file and leaves nothing behind', () async {
    final f = file('a b é.dxf', 'a longer original');
    await saver.write(f.path, _bytes('new'));
    expect(f.readAsStringSync(), 'new');
    expect(names(dir), ['a b é.dxf']);
    expect(names(support), isEmpty);
  });

  test('swaps the file instead of writing over it', () async {
    final f = file('a.dxf', 'original');
    // A second name for the original's data shows whether it was touched.
    final link = '${dir.path}/other';
    expect(Process.runSync('ln', [f.path, link]).exitCode, 0);
    await saver.write(f.path, _bytes('new'));
    expect(f.readAsStringSync(), 'new');
    expect(File(link).readAsStringSync(), 'original');
  }, testOn: '!windows');

  test('keeps permissions and symbolic links', () async {
    final f = file('a.dxf', 'original');
    Process.runSync('chmod', ['600', f.path]);
    final link = Link('${dir.path}/link.dxf')..createSync(f.path);
    await saver.write(link.path, _bytes('new'));
    expect(link.targetSync(), f.path);
    expect(f.readAsStringSync(), 'new');
    expect(f.statSync().mode & 0x1ff, 0x180);
  }, testOn: '!windows');

  test('writes in place when a swap would lose permissions', () async {
    final f = openToAll('a.dxf', 'a longer original');
    await saver.write(f.path, _bytes('new'));
    expect(f.readAsStringSync(), 'new');
    expect(f.statSync().mode & 0x1ff, 0x1b6);
    expect(names(dir), ['a.dxf']);
    expect(names(support), isEmpty);
  }, testOn: '!windows');

  test('without room for a copy, the original is left alone', () async {
    final f = openToAll('a.dxf', 'original');
    // macOS preserves permissions on copy even with a restrictive umask.
    // Block the swap directly to exercise the fallback on every filesystem.
    Directory('${dir.path}/.a.dxf.$pid.tmp').createSync();
    final blocked = File('${support.path}/unfinished_saves')..createSync();
    await expectLater(
      saver.write(f.path, _bytes('new')),
      throwsA(isA<FileSystemException>()),
    );
    expect(f.readAsStringSync(), 'original');

    // A failed save doesn't stop the next one.
    blocked.deleteSync();
    await saver.write(f.path, _bytes('new'));
    expect(f.readAsStringSync(), 'new');
  }, testOn: '!windows');

  test('saves of one file run in turn', () async {
    final f = file('a.dxf', 'original');
    final big = 'x' * 1000000;
    await Future.wait([
      saver.write(f.path, _bytes(big)),
      saver.write(f.path, _bytes('last')),
    ]);
    expect(f.readAsStringSync(), 'last');
  });

  group('after a save in place was cut short', () {
    for (final (what, content) in [
      ('nothing', ''),
      ('the beginning', 'new con'),
      ('zeros after the beginning', 'new\x00\x00\x00'),
    ]) {
      test('$what written: opening finishes it', () async {
        final f = file('a.dxf', content);
        await saver.keep(f.resolveSymbolicLinksSync(), _bytes('new content'));
        await saver.finishInterrupted(f.path);
        expect(f.readAsStringSync(), 'new content');
        expect(names(support), isEmpty);
      });
    }

    test('a file changed since, or another file, is left alone', () async {
      final f = file('a.dxf', 'edited elsewhere');
      final other = file('b.dxf', '');
      await saver.keep(f.resolveSymbolicLinksSync(), _bytes('new content'));
      await saver.finishInterrupted(f.path);
      await saver.finishInterrupted(other.path);
      await saver.finishInterrupted('${dir.path}/missing.dxf');
      expect(f.readAsStringSync(), 'edited elsewhere');
      expect(other.readAsStringSync(), '');
      expect(names(support), hasLength(1));

      // The next save of it clears the copy.
      await saver.write(f.path, _bytes('saved'));
      expect(names(support), isEmpty);
    });
  });
}
