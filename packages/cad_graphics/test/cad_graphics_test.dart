import 'package:cad_graphics/cad_graphics.dart';
import 'package:test/test.dart';

void main() {
  test('library loads', () {
    expect(const CadDrawing(), isA<CadDrawing>());
  });
}
