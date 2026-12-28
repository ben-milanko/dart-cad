import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('light turns colours darker, in the way of each style', () {
    for (final s in CadViewStyle.values) {
      var last = -1;
      for (final light in [-1.0, 0.0, 0.3, 0.6, 0.9, 1.0, 2.0]) {
        final c = s.lit(0x808080, light);
        expect(c, inInclusiveRange(0, 0xFFFFFF));
        final sum = (c >> 16) + (c >> 8 & 255) + (c & 255);
        expect(sum, greaterThanOrEqualTo(last), reason: '$s at $light');
        last = sum;
      }
    }
    expect(CadViewStyle.shaded.lit(0x804020, 1), 0x804020);
    expect(CadViewStyle.shaded.lit(0x804020, 0.5), 0x402010);
    // The colour of the part doesn't matter in greys.
    const gray = CadViewStyle.shadesOfGray;
    expect(gray.lit(0xFF0000, 0.7), gray.lit(0x00FF00, 0.7));
    // Cold in the shade, warm in the light.
    int warmth(double light) {
      final c = CadViewStyle.conceptual.lit(0x808080, light);
      return (c >> 16) - (c & 255);
    }

    expect(warmth(0.1), lessThan(0));
    expect(warmth(1), greaterThan(0));
    // Shines only where the light falls straight on it.
    const real = CadViewStyle.realistic, plain = CadViewStyle.shaded;
    expect(real.lit(0x808080, 0.6), plain.lit(0x808080, 0.6));
    expect(real.lit(0x808080, 1), greaterThan(plain.lit(0x808080, 1)));
  });

  test('styles know what they show', () {
    bool only(bool Function(CadViewStyle) f, Set<CadViewStyle> these) =>
        CadViewStyle.values.where(f).toSet().difference(these).isEmpty &&
        these.every(f);
    expect(only((s) => s.isWireframe, {CadViewStyle.wireframe}), isTrue);
    expect(
      only((s) => s.isBlank, {CadViewStyle.hidden, CadViewStyle.sketchy}),
      isTrue,
    );
    expect(
      only((s) => !s.hasEdges, {CadViewStyle.shaded, CadViewStyle.realistic}),
      isTrue,
    );
    expect(only((s) => s.faceOpacity < 1, {CadViewStyle.xRay}), isTrue);
    expect(CadViewStyle.xRay.isLit, isTrue);
    expect(CadViewStyle.sketchy.isLit, isFalse);
  });
}
