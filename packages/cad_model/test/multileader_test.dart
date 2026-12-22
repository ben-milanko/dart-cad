import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(layer: 'L', color: CadIndexColor(5), lineweight: 25);
const _line = <(List<CadVec3>, CadColor?)>[
  ([CadVec3.zero], null),
];

List<CadVec3> path(CadMultiLeader m) =>
    m.toEntities().whereType<CadLeader>().first.vertices;

void main() {
  const branch = CadMultiLeaderBranch(
    end: CadVec3(5, 5),
    direction: CadVec3(2, 0),
    landing: 3,
    lines: _line,
  );

  test('lines end on the landing', () {
    expect(path(const CadMultiLeader(_p, branches: [branch])), const [
      CadVec3.zero,
      CadVec3(5, 5),
      CadVec3(8, 5),
    ]);
    // Without a landing line, and as a curve, they go straight to its end.
    for (final m in const [
      CadMultiLeader(_p, branches: [branch], landings: false),
      CadMultiLeader(_p, branches: [branch], splined: true),
    ]) {
      expect(path(m), const [CadVec3.zero, CadVec3(8, 5)]);
    }
  });

  test('lines above or below the note, or with no landing length', () {
    const vertical = CadMultiLeaderBranch(
      end: CadVec3(5, 5),
      landing: 3,
      vertical: true,
      lines: _line,
    );
    const short = CadMultiLeaderBranch(end: CadVec3(5, 5), lines: _line);
    for (final b in [vertical, short]) {
      expect(path(CadMultiLeader(_p, branches: [b])), const [
        CadVec3.zero,
        CadVec3(5, 5),
      ]);
    }
  });

  test('parts take on the properties of the whole', () {
    const note = CadText(_p, text: 'n', position: CadVec3.zero, height: 1);
    const two = CadMultiLeaderBranch(
      end: CadVec3(5, 5),
      lines: [
        ([CadVec3.zero], CadColor.byBlock),
        ([CadVec3(1, 0)], CadIndexColor(3)),
        ([], null),
      ],
    );
    const m = CadMultiLeader(_p, branches: [two], content: note);
    final [a as CadLeader, b as CadLeader, c] = m.toEntities();
    expect(a.props.color, const CadIndexColor(5));
    expect((a.props.layer, a.props.lineweight), ('L', 25));
    expect(b.props.color, const CadIndexColor(3));
    expect(c, same(note));

    const styled = CadMultiLeader(
      _p,
      branches: [two],
      lineColor: CadIndexColor(1),
      linetype: CadLinetypeRef.named('DASHED'),
      lineweight: 50,
      arrowSize: 2,
      arrowBlock: 'Dot',
    );
    final l = styled.toEntities().first as CadLeader;
    expect(l.props.color, const CadIndexColor(1));
    expect((l.props.linetype.name, l.props.lineweight), ('DASHED', 50));
    expect((l.arrowSize, l.arrowBlock), (2, 'Dot'));

    const unseen = CadMultiLeader(
      _p,
      branches: [two],
      visibleLines: false,
      content: note,
    );
    expect(unseen.toEntities(), [note]);
  });

  test('a block note places its attributes', () {
    const def = CadAttribute(
      CadEntityProps(color: CadColor.byBlock),
      tag: 'NO',
      text: 'default',
      position: CadVec3(3, 2),
      alignPoint: CadVec3(4, 2),
      height: 1,
    );
    final ins = multiLeaderBlock(
      _p,
      block: 'B',
      blockBase: const CadVec3(1, 2),
      position: const CadVec3(10, 10),
      scale: const CadVec3(2, 2, 2),
      rotation: math.pi / 2,
      normal: CadVec3.unitZ,
      values: const [(def, '42')],
    );
    final a = ins.attributes.single;
    expect((a.text, a.height, a.rotation), ('42', 2, math.pi / 2));
    expect(a.props.color, const CadIndexColor(5));
    expect(a.position.x, closeTo(10, 1e-12));
    expect(a.position.y, closeTo(14, 1e-12));
    expect(a.alignPoint!.y, closeTo(16, 1e-12));
  });

  test('OCS conversion', () {
    const p = CadVec3(1, 2, 3);
    expect(wcsToOcs(CadVec3.unitZ, p), p);
    expect(wcsToOcs(const CadVec3(0, 0, -1), p), const CadVec3(-1, 2, -3));
    final (x, y, z) = ocsAxes(const CadVec3(1, 0, 0));
    expect((x, y, z), const (CadVec3(0, 1), CadVec3(0, 0, 1), CadVec3(1, 0)));
    expect(ocsAxes(CadVec3.zero).$3, CadVec3.unitZ);
  });

  test('a leader draws its arrowhead when there is room for it', () {
    CadLeader leader(double size, {bool arrow = true, double x = 10}) =>
        CadLeader(
          _p,
          vertices: [CadVec3.zero, CadVec3(x, 0)],
          arrow: arrow,
          arrowSize: size,
        );
    expect(leader(3).drawsArrow, isTrue);
    expect(leader(5).drawsArrow, isFalse);
    expect(leader(0).drawsArrow, isFalse);
    expect(leader(3, arrow: false).drawsArrow, isFalse);
    expect(const CadLeader(_p, vertices: []).drawsArrow, isFalse);
  });

  test('the line under a note runs away from the leader', () {
    CadVec3 end(List<CadVec3> v, {bool backwards = false}) =>
        CadLeader.underNote(
          v,
          const CadVec3(2, 0),
          7,
          backwards: backwards,
        ).last;
    expect(end(const [CadVec3.zero, CadVec3(5, 5)]), const CadVec3(12, 5));
    expect(end(const [CadVec3.zero, CadVec3(-5, 5)]), const CadVec3(-12, 5));
    const up = [CadVec3.zero, CadVec3(0, 5)];
    expect(end(up), const CadVec3(7, 5));
    expect(end(up, backwards: true), const CadVec3(-7, 5));
    expect(end(const [CadVec3.zero]), CadVec3.zero);
  });
}
