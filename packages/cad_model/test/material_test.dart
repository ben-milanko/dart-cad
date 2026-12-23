import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('finishes throw light back in ways of their own', () {
    for (final f in CadFinish.values) {
      expect(CadFinish.named(f.name), f);
      var last = -1.0;
      for (var light = 0.0; light <= 1; light += 0.05) {
        final now = f.lit(0.5, light);
        expect(now, greaterThanOrEqualTo(last), reason: '$f at $light');
        last = now;
      }
    }
    expect(CadFinish.named('velvet'), isNull);
    expect(CadFinish.named(null), isNull);
    // Rubber hardly shines, a mirror is dark away from the light.
    double lit(CadFinish f, double light) => f.lit(0.5, light);
    expect(lit(CadFinish.matte, 1), lessThan(lit(CadFinish.plain, 1)));
    expect(lit(CadFinish.polished, 0.4), lessThan(lit(CadFinish.plain, 0.4)));
    // Paint shines white, metal in its own colour.
    double shine(CadFinish f, double own) => f.lit(own, 1) - own;
    expect(shine(CadFinish.glossy, 0), shine(CadFinish.glossy, 0.5));
    expect(
      shine(CadFinish.brushed, 0),
      lessThan(shine(CadFinish.brushed, 0.5)),
    );
  });

  test('a finish counts where materials show', () {
    int at(CadViewStyle s, CadFinish f) => s.lit(0x808080, 1, finish: f);
    for (final s in CadViewStyle.values) {
      expect(
        at(s, CadFinish.matte) != at(s, CadFinish.glossy),
        s.hasMaterials,
        reason: '$s',
      );
    }
  });

  test('materials are the same by what they look like', () {
    CadMaterial made(int? color) =>
        CadMaterial(color: color, finish: CadFinish.matte);
    expect(made(1), made(1));
    expect(made(1).hashCode, made(1).hashCode);
    expect(made(1), isNot(made(null)));
    expect(made(1), isNot(const CadMaterial(color: 1)));
  });
}
