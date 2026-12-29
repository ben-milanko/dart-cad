import 'dart:convert';

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_dwg/src/part_record.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

const _block = 0x50, _dict = 0x51, _record = 0x52;
const _name = 'Renamed';

DwgBuild _drawing(
  DwgVersion v,
  List<int> data, {
  Map<String, int> keys = const {'Other': 0x88, 'DARTCAD': _record},
  int owner = _dict,
  int block = _block,
  int? size,
  bool xref = false,
}) {
  final b = DwgBuild(v)
    ..standardTables()
    ..blockHeader(_block, _name, dictionary: _dict, owned: [0x54], xref: xref)
    ..dictionary(_dict, block, keys);
  b.add(b.entity(DwgType.insert, 0x53)..insert(block: _block));
  b.add(
    b.entity(DwgType.line, 0x54, const Ent(entmode: 0, owner: _block))
      ..line(CadVec3.zero, const CadVec3(80, 0)),
  );
  final o = b.obj(DwgType.xrecord, _record)
    ..object(owner: owner, reactors: [owner]);
  o.d
    ..bl(size ?? data.length)
    ..bytes(data)
    ..bs(1);
  b.add(o);
  return b;
}

CadDrawing _read(DwgBuild b) => DwgDrawingBuilder(b.toFile()).build();

void main() {
  // Independent bytes for group 1 containing e30= (the JSON text "{}").
  const narrow = [1, 0, 4, 0, 30, 101, 51, 48, 61];
  const wide = [1, 0, 4, 0, 101, 0, 51, 0, 48, 0, 61, 0];
  const old = DwgVersion.r2000, recent = DwgVersion.r2018;
  for (final v in DwgVersion.all.where((v) => v.isR2000Plus)) {
    test('$v reads the named record of its own block', () {
      final bytes = v.isR2007Plus ? wide : narrow;
      expect(encodePartRecord('{}', v), bytes);
      final d = _read(_drawing(v, bytes));
      expect(d.diagnostics, isEmpty);
      expect(d.blocks['B']!.source, isNull);
      final insert = d.modelSpace.single as CadInsert;
      expect(d.block(insert.block)!.source, '{}');
    });

    test('$v keeps a multi-group design byte for byte', () {
      final source = jsonEncode({
        'dartcad': 1,
        'id': 'part-1',
        'kind': 'unfamiliar',
        'data': {'name': '角 • bracket' * 43},
      });
      final bytes = encodePartRecord(source, v);
      expect(bytes[2], 240);
      final b = _drawing(v, bytes, keys: const {'dartcad': _record});
      final d = v == old ? readDwg(b.toR15Bytes()) : _read(b);
      expect(d.block(_name)!.source, source);
    });
  }

  test('refuses legacy output and data that cannot round-trip', () {
    expect(
      () => encodePartRecord('{}', DwgVersion.r14),
      throwsUnsupportedError,
    );
    expect(() => encodePartRecord('', old), throwsArgumentError);
    expect(() => encodePartRecord('\ud800', recent), throwsArgumentError);
  });

  test(
    'tolerates a trailing string terminator and ignores external blocks',
    () {
      final terminated = [1, 0, 5, 0, ...narrow.skip(4), 0];
      expect(_read(_drawing(old, terminated)).block(_name)!.source, '{}');
      final external = _read(_drawing(old, narrow, xref: true));
      expect(external.block(_name)!.source, isNull);
    },
  );

  test('other entries are not a design', () {
    for (final keys in [
      <String, int>{},
      {'DARTCAD_SOLID': _record, 'X': 0x99},
    ]) {
      final d = _read(_drawing(old, narrow, keys: keys));
      expect(d.block(_name)!.source, isNull);
      expect(d.diagnostics, isEmpty);
    }
  });

  test('damaged or ambiguous records leave the geometry and a warning', () {
    final short = _drawing(old, narrow);
    final dict = short.obj(DwgType.dictionary, _dict)..object(owner: _block);
    dict.d.bl(1); // One entry claimed, no handle present.
    short.add(dict);
    for (final b in [
      short,
      _drawing(old, narrow, keys: {'DARTCAD': 0x99}),
      _drawing(old, narrow, keys: {'DARTCAD': _record, 'dartcad': _record}),
      _drawing(old, narrow, owner: 0x90),
      _drawing(old, narrow, block: H.blockB),
      _drawing(old, narrow, size: -1),
      _drawing(old, narrow, size: 5000000),
      _drawing(old, narrow, size: narrow.length - 1),
      _drawing(old, [2, ...narrow.skip(1)]),
      _drawing(old, [1, 0, 3, 0, 30, ...'e30'.codeUnits]),
      _drawing(old, [1, 0, 0, 0, 30]),
      _drawing(old, [...narrow.take(5), ...'????'.codeUnits]),
      _drawing(old, [...narrow.take(5), ...'/w=='.codeUnits]),
      _drawing(recent, [1, 0, 1, 0, 0, 1]),
    ]) {
      final d = _read(b);
      expect(d.block(_name)!.source, isNull);
      expect(d.block(_name)!.entities.single, isA<CadLine>());
      expect(d.diagnostics.first.message, contains('XRECORD'));
    }
  });
}
