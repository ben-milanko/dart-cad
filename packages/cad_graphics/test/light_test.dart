import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

/// A picture from above: x to the right, y down.
const _above = CadMatrix(2, 0, 0, 5, 0, -2, 0, 9, 0, 0, 2, 0);

void main() {
  test('the usual light is that of nanoCAD, wherever it is looked from', () {
    expect(CadLight.usual.seenBy(_above), same(CadSeenLight.usual));
    expect(faceBrightness(0, 0, 1), closeTo(0.919, 1e-9));
    // As good as the same when it is worked out.
    final near = const CadLight(brightness: 1 + 1e-9).seenBy(_above);
    expect(near.x, closeTo(-0.139, 1e-5));
    expect(near.y, closeTo(0.170, 1e-5));
    expect(near.z, closeTo(0.396, 1e-5));
    expect(CadLight.usual.from.length, closeTo(1, 1e-5));
  });

  test('comes from where the angles say', () {
    void same(CadVec3 a, CadVec3 b) =>
        expect((a - b).length, lessThan(1e-9), reason: '$a, $b');
    CadVec3 seen(double side, double up) =>
        CadLight.towards(side, up, withModel: false);
    same(seen(0, 0), const CadVec3(0, 0, 1));
    same(seen(90, 0), const CadVec3(1, 0));
    same(seen(0, 90), const CadVec3(0, 1));
    CadVec3 model(double side, double up) =>
        CadLight.towards(side, up, withModel: true);
    same(model(0, 0), const CadVec3(1, 0));
    same(model(90, 0), const CadVec3(0, 1));
    same(model(0, 90), const CadVec3(0, 0, 1));
    for (final withModel in [false, true]) {
      final l = CadLight(
        from: CadLight.towards(-120, 35, withModel: withModel),
        withModel: withModel,
      );
      expect(l.angles.$1, closeTo(-120, 1e-9));
      expect(l.angles.$2, closeTo(35, 1e-9));
    }
  });

  test('stays with the model when that is turned, or else does not', () {
    const x = CadVec3(1, 0);
    // Turned by a quarter, so that Y is to the right.
    const turned = CadMatrix(0, 2, 0, 0, 2, 0, 0, 0, 0, 0, 2, 0);
    final model = const CadLight(from: x, withModel: true);
    expect(model.seenBy(_above).on(1, 0, 0), greaterThan(0.9));
    expect(model.seenBy(turned).on(1, 0, 0), closeTo(0.523, 1e-9));
    expect(model.seenBy(turned).on(0, -1, 0), greaterThan(0.9));
    const viewer = CadLight(from: x);
    expect(viewer.seenBy(turned).on(1, 0, 0), greaterThan(0.9));
    // Brighter, but never more than all there is.
    const bright = CadLight(from: x, brightness: 2);
    expect(bright.seenBy(_above).on(0, 0, 1), 1);
    expect(viewer.seenBy(_above).on(-1, 0, 0), 0.25);
  });

  test('lights are the same by what they are', () {
    const a = CadLight(from: CadVec3(1, 0), brightness: 2);
    expect(a.copyWith(), a);
    expect(a.copyWith().hashCode, a.hashCode);
    expect(a.copyWith(withModel: true), isNot(a));
    expect(a.copyWith(brightness: 1), isNot(a));
    expect(a.copyWith(from: const CadVec3(0, 1)), isNot(a));
  });

  test('pictures have it', () {
    // A face that leans to the right.
    final d = CadDrawing(
      modelSpace: const [
        CadFace(
          CadEntityProps(color: CadIndexColor(1)),
          corners: [
            CadVec3(0, 0, 40),
            CadVec3(40, 0),
            CadVec3(40, 40),
            CadVec3(0, 40, 40),
          ],
        ),
      ],
    );
    final s = CadScene.of(d);
    final o = s.origin;
    int red(CadLight light) {
      final picture = CadSceneRenderer(s).render(
        const CadMatrix(1, 0, 0, 0, 0, -1, 0, 40, 0, 0, 1, 0) *
            CadMatrix.translation(o.x, o.y, o.z),
        40,
        40,
        style: CadViewStyle.shaded,
        light: light,
      );
      return picture.pixels[(20 * 40 + 20) * 4];
    }

    final right = red(const CadLight(from: CadVec3(1, 0)));
    final left = red(const CadLight(from: CadVec3(-1, 0)));
    expect(right, greaterThan(red(CadLight.usual)));
    expect(left, lessThan(red(CadLight.usual)));
    expect(right, closeTo(255 * (0.523 + 0.4528 * math.sqrt1_2), 2));
  });
}
