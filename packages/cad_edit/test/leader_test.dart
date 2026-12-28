import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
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

  group('a leader and its note', () {
    const up = CadVec3(10, 20);
    late CadDrawing d;
    late CadEditSession s;
    List<CadEntity> list() => d.modelSpace;
    CadLeader leader([int i = 0]) => list().whereType<CadLeader>().elementAt(i);
    CadMText note() => list().whereType<CadMText>().single;

    void start([List<CadEntity> Function(CadLeader l, CadMText n)? also]) {
      final made = newLeader(
        _p,
        points: const [CadVec3.zero, up],
        style: _style,
        note: 'Weld',
      )!;
      final l = made.leader, n = made.note!;
      d = CadDrawing(modelSpace: also?.call(l, n) ?? [l, n]);
      s = CadEditSession(d);
    }

    void move(List<CadEntity> what, double x, double y) =>
        s.transform(list(), what, CadMatrix.translation(x, y));
    void linked() => expect(leader().note, same(note()));

    test('the arrow stays and the landing goes with a moved note', () {
      start();
      linked();
      move([note()], 5, 7);
      expect(leader().vertices, const [
        CadVec3.zero,
        CadVec3(15, 27),
        CadVec3(21, 27),
      ]);
      expect(note().position, const CadVec3(23, 27));
      linked();
      s.undo();
      expect(leader().vertices[1], up);
      linked();
    });

    test('the note goes with a moved leader, but not with its arrow', () {
      start();
      move([leader()], 5, 7);
      expect(leader().vertices.first, const CadVec3(5, 7));
      expect(note().position, const CadVec3(23, 27));
      linked();
      s.change(
        list(),
        replace: {
          leader(): leader().copyWith(
            vertices: [const CadVec3(1, 1), ...leader().vertices.skip(1)],
          ),
        },
      );
      expect(note().position, const CadVec3(23, 27));
      linked();
    });

    test('both together move once, and copies belong together', () {
      start();
      move([leader(), note()], 5, 7);
      expect(leader().end, const CadVec3(21, 27));
      expect(note().position, const CadVec3(23, 27));
      linked();
      final m = CadMatrix.translation(1, 0);
      final [l as CadLeader, n] = transformEntities([leader(), note()], m);
      expect(l.note, same(n));
      expect((transformEntities([leader()], m).single as CadLeader).note, null);
    });

    test('a note moved to the other side runs the other way', () {
      start();
      move([note()], -50, 0);
      expect(note().position, const CadVec3(-32, 20));
      expect(note().attachment, 6);
      expect(leader().vertices, const [
        CadVec3.zero,
        CadVec3(-24, 20),
        CadVec3(-30, 20),
      ]);
      linked();
      move([note()], 50, 0);
      expect(note().attachment, 4);
      expect(leader().vertices[1], up);
    });

    test('an erased note takes the line under it along', () {
      start(
        (l, n) => [
          CadLeader(
            _p,
            vertices: [...l.vertices, const CadVec3(40, 20)],
            note: n,
            underlined: true,
          ),
          n,
        ],
      );
      move([leader()], 1, 0);
      expect(leader().vertices.last, const CadVec3(41, 20));
      expect(leader().underlined, isTrue);
      move([note()], 0, 1);
      expect(leader().vertices.last, const CadVec3(41, 21));
      expect(leader().vertices[1], const CadVec3(11, 21));
      s.change(list(), remove: [note()]);
      expect(leader().vertices, hasLength(3));
      expect((leader().note, leader().underlined), (null, false));
    });

    test('other notes, several leaders, a new layer', () {
      const block = CadInsert(_p, block: 'B', position: CadVec3(10, 0));
      const other = CadTolerance(_p, text: 'x', position: CadVec3(0, 50));
      CadLeader to(CadEntity n, CadVec3 end) =>
          CadLeader(_p, vertices: [CadVec3.zero, end], note: n);
      start(
        (_, _) => [
          to(block, const CadVec3(9, 1)),
          to(block, const CadVec3(9, -1)),
          to(other, const CadVec3(0, 49)),
          block,
          other,
        ],
      );
      move([leader()], 2, 0);
      expect(
        [for (var i = 0; i < 3; i++) leader(i).end],
        const [CadVec3(11, 1), CadVec3(11, -1), CadVec3(0, 49)],
      );
      expect(leader().note, same(list()[3]));
      expect(leader(1).note, same(list()[3]));
      move([list()[4]], 0, 1);
      expect(leader(2).end, const CadVec3(0, 50));
      // Something else in its place, as after an explode.
      s.change(
        list(),
        replace: {
          list()[4]: const CadPoint(_p, position: CadVec3(5, 5)),
          leader(): const CadPoint(_p, position: CadVec3.zero),
        },
      );
      expect(leader(1).note, isNull);
      d.layers['NOTES'] = const CadLayer('NOTES');
      s.renameLayer('NOTES', 'TEXT');
      expect(leader().note, same(list()[3]));
      expect(leader().note!.props.layer, 'TEXT');
    });
  });
}
