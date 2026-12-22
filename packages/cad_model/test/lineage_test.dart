import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('an entity leads back to the one it was first made from', () {
    CadPoint at(double x) =>
        CadPoint(const CadEntityProps(), position: CadVec3(x, 0));
    final a = at(1), b = at(2), c = at(3), copy = at(4);
    recordReplacement(a, b);
    recordReplacement(b, c);
    recordReplacement(a, copy);
    // As an undo does, which must not make it lead to itself.
    recordReplacement(a, a);
    expect(originalEntity(a), same(a));
    expect(originalEntity(c), same(a));
    expect(originalEntity(copy), same(a));
    expect(originalEntity(at(1)), isNot(same(a)));
  });
}
