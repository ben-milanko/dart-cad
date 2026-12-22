import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dwg/src/bit_reader.dart';
import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart' show openDwgContainer;
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_dwg/src/r2004.dart';
import 'package:cad_dwg/src/r2007.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';
import 'support/header_writer.dart';

/// A small drawing: standard tables, a layout class and a line.
DwgBuild sample(DwgVersion v) {
  final b = DwgBuild(v)..standardTables();
  b.classes.addAll(const [
    ClassDef(500, 'LAYOUT'),
    ClassDef(501, 'WIPEOUT', isEntity: true),
  ]);
  b.layout(0x30, 'Sheet', 1, H.paper, type: 500);
  b.add(
    b.entity(DwgType.line, 0x40)
      ..line(const CadVec3(0, 0), const CadVec3(3, 4)),
  );
  return b;
}

void expectSample(CadDrawing d, DwgVersion v) {
  expect(d.format, CadFormat.dwg);
  expect(d.version, v.tag);
  expect(d.layers.keys, containsAll(['0', 'Walls']));
  expect((d.modelSpace.single as CadLine).end, const CadVec3(3, 4));
  expect(d.layouts.single.name, 'Sheet');
}

/// R2004-style sections for [b].
List<SectionSpec> r2004Sections(
  DwgBuild b, {
  int maint = 0,
  bool compressed = false,
  bool split = false,
}) {
  final (data, map) = b.objectData();
  return [
    SectionSpec(
      'AcDb:Header',
      b.headerSectionR18(maint, Uint8List.fromList([9, 8, 7, 6])),
      compressed: compressed,
    ),
    SectionSpec(
      'AcDb:Classes',
      b.classSectionR18(maint),
      compressed: compressed,
    ),
    SectionSpec('AcDb:Handles', objectMapBytes(map), compressed: compressed),
    SectionSpec(
      'AcDb:AcDbObjects',
      data,
      compressed: compressed,
      splitAt: split ? data.length ~/ 2 + 1 : null,
      pageSize: split ? data.length ~/ 2 + 1 : 0x7400,
    ),
  ];
}

void main() {
  group('readDwg', () {
    test('rejects short and unknown files', () {
      expect(
        () => readDwg(Uint8List(10)),
        throwsA(isA<DwgUnsupportedException>()),
      );
      final pre = Uint8List(0x100)..setAll(0, 'AC1009'.codeUnits);
      expect(
        () => readDwg(pre),
        throwsA(
          isA<DwgUnsupportedException>().having(
            (e) => e.toString(),
            'message',
            contains('pre-R13'),
          ),
        ),
      );
    });

    test('a container that cannot be read is unsupported', () {
      final bad = Uint8List(0x200)..setAll(0, 'AC1018'.codeUnits);
      expect(
        () => readDwg(bad),
        throwsA(
          isA<DwgUnsupportedException>().having(
            (e) => e.message,
            'message',
            contains('bad R2004 file header'),
          ),
        ),
      );
    });

    test('version helpers', () {
      expect(DwgVersion.fromTag('AC1015'), DwgVersion.r2000);
      expect(DwgVersion.fromTag('AC9999'), isNull);
      expect(DwgVersion.r2000.compareTo(DwgVersion.r2004), lessThan(0));
      expect(DwgVersion.r2018.toString(), 'R2018 (AC1032)');
      expect(DwgVersion.r2013.isR2013Plus, isTrue);
      expect(DwgVersion.r2010.isR2018Plus, isFalse);
    });
  });

  test('code page numbers', () {
    String? name(int n) =>
        DwgBuild(DwgVersion.r2000, codepage: n).toFile().codepageName;
    expect(dwgCodePageNames, hasLength(46));
    expect(name(0), isNull);
    expect(name(-1), isNull);
    expect(name(46), isNull);
    expect(name(23), 'mac-roman');
    expect(name(28), 'ANSI_1250');
    expect(name(37), 'ANSI_874');
    expect(name(44), 'ANSI_1258');
  });

  group('R13-R15 container', () {
    for (final v in [DwgVersion.r13, DwgVersion.r14, DwgVersion.r2000]) {
      test('$v reads end to end', () {
        final b = sample(v);
        final bytes = b.toR15Bytes();
        expectSample(readDwg(bytes), v);
        final f = readR15Container(bytes, v);
        expect(f.codepage, 30);
        expect(f.headerVars, [1, 2, 3, 4]);
        expect(f.classes[500]!.dxfName, 'LAYOUT');
        expect(f.classes[500]!.cppName, 'AcDbLAYOUT');
        expect(f.classes[500]!.appName, 'ObjectDBX Classes');
        expect(f.classes[501]!.isEntity, isTrue);
        expect(f.warnings, isEmpty);
      });
    }

    test('8-bit text decodes with the header code page', () {
      CadDrawing read(DwgVersion v, int codepage, List<int> name) {
        final b = DwgBuild(v, codepage: codepage)..standardTables();
        b.layer(0x60, String.fromCharCodes(name));
        return readDwg(b.toR15Bytes(headerVars: headerVarBytes(v)));
      }

      const wall = [0xD1, 0xF2, 0xE5, 0xED, 0xE0];
      for (final v in [DwgVersion.r13, DwgVersion.r14, DwgVersion.r2000]) {
        final d = read(v, 29, wall);
        expect(d.layers.keys, contains('Стена'), reason: '$v');
        expect(d.diagnostics, isEmpty);
      }
      const v = DwgVersion.r2000;
      expect(
        read(v, 27, [0x91, 0xE2, 0xA5, 0xAD, 0xA0]).layers.keys,
        contains('Стена'),
      );
      expect(read(v, 30, [0x80]).layers.keys, contains('€'));
      // No page, and one outside the table: Windows-1252.
      for (final n in [0, 99]) {
        final d = read(v, n, [0x80]);
        expect(d.layers.keys, contains('€'));
        expect(d.diagnostics, isEmpty);
      }
      for (final (n, bytes, name) in [
        (38, [0x95, 0x5C], '表'),
        (39, [0xC7, 0xBD], '墙'),
        (31, [0xC7, 0xBD], '墙'),
        (40, [0xBA, 0xAE], '벽'),
        (41, [0xC0, 0xF0], '牆'),
      ]) {
        final d = read(v, n, bytes);
        expect(d.layers.keys, contains(name));
        expect(d.diagnostics, isEmpty);
      }
      expect(
        read(v, 30, latin1.encode(r'\M+5C7BD')).layers.keys,
        contains('墙'),
      );
      // Johab has no table, so it is only reported.
      expect(
        read(v, 42, [0x95, 0xC7]).diagnostics.single.message,
        contains('code page ANSI_1361 is not supported'),
      );
    });

    test('missing sections', () {
      final b = sample(DwgVersion.r2000);
      final noClasses = b.toR15Bytes(withClasses: false, withHeader: false);
      final f = readR15Container(noClasses, DwgVersion.r2000);
      expect(f.warnings, ['no classes section locator']);
      expect(f.headerVars, isNull);
      expect(
        () => readDwg(b.toR15Bytes(withMap: false)),
        throwsA(
          isA<DwgUnsupportedException>().having(
            (e) => e.message,
            'message',
            contains('no object map'),
          ),
        ),
      );
    });

    test('truncated header and classes are tolerated', () {
      final b = sample(DwgVersion.r2000);
      final bytes = b.toR15Bytes();
      // Point the header seeker at the very end, and the class seeker at a
      // size field that is unreadable.
      final bd = ByteData.sublistView(bytes);
      for (var p = 0x19; p < 0x19 + 27; p += 9) {
        if (bytes[p] == 0) {
          bd.setUint32(p + 1, bytes.length - 18, Endian.little);
        }
        if (bytes[p] == 1) {
          bd.setUint32(p + 1, bytes.length - 18, Endian.little);
        }
      }
      final f = readR15Container(bytes, DwgVersion.r2000);
      expect(f.headerVars, isNull);
      expect(f.warnings.single, startsWith('classes section unreadable'));

      // A header whose size overruns the file.
      final big = b.toR15Bytes();
      ByteData.sublistView(big).setUint32(0x80 + 16, 0xFFFFFF, Endian.little);
      expect(readR15Container(big, DwgVersion.r2000).headerVars, isNull);
    });

    test('a class section size past the end of the file is a warning', () {
      final b = sample(DwgVersion.r2000);
      final bytes = b.toR15Bytes();
      // The classes start 20 bytes before the end: the size field is
      // readable but the bit limit it implies lies past the data.
      final bd = ByteData.sublistView(bytes);
      for (var p = 0x19; p < 0x19 + 27; p += 9) {
        if (bytes[p] == 1) {
          bd.setUint32(p + 1, bytes.length - 20, Endian.little);
        }
      }
      final f = readR15Container(bytes, DwgVersion.r2000);
      expect(f.warnings.single, startsWith('classes section unreadable'));
    });
  });

  group('object map', () {
    test('multiple sections, negative offset deltas', () {
      final map = {1: 500, 2: 100, 5: 300, 0x400: 10, 0x401: 90000};
      final bytes = objectMapBytes(map, perSection: 2);
      expect(readObjectMap(bytes, 0), map);
    });

    test('a truncated section warns', () {
      final w = <String>[];
      // Section size 5: two bytes of size, then 0x81 0x81 0x81 (an MC that
      // never terminates within the section).
      final bytes = Uint8List.fromList([0, 5, 0x81, 0x81, 0x81, 0, 0, 0, 2]);
      expect(readObjectMap(bytes, 0, warnings: w), isEmpty);
      expect(w.single, contains('truncated'));
      expect(readObjectMap(bytes, 0, end: 1), isEmpty);
    });
  });

  group('R2004 container', () {
    for (final v in [
      DwgVersion.r2004,
      DwgVersion.r2010,
      DwgVersion.r2013,
      DwgVersion.r2018,
    ]) {
      test('$v reads end to end', () {
        final b = sample(v);
        final bytes = r2004Container(v, r2004Sections(b));
        expectSample(readDwg(bytes), v);
        final f = openDwgContainer(bytes, v);
        expect(f.headerVars, [9, 8, 7, 6]);
        expect(f.codepage, 30);
        expect(f.classes[500]!.dxfName, 'LAYOUT');
        expect(f.classes[501]!.isEntity, isTrue);
      });
    }

    test('R2010 with maintenance > 3 has extra size words', () {
      final b = sample(DwgVersion.r2010);
      final bytes = r2004Container(
        DwgVersion.r2010,
        r2004Sections(b, maint: 6),
        maint: 6,
      );
      final f = readR2004Container(bytes, DwgVersion.r2010);
      expect(f.headerVars, [9, 8, 7, 6]);
      expect(f.classes, hasLength(2));
    });

    test('compressed pages and system pages, sections split over pages', () {
      final b = sample(DwgVersion.r2004);
      final bytes = r2004Container(
        DwgVersion.r2004,
        r2004Sections(b, compressed: true, split: true),
        compressSystemPages: true,
      );
      expectSample(readDwg(bytes), DwgVersion.r2004);
      final secs = R2004Sections.open(bytes);
      expect(
        secs.names,
        containsAll(['AcDb:Header', 'AcDb:Classes', 'AcDb:AcDbObjects']),
      );
      expect(secs.section('AcDb:Nope'), isNull);
    });

    test('uncompressed split sections', () {
      final b = sample(DwgVersion.r2004);
      final bytes = r2004Container(
        DwgVersion.r2004,
        r2004Sections(b, split: true),
        gapPage: false,
      );
      expectSample(readDwg(bytes), DwgVersion.r2004);
    });

    test('missing and broken sections', () {
      final b = sample(DwgVersion.r2004);
      final all = r2004Sections(b);
      Uint8List without(String name) => r2004Container(DwgVersion.r2004, [
        for (final s in all)
          if (s.name != name) s,
      ]);
      expect(
        () => readR2004Container(without('AcDb:AcDbObjects'), DwgVersion.r2004),
        throwsA(isA<DwgFormatException>()),
      );
      expect(
        () => readR2004Container(without('AcDb:Handles'), DwgVersion.r2004),
        throwsA(isA<DwgFormatException>()),
      );
      final noClasses = readR2004Container(
        without('AcDb:Classes'),
        DwgVersion.r2004,
      );
      expect(noClasses.classes, isEmpty);
      expect(
        readR2004Container(without('AcDb:Header'), DwgVersion.r2004).headerVars,
        isNull,
      );

      // Encrypted classes become a warning.
      final enc = r2004Container(DwgVersion.r2004, [
        for (final s in all)
          s.name == 'AcDb:Classes'
              ? SectionSpec(s.name, s.data, encrypted: true)
              : s,
      ]);
      final f = readR2004Container(enc, DwgVersion.r2004);
      expect(f.warnings.single, contains('encrypted'));

      // A header section whose size overruns.
      final hv = Uint8List(32);
      ByteData.sublistView(hv).setUint32(16, 1000, Endian.little);
      final badHv = r2004Container(DwgVersion.r2004, [
        for (final s in all)
          s.name == 'AcDb:Header' ? SectionSpec(s.name, hv) : s,
      ]);
      expect(readR2004Container(badHv, DwgVersion.r2004).headerVars, isNull);

      expect(
        () => R2004Sections.open(Uint8List(0x80)),
        throwsA(isA<DwgFormatException>()),
      );
      expect(
        () => R2004Sections.open(
          r2004Container(DwgVersion.r2004, all, dropSectionMap: true),
        ),
        throwsA(
          isA<DwgFormatException>().having(
            (e) => e.toString(),
            'text',
            contains('section map page missing'),
          ),
        ),
      );
    });
  });

  group('R2007 container', () {
    List<R21SectionSpec> sections(DwgBuild b, {bool interleaved = true}) {
      final (data, map) = b.objectData();
      return [
        R21SectionSpec(
          'AcDb:Classes',
          b.classSectionR18(0),
          interleaved: interleaved,
        ),
        R21SectionSpec(
          'AcDb:Handles',
          objectMapBytes(map),
          interleaved: interleaved,
        ),
        R21SectionSpec('AcDb:AcDbObjects', data, interleaved: interleaved),
      ];
    }

    test('reads end to end', () {
      final b = sample(DwgVersion.r2007);
      final bytes = r2007Container(sections(b));
      expectSample(readDwg(bytes), DwgVersion.r2007);
      final f = readR2007Container(bytes, DwgVersion.r2007);
      expect(f.classes[500]!.dxfName, 'LAYOUT');
      expect(f.codepage, 30);
      final hdr = r2007FileHeader(bytes);
      expect(hdr['sectionsMapId'], 4);
    });

    test('compressed file header, non-interleaved pages', () {
      final b = sample(DwgVersion.r2007);
      final bytes = r2007Container(
        sections(b, interleaved: false),
        compressedHeader: true,
      );
      expectSample(readDwg(bytes), DwgVersion.r2007);
      expect(r2007FileHeader(bytes)['pagesMapSizeRaw'], greaterThan(0));
    });

    test('compressed data and system pages', () {
      final b = sample(DwgVersion.r2007);
      final bytes = r2007Container(sections(b), compressPages: true);
      expectSample(readDwg(bytes), DwgVersion.r2007);
    });

    test('missing sections', () {
      final b = sample(DwgVersion.r2007);
      final s = sections(b);
      expect(
        () => readR2007Container(
          r2007Container(s, dropSectionMap: true),
          DwgVersion.r2007,
        ),
        throwsA(isA<DwgFormatException>()),
      );
      expect(
        () =>
            readR2007Container(r2007Container([s[0], s[2]]), DwgVersion.r2007),
        throwsA(isA<DwgFormatException>()),
      );
      final f = readR2007Container(
        r2007Container([s[1], s[2]]),
        DwgVersion.r2007,
      );
      expect(f.classes, isEmpty);
      // Broken classes: a size that overruns the section.
      final cls = Uint8List(24);
      ByteData.sublistView(cls).setUint32(16, 0xFFFF, Endian.little);
      final w = readR2007Container(
        r2007Container([R21SectionSpec('AcDb:Classes', cls), s[1], s[2]]),
        DwgVersion.r2007,
      ).warnings;
      expect(w.single, startsWith('classes section unreadable'));
    });
  });

  group('R18 classes', () {
    test('R2007 classes without a string stream flag', () {
      // Bit size covers just the header; the flag bit is zero so strings
      // fall back to the data stream.
      final w = BitWriter()
        ..rl(0)
        ..bs(0)
        ..rc(0)
        ..rc(0)
        ..bit(false)
        ..bit(false);
      w.patchRl(0, w.length);
      final data = w.toBytes();
      final sec = Uint8List(16 + 4 + data.length)
        ..setAll(20, data)
        ..buffer.asByteData().setUint32(16, data.length, Endian.little);
      final out = <int, DwgClass>{};
      readClassesR18(sec, DwgVersion.r2007, 0, out);
      expect(out, isEmpty);
    });

    test('R2007 string stream sizes past 15 bits', () {
      // 1200 classes x 3 names x ~8 chars of UTF-16 is well over 32767
      // bits of strings.
      final b = DwgBuild(DwgVersion.r2007);
      for (var i = 0; i < 300; i++) {
        b.classes.add(ClassDef(500 + i, 'CLASS$i'));
      }
      final out = <int, DwgClass>{};
      readClassesR18(b.classSectionR18(0), DwgVersion.r2007, 0, out);
      expect(out, hasLength(300));
      expect(out[799]!.dxfName, 'CLASS299');
    });
  });

  group('decompression edge cases', () {
    test('R2004 opcodes', () {
      // Literal "ABCD", then each back-reference form copying from it.
      Uint8List run(List<int> ops, int outSize) {
        final out = Uint8List(outSize);
        final n = decompressR2004(
          Uint8List.fromList([0x01, 0x41, 0x42, 0x43, 0x44, ...ops, 0x11]),
          out,
        );
        return Uint8List.sublistView(out, 0, n);
      }

      // 0x21..0x3F: count op-0x1E, two-byte offset.
      expect(String.fromCharCodes(run([0x22, 0x0C, 0x00], 8)), 'ABCDABCD');
      // 0x20: long count (0 then 1: 0xFF+1+0x21), two-byte offset 0.
      expect(run([0x20, 0x00, 0x01, 0x00, 0x00], 4 + 0x121).length, 0x125);
      // 0x12..0x1F: offset + 0x3FFF; out of range.
      expect(
        () => run([0x12, 0x00, 0x00], 16),
        throwsA(isA<DwgFormatException>()),
      );
      // 0x10: long count.
      expect(
        () => run([0x10, 0x05, 0x00, 0x00], 64),
        throwsA(isA<DwgFormatException>()),
      );
      // Invalid opcode.
      expect(() => run([0x05], 16), throwsA(isA<DwgFormatException>()));
      // A trailing literal after a copy (low bits of the offset byte).
      expect(
        String.fromCharCodes(run([0x22, 0x0D, 0x00, 0x5A], 9)),
        'ABCDABCDZ',
      );
      // Literal length 0 followed by 0 bytes extends the run.
      final long = List<int>.filled(0x0F + 0xFF + 3 + 1, 7);
      final out = Uint8List(long.length);
      decompressR2004(Uint8List.fromList([0, 0, 1, ...long, 0x11]), out);
      expect(out, long);
      // Truncated stream and literal overrun.
      expect(
        () => decompressR2004(Uint8List.fromList([0x00]), Uint8List(4)),
        throwsA(isA<DwgFormatException>()),
      );
      expect(
        () => decompressR2004(Uint8List.fromList([0x05, 1, 2]), Uint8List(4)),
        throwsA(isA<DwgFormatException>()),
      );
    });

    test('R2004 long offset run', () {
      // 0x20 count with long offset (0, 0, 2): 0xFF + 0xFF + 2 + 0x21.
      final out = Uint8List(4 + 0x221);
      final n = decompressR2004(
        Uint8List.fromList([0x01, 1, 2, 3, 4, 0x20, 0, 0, 2, 0x0C, 0, 0x11]),
        out,
      );
      expect(n, 4 + 0x221);
    });

    test('R2007 opcodes', () {
      // 8 literal bytes, then back-references of each form.
      Uint8List run(List<int> ops, int size) => decompressR2007(
        Uint8List.fromList([0x00, 1, 2, 3, 4, 5, 6, 7, 8, ...ops]),
        size,
      );

      // Default form: 0xF7 0x00 copies 15 bytes from 8 back.
      expect(run([0xF7, 0x00], 23).sublist(8, 16), [1, 2, 3, 4, 5, 6, 7, 8]);
      // Case 1 (0x1x): length (op & 0xF) + 3, offset byte + high bits.
      expect(run([0x10, 0x07, 0x00], 11).length, 11);
      // Case 0: length (op & 0xF) + 0x13.
      expect(run([0x00, 0x07, 0x00], 8 + 0x13).length, 8 + 0x13);
      // Case 2 with and without the extended length.
      expect(run([0x21, 0x07, 0x00, 0x08], 8 + 1 + 8).length, 17);
      expect(run([0x29, 0x07, 0x00, 0x01, 0x00], 600), hasLength(600));
      // A copy followed by a literal of (next & 7) bytes, then another
      // instruction chained with 0xF_.
      expect(
        run([0xF7, 0x01, 9, 0x47, 0x00], 8 + 15 + 1 + 4).length,
        8 + 15 + 1 + 4,
      );
      // Copy, then opcode 0x0_ starting a new literal.
      expect(run([0xF7, 0x00, 0x00, ...List.filled(8, 9)], 8 + 15 + 8).last, 9);
      // Copy chained by an 0xF_ opcode (masked to a case-0 instruction).
      expect(run([0xF7, 0x00, 0xF7, 0x00, 0x00], 8 + 15 + 26).length, 49);
      // Out of range.
      expect(() => run([0xFF, 0xF8], 100), throwsA(isA<DwgFormatException>()));
      expect(
        () => decompressR2007(Uint8List.fromList([0x00, 1]), 8),
        throwsA(isA<DwgFormatException>()),
      );
      expect(
        () => decompressR2007(Uint8List.fromList([0x0F]), 64),
        throwsA(isA<DwgFormatException>()),
      );
    });

    test('R2007 literal lengths', () {
      for (var n = 8; n <= 0x17 + 0x30; n++) {
        final data = Uint8List.fromList(List.generate(n, (i) => i + 1));
        final List<int> stream;
        if (n < 0x17) {
          // Opcode n - 8 then the literal in permuted order; only
          // lengths with a known layout are compared, the rest must
          // at least decode to the right size.
          stream = [n - 8, ...data];
        } else {
          stream = [0x0F, n - 0x17, ...data];
        }
        final out = decompressR2007(Uint8List.fromList(stream), n);
        expect(out.length, n);
        expect(out.toSet(), data.toSet());
      }
      // 0xFF then 16-bit words extend the length.
      final n = 0x17 + 0xFF + 0x10;
      final data = Uint8List(n);
      final out = decompressR2007(
        Uint8List.fromList([0x0F, 0xFF, 0x10, 0x00, ...data]),
        n,
      );
      expect(out.length, n);
      final big = 0x17 + 0xFF + 0xFFFF + 1;
      final out2 = decompressR2007(
        Uint8List.fromList([0x0F, 0xFF, 0xFF, 0xFF, 1, 0, ...Uint8List(big)]),
        big,
      );
      expect(out2.length, big);
    });

    test('compressR2007Literal round-trips', () {
      final data = Uint8List.fromList(List.generate(0x110, (i) => i & 0xFF));
      expect(decompressR2007(compressR2007Literal(data), data.length), data);
    });
  });
}
