import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dgn/src/cfb.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('VAX D-float decoding', () {
    // 1.0: exponent 129, zero fraction; stored word-swapped.
    expect(
      vaxDouble(Uint8List.fromList([0x80, 0x40, 0, 0, 0, 0, 0, 0]), 0),
      1.0,
    );
    // -2.0: sign set, exponent 130.
    expect(
      vaxDouble(Uint8List.fromList([0x00, 0xC1, 0, 0, 0, 0, 0, 0]), 0),
      -2.0,
    );
    // 0.75 = 1.5 * 2^-1: exponent 128, top fraction bit set.
    expect(
      vaxDouble(Uint8List.fromList([0x40, 0x40, 0, 0, 0, 0, 0, 0]), 0),
      0.75,
    );
    expect(vaxDouble(Uint8List(8), 0), 0.0);
  });

  test('a truncated V8 file is a format error', () {
    expect(
      () => readDgn(
        Uint8List.fromList([
          0xD0,
          0xCF,
          0x11,
          0xE0,
          0xA1,
          0xB1,
          0x1A,
          0xE1,
          0,
          0,
        ]),
      ),
      throwsA(isA<DgnFormatException>()),
    );
  });

  const dir = '../../corpus/dgn';
  final skip = File('$dir/smalltest.dgn').existsSync()
      ? null
      : 'corpus not present';
  final noV8 = File('$dir/test_dgnv8.dgn').existsSync()
      ? null
      : 'corpus not present';

  test('saved V8 samples read back as they were edited', skip: noV8, () {
    for (final f in Directory(dir).listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dgn')) continue;
      final bytes = f.readAsBytesSync();
      final d = readDgn(bytes);
      if (!canEncodeDgn(d)) continue;
      expect(encodeDgn(d).bytes, bytes);
      final edited = <String>[];
      for (final b in d.blocks.values) {
        if (!b.name.startsWith('*Model_') || b.viewOf != null) continue;
        edited.add(b.name);
        for (final (i, e) in b.entities.indexed) {
          if (e is! CadLine) continue;
          final moved = CadLine(
            e.props,
            start: e.start + const CadVec3(1, 2),
            end: e.end + const CadVec3(1, 2),
          );
          recordReplacement(e, moved);
          b.entities[i] = moved;
        }
      }
      final save = encodeDgn(d);
      expect(save.unsaved, isEmpty);
      final again = readDgn(save.bytes);
      for (final name in edited) {
        final to = d.blocks[name]!.entities.whereType<CadLine>().toList();
        final now = again.blocks[name]!.entities.whereType<CadLine>().toList();
        expect(now, hasLength(to.length));
        // A replacement can come back at a different draw priority.
        // Compare every moved segment once, including duplicates.
        for (final l in now) {
          final i = to.indexWhere(
            (e) =>
                (l.start - e.start).length < 1e-6 &&
                (l.end - e.end).length < 1e-6 &&
                l.props.layer == e.props.layer,
          );
          expect(i, isNonNegative);
          to.removeAt(i);
        }
      }
    }
  });

  // Values cross-checked against GDAL's ogrinfo on the same file.
  test('smalltest.dgn matches GDAL', skip: skip, () {
    final d = readDgn(File('$dir/smalltest.dgn').readAsBytesSync());
    expect(d.version, 'V7 2D');
    final text = d.modelSpace.whereType<CadText>().single;
    expect(text.text, 'Demo Text');
    expect(text.position.x, closeTo(0.7365, 1e-9));
    expect(text.position.y, closeTo(4.2198, 1e-9));
    final circle = d.modelSpace.whereType<CadEllipse>().single;
    expect(circle.center.x, closeTo(5.0082, 1e-9));
    expect(circle.center.y, closeTo(4.5835, 1e-9));
    expect(circle.majorAxis.length, closeTo(4.67960658389, 1e-9));
    final fill = d.modelSpace.whereType<CadHatch>().single;
    expect(fill.props.color.rgb, 0xB40000);
    final line = d.modelSpace.whereType<CadLine>().single;
    expect(line.start.x, closeTo(2.5562, 1e-9));
    expect(line.end.y, closeTo(6.0709, 1e-9));
  });

  test('tag.dgn keeps survey coordinates and text angles', skip: skip, () {
    final d = readDgn(File('$dir/tag.dgn').readAsBytesSync());
    final t = d.modelSpace.whereType<CadText>().first;
    expect(t.text, '286M*');
    expect(t.position.x, closeTo(2548249.078, 1e-6));
    expect(t.height, closeTo(5.999, 1e-3));
    expect(t.rotation * 180 / 3.141592653589793, closeTo(298, 0.5));
    // GDAL: 343 text elements, 48 of them empty (not drawn).
    expect(d.modelSpace.whereType<CadText>().length, 295);
  });

  test('V8 compound file directory', skip: skip, () {
    final f = CfbFile.open(File('$dir/test_dgnv8.dgn').readAsBytesSync());
    final g = f.entry(r'Dgn-Md/#000000/Dgn^G/$1')!;
    expect(g.size, 1496);
    // Graphic element streams are a 16-byte header then zlib data.
    final data = f.read(g);
    expect(data[16], 0x78);
    expect(f.streams.map((s) => s.path), contains('Dgn~H'));
  });

  // GDAL's reference output for its V8 test file (made with the ODA
  // libraries): test_dgnv8_ref.csv.
  test('test_dgnv8.dgn matches GDAL', skip: skip, () {
    final d = readDgn(File('$dir/test_dgnv8.dgn').readAsBytesSync());
    expect(d.format, CadFormat.dgnV8);
    final m = d.modelSpace;

    // "POINT Z (0 1 2)", level 1, colour 3, weight 5, style 4.
    final p = m.whereType<CadPoint>().first;
    expect([p.position.x, p.position.y, p.position.z], [0, 1, 2]);
    expect(p.props.layer, d.layers.keys.firstWhere((k) => k != 'Default'));
    expect(p.props.linetype.name, 'DGN_STYLE_4');

    // "LINESTRING Z (0 1 2,3 4 5)".
    final line = m.whereType<CadLine>().first;
    expect([line.end.x, line.end.y, line.end.z], [3, 4, 5]);

    // "myTéxt" at (0 1), 1 unit high, a:-45.
    final t = m.whereType<CadText>().first;
    expect(t.text, 'myTéxt');
    expect([t.position.x, t.position.y], [0, 1]);
    expect(t.height, closeTo(1, 1e-9));
    expect(t.rotation * 180 / math.pi, closeTo(-45, 1e-9));

    // First ellipse: centre (0 1), primary 1 along x, secondary 2.
    final e = m.whereType<CadEllipse>().first;
    expect([e.center.x, e.center.y], [0, 1]);
    expect(e.majorAxis.length, closeTo(2, 1e-9));
    expect(e.ratio, closeTo(0.5, 1e-9));

    // First arc: "LINESTRING (0.9848 1.3473, ...", 10 to 190 degrees on
    // an ellipse about (0 1) with radii 1 (x) and 2 (y).
    final arc = m.whereType<CadEllipse>().firstWhere(
      (a) => (a.endParam - a.startParam - math.pi).abs() < 1e-9,
    );
    final start =
        arc.center +
        arc.majorAxis * math.cos(arc.startParam) +
        arc.normal.cross(arc.majorAxis) * arc.ratio * math.sin(arc.startParam);
    expect(start.x, closeTo(0.984807753012208, 1e-9));
    expect(start.y, closeTo(1.34729635533386, 1e-9));

    // The shared cell "Named definition" placed at (0 1 2).
    final ins = m.whereType<CadInsert>().single;
    expect(ins.block, '*Shared_Named definition');
    expect([ins.position.x, ins.position.y, ins.position.z], [0, 1, 2]);
    expect(d.blocks[ins.block]!.entities, isNotEmpty);
  });

  // Keep local filenames and drawing text out of public tests.
  File sample(String number) {
    final folder = Directory('$dir/v8');
    if (folder.existsSync()) {
      for (final f in folder.listSync().whereType<File>()) {
        if (f.path.endsWith('-$number.dgn')) return f;
      }
    }
    return File('$dir/v8/$number.dgn');
  }

  final v8 = sample('0190');
  test(
    'a V8 sheet shows its design model through a clipped reference',
    skip: v8.existsSync() ? null : 'V8 samples not present',
    () {
      final d = readDgn(v8.readAsBytesSync());
      expect(d.version, 'V8');
      // The design model ("Default", mm) holds the drawing index...
      final texts = d.modelSpace.whereType<CadText>().map((t) => t.text);
      expect(texts.where((s) => s.isNotEmpty), isNotEmpty);
      // ...and the A3 sheet (0.1 mm storage units) attaches it at 1:1,
      // clipped to the frame, next to its own title block tags.
      final sheet = d.blocks[d.layouts.single.block]!.entities;
      final ref = sheet.whereType<CadInsert>().firstWhere(
        (i) => (d.blocks[i.block]?.viewOf ?? i.block) == '*Model_Default',
      );
      expect(ref.scale.x, closeTo(1, 1e-9));
      expect(ref.clip, hasLength(5));
      // The frame's right edge at 404.25, plus the attachment's 0.06 mm
      // offset (master origin 217.9325 vs reference origin 217.875).
      expect(
        ref.clip.map((p) => p.x).reduce(math.max),
        closeTo(404.3075, 1e-6),
      );
      final tags = sheet.whereType<CadText>().map((t) => t.text);
      expect(tags.any((s) => s.contains('0190')), isTrue);
      // Template placeholders are invisible.
      expect(tags, isNot(contains('<COMPANY NAME>')));
      // Some levels are off and some are visible.
      expect(d.layers.values.any((l) => !l.on), isTrue);
      expect(d.layers.values.any((l) => l.on), isTrue);
    },
  );

  final v8Dir = Directory('$dir/v8');
  test(
    'every V8 sample reads without warnings and shows its references',
    skip: v8Dir.existsSync() ? null : 'V8 samples not present',
    () {
      final files = v8Dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.dgn'))
          .toList();
      expect(files, isNotEmpty);
      for (final f in files) {
        final d = readDgn(f.readAsBytesSync());
        final name = f.uri.pathSegments.last;
        expect(
          d.diagnostics.where((m) => m.level != CadDiagnosticLevel.info),
          isEmpty,
          reason: name,
        );
        for (final l in d.layouts) {
          for (final ins
              in d.blocks[l.block]!.entities.whereType<CadInsert>()) {
            expect(
              d.blocks[ins.block]?.entities,
              isNotEmpty,
              reason: '$name ${l.name} -> ${ins.block}',
            );
          }
        }
      }
    },
  );

  test('DGN weights map to the plotted widths', () {
    // As in most of the samples' PDF plots.
    expect(dgnLineweight(0), 17);
    expect(dgnLineweight(1), 38);
    expect(dgnLineweight(3), 64);
    expect(dgnLineweight(5), 89);
    expect(dgnLineweight(99), 17);
  });

  final withRef = sample('0087');
  final standIn = sample('0086');
  test(
    'references to other files resolve when supplied',
    skip: withRef.existsSync() && standIn.existsSync()
        ? null
        : 'V8 samples not present',
    () {
      final bytes = withRef.readAsBytesSync();
      final name = dgnReferencedFiles(bytes).single;
      expect(name.toLowerCase(), endsWith('.dgn'));
      final alone = readDgn(bytes);
      expect(alone.diagnostics.map((d) => d.message), contains(contains(name)));
      // Any V8 file stands in for the missing one; names match
      // case-insensitively.
      final d = readDgn(
        bytes,
        references: {name.toUpperCase(): standIn.readAsBytesSync()},
      );
      final ins = d.modelSpace.whereType<CadInsert>().single;
      expect(ins.block, '*Ref[$name]*Model_Default');
      expect(d.blocks[ins.block]!.entities, isNotEmpty);
      expect(
        d.diagnostics.map((m) => m.message),
        isNot(contains(contains('not supplied'))),
      );
    },
  );

  final withDims = sample('0198');
  test(
    'wire-note dimensions draw arrowheads',
    skip: withDims.existsSync() ? null : 'V8 samples not present',
    () {
      final d = readDgn(withDims.readAsBytesSync());
      // Seven note terminators, each a filled triangle.
      final arrows = d.modelSpace
          .whereType<CadHatch>()
          .where((h) => h.loops.single.length == 3)
          .toList();
      expect(arrows.length, greaterThanOrEqualTo(7));
      expect(
        d.diagnostics.map((m) => m.message).join(),
        isNot(contains('type 33')),
      );
    },
  );
}
