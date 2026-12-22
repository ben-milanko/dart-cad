// Text in the break of a dimension line.
import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadLine _line(double x0, double y0, double x1, double y1) =>
    CadLine(_p, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

CadMText _label(
  String text, {
  double x = 50,
  double y = 20,
  double width = 0,
  int attachment = 5,
}) => CadMText(
  _p,
  text: text,
  position: CadVec3(x, y),
  height: 4,
  width: width,
  attachment: attachment,
);

/// Extension lines, and a dimension line at y 20 broken from [a] to [b].
List<CadEntity> _broken(double a, double b) => [
  _line(0, 1, 0, 22),
  _line(100, 1, 100, 22),
  _line(0, 20, a, 20),
  _line(b, 20, 100, 20),
  _line(-1, 19, 1, 21),
  _line(99, 19, 101, 21),
];

CadTextRun _run(
  List<CadEntity> entities, {
  String block = '*D1',
  CadInsert? insert,
}) => CadDisplayListBuilder(
  CadDrawing(
    modelSpace: [insert ?? CadInsert(_p, block: block, position: CadVec3.zero)],
    blocks: {block: CadBlock(block, entities: entities)},
  ),
).buildModel().primitives.whereType<CadTextRun>().single;

void main() {
  test('the break limits short, long and dual-unit text', () {
    for (final (text, half) in [
      ('5', 3.0),
      ("10' [3048]", 15.0),
      ("123'-11 15/16\" [37793]", 35.0),
    ]) {
      final t = _run([..._broken(50 - half, 50 + half), _label(text)]);
      expect(t.text, text);
      expect(t.maxWidth, closeTo(2 * half - 1, 1e-9), reason: text);
      expect(t.source, isA<CadInsert>());
      expect(t.bounds.width, lessThanOrEqualTo(2 * half));
    }
  });

  test('a dimension draws its picture as a block would', () {
    CadDrawing drawing({bool frozen = false}) => CadDrawing(
      layers: {
        'D': CadLayer('D', color: const CadIndexColor(3), frozen: frozen),
      },
      modelSpace: [
        CadDimension(
          const CadEntityProps(layer: 'D', color: CadIndexColor(1)),
          kind: CadDimensionKind.linear,
          points: const [CadVec3.zero, CadVec3(100, 0), CadVec3(100, 20)],
          picture: [
            const CadLine(
              CadEntityProps(color: CadColor.byBlock),
              start: CadVec3.zero,
              end: CadVec3(100, 0),
            ),
            ..._broken(40, 60),
            _label('5'),
          ],
        ),
      ],
    );
    final all = CadDisplayListBuilder(drawing()).buildModel().primitives;
    final block = all.whereType<CadStroke>().first;
    expect((block.layer, block.color & 0xffffff), ('D', 0xff0000));
    expect(all.map((p) => p.layer).toSet(), {'D'});
    final text = all.whereType<CadTextRun>().single;
    expect(text.maxWidth, closeTo(19, 1e-9));
    expect(text.source, isA<CadDimension>());
    final frozen = CadDisplayListBuilder(drawing(frozen: true))
        .buildModel()
        .primitives;
    expect(frozen.every((p) => p.frozenBy.single == 'D'), isTrue);
  });

  test('the nearer line counts, from either anchor', () {
    expect(_run([..._broken(30, 60), _label('x')]).maxWidth, closeTo(19, 1e-9));
    final left = _label('x', x: 31, attachment: 4);
    expect(_run([..._broken(30, 60), left]).maxWidth, closeTo(28.5, 1e-9));
    final right = _label('x', x: 59, attachment: 6);
    expect(_run([..._broken(30, 60), right]).maxWidth, closeTo(28.5, 1e-9));
  });

  test('it turns and scales with the insert', () {
    final t = _run(
      [..._broken(40, 60), _label('x')],
      insert: const CadInsert(
        _p,
        block: '*D1',
        position: CadVec3(7, 8),
        scale: CadVec3(2, 2, 2),
        rotation: math.pi / 2,
      ),
    );
    expect(t.maxWidth, closeTo(38, 1e-9));
  });

  test('the curved line of an angular dimension counts', () {
    // Radius 50 about the origin, broken around the top.
    CadArc arc(double from, double to) => CadArc(
      _p,
      center: CadVec3.zero,
      radius: 50,
      startAngle: from,
      endAngle: to,
    );
    final t = _run([
      arc(math.pi / 4, math.pi / 2 - 0.2),
      arc(math.pi / 2 + 0.2, 3 * math.pi / 4),
      _label('45°', x: 0, y: 50),
    ]);
    expect(t.maxWidth, closeTo(2 * (50 * math.sin(0.2) - 0.5), 0.1));
  });

  test('text above, below or across the line is left alone', () {
    final whole = [..._broken(40, 40), _line(40, 20, 60, 20)];
    for (final t in [
      _label('above', y: 21, attachment: 8),
      _label('below', y: 19, attachment: 2),
      _label('across'),
      _label('over\nunder'),
    ]) {
      expect(_run([...whole, t]).maxWidth, 0, reason: t.text);
    }
    expect(_run([_label('alone')]).maxWidth, 0);
  });

  test('a baseline text above the line is left alone', () {
    const at = CadVec3(50, 21);
    const t = CadText(
      _p,
      text: '100',
      position: at,
      alignPoint: at,
      height: 4,
      hAlign: CadTextHAlign.center,
    );
    expect(_run([_line(0, 20, 100, 20), t]).maxWidth, 0);
  });

  test('text in a break stays on one line', () {
    final one = _run([..._broken(40, 60), _label('a b', width: 18)]);
    expect(one.wrapWidth, 0);
    final two = _run([..._broken(40, 60), _label(r'a\Pb', width: 18)]);
    expect(two.wrapWidth, 18);
    // A note at the end of a leader may wrap, and is as wide as it is.
    final note = _run([_line(0, 20, 49, 20), _label('a b', width: 18)]);
    expect(note.wrapWidth, 18);
    expect(note.maxWidth, 0);
  });

  test('a dashed or closed dimension line counts', () {
    const dashed = CadEntityProps(linetype: CadLinetypeRef.named('D'));
    final d = CadDrawing(
      modelSpace: const [CadInsert(_p, block: '*d1', position: CadVec3.zero)],
      linetypes: {
        'D': const CadLinetype('D', pattern: [2, -1]),
      },
      blocks: {
        '*d1': CadBlock(
          '*d1',
          entities: [
            const CadLine(dashed, start: CadVec3(38, 20), end: CadVec3(0, 20)),
            const CadPolyline(
              _p,
              vertices: [
                CadPolylineVertex(60, 20),
                CadPolylineVertex(100, 20),
                CadPolylineVertex(100, 22),
              ],
              closed: true,
            ),
            _label('x'),
          ],
        ),
      },
    );
    final t = CadDisplayListBuilder(d)
        .buildModel()
        .primitives
        .whereType<CadTextRun>()
        .single;
    expect(t.maxWidth, closeTo(19, 1e-9));
  });

  test('other blocks keep their text', () {
    final t = _run([..._broken(40, 60), _label('x')], block: 'VALVE');
    expect(t.maxWidth, 0);
  });
}
