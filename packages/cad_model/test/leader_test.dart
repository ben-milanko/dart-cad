import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

void main() {
  test('a leader ends at its note, whatever is under that', () {
    const note = CadMText(_p, text: 'A', position: CadVec3(5, 5), height: 1);
    const l = CadLeader(
      _p,
      vertices: [CadVec3.zero, CadVec3(5, 5), CadVec3(9, 5)],
      style: 'Site',
      splined: true,
      arrow: false,
      arrowBlock: 'Dot',
      note: note,
      underlined: true,
    );
    expect(l.end, const CadVec3(5, 5));
    final moved = l.copyWith(arrowSize: 2, normal: const CadVec3(0, 0, -1));
    expect((moved.arrowSize, moved.normal.z), (2, -1));
    expect((moved.style, moved.arrowBlock), ('Site', 'Dot'));
    expect((moved.splined, moved.arrow, moved.underlined), (true, false, true));
    expect(moved.vertices, l.vertices);
    expect(moved.note, same(note));

    final alone = moved.withNote(null);
    expect(alone.vertices, [CadVec3.zero, l.end]);
    expect((alone.end, alone.note, alone.underlined), (l.end, null, false));
    expect(alone.withNote(note).note, same(note));
    expect(CadLeader.canBeNote(note), isTrue);
    expect(CadLeader.canBeNote(l), isFalse);
    expect(CadLeader.canBeNote(null), isFalse);
  });
}
