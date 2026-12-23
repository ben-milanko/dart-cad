import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// 30 x 20 x 10 with a hole of 5 from the top, [deep] or right through, and
/// an M6 thread in it.
SolidFeature _tapped({double deep = 20, double? length}) => _thread(
  SolidFeature(
    kind: SolidKind.subtraction,
    sizes: const {},
    parts: [
      const SolidFeature(
        kind: SolidKind.box,
        sizes: {
          SolidSize.length: 30,
          SolidSize.width: 20,
          SolidSize.height: 10,
        },
      ),
      SolidFeature(
        kind: SolidKind.cylinder,
        sizes: {SolidSize.radius: 2.5, SolidSize.height: deep},
        position: CadVec3(15, 10, 10 - deep),
      ),
    ],
  ),
  6,
  1,
  length: length,
);

/// A bar of 8, 10 long, with a thread from its top.
SolidFeature _bar({double? length}) => _thread(
  const SolidFeature(
    kind: SolidKind.cylinder,
    sizes: {SolidSize.radius: 4, SolidSize.height: 10},
  ),
  8,
  1.25,
  length: length,
);

SolidFeature _thread(
  SolidFeature part,
  double diameter,
  double pitch, {
  double? length,
}) {
  final s = part.build();
  return SolidFeature(
    kind: SolidKind.thread,
    sizes: {
      SolidSize.diameter: diameter,
      SolidSize.pitch: pitch,
      SolidSize.length: ?length,
    },
    parts: [part],
    edges: [
      for (final e in s.edges)
        if (e.curve is EllipseCurve && (e.middle.z - 10).abs() < 1e-9)
          EdgeMark.of(s, e),
    ],
  );
}

PartView _seen(
  SolidFeature f,
  Frame3 look, {
  double? cut,
  Frame3 at = Frame3.world,
}) {
  final source = PartSource.solids([f]);
  return projectPieces(
    [
      ModelPiece(
        source.mesh()!,
        rounds: source.rounds,
        threads: source.threads,
      ).moved(at),
    ],
    look,
    section: cut == null ? null : Frame3(look.z * cut, look.x, look.y, look.z),
  );
}

final _top = ViewDirection.top.frame, _front = ViewDirection.front.frame;
final _below = frameAt(CadVec3.zero, const CadVec3(0, 0, -1));

List<CadLine> _lines(PartView v, ViewLine kind) => [
  ...?v.lines[kind]?.whereType<CadLine>(),
];

/// The upright lines [off] to either side of [middle].
Iterable<CadLine> _sides(
  PartView v,
  ViewLine kind,
  double middle,
  double off,
) => _lines(v, kind).where(
  (l) =>
      (l.start.x - l.end.x).abs() < 1e-6 &&
      ((l.start.x - middle).abs() - off).abs() < 1e-6,
);

/// The level lines at [height], as from where to where.
List<(double, double)> _across(PartView v, ViewLine kind, double height) => [
  for (final l in _lines(v, kind))
    if ((l.start.y - height).abs() < 1e-6 && (l.end.y - height).abs() < 1e-6)
      (
        _near(math.min(l.start.x, l.end.x)),
        _near(math.max(l.start.x, l.end.x)),
      ),
];

double _near(double v) => (v * 1e4).round() / 1e4;

void main() {
  test('a threaded hole seen from its end has three quarters of a circle', () {
    final v = _seen(_tapped(), _top);
    final arc = v.lines[ViewLine.thread]!.single as CadArc;
    expect(arc.radius, closeTo(3, 1e-9));
    expect((arc.center - const CadVec3(15, 10)).length, closeTo(0, 1e-9));
    expect(arc.startAngle, closeTo(math.pi / 2, 1e-6));
    expect(arc.endAngle % (2 * math.pi), closeTo(0, 1e-6));
    final circle = v.lines[ViewLine.visible]!.whereType<CadCircle>().single;
    expect(circle.radius, closeTo(2.5, 1e-9));
    // The layers have it thin.
    final drawn = drawnView(v, hidden: true, tangent: true, hatch: 3);
    expect(
      drawn.whereType<CadArc>().single.props.layer,
      DrawingView.threadLayer,
    );
    final plain = drawnView(
      v,
      hidden: true,
      tangent: true,
      hatch: 3,
      plain: true,
    );
    expect(
      plain.whereType<CadArc>().single.props.lineweight,
      isNot(plain.whereType<CadCircle>().single.props.lineweight),
    );
  });

  test('from behind a blind one is hidden', () {
    final v = _seen(_tapped(deep: 6), _below);
    expect(v.lines[ViewLine.thread], isNull);
    final arcs = v.lines[ViewLine.hidden]!.whereType<CadArc>();
    expect(arcs.single.radius, closeTo(3, 1e-9));
    // So is one that ends before the hole does.
    final short = _seen(_tapped(length: 5), _below);
    expect(short.lines[ViewLine.thread], isNull);
    expect(short.lines[ViewLine.hidden]!.single, isA<CadArc>());
    expect(_seen(_tapped(), _below).lines[ViewLine.hidden], isNull);
  });

  test('from the side it is hidden, with a line where it ends', () {
    final v = _seen(_tapped(deep: 8, length: 5), _front);
    expect(v.lines[ViewLine.thread], isNull);
    final sides = _sides(v, ViewLine.hidden, 15, 3);
    expect(sides, hasLength(2));
    for (final l in sides) {
      expect((l.start.y - l.end.y).abs(), closeTo(5, 1e-6));
    }
    expect(_across(v, ViewLine.hidden, 5).single, (12.0, 18.0));
    // One that goes all the way has none.
    final whole = _seen(_tapped(), _front);
    expect(_sides(whole, ViewLine.hidden, 15, 3), hasLength(2));
    expect(_across(whole, ViewLine.hidden, 0), isEmpty);
  });

  test('a section shows it, where it is cut', () {
    final f = _tapped(deep: 8, length: 5);
    final v = _seen(f, _front, cut: -10);
    expect(_sides(v, ViewLine.thread, 15, 3), hasLength(2));
    expect(_across(v, ViewLine.visible, 5), [(12.0, 18.0)]);
    // Beside the middle it is less wide.
    for (final off in [1.0, -1.0]) {
      final beside = _seen(f, _front, cut: -10 + off);
      expect(
        _sides(beside, ViewLine.thread, 15, math.sqrt(8)),
        hasLength(2),
        reason: '$off',
      );
    }
    // Between the hole and the thread only that shows.
    final edge = _seen(f, _front, cut: -10 - 2.8);
    expect(
      _sides(edge, ViewLine.thread, 15, math.sqrt(9 - 2.8 * 2.8)),
      hasLength(2),
    );
    expect(_seen(f, _front, cut: -10 - 4).lines[ViewLine.thread], isNull);
    // Cut through across.
    final low = _seen(f, _top, cut: 7);
    expect(low.lines[ViewLine.thread]!.single, isA<CadArc>());
    expect(_seen(f, _top, cut: 4).lines[ViewLine.thread], isNull);
    expect(
      _seen(_tapped(), _below, cut: -7).lines[ViewLine.thread]!.single,
      isA<CadArc>(),
    );
  });

  test('half a section has it on the half that is cut', () {
    final source = PartSource.solids([_tapped(length: 5)]);
    PartView half(Frame3 look, List<CadVec3> cut) => projectPieces(
      [
        ModelPiece(
          source.mesh()!,
          rounds: source.rounds,
          threads: source.threads,
        ),
      ],
      look,
      path: SectionPath.through(cut, look.z, half: true),
    );
    final v = half(_front, const [CadVec3(0, 10), CadVec3(15, 10)]);
    expect(_sides(v, ViewLine.thread, 15, 3).single.start.x, closeTo(12, 1e-6));
    expect(_across(v, ViewLine.visible, 5), [(12.0, 15.0)]);
    expect(_sides(v, ViewLine.hidden, 15, 3).single.start.x, closeTo(18, 1e-6));
    final top = half(_top, const [CadVec3(0, 10, 7), CadVec3(15, 10, 7)]);
    expect(top.lines[ViewLine.thread]!.single, isA<CadArc>());
  });

  test('a thread on a bar', () {
    const root = 4 - 0.6134 * 1.25;
    final f = _bar(length: 6);
    final top = _seen(f, _top);
    expect(
      (top.lines[ViewLine.thread]!.single as CadArc).radius,
      closeTo(root, 1e-9),
    );
    expect(_seen(f, _below).lines[ViewLine.hidden]!.single, isA<CadArc>());
    expect(_seen(_bar(), _below).lines[ViewLine.hidden], isNull);
    final v = _seen(f, _front);
    expect(_sides(v, ViewLine.thread, 0, root), hasLength(2));
    expect(_across(v, ViewLine.visible, 4).single, (-4.0, 4.0));
    expect(v.lines[ViewLine.hidden], isNull);
    final cut = _seen(f, _front, cut: 0);
    expect(_sides(cut, ViewLine.thread, 0, root), hasLength(2));
    expect(
      _seen(f, _front, cut: -3.5).lines[ViewLine.thread],
      isNull,
      reason: 'the cut is outside the bottom of the thread',
    );
    expect(_seen(f, _front, cut: -5).lines, isEmpty);
  });

  test('a slant has none, a mirror does, a stretched one does not', () {
    final f = _tapped();
    expect(
      _seen(f, ViewDirection.isoSouthWest.frame).lines[ViewLine.thread],
      isNull,
    );
    Frame3 wide(double x) => Frame3(
      CadVec3.zero,
      CadVec3(x, 0),
      const CadVec3(0, 1),
      const CadVec3(0, 0, 1),
    );
    final mirrored = _seen(f, _top, at: wide(-1)).lines[ViewLine.thread]!;
    final arc = mirrored.single as CadArc;
    expect(arc.center.x, closeTo(-15, 1e-9));
    // Open at the upper right all the same.
    expect(arc.startAngle, closeTo(math.pi / 2, 1e-6));
    expect(_seen(f, _top, at: wide(2)).lines[ViewLine.thread], isNull);
  });

  test('a hole as wide as its thread still shows one', () {
    const seat = ThreadSeat.hole(Frame3.world, radius: 3, length: 5);
    final t = PartThread.on(seat, diameter: 6, pitch: 1);
    expect(t.depthRadius, closeTo(3.4, 1e-9));
    expect(t.name(1), 'M6');
    expect(t.name(25.4), isNull);
    expect(t.endsAt(5), isFalse);
    expect(t.withLines([]).spans, isEmpty);
  });

  test('views of the model have them', () {
    final block = PartSource.solids([_tapped()]).block('P')!;
    final pieces = modelPieces(const [
      CadInsert(CadEntityProps(), block: 'P', position: CadVec3(100, 0)),
    ], (_) => block);
    final drawn = ModelView(look: _top).draw(pieces);
    final arc = drawn.whereType<CadArc>().single;
    expect(arc.props.layer, DrawingView.threadLayer);
    expect(arc.center.x, closeTo(115, 1e-9));
  });

  group('a workshop drawing', () {
    /// A strip with [count] threaded holes and a plain one.
    PartSource strip(int count, double thread) => PartSource.sheetMetal(
      SheetMetalPart(
        outline: rectangleLoop(0, 0, 120, 40),
        thickness: 3,
        holes: [
          for (var i = 0; i < count; i++) circleLoop(20 + i * 25, 20, 2.5),
          circleLoop(110, 10, 2.5),
        ],
        taps: [
          for (var i = 0; i < count; i++)
            SheetTap((diameter: thread, pitch: 1), x: 20 + i * 25, y: 20),
        ],
      ),
    );

    WorkshopSheet sheet(PartSource s) =>
        WorkshopSheet(mesh: s.mesh()!, threads: s.threads);

    List<String> notes(Iterable<CadEntity> all) => [
      for (final e in all)
        if (e is CadDimension && e.kind == CadDimensionKind.diameter) e.text,
    ];

    test('names the threads', () {
      expect(notes(sheet(strip(3, 6)).entities), ['3x M6', '']);
      expect(notes(sheet(strip(1, 6)).entities), ['M6', '']);
      final names = [for (final l in WorkshopSheet.layers) l.name];
      expect(names.toSet(), hasLength(names.length));
    });

    test('follows the part', () {
      final d = CadDrawing(units: CadUnits.millimeters);
      final source = strip(3, 6);
      d.blocks['PART'] = source.block('PART')!;
      d.modelSpace.add(
        const CadInsert(
          CadEntityProps(),
          block: 'PART',
          position: CadVec3.zero,
        ),
      );
      final made = sheet(source);
      final paper = [...made.entities];
      for (final v in made.views) {
        d.blocks[v.name] = CadBlock(
          v.name,
          entities: v.entities,
          source: v.source(source.id, CadUnits.millimeters).encode(),
        );
        paper.add(
          CadInsert(
            const CadEntityProps(),
            block: v.name,
            position: v.position,
            scale: CadVec3(v.scale, v.scale, v.scale),
          ),
        );
      }
      d.blocks['*Paper_Space'] = CadBlock('*Paper_Space', entities: paper);
      d.layouts.add(
        const CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1),
      );
      List<String> after(PartSource now) {
        final change = changePart(
          d,
          source.copyWith(data: now.data),
          builders: workshopBuilders(d),
        );
        final swaps = change.replace[paper]!;
        return notes([for (final e in paper) swaps[e] ?? e]);
      }

      expect(after(strip(2, 6)), ['2x M6', '']);
      expect(after(strip(1, 6)), ['M6', '']);
    });
  });
}
