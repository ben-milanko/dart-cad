import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('an image knows its file name without the folder', () {
    String name(String path) => CadImage(
      const CadEntityProps(),
      path: path,
      position: CadVec3.zero,
      u: CadVec3.zero,
      v: CadVec3.zero,
      pixelWidth: 1,
      pixelHeight: 1,
    ).fileName;
    expect(name(r'C:\scans\Site Plan.png'), 'Site Plan.png');
    expect(name('../scans/a.jpg'), 'a.jpg');
    expect(name('a.jpg '), 'a.jpg');
    expect(name(''), '');
  });
}
