import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/solid_history.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

/// Writes a stream of values that start with their type.
class _Stream {
  final _out = BytesBuilder();

  void raw(List<int> bytes) => _out.add(bytes);

  static List<int> count(int v) {
    var rest = v < 0 ? -v : v;
    final bytes = <int>[];
    while (rest > 0) {
      bytes.add(rest & 0xFF);
      rest >>= 8;
    }
    return [v < 0 ? 0xFF - bytes.length : bytes.length + 1, ...bytes];
  }

  void block(int type, List<int> body) =>
      raw([type, ...count(body.length), ...body]);

  static List<int> number(double v) => switch (v) {
    0 => const [0x25],
    _ when v == v.roundToDouble() => [0x26, ...count(v.round())],
    _ => [
      6,
      ...Uint8List(8)..buffer.asByteData().setFloat64(0, v, Endian.little),
    ],
  };

  void point(double x, double y, double z, {bool direction = false}) => block(
    direction ? 0x0C : 0x0B,
    [...number(x), ...number(y), ...number(z)],
  );

  void text(String s, {bool marked = true}) => block(9, [
    if (marked) ...[0xEE, ...count(s.length)],
    ...s.codeUnits,
  ]);

  static List<int> id(int id) => [id, ...List.filled(15, 7)];

  /// The stream after its header.
  Uint8List get bytes {
    final body = _out.toBytes();
    final head = ByteData(28)
      ..setInt32(0, 6, Endian.little)
      ..setInt32(8, body.length, Endian.little)
      ..setInt32(12, 28, Endian.little)
      ..setInt32(16, 1252, Endian.little);
    return Uint8List.fromList([...head.buffer.asUint8List(), ...body]);
  }
}

/// An object with this [id] that uses others, holding what [body] writes.
Uint8List _object(
  int id,
  List<int> uses,
  void Function(_Stream s) body, {
  void Function(_Stream s)? before,
}) {
  final inner = _Stream();
  body(inner);
  final s = _Stream()
    ..raw([0x20, 5, 7])
    ..raw([0x0D, ..._Stream.id(id), 4, 0, 0, 0])
    ..raw([0x32, 0x22]);
  s.block(0x0E, [
    ..._Stream.count(uses.length),
    for (final u in uses) ...[..._Stream.id(u), 0xFF, 0xFF, 0xFF, 0xFF],
  ]);
  s.raw([0x1A, 0x19, 1]);
  before?.call(s);
  s.block(0x16, [5, 0, 0, 0, 0, ...inner.bytes]);
  return Uint8List.fromList([1, 2, 3, ...s.bytes, 9]);
}

List<int> _ref(int id) => [0x0D, ..._Stream.id(id), 0xFF, 0xFF, 0xFF, 0xFF];

Uint8List _size(int id, String title, double value, [String? formula]) =>
    _object(id, const [], (s) {
      s.raw([0x1F, 1, 0x03, ..._Stream.count(12), ..._Stream.number(value)]);
      s
        ..text('dist$id')
        ..text(formula ?? '$value')
        ..text('$value', marked: false);
      if (title.isNotEmpty) s.text(title);
    });

/// A step made by [tool], with edges written by [edges].
Uint8List _step(
  int id,
  String name,
  List<int> uses, {
  int tool = 0x1000019B,
  void Function(_Stream s)? edges,
  void Function(_Stream s)? after,
}) => _object(id, uses, (s) {
  List<int> kind(int v) => [
    0x1C,
    ...Uint8List(4)..buffer.asByteData().setInt32(0, v, Endian.little),
    ...[0x18, 0, 0xAA, 0xAA, 0xAA, 0xAA, 5, 0x0B, 0, 0, 0, 0],
  ];
  s
    ..raw([0x1C, ...List.filled(16, 0x77)])
    ..raw(kind(0x16))
    ..raw([0x1B, ...List.filled(128, 0)])
    ..raw(kind(tool))
    ..raw([0x05, ..._Stream.count(1 << 40)])
    ..text(name);
  if (edges != null) {
    final list = _Stream();
    edges(list);
    final body = list._out.toBytes();
    s.block(0x10, [..._Stream.count(9), ...body]);
  }
  after?.call(s);
});

void _line(_Stream s, List<double> a, List<double> b) => s
  ..raw([0x1F, 1])
  ..point(a[0], a[1], a[2])
  ..point(b[0], b[1], b[2]);

final _solid = _object(1, [10, 20, 30, 40, 50, 60, 70, 75, 78, 80, 90, 99], (
  s,
) {
  s
    ..block(0x0F, [1, 2, 3])
    ..text('Sheet metal')
    ..text('Part (1)');
});

final _others = [
  _size(10, 'Thickness', 1.6),
  _size(21, 'Length', 30, '2*15'),
  _size(22, 'Radius', 2),
  _size(23, 'Angle', 90),
  _step(
    20,
    'Bend by edge (2)',
    [21, 22, 23, 98],
    edges: (s) {
      _line(s, [0, 0, 1.6], [-70.5, 0, 1.6]);
      // An arc about Y that starts along X.
      s
        ..raw([0x1F, 1])
        ..point(5, 0, 2)
        ..raw([0x2F, 0x2E])
        ..raw(_Stream.number(0))
        ..raw(_Stream.number(math.pi / 2))
        ..raw(_Stream.number(3.5))
        // A free curve, by many points.
        ..raw([0x1F, 1, 0x14, 3, 0, 2, 2, 0x11])
        ..raw([0x2C, 0x2C, 0x2C, 0x2D, 0x30]);
    },
    after: (s) => s.raw([0x31, ..._Stream.number(0.4), 0x25]),
  ),
  _step(30, 'Cutout', [], edges: (s) => _line(s, [1, 2, 3], [4, 5, 6])),
  _size(41, 'Clearance of chopped ending', 0),
  _step(40, 'Corner', [41]),
  _size(51, '', 5),
  _step(50, 'McFilletFeature', [51], tool: 0x10000194),
  _step(60, 'McChamferFeature', [51], tool: 0x10000193),
  for (final (i, v) in [14.0, 1.0, 58.0, 100.0].indexed) _size(71 + i, '', v),
  _step(70, 'Holes', [71, 72, 73, 74], tool: 0x10000186),
  // Without its edges, but with its outline.
  _step(75, 'Hole', [], after: (s) => s.raw([0x31, ..._ref(3), ..._ref(76)])),
  _object(
    76,
    [],
    (s) => s
      ..text('Sketch profile')
      ..raw([..._ref(3), ..._ref(77)]),
    before: (s) {
      final list = _Stream()
        ..raw([0x20, 1, 3])
        ..block(0x13, [1, 2, 3, 4])
        ..block(0x13, [
          72, 0, 0, 0, //
          for (final v in [1, 2, 0, 5, 2, 0, 1, 9, 0])
            ..._Stream.number(v + 0.5).skip(1),
        ]);
      s.block(0x10, [..._Stream.count(1), ...list._out.toBytes()]);
    },
  ),
  _object(77, [], (s) {
    s
      ..text('Planar sketch')
      ..point(10, 20, 30)
      ..point(0, -1, 0, direction: true)
      ..raw([0x30]);
  }),
  // Whose outline or sketch isn't there.
  _step(78, 'Cutout (2)', [], after: (s) => s.raw(_ref(79))),
  _object(
    79,
    [],
    (s) => s.text('Sketch profile'),
    before: (s) => s.block(0x10, [
      ..._Stream.count(1),
      ...(_Stream()..block(0x13, [72, 0, 0, 0, ...List.filled(72, 0)]))._out
          .toBytes(),
    ]),
  ),
  _step(80, 'Flatten', []),
  _step(90, 'Mirror', [], tool: 0x10000200, after: (s) => s.raw([0xFE])),
  _object(99, [], (_) {}),
  Uint8List(40),
];

/// A view of the solids [of], drawn at 500, 200 and turned a quarter there.
Uint8List _viewOf(
  List<int> of, {
  String name = 'Front',
  double x = 1,
  double at = 500,
}) => _object(90, const [], (s) {
  s.text(name);
  void solids(List<int> ids) => s
    ..raw([0x1F, 1])
    ..block(0x0E, [
      ..._Stream.count(ids.length),
      for (final u in ids) ...[..._Stream.id(u), 0xFF, 0xFF, 0xFF, 0xFF],
    ]);
  // Another view that hangs on this, then its own.
  solids([91]);
  solids(of);
  s
    ..point(at, 200, 0)
    ..point(0, 1, 0, direction: true)
    ..point(-1, 0, 0, direction: true)
    ..point(10, 20, 30)
    ..point(x, 0, 0, direction: true)
    ..point(0, 0, 1, direction: true)
    ..point(0, 0, 0)
    ..point(1, 0, 0, direction: true)
    ..point(0, 1, 0, direction: true);
});

void main() {
  test('a solid lists its steps with their sizes, in order', () {
    final all = readSolidHistory(_solid, SolidSteps(_others));
    expect(all.map((f) => '${f.kind.name}: $f'), [
      'sheet: Sheet metal [Thickness=1.6]',
      'bend: Bend by edge (2) '
          '[Length=30.0, Radius=2.0, Angle=90.0, K-factor=0.4]',
      'cutout: Cutout []',
      'corner: Corner [Clearance of chopped ending=0.0]',
      'fillet: McFilletFeature [Radius=5.0]',
      'chamfer: McChamferFeature [Distance=5.0]',
      'pattern: Holes '
          '[Columns=14.0, Rows=1.0, Column spacing=58.0, Row spacing=100.0]',
      'cutout: Hole []',
      'cutout: Cutout (2) []',
      'flatten: Flatten []',
      'other: Mirror []',
    ]);
    expect(all[1].sizes.first.expression, '2*15');
    expect(all[1].size('Radius'), 2);
    expect(all[1].size('Width'), isNull);

    final [line as CadLine, arc as CadEllipse] = all[1].edges;
    expect(line.end, const CadVec3(-70.5, 0, 1.6));
    expect(arc.center, const CadVec3(5, 0, 2));
    expect(arc.majorAxis, const CadVec3(3.5, 0));
    expect(arc.normal, const CadVec3(0, 1));
    expect((arc.startParam, arc.endParam), (0, math.pi / 2));

    // Drawn on a plane at (10, 20, 30) with X along -Y and Y up.
    final hole = all[7].edges.cast<CadLine>();
    expect(hole.map((e) => e.start), const [
      CadVec3(10, 18.5, 32.5),
      CadVec3(10, 14.5, 32.5),
      CadVec3(10, 18.5, 39.5),
    ]);
    expect(hole.last.end, hole.first.start);
    expect(all[8].edges, isEmpty);
  });

  test('a solid of another kind has a first step too', () {
    final box = _object(1, const [], (s) => s.text('Box'));
    expect(
      readSolidHistory(box, SolidSteps(const [])).single.kind,
      CadFeatureKind.other,
    );
  });

  test('damage costs only what it hits', () {
    expect(readSolidHistory(Uint8List(100), SolidSteps(_others)), isEmpty);
    expect(readSolidHistory(Uint8List(3), SolidSteps(_others)), isEmpty);
    final empty = Uint8List.fromList(_Stream().bytes);
    expect(readSolidHistory(empty, SolidSteps(_others)), isEmpty);
    // Cut anywhere, it still reads what comes before.
    for (var n = 0; n < _others[4].length; n += 7) {
      final cut = [..._others.take(4), Uint8List.sublistView(_others[4], 0, n)];
      final all = readSolidHistory(_solid, SolidSteps(cut));
      expect(all.first.name, 'Sheet metal');
    }
  });

  test('a view tells how it looks at its solids', () {
    final solids = SolidIds({'A': _solid, 'BAD': Uint8List(9)});
    final read = SolidViewPlace.read(_viewOf([1]))!;
    expect(read.at, const CadVec3(500, 200));
    final v = read.of(solids)!;
    expect(v.origin, const CadVec3(10, 20, 30));
    // Turned with the plane it is on.
    expect(v.x, const CadVec3(0, 0, -1));
    expect(v.y, const CadVec3(1, 0, 0));
    expect(v.solids, ['A']);
    expect((v.isSection, v.isWhole), (false, true));

    // One of its solids has no block.
    final less = SolidViewPlace.read(_viewOf([1, 2], name: 'Section A'))!;
    expect(less.of(solids)!.solids, ['A']);
    expect(less.of(solids)!.isWhole, isFalse);
    expect(less.of(solids)!.isSection, isTrue);
    expect(SolidViewPlace.read(_viewOf([2]))!.of(solids), isNull);
  });

  test('a view that is broken is only a picture', () {
    expect(SolidViewPlace.read(Uint8List(100)), isNull);
    expect(SolidViewPlace.read(_solid), isNull);
    expect(SolidViewPlace.read(_viewOf([])), isNull);
    expect(SolidViewPlace.read(_viewOf([1], x: 2)), isNull);
    expect(SolidViewPlace.read(_viewOf([1], at: double.nan)), isNull);
    final whole = _viewOf([1]);
    for (var n = 0; n < whole.length; n += 3) {
      SolidViewPlace.read(Uint8List.sublistView(whole, 0, n));
    }
  });

  for (final version in [DwgVersion.r2000, DwgVersion.r2018]) {
    test('a $version drawing gives its solids their history', () {
      final picture = Uint8List(8 + 8 + 4 + 48);
      final bytes = picture.buffer.asByteData()
        ..setInt32(0, picture.length, Endian.little)
        ..setInt32(4, 1, Endian.little)
        ..setInt32(8, 60, Endian.little)
        ..setInt32(12, 6, Endian.little)
        ..setInt32(16, 2, Endian.little);
      bytes.setFloat64(44, 9, Endian.little);
      final b = DwgBuild(version)..standardTables();
      b.classes
        ..add(const ClassDef(500, solidWithHistory, isEntity: true))
        ..add(const ClassDef(501, solidHistoryStep))
        ..add(const ClassDef(502, 'OTHER', isEntity: true))
        ..add(const ClassDef(503, solidView, isEntity: true));
      for (final type in [500, 502, 503]) {
        b.add(
          b.ent(type, 0x100 + type, gfx: picture)
            ..entity(const Ent())
            ..d.bits(1, 3)
            ..d.bytes(type == 503 ? _viewOf([1]) : _solid),
        );
      }
      for (final (i, o) in _others.indexed) {
        b.add(
          b.obj(501, 0x500 + i)
            ..object(owner: 1)
            ..d.bits(1, i % 5)
            ..d.bytes(o),
        );
      }
      final d = DwgDrawingBuilder(b.toFile()).build();
      final [part, other, view] = [
        for (final i in d.modelSpace.whereType<CadInsert>()) d.block(i.block)!,
      ];
      expect(part.history, hasLength(11));
      expect(part.history, same(part.history));
      expect(other.history, isEmpty);
      expect((part.view, other.view), (null, null));
      expect(view.view!.solids, [part.name]);
      expect(view.view, same(view.view));
      expect(view.copyWith().view!.solids, [part.name]);
      // It can be picked up in its middle, and is drawn where it was.
      final at = d.modelSpace.whereType<CadInsert>().last.position;
      expect(at, const CadVec3(500, 200));
      expect(view.basePoint, at);
    });
  }
}
