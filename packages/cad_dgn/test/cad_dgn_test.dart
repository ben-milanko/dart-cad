import 'package:cad_dgn/cad_dgn.dart';
import 'package:test/test.dart';

void main() {
  test('library loads', () {
    expect(CadDrawing(), isA<CadDrawing>());
  });
}
