import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/orbit_marks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const at = CadVec3(50, 50, 20);

  /// Half the width of [marks], in the drawing.
  double reach(List<CadSceneMark> marks) => marks
      .expand((m) => m.triangles)
      .map((p) => (p - at).length)
      .reduce((a, b) => a > b ? a : b);

  test('keeps its size on the screen', () {
    for (final scale in [0.01, 1.0, 300.0]) {
      final camera = CadSceneController.southWest.copyWith(
        scale: scale,
        target: at,
      );
      expect(reach(orbitMarks(at, camera)) * scale, closeTo(24, 1.5));
      expect(
        reach(orbitMarks(at, camera, eye: 1000)) * scale,
        closeTo(24, 1.5),
      );
    }
    // Halfway to the eye it is half as big in the drawing.
    final camera = OrbitCamera.top.copyWith(target: const CadVec3(50, 50, -30));
    expect(reach(orbitMarks(at, camera, eye: 100)), closeTo(12, 0.8));
    // There is no showing what is behind the eye.
    expect(orbitMarks(at, camera, eye: 40), isEmpty);
  });

  test('is faint where a part is in front of it', () {
    CadSceneImage draw(double plate, {bool marked = true}) {
      final scene = CadScene.of(
        CadDrawing(
          modelSpace: [
            CadFace(
              const CadEntityProps(),
              corners: [
                CadVec3(0, 0, plate),
                CadVec3(100, 0, plate),
                CadVec3(100, 100, plate),
                CadVec3(0, 100, plate),
              ],
            ),
          ],
        ),
      );
      final o = scene.origin;
      return CadSceneRenderer(scene).render(
        // From above, a pixel to a unit.
        CadMatrix(1, 0, 0, o.x, 0, -1, 0, 100 - o.y, 0, 0, 1, o.z),
        100,
        100,
        style: CadViewStyle.shaded,
        marks: marked
            ? orbitMarks(at, OrbitCamera.top.copyWith(target: at))
            : const [],
      );
    }

    // How orange the ball is, beside the rings seen edge on.
    int orange(CadSceneImage i) {
      final p = (47 * 100 + 53) * 4;
      return i.pixels[p] - i.pixels[p + 2];
    }

    final clear = orange(draw(0)), behind = orange(draw(80));
    expect(orange(draw(0, marked: false)), 0);
    expect(clear, greaterThan(150));
    expect(behind, inExclusiveRange(clear ~/ 6, clear ~/ 3));
    // It can't be picked.
    expect(draw(0).pick(50, 50)!.point.z, closeTo(0, 1e-6));
  });

  test('menus hear of the style, not of every turn', () {
    final c = CadSceneController(
      CadViewController(CadDrawing(modelSpace: const [])),
    );
    var heard = 0;
    c
      ..camera = CadSceneController.southWest
      ..settings.addListener(() => heard++)
      ..turn(10, 5);
    // It no longer is one of the usual views.
    expect(heard, 1);
    c
      ..turn(10, 5)
      ..panBy(const Offset(5, 5));
    expect(heard, 1);
    c.style = CadViewStyle.xRay;
    expect(heard, 2);
    c.perspective = !c.perspective;
    expect(heard, 3);
    c.camera = CadSceneController.top;
    expect(heard, 4);
    c.dispose();
  });
}
