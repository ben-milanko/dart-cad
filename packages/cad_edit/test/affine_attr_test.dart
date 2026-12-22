import 'package:cad_edit/src/affine.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('attributes stay hidden and tagged when stretched', () {
    const p = CadEntityProps();
    const ins = CadInsert(
      p,
      block: 'B',
      position: CadVec3.zero,
      attributes: [
        CadAttribute(
          p,
          tag: 'T',
          text: 'x',
          position: CadVec3.zero,
          height: 1,
          hidden: true,
        ),
      ],
    );
    final out =
        transformAffine(ins, CadMatrix.scale(2, 1, 1))!.single as CadInsert;
    final a = out.attributes.single as CadAttribute;
    expect((a.tag, a.hidden, a.widthFactor), ('T', true, 2));
  });
}
