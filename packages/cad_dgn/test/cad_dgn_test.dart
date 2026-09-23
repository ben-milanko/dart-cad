import 'dart:io';
import 'dart:typed_data';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dgn/src/cfb.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('VAX D-float decoding', () {
    // 1.0: exponent 129, zero fraction; stored word-swapped.
    expect(
        vaxDouble(Uint8List.fromList([0x80, 0x40, 0, 0, 0, 0, 0, 0]), 0), 1.0);
    // -2.0: sign set, exponent 130.
    expect(
        vaxDouble(Uint8List.fromList([0x00, 0xC1, 0, 0, 0, 0, 0, 0]), 0), -2.0);
    // 0.75 = 1.5 * 2^-1: exponent 128, top fraction bit set.
    expect(
        vaxDouble(Uint8List.fromList([0x40, 0x40, 0, 0, 0, 0, 0, 0]), 0), 0.75);
    expect(vaxDouble(Uint8List(8), 0), 0.0);
  });

  test('V8 is reported as unsupported', () {
    final d = readDgn(Uint8List.fromList(
        [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1, 0, 0]));
    expect(d.format, CadFormat.dgnV8);
    expect(d.diagnostics.single.level, CadDiagnosticLevel.error);
  });

  const dir = '../../corpus/dgn';
  final skip =
      File('$dir/smalltest.dgn').existsSync() ? null : 'corpus not present';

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
}
