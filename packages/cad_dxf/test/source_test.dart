import 'dart:convert';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  final source = '{"name":"Bräcket  ","long":"${'x ' * 400}"}';
  String written() => utf8.decode(
    encodeDxf(
      CadDrawing(
        layers: {'0': const CadLayer('0')},
        blocks: {
          'PART1': CadBlock('PART1', source: source),
          'PLAIN': CadBlock('PLAIN'),
        },
      ),
    ),
  );

  test('the design of a block survives saving', () {
    final d = readDxf(utf8.encode(written()));
    expect(d.block('PART1')!.source, source);
    expect(d.block('PLAIN')!.source, isNull);
    expect(d.omitted, isEmpty);
    final again = readDxf(encodeDxf(d));
    expect(again.block('PART1')!.source, source);
  });

  test('stays with a renamed block', () {
    final text = written();
    final renamed = readDxf(utf8.encode(text.replaceAll('PART1', 'BRACKET')));
    expect(renamed.block('BRACKET')!.source, source);
  });

  test('a damaged one is left out with a warning', () {
    final text = written();
    final at = text.indexOf('AcDbXrecord');
    final d = readDxf(
      utf8.encode(
        text.substring(0, at) + text.substring(at).replaceFirst('eyJ', '***'),
      ),
    );
    expect(d.block('PART1')!.source, isNull);
    expect(
      d.diagnostics.map((e) => e.message),
      contains(contains('is damaged')),
    );
  });
}
