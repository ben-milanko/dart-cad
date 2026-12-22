import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  const p = CadEntityProps();
  const window = CadViewport(
    p,
    center: CadVec3(50, 50),
    width: 20,
    height: 20,
    viewCenter: CadVec3.zero,
    viewHeight: 20,
  );
  CadPolyline square(double x, {CadVec3 normal = CadVec3.unitZ}) => CadPolyline(
    p,
    vertices: [
      CadPolylineVertex(x, 45),
      CadPolylineVertex(x + 5, 45),
      CadPolylineVertex(x + 5, 50),
    ],
    closed: true,
    normal: normal,
  );

  test('a viewport can be cut to shapes in its window', () {
    for (final shape in [
      square(45),
      const CadCircle(p, center: CadVec3(50, 50), radius: 10),
      const CadEllipse(
        p,
        center: CadVec3(50, 50),
        majorAxis: CadVec3(10, 0),
        ratio: 0.5,
      ),
      const CadSpline(p, degree: 3, controlPoints: [CadVec3(45, 45)]),
      const CadSpline(p, degree: 3, fitPoints: [CadVec3(45, 45)]),
      // Seen from behind they are elsewhere than they say.
      square(-50, normal: const CadVec3(0, 0, -1)),
      const CadCircle(
        p,
        center: CadVec3(-50, 50),
        radius: 10,
        normal: CadVec3(0, 0, -1),
      ),
      // Nothing to go by.
      const CadPolyline(p, vertices: []),
    ]) {
      expect(window.canBeCutTo(shape), isTrue, reason: '$shape');
    }
  });

  test('but not to one that is nowhere near it, nor to a line', () {
    for (final shape in [
      square(0),
      square(100),
      const CadCircle(p, center: CadVec3(50, 100), radius: 10),
      const CadCircle(p, center: CadVec3(50, 0), radius: 10),
      const CadLine(p, start: CadVec3(45, 45), end: CadVec3(55, 55)),
    ]) {
      expect(window.canBeCutTo(shape), isFalse, reason: '$shape');
    }
  });
}
