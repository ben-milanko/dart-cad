import 'dart:io';

import 'package:dartcad/src/linked_files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late String root;

  File put(String path) => File('$root/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(path);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('links');
    root = dir.path;
    put('job/main.dxf');
    put('job/Plate.dxf');
    put('job/parts/arm.dwg');
    put('shared/bolt.dxf');
    put('shared/std/nut.dxf');
    put('secret/key.dxf');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('finds files in the folder of the drawing and inside of it', () {
    final files = LinkedFiles('$root/job/main.dxf', const []);
    // Case-insensitive volumes may resolve the supplied spelling directly.
    expect(
      FileSystemEntity.identicalSync(
        files.locate(r'.\plate.DXF', null)!,
        '$root/job/Plate.dxf',
      ),
      isTrue,
    );
    expect(files.locate(r'parts\arm', null), '$root/job/parts/arm.dwg');
    expect(files.locate('/gone/away/Plate.dxf', null), '$root/job/Plate.dxf');
    expect(files.locate(r'C:\work\Plate.dxf', null), '$root/job/Plate.dxf');
    // From the file it is in, then from the drawing.
    expect(
      files.locate('../Plate.dxf', '$root/job/parts/arm.dwg'),
      '$root/job/Plate.dxf',
    );
    expect(files.locate('none.dxf', null), isNull);
    expect(files.locate('', null), isNull);
    expect(files.read('$root/job/Plate.dxf'), isNotNull);
    expect(files.read('$root/job/none.dxf'), isNull);
  });

  test('reads elsewhere only where the person picked a file', () {
    final before = LinkedFiles('$root/job/main.dxf', const []);
    expect(before.locate(r'..\shared\bolt.dxf', null), isNull);
    expect(before.isOutside(r'..\shared\bolt.dxf'), isTrue);
    expect(before.isOutside('Plate.dxf'), isFalse);
    expect(before.isOutside('none.dxf'), isFalse);
    expect(before.isOutside(r'\\server\share\x.dxf'), isTrue);
    expect(before.isOutside(''), isFalse);

    final after = LinkedFiles('$root/job/main.dxf', ['$root/shared/bolt.dxf']);
    expect(after.locate(r'..\shared\bolt.dxf', null), '$root/shared/bolt.dxf');
    expect(
      after.locate(r'std\nut.dxf', '$root/shared/bolt.dxf'),
      '$root/shared/std/nut.dxf',
    );
    expect(after.locate('$root/secret/key.dxf', null), isNull);
    expect(after.locate(r'..\shared\..\secret\key.dxf', null), isNull);
    // One that isn't saved has no folder.
    expect(
      LinkedFiles(null, const []).locate('$root/job/Plate.dxf', null),
      isNull,
    );
  });

  test('names files from the folder of the drawing', () {
    expect(linkPath('/a/job/main.dxf', '/a/job/plate.dxf'), r'.\plate.dxf');
    expect(linkPath('/a/job/main.dxf', '/a/job/p/x.dxf'), r'.\p\x.dxf');
    expect(linkPath('/a/job/main.dxf', '/a/std/x.dxf'), r'..\std\x.dxf');
    expect(linkPath('/a/job/main.dxf', '/b/x.dxf'), '/b/x.dxf');
    expect(linkPath(null, '/b/x.dxf'), '/b/x.dxf');
    expect(linkPath(r'C:\j\m.dxf', r'C:\s\x.dxf'), r'..\s\x.dxf');
    expect(linkPath(r'C:\j\m.dxf', r'D:\s\x.dxf'), 'D:/s/x.dxf');
  });

  test('tells when a file was written', () async {
    expect((await stampOf('$root/job/main.dxf'))!.$2, 12);
    expect(await stampOf('$root/job/none.dxf'), isNull);
  });
}
