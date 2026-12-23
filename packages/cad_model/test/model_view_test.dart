import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

Matcher near(CadVec3 v) =>
    predicate<CadVec3>((p) => (p - v).length < 1e-9, 'is near $v');

void main() {
  test('a view from the front, turned a quarter', () {
    const front = CadModelView(direction: CadVec3(0, -2, 0));
    final (right, up, back) = front.axes;
    expect(right, near(const CadVec3(1, 0)));
    expect(up, near(const CadVec3(0, 0, 1)));
    expect(back, near(const CadVec3(0, -1, 0)));
    // Anticlockwise: what was to the right is now up.
    const turned = CadModelView(
      direction: CadVec3(0, -1, 0),
      twist: math.pi / 2,
    );
    expect(turned.axes.$2, near(const CadVec3(1, 0)));
    expect(turned.axes.$1, near(const CadVec3(0, 0, -1)));
  });

  test('is made from its axes', () {
    for (final v in const [
      CadModelView(),
      CadModelView(twist: 1),
      CadModelView(direction: CadVec3(1, 2, 3), twist: -2.5),
      CadModelView(direction: CadVec3(0, 0, -1), twist: 0.3),
    ]) {
      final (right, _, back) = v.axes;
      final again = CadModelView.of(
        right: right,
        back: back,
        target: const CadVec3(1, 1, 1),
        height: 5,
      );
      expect(again.twist, closeTo(v.twist, 1e-9));
      expect(again.axes.$1, near(right));
      expect(again.axes.$3, near(back));
    }
  });

  test('knows a plan', () {
    expect(const CadModelView(height: 9).isPlan, isTrue);
    expect(const CadModelView(twist: 0.1).isPlan, isFalse);
    expect(const CadModelView(perspective: true).isPlan, isFalse);
    expect(const CadModelView(style: CadViewStyle.hidden).isPlan, isFalse);
    expect(const CadModelView(direction: CadVec3(0, 1, 1)).isPlan, isFalse);
  });

  test('styles by their numbers in files', () {
    for (final s in CadViewStyle.values) {
      final near = CadViewStyle.ofRenderMode(s.renderMode);
      expect(near.renderMode, s.renderMode);
    }
    expect(
      [
        for (final n in [0, 1, 4, 6, 8, 9, 23, 24, 25])
          CadViewStyle.ofVisualStyle(n),
      ],
      const [
        CadViewStyle.shaded,
        CadViewStyle.shadedWithEdges,
        CadViewStyle.wireframe,
        CadViewStyle.hidden,
        CadViewStyle.realistic,
        CadViewStyle.conceptual,
        CadViewStyle.shadesOfGray,
        CadViewStyle.sketchy,
        CadViewStyle.xRay,
      ],
    );
  });
}
