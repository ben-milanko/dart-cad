import 'package:cad_dwg/cad_dwg.dart';
import 'package:test/test.dart';

void main() {
  test('library loads', () {
    expect(const CadDrawing(), isA<CadDrawing>());
  });
}
