import 'dart:typed_data';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart' show DwgDrawingBuilder;
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

const _lines = 40;

/// Standard tables and [_lines] lines, the last objects in the file.
DwgBuild _drawing(DwgVersion v) {
  final b = DwgBuild(v)..standardTables();
  for (var i = 0; i < _lines; i++) {
    b.add(
      b.entity(DwgType.line, 0x40 + i)
        ..line(CadVec3(i.toDouble(), 0), CadVec3(i.toDouble(), 5)),
    );
  }
  return b;
}

/// An R2010 file whose objects are in two pages of [compressed] data, the
/// second holding only lines.
Uint8List _r2010({bool compressed = true, bool compressSystemPages = false}) {
  final b = _drawing(DwgVersion.r2010);
  final (data, map) = b.objectData();
  final split = map[0x40 + _lines ~/ 2]!;
  return r2004Container(DwgVersion.r2010, [
    SectionSpec(
      'AcDb:Header',
      b.headerSectionR18(0, Uint8List.fromList([9, 8, 7, 6])),
      compressed: compressed,
    ),
    SectionSpec('AcDb:Classes', b.classSectionR18(0), compressed: compressed),
    SectionSpec('AcDb:Handles', objectMapBytes(map), compressed: compressed),
    SectionSpec(
      'AcDb:AcDbObjects',
      data,
      compressed: compressed,
      splitAt: split,
    ),
  ], compressSystemPages: compressSystemPages);
}

/// Addresses of the data pages, in file order: header, classes, handles,
/// then the two object pages.
List<int> _pages(Uint8List bytes) {
  final d = ByteData.sublistView(bytes);
  return [
    for (var at = 0x100; at + 32 <= bytes.length; at++)
      if (d.getUint32(at, Endian.little) ^ 0x4164536B ^ at == 0x4163043B) at,
  ];
}

/// Makes the page at [addr] claim one byte of data, too little to unpack.
void _cutPage(Uint8List bytes, int addr) =>
    ByteData.sublistView(bytes)
        .setUint32(addr + 8, 1 ^ 0x4164536B ^ addr, Endian.little);

/// Where [text] is stored in [bytes].
int _find(Uint8List bytes, List<int> text) {
  for (var at = 0; at + text.length <= bytes.length; at++) {
    var k = 0;
    while (k < text.length && bytes[at + k] == text[k]) {
      k++;
    }
    if (k == text.length) return at;
  }
  fail('not found');
}

/// The section map entry of [name].
ByteData _entry(Uint8List bytes, String name) =>
    ByteData.sublistView(bytes, _find(bytes, [...name.codeUnits, 0]) - 0x20);

String _messages(CadDrawing d) => d.diagnostics.join('\n');

Matcher _refused(String why) => throwsA(
  isA<DwgUnsupportedException>().having(
    (e) => e.message,
    'message',
    contains(why),
  ),
);

/// Sets each byte in [range] to each of a few values and reads the file:
/// it may be refused, but only as [DwgUnsupportedException].
void _sweep(Uint8List bytes, Iterable<int> range) {
  for (final at in range) {
    for (final v in const [0, 1, 0x7F, 0xFF]) {
      final bad = Uint8List.fromList(bytes)..[at] = v;
      try {
        readDwg(bad);
      } on DwgUnsupportedException {
        // Refusing the file is fine.
      } catch (e) {
        fail('byte $at set to $v: $e');
      }
    }
  }
}

void main() {
  group('R2004 container', () {
    test('a damaged object page loses only its own objects', () {
      final bytes = _r2010();
      _cutPage(bytes, _pages(bytes).last);
      final d = readDwg(bytes);
      expect(d.modelSpace, hasLength(_lines ~/ 2));
      expect(d.layers.keys, contains('Walls'));
      expect(
        _messages(d),
        contains('section AcDb:AcDbObjects: 1 of 2 pages damaged'),
      );
    });

    test('damaged classes and header pages are warnings', () {
      final bytes = _r2010();
      final pages = _pages(bytes);
      _cutPage(bytes, pages[0]);
      _cutPage(bytes, pages[1]);
      final d = readDwg(bytes);
      expect(d.modelSpace, hasLength(_lines));
      expect(_messages(d), contains('header section unreadable'));
      expect(_messages(d), contains('classes section unreadable'));
    });

    test('a file with no readable objects is refused, not opened empty', () {
      final bytes = _r2010();
      for (final p in _pages(bytes).skip(3)) {
        _cutPage(bytes, p);
      }
      expect(
        () => readDwg(bytes),
        _refused('section AcDb:AcDbObjects has no readable pages'),
      );
    });

    test('impossible section and page sizes', () {
      for (final compressed in [true, false]) {
        final size = _r2010(compressed: compressed);
        _entry(size, 'AcDb:AcDbObjects').setUint32(4, 0x7FFFFFFF);
        expect(readDwg(size).modelSpace, hasLength(_lines));

        final page = _r2010(compressed: compressed);
        _entry(page, 'AcDb:AcDbObjects').setUint32(0x0C, 0xFFFFFFFF);
        expect(readDwg(page).modelSpace, hasLength(_lines));
      }
    });

    test('pages the section map misplaces are skipped', () {
      // The second page's entry: number, size, then its 64-bit start.
      const second = 0x60 + 16;
      final start = _r2010();
      _entry(start, 'AcDb:AcDbObjects').setUint32(second + 12, 0x7FFFFFFF);
      final d = readDwg(start);
      expect(d.modelSpace, hasLength(_lines ~/ 2));
      expect(_messages(d), contains('starts past the end of the section'));

      final number = _r2010();
      _entry(number, 'AcDb:AcDbObjects').setUint32(second, 999);
      expect(_messages(readDwg(number)), contains('is not in the file'));

      final both = _r2010();
      _entry(both, 'AcDb:AcDbObjects')
        ..setUint32(0x60, 999)
        ..setUint32(second, 999);
      expect(() => readDwg(both), _refused('has no readable pages'));
    });

    test('an empty object map is refused', () {
      final b = _drawing(DwgVersion.r2010);
      final bytes = r2004Container(DwgVersion.r2010, [
        SectionSpec('AcDb:Handles', Uint8List(8)),
        SectionSpec('AcDb:AcDbObjects', b.objectData().$1),
      ]);
      expect(() => readDwg(bytes), _refused('the object map is empty'));
    });

    test('a stray byte in the file header id is ignored', () {
      final bytes = _r2010();
      bytes[0x82] ^= 0x55;
      expect(readDwg(bytes).modelSpace, hasLength(_lines));
    });

    test('damaged class sizes are a warning', () {
      final b = _drawing(DwgVersion.r2010);
      b.classes.add(const ClassDef(500, 'LAYOUT'));
      final (data, map) = b.objectData();
      final classes = b.classSectionR18(0);
      ByteData.sublistView(classes).setInt32(20, -100000, Endian.little);
      final d = readDwg(
        r2004Container(DwgVersion.r2010, [
          SectionSpec('AcDb:Classes', classes),
          SectionSpec('AcDb:Handles', objectMapBytes(map)),
          SectionSpec('AcDb:AcDbObjects', data),
        ]),
      );
      expect(d.modelSpace, hasLength(_lines));
      expect(_messages(d), contains('classes section unreadable'));
    });

    test('no damaged byte outside the object data escapes as an error', () {
      for (final compress in [true, false]) {
        final bytes = _r2010(compressSystemPages: compress);
        final pages = _pages(bytes);
        _sweep(bytes, [
          for (var i = 0x80; i < 0xEC; i++) i,
          for (final p in pages)
            for (var i = p; i < p + 40; i++) i,
          for (
            var i = _find(bytes, 'AcDb:Header'.codeUnits) - 0x48;
            i < bytes.length;
            i++
          )
            i,
        ]);
      }
    });
  });

  group('R2007 container', () {
    // Handles in one section, objects in another; pages are 255-byte
    // codewords from 0x480 on.
    Uint8List file({bool compress = true}) {
      final b = _drawing(DwgVersion.r2007);
      final (data, map) = b.objectData();
      return r2007Container([
        R21SectionSpec('AcDb:Classes', b.classSectionR18(0)),
        R21SectionSpec('AcDb:Handles', objectMapBytes(map)),
        R21SectionSpec('AcDb:AcDbObjects', data),
      ], compressPages: compress);
    }

    test('damaged class sizes are a warning', () {
      final b = _drawing(DwgVersion.r2007);
      final (data, map) = b.objectData();
      final classes = b.classSectionR18(0);
      ByteData.sublistView(classes).setInt32(20, -100000, Endian.little);
      final d = readDwg(
        r2007Container([
          R21SectionSpec('AcDb:Classes', classes),
          R21SectionSpec('AcDb:Handles', objectMapBytes(map)),
          R21SectionSpec('AcDb:AcDbObjects', data),
        ]),
      );
      expect(d.modelSpace, hasLength(_lines));
      expect(_messages(d), contains('classes section unreadable'));
    });

    test('a header section with nothing in it is a warning', () {
      final b = _drawing(DwgVersion.r2007);
      final (data, map) = b.objectData();
      final d = readDwg(
        r2007Container([
          R21SectionSpec('AcDb:Header', Uint8List(64)),
          R21SectionSpec('AcDb:Handles', objectMapBytes(map)),
          R21SectionSpec('AcDb:AcDbObjects', data),
        ]),
      );
      expect(_messages(d), contains('header section unreadable'));
      expect(d.modelSpace, hasLength(_lines));
    });

    test('reads undamaged', () {
      expect(readDwg(file()).modelSpace, hasLength(_lines));
      expect(readDwg(file(compress: false)).modelSpace, hasLength(_lines));
    });

    test('no damaged byte outside the object data escapes as an error', () {
      for (final compress in [true, false]) {
        final bytes = file(compress: compress);
        _sweep(bytes, [
          for (var i = 0x80; i < 0x80 + 0x300; i++) i,
          for (var i = 0x480; i < bytes.length; i++) i,
        ]);
      }
    });
  });

  group('R2000 container', () {
    test('a damaged locator count or number still finds the objects', () {
      for (final count in [0, -1, 0x7FFFFFFF]) {
        final bytes = _drawing(DwgVersion.r2000).toR15Bytes();
        ByteData.sublistView(bytes).setInt32(0x15, count, Endian.little);
        expect(readDwg(bytes).modelSpace, hasLength(_lines));
      }
      final bytes = _drawing(DwgVersion.r2000).toR15Bytes();
      expect(bytes[0x19 + 18], 2);
      bytes[0x19 + 18] = 77;
      expect(readDwg(bytes).modelSpace, hasLength(_lines));
    });

    test('locators that point outside the file', () {
      Uint8List withSeeker(int record, int address) {
        final bytes = _drawing(DwgVersion.r2000).toR15Bytes();
        expect(bytes[0x19 + record * 9], record);
        ByteData.sublistView(bytes)
            .setInt32(0x19 + record * 9 + 1, address, Endian.little);
        return bytes;
      }

      expect(() => readDwg(withSeeker(2, -5)), _refused('outside the file'));
      expect(
        () => readDwg(withSeeker(2, 0x7FFFFFF0)),
        _refused('the object map is empty'),
      );
      expect(readDwg(withSeeker(0, -500)).modelSpace, hasLength(_lines));
      final d = readDwg(withSeeker(1, -500));
      expect(d.modelSpace, hasLength(_lines));
      expect(_messages(d), contains('classes section unreadable'));
    });
  });

  group('objects', () {
    CadDrawing build(DwgBuild b) => DwgDrawingBuilder(b.toFile()).build();

    test('a polyline with an impossible vertex count is skipped', () {
      final b = _drawing(DwgVersion.r2000);
      b.add(
        b.entity(DwgType.lwpolyline, 0x90)
          ..d.bs(0)
          ..d.bl(0x7FFFFFFF),
      );
      final d = build(b);
      expect(d.modelSpace, hasLength(_lines));
      expect(_messages(d), contains('2147483647 vertices'));
    });

    test('hatch arcs with impossible angles', () {
      CadDrawing hatch(double start, double end) {
        final b = _drawing(DwgVersion.r2000);
        final o = b.entity(DwgType.hatch, 0x90);
        o.d
          ..bd(0)
          ..bd3(CadVec3.unitZ);
        o.tv('SOLID');
        o.d
          ..bit(true)
          ..bit(false)
          ..bl(1)
          ..bl(1)
          ..bl(1)
          ..rc(2)
          ..rd2(CadVec3.zero)
          ..bd(1)
          ..bd(start)
          ..bd(end)
          ..bit(true)
          ..bl(0)
          ..bs(0)
          ..bs(0);
        b.add(o);
        return build(b);
      }

      // Adding full turns to this one would never end.
      final huge = hatch(1e300, 0).modelSpace.whereType<CadHatch>().single;
      expect(huge.loops.single, isNotEmpty);
      final nan = hatch(double.nan, 0);
      expect(nan.modelSpace, hasLength(_lines));
      expect(_messages(nan), contains('hatch arc angle'));
    });
  });
}
