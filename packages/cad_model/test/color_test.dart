import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('ACI palette matches known AutoCAD entries', () {
    expect(aciToRgb(1), 0xFF0000);
    expect(aciToRgb(7), 0xFFFFFF);
    expect(aciToRgb(10), 0xFF0000);
    expect(aciToRgb(11), 0xFF7F7F);
    expect(aciToRgb(12), 0xCC0000);
    expect(aciToRgb(13), 0xCC6666);
    expect(aciToRgb(18), 0x4C0000);
    expect(aciToRgb(20), 0xFF3F00);
    expect(aciToRgb(30), 0xFF7F00);
    expect(aciToRgb(250), 0x333333);
    expect(aciToRgb(255), 0xFFFFFF);
  });

  test('the background is white, but is not plain white', () {
    const white = CadTrueColor(0xFFFFFF);
    expect(CadColor.background.rgb, 0xFFFFFF);
    expect(CadColor.background, isNot(white));
    expect(white, isNot(CadColor.background));
    expect(CadColor.background, CadColor.background);
    expect('${CadColor.background}', 'Background');
  });
}
