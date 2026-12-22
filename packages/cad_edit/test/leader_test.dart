import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(layer: 'NOTES');
const _style = CadDimStyle('Site', {
  CadDimVar.scale: 2.0,
  CadDimVar.arrowSize: 3.0,
  CadDimVar.textHeight: 2.5,
  CadDimVar.gap: 1.0,
  CadDimVar.textStyle: 'Notes',
  CadDimVar.leaderBlock: 'Dot',
});

void main() {
  test('an arrow, a landing and the note beside it, in the style', () {
    final made = newLeader(
      _p,
      points: const [CadVec3.zero, CadVec3(10, 20)],
      style: _style,
      note: 'Weld',
    )!;
    final l = made.leader, n = made.note!;
    expect(l.vertices, const [CadVec3.zero, CadVec3(10, 20), CadVec3(16, 20)]);
    expect((l.style, l.arrowSize, l.arrowBlock), ('Site', 6, 'Dot'));
    expect(l.props.layer, 'NOTES');
    expect(n.position, const CadVec3(18, 20));
    expect((n.text, n.height, n.style), ('Weld', 5, 'Notes'));
    expect(n.attachment, 4);
  });

  test('to the left, about level, and curved', () {
    final left = newLeader(
      _p,
      points: const [CadVec3.zero, CadVec3(-10, 20)],
      style: _style,
      note: 'A',
    )!;
    expect(left.leader.vertices.last, const CadVec3(-16, 20));
    expect(left.note!.position, const CadVec3(-18, 20));
    expect(left.note!.attachment, 6);
    final level = newLeader(
      _p,
      points: const [CadVec3.zero, CadVec3(5, 20), CadVec3(30, 22)],
      style: _style,
      note: ' ',
    )!;
    expect(level.leader.vertices, hasLength(3));
    expect(level.note, isNull);
    final curve = newLeader(
      _p,
      points: const [CadVec3.zero, CadVec3(5, 20), CadVec3(6, 40)],
      style: _style,
      splined: true,
    )!;
    expect(curve.leader.splined, isTrue);
    expect(curve.leader.vertices, hasLength(3));
  });

  test('needs two points', () {
    expect(
      newLeader(
        _p,
        points: const [CadVec3(1, 1), CadVec3(1, 1)],
        style: _style,
      ),
      isNull,
    );
  });
}
