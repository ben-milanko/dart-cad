import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

void main() {
  final part = SheetMetalPart(
    outline: rectangleLoop(0, 0, 40, 30),
    thickness: 2,
    holes: [circleLoop(8, 9, 3)],
    flanges: const [SheetFlange(edge: 1, length: 12)],
  ).mesh();
  TriMesh map(CadVec3 Function(CadVec3) f) =>
      TriMesh([for (final p in part.points) f(p)], part.triangles, part.faces);

  test('a turned copy is the same part', () {
    final f = turnAbout(const CadVec3(1, 2, 3), const CadVec3(3, 1, 2), 1.2);
    final move = sameShape(part, map(f.movePoint))!;
    const p = CadVec3(5, 6, 7);
    expect((move.movePoint(p) - f.movePoint(p)).length, lessThan(1e-9));
  });

  test('a mirror image, another size or another part is not', () {
    expect(sameShape(part, map((p) => CadVec3(-p.x, p.y, p.z))), isNull);
    expect(sameShape(part, map((p) => p * 1.01)), isNull);
    expect(sameShape(part, meshSolid(boxSolid(1, 2, 3))), isNull);
    final turned = [...part.triangles];
    turned[0] = part.triangles[1];
    turned[1] = part.triangles[0];
    expect(sameShape(part, TriMesh(part.points, turned, part.faces)), isNull);
    final none = TriMesh([], [], []);
    expect(sameShape(none, none), isNull);
    final line = TriMesh(
      const [CadVec3.zero, CadVec3(1, 0), CadVec3(2, 0)],
      [0, 1, 2],
      [0],
    );
    expect(sameShape(line, line), isNull);
  });
}
