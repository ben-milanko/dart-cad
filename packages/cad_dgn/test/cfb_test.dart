import 'dart:typed_data';

import 'package:cad_dgn/src/cfb.dart';
import 'package:cad_dgn/src/cfb_writer.dart';
import 'package:test/test.dart';

import 'dgn_builders.dart';

Uint8List _bytes(int n, int seed) =>
    Uint8List.fromList([for (var i = 0; i < n; i++) (i * 7 + seed) & 0xFF]);

void main() {
  test('reads small (mini stream) and large (FAT) streams by path', () {
    final small = _bytes(100, 1);
    final tiny = _bytes(10, 2);
    final big = _bytes(5000, 3);
    final f = CfbFile.open(
      buildCfb({'a/b/small': small, 'a/tiny': tiny, 'big': big}),
    );
    expect(
      f.streams.map((s) => s.path),
      unorderedEquals(['a/b/small', 'a/tiny', 'big']),
    );
    expect(f.entry('a/b/small')!.isStream, isTrue);
    expect(f.entry('a')!.type, 1);
    expect(f.entries.first.type, 5);
    expect(f.read(f.entry('a/b/small')!), small);
    expect(f.read(f.entry('a/tiny')!), tiny);
    expect(f.read(f.entry('big')!), big);
    expect(f.entry('missing'), isNull);
  });

  test('FAT sectors listed through a DIFAT sector', () {
    final big = _bytes(9000, 4);
    final f = CfbFile.open(
      buildCfb({'s': big, 't': _bytes(70, 5)}, difat: true),
    );
    expect(f.read(f.entry('s')!), big);
    expect(f.read(f.entry('t')!), _bytes(70, 5));
  });

  test('a stream with no mini stream data reads empty', () {
    final f = CfbFile.open(buildCfb({'empty': Uint8List(0)}));
    expect(f.read(f.entry('empty')!), isEmpty);
  });

  test('isCfb checks the signature', () {
    expect(CfbFile.isCfb(Uint8List(4)), isFalse);
    expect(CfbFile.isCfb(buildCfb({'x': _bytes(1, 0)})), isTrue);
    final bad = buildCfb({'x': _bytes(1, 0)})..[7] = 0;
    expect(CfbFile.isCfb(bad), isFalse);
  });

  test('malformed compound files throw CfbFormatException', () {
    expect(
      () => CfbFile.open(Uint8List(600)),
      throwsA(
        isA<CfbFormatException>().having(
          (e) => e.toString(),
          'message',
          contains('not a compound file'),
        ),
      ),
    );
    // Signature but shorter than a header.
    final short = buildCfb({'x': _bytes(1, 0)}).sublist(0, 100);
    expect(() => CfbFile.open(short), throwsA(isA<CfbFormatException>()));
    expect(
      () => CfbFile.open(buildCfb({'x': _bytes(1, 0)}, emptyDirectory: true)),
      throwsA(isA<CfbFormatException>()),
    );
  });

  test('a truncated file reads what is there', () {
    final big = _bytes(6000, 9);
    final full = buildCfb({'big': big, 'small': _bytes(200, 1)});
    // Cut the last sector of the big stream.
    final f = CfbFile.open(Uint8List.sublistView(full, 0, full.length - 700));
    final data = f.read(f.entry('big')!);
    expect(data.length, lessThan(big.length));
    expect(data.sublist(0, 100), big.sublist(0, 100));
  });

  group('rewriting', () {
    void same(CfbFile a, CfbFile b, Map<String, Uint8List> changed) {
      for (final e in a.entries.where((e) => e.isStream)) {
        expect(
          b.read(b.entry(e.path)!),
          changed[e.path] ?? a.read(e),
          reason: e.path,
        );
      }
    }

    test('swaps small streams for large ones and back', () {
      final a = CfbFile.open(
        buildCfb({
          'A/small': _bytes(100, 1),
          'A/large': _bytes(5000, 2),
          'B/none': Uint8List(0),
          'kept': _bytes(4097, 3),
        }),
      );
      final changed = {
        'A/small': _bytes(9000, 4),
        'A/large': _bytes(65, 5),
        'B/none': _bytes(1, 6),
      };
      final out = rewriteCfb(a, changed);
      expect(out.length % 512, 0);
      final b = CfbFile.open(out);
      expect(b.entries.map((e) => e.path), a.entries.map((e) => e.path));
      same(a, b, changed);
      same(b, CfbFile.open(rewriteCfb(b, const {})), const {});
    });

    test('a file past what its header can list', () {
      final a = CfbFile.open(buildCfb({'big': _bytes(10, 1)}));
      final big = {'big': _bytes(8 << 20, 2)};
      same(a, CfbFile.open(rewriteCfb(a, big)), big);
    });

    test('a new stream needs an empty storage', () {
      final a = CfbFile.open(
        buildCfb({'full/x': _bytes(9, 1)}, storages: ['empty']),
      );
      final b = CfbFile.open(rewriteCfb(a, {'empty/y': _bytes(70, 2)}));
      expect(b.read(b.entry('empty/y')!), _bytes(70, 2));
      for (final path in ['full/y', 'nowhere/y']) {
        expect(
          () => rewriteCfb(a, {path: _bytes(1, 1)}),
          throwsA(isA<CfbFormatException>()),
        );
      }
    });
  });
}
