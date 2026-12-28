import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dgn/src/cfb.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'dgn_builders.dart';

part 'v8_writer_edits.dart';

const _p = CadEntityProps(layer: 'Walls');
const _red = CadEntityProps(
  layer: 'Walls',
  color: CadTrueColor(0xFF0000),
  linetype: CadLinetypeRef.named('Continuous'),
  lineweight: 0,
);

Uint8List _table({int attachment = 0, int count = 0}) => v8Element(
  type: 96,
  level: 1,
  id: 40 + attachment,
  size: 0x40,
  body: (w) => w
    ..u32(0x20, count)
    ..u32(0x28, attachment),
);

Uint8List _level(int id, String name, {bool on = true, int elementId = 0}) =>
    v8Element(
      type: 95,
      level: 1,
      id: elementId,
      size: 0x68,
      component: true,
      body: (w) => w
        ..u32(0x20, id)
        ..u16(0x2A, on ? 0x60 : 0x20)
        ..u32(0x44, 1)
        ..u32(0x48, 3),
      linkages: [v8StringLinkage(1, name)],
    );

/// A colour table that starts red, green, blue and white.
Uint8List _colours() => v8Element(
  type: 5,
  level: 1,
  id: 44,
  size: 0x330,
  body: (w) =>
      w..bytesAt(0x25, [255, 0, 0, 0, 255, 0, 0, 0, 255, 255, 255, 255]),
);

Uint8List _graphic(
  int type,
  int size,
  int id,
  void Function(V8Body w) body, {
  bool is3d = false,
  bool header = false,
  bool component = false,
  int color = 0,
  int props = 0,
  List<Uint8List> linkages = const [],
}) => v8Element(
  type: type,
  size: size,
  id: id,
  level: 64,
  is3d: is3d,
  header: header,
  component: component,
  color: color,
  props: props,
  linkages: linkages,
  body: body,
);

Uint8List _line(
  int id,
  List<double> a,
  List<double> b, {
  bool component = false,
}) => _graphic(
  3,
  0x68 + 16 * a.length,
  id,
  (w) => w.f64s(0x68, [...a, ...b]),
  is3d: a.length == 3,
  component: component,
);

/// The file header with the highest element id and the time of saving.
Uint8List _fileHeader(int id) {
  final data = Uint8List(1576);
  ByteData.sublistView(data).setUint32(0x128, id, Endian.little);
  return Uint8List.fromList([
    1, 0, 4, ...Uint8List(17), //
    ...const ZLibEncoder().encodeBytes(data),
  ]);
}

Uint8List _file(
  List<Uint8List> graphics, {
  List<Uint8List> shared = const [],
  List<Uint8List>? levels,
  Map<String, Uint8List> extra = const {},
}) => v8File(
  nonModel: [
    _colours(),
    ...levels ??
        [
          _table(attachment: 9, count: 1),
          _level(64, 'Old name', elementId: 41),
          _table(count: 2),
          _level(1, 'Default', elementId: 42),
          _level(64, 'Walls', elementId: 43),
        ],
    ...shared,
  ],
  models: [
    V8Model(
      header: v8ModelHeader(name: 'Plan'),
      graphics: graphics,
    ),
  ],
  extraStreams: {
    'Dgn~H': _fileHeader(500),
    r'Dgn^Nm/$2': _keep,
    'Notes': Uint8List.fromList(List.generate(9000, (i) => i % 251)),
    ...extra,
  },
);

/// An element stream of one element of a type the reader leaves alone.
final _keep = v8Stream([v8Element(type: 99, id: 7, size: 0x40)]);

const _space = '*Model_Plan';

List<CadEntity> _entities(CadDrawing d, [String block = _space]) =>
    d.blocks[block]!.entities;

/// Puts [now] in the place of object [i].
void _edit(CadDrawing d, int i, CadEntity? now, [String block = _space]) {
  final list = _entities(d, block);
  if (now == null) {
    list.removeAt(i);
    return;
  }
  recordReplacement(list[i], now);
  list[i] = now;
}

/// Saves [d], which has to come out whole, and reads the file again.
CadDrawing _again(CadDrawing d) {
  final save = encodeDgn(d);
  expect(save.unsaved, isEmpty);
  expect(save.simplified, isEmpty);
  return readDgn(save.bytes);
}

/// The one element that [entity] is saved as and read back from.
T _back<T extends CadEntity>(CadEntity entity, {bool is3d = false}) {
  final d = readDgn(
    _file(
      is3d
          ? [
              _line(1, [0, 0, 0], [1, 1, 1]),
            ]
          : const [],
    ),
  );
  _entities(d).add(entity);
  return _entities(_again(d)).last as T;
}

Matcher _at(double x, double y, [double z = 0]) => predicate<CadVec3>(
  (v) => (v - CadVec3(x, y, z)).length < 1e-6,
  'is at ($x, $y, $z)',
);

List<List<double>> _xy(Iterable<CadPolylineVertex> vertices) => [
  for (final v in vertices)
    [
      for (final c in [v.x, v.y, v.bulge]) (c * 1e6).round() / 1e6,
    ],
];

void main() {
  group('edits', _edits);
  group('layers', _layers);
  group('shared cells', _sharedCells);

  test('only a drawing from a V8 file can be saved', () {
    expect(canEncodeDgn(CadDrawing()), isFalse);
    expect(
      () => encodeDgn(CadDrawing()),
      throwsA(
        isA<DgnSaveException>().having(
          (e) => '$e',
          'message',
          contains('opened from'),
        ),
      ),
    );
  });

  test('an unedited drawing is saved byte for byte', () {
    final bytes = _file([
      _line(1, [0, 0], [5, 5]),
    ]);
    final d = readDgn(bytes);
    expect(canEncodeDgn(d), isTrue);
    expect(encodeDgn(d).bytes, bytes);
  });

  test('an edit changes one element and leaves every other stream alone', () {
    final bytes = _file([
      _line(1, [0, 0], [5, 5]),
      _line(2, [0, 0], [7, 7]),
      _line(3, [0, 0], [9, 9]),
    ]);
    final d = readDgn(bytes);
    final list = _entities(d);
    _edit(
      d,
      1,
      CadLine(list[1].props, start: CadVec3(1, 2), end: CadVec3(3, 4)),
    );
    list.removeAt(2);
    final time = DateTime.utc(2026, 12, 23);
    final saved = encodeDgn(d, modified: time).bytes;
    final now = _entities(readDgn(saved)).cast<CadLine>();
    expect(now, hasLength(2));
    expect(now[0].end, _at(5, 5));
    expect(now[1].start, _at(1, 2));

    final a = CfbFile.open(bytes), b = CfbFile.open(saved);
    expect(b.entries.map((e) => e.path), a.entries.map((e) => e.path));
    expect(
      [
        for (final e in a.entries)
          if (e.isStream && '${a.read(e)}' != '${b.read(b.entry(e.path)!)}')
            e.path,
      ],
      unorderedEquals([
        'Dgn~H',
        // The range of the model, which was empty here.
        'Dgn-Md/#000000/Dgn~Mh',
        r'Dgn-Md/#000000/Dgn^G/$1',
      ]),
    );
    final graphics = b.read(b.entry(r'Dgn-Md/#000000/Dgn^G/$1')!);
    expect(graphics[0], 2);
    final header = const ZLibDecoder().decodeBytes(
      Uint8List.sublistView(b.read(b.entry('Dgn~H')!), 20),
    );
    expect(
      ByteData.sublistView(Uint8List.fromList(header))
          .getFloat64(0x130, Endian.little),
      time.millisecondsSinceEpoch,
    );
    // Saving what was saved keeps going from there.
    final third = readDgn(saved);
    _entities(third).add(CadPoint(_p, position: CadVec3(1, 1)));
    expect(_entities(_again(third)), hasLength(3));
  });

  test('everything can be deleted, and something drawn after that', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0], [5, 5]),
      ]),
    );
    _entities(d).clear();
    final empty = _again(d);
    expect(_entities(empty), isEmpty);
    _entities(empty).add(CadPoint(_p, position: CadVec3(1, 1)));
    expect(_entities(_again(empty)).single, isA<CadPoint>());
  });

  test('a model that had no elements gets a stream for them', () {
    final d = readDgn(
      v8File(
        nonModel: [_table(count: 1), _level(1, 'Default')],
        models: [V8Model(header: v8ModelHeader(name: 'Plan'), noStream: true)],
      ),
    );
    _entities(d).add(
      CadLine(
        const CadEntityProps(layer: 'Default'),
        start: CadVec3.zero,
        end: CadVec3(3, 4),
      ),
    );
    expect((_entities(_again(d)).single as CadLine).end, _at(3, 4));
  });

  group('new objects', () {
    test('lines and points', () {
      final l = _back<CadLine>(
        CadLine(_red, start: CadVec3(1, 2), end: CadVec3(-3, 4)),
      );
      expect(l.start, _at(1, 2));
      expect(l.end, _at(-3, 4));
      expect(l.props.layer, 'Walls');
      expect(l.props.color.rgb, 0xFF0000);
      expect(l.props.lineweight, dgnLineweight(0));
      expect(
        _back<CadPoint>(CadPoint(_p, position: CadVec3(8, 9))).position,
        _at(8, 9),
      );
    });

    test('lines in 3D', () {
      final l = _back<CadLine>(
        CadLine(_p, start: CadVec3(1, 2, 3), end: CadVec3(4, 5, 6)),
        is3d: true,
      );
      expect(l.end, _at(4, 5, 6));
    });

    test('polylines, open, closed and with arcs', () {
      const square = [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(4, 0),
        CadPolylineVertex(4, 3),
      ];
      final open = _back<CadPolyline>(CadPolyline(_p, vertices: square));
      expect(open.closed, isFalse);
      expect(_xy(open.vertices), _xy(square));
      final closed = _back<CadPolyline>(
        CadPolyline(_p, vertices: square, closed: true),
      );
      expect(closed.closed, isTrue);
      expect(_xy(closed.vertices), _xy(square));
      const slot = [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(4, 0, bulge: 1),
        CadPolylineVertex(4, 3),
        CadPolylineVertex(0, 3, bulge: -0.5),
      ];
      for (final closed in [true, false]) {
        final rounded = _back<CadPolyline>(
          CadPolyline(_p, vertices: slot, closed: closed),
        );
        expect(rounded.closed, closed);
        expect(
          _xy(rounded.vertices).map((v) => v.take(2)),
          _xy(slot).map((v) => v.take(2)),
        );
        expect(rounded.vertices[1].bulge, closeTo(1, 1e-9));
        expect(rounded.vertices[3].bulge, closed ? closeTo(-0.5, 1e-9) : 0);
      }
    });

    test('polylines seen from below, with one point, and degenerate', () {
      final below = _back<CadPolyline>(
        CadPolyline(
          _p,
          vertices: const [
            CadPolylineVertex(1, 0),
            CadPolylineVertex(2, 0, bulge: 1),
            CadPolylineVertex(2, 3),
          ],
          normal: CadVec3(0, 0, -1),
        ),
      );
      expect(_xy(below.vertices), [
        [-1, 0, 0],
        [-2, 0, -1],
        [-2, 3, 0],
      ]);
      expect(
        _back<CadPoint>(
          CadPolyline(_p, vertices: const [CadPolylineVertex(5, 6)]),
        ).position,
        _at(5, 6),
      );
      // An arc of no length at all.
      expect(
        _back<CadPoint>(
          CadPolyline(
            _p,
            vertices: const [
              CadPolylineVertex(5, 6, bulge: 1),
              CadPolylineVertex(5, 6),
            ],
          ),
        ).position,
        _at(5, 6),
      );
    });

    test('a very long polyline is a chain of shorter ones', () {
      final vertices = [
        for (var i = 0; i < 12000; i++) CadPolylineVertex(i * 1.0, i % 7),
      ];
      final back = _back<CadPolyline>(CadPolyline(_p, vertices: vertices));
      expect(back.vertices, hasLength(12000));
    });

    test('circles, arcs and ellipses', () {
      final c = _back<CadEllipse>(
        CadCircle(_p, center: CadVec3(3, 4), radius: 2),
      );
      expect(c.center, _at(3, 4));
      expect(c.majorAxis.length, closeTo(2, 1e-9));
      final a = _back<CadEllipse>(
        CadArc(
          _p,
          center: CadVec3(3, 4),
          radius: 2,
          startAngle: 3 * math.pi / 2,
          endAngle: math.pi / 2,
        ),
      );
      expect(a.endParam - a.startParam, closeTo(math.pi, 1e-9));
      // Seen from below it still turns the way it did.
      final e = _back<CadEllipse>(
        CadEllipse(
          _p,
          center: CadVec3(1, 1),
          majorAxis: CadVec3(0, 4),
          ratio: 0.5,
          startParam: 0,
          endParam: math.pi / 2,
          normal: CadVec3(0, 0, -1),
        ),
      );
      CadVec3 on(double t) =>
          e.center +
          e.majorAxis * math.cos(t) +
          e.normal.cross(e.majorAxis) * (e.ratio * math.sin(t));
      final ends = [on(e.startParam), on(e.endParam)];
      expect(ends, contains(_at(1, 5)));
      expect(ends, contains(_at(3, 1)));
    });

    test('circles on any plane in a 3D model', () {
      for (final n in const [
        CadVec3(0, 0, 1),
        CadVec3(1, 0, 0),
        CadVec3(0, -1, 0),
        CadVec3(0, 0, -1),
        CadVec3(-1, 0.2, -0.3),
        CadVec3(0.2, 1, -0.9),
      ]) {
        final e = _back<CadEllipse>(
          CadEllipse(
            _p,
            center: CadVec3(1, 2, 3),
            majorAxis: ocsAxes(n).$1 * 5,
            ratio: 0.4,
            startParam: 0.5,
            endParam: 2,
            normal: n,
          ),
          is3d: true,
        );
        expect(e.center, _at(1, 2, 3));
        final m = ocsAxes(n).$1 * 5;
        expect(e.majorAxis, _at(m.x, m.y, m.z));
        expect(e.normal.normalized().dot(n.normalized()), closeTo(1, 1e-9));
        expect(e.startParam, closeTo(0.5, 1e-9));
      }
    });

    test('text by its corner, whatever it was aligned to', () {
      CadText text(CadTextHAlign h, CadTextVAlign v, {String s = 'HELLO'}) =>
          CadText(
            _p,
            text: s,
            position: CadVec3(10, 20),
            alignPoint: CadVec3(10, 20),
            height: 2,
            widthFactor: 0.8,
            rotation: 0.3,
            hAlign: h,
            vAlign: v,
          );
      final t = _back<CadText>(
        text(CadTextHAlign.left, CadTextVAlign.baseline),
      );
      expect(t.text, 'HELLO');
      expect(t.position, _at(10, 20));
      expect(t.height, closeTo(2, 1e-9));
      expect(t.widthFactor, closeTo(0.8, 1e-9));
      expect(t.rotation, closeTo(0.3, 1e-9));
      final width = approximateTextWidth('HELLO') * 1.6;
      CadVec3 from(CadText t) {
        final d = CadVec3(10, 20) - t.position;
        final c = math.cos(0.3), s = math.sin(0.3);
        return CadVec3(d.x * c + d.y * s, d.y * c - d.x * s);
      }

      for (final (h, v, x, y) in [
        (CadTextHAlign.right, CadTextVAlign.baseline, width, 0.0),
        (CadTextHAlign.center, CadTextVAlign.top, width / 2, 2.0),
        (CadTextHAlign.middle, CadTextVAlign.baseline, width / 2, 1.0),
        (CadTextHAlign.left, CadTextVAlign.middle, 0.0, 1.0),
        (CadTextHAlign.fit, CadTextVAlign.bottom, 0.0, 0.0),
      ]) {
        expect(from(_back<CadText>(text(h, v))), _at(x, y));
      }
    });

    test('text codes, other alphabets, slant and 3D', () {
      CadText text(String s, {double oblique = 0}) => CadText(
        _p,
        text: s,
        position: CadVec3(1, 2),
        height: 2,
        oblique: oblique,
      );
      expect(
        _back<CadText>(text('%%u90%%d %%p5%% %%c8 %%%%%065')).text,
        '%%u90° ±5%% Ø8 %A',
      );
      expect(_back<CadText>(text('Größe')).text, 'Größe');
      expect(_back<CadText>(text('план 图')).text, 'план 图');
      expect(
        _back<CadText>(text('Lean', oblique: 0.2)).oblique,
        closeTo(0.2, 1e-9),
      );
      final up = _back<CadText>(text('Up'), is3d: true);
      expect(up.text, 'Up');
      expect(up.position, _at(1, 2));
      final d = readDgn(_file(const []));
      _entities(d).add(text('  '));
      expect(_entities(_again(d)), isEmpty);
    });

    test('text in a font the file lacks is said to change', () {
      final d = readDgn(_file(const []));
      d.textStyles['Mine'] = const CadTextStyle('Mine', font: 'mine.ttf');
      for (final style in ['Standard', 'Mine']) {
        _entities(d).add(
          CadText(
            _p,
            text: 'a',
            position: CadVec3.zero,
            height: 3,
            style: style,
          ),
        );
      }
      expect(encodeDgn(d).simplified, {'STYLE': 1});
    });

    test('several lines of text become a text each', () {
      final d = readDgn(_file(const []));
      _entities(d).add(
        CadMText(
          _p,
          text: r'{\fArial|b1;One}\Ptwo three\Pa\~b\S1/2; \{x\}',
          position: CadVec3(0, 100),
          height: 3,
          width: approximateTextWidth('two t') * 3,
          attachment: 8,
        ),
      );
      final save = encodeDgn(d);
      expect(save.simplified, {'MTEXT': 1});
      final lines = _entities(readDgn(save.bytes)).cast<CadText>();
      expect(lines.map((t) => t.text), [
        'One',
        'two',
        'three',
        'a',
        'b1/2',
        '{x}',
      ]);
      expect(lines.last.position.y, closeTo(100, 1e-6));
      expect(lines.first.position.y, closeTo(125, 1e-6));
    });

    test('splines keep their poles, or become short lines', () {
      final spline = CadSpline(
        _p,
        degree: 2,
        knots: const [0, 0, 0, 1, 2, 2, 2],
        controlPoints: const [
          CadVec3(0, 0),
          CadVec3(5, 9),
          CadVec3(10, 0),
          CadVec3(15, 9),
        ],
      );
      final back = _back<CadSpline>(spline);
      expect(back.degree, 2);
      expect(back.controlPoints[1], _at(5, 9));
      final fit = _back<CadSpline>(
        CadSpline(
          _p,
          degree: 3,
          fitPoints: const [CadVec3(0, 0), CadVec3(5, 9), CadVec3(10, 0)],
        ),
      );
      expect(fit.controlPoints, isNotEmpty);

      final d = readDgn(_file(const []));
      _entities(d)
        ..add(
          CadSpline(
            _p,
            degree: 2,
            knots: spline.knots,
            controlPoints: spline.controlPoints,
            weights: const [1, 2, 1, 1],
          ),
        )
        ..add(CadSpline(_p, degree: 2));
      final save = encodeDgn(d);
      expect(save.simplified, {'SPLINE': 2});
      expect(save.unsaved, {'SPLINE': 1});
      expect(_entities(readDgn(save.bytes)).single, isA<CadPolyline>());
    });

    test('solids and faces', () {
      final d = readDgn(_file(const []));
      const corners = [
        CadVec3(0, 0),
        CadVec3(4, 0),
        CadVec3(0, 3),
        CadVec3(4, 3),
      ];
      _entities(d)
        ..add(CadSolid(_red, corners: corners))
        ..add(CadFace(_p, corners: corners));
      final now = _entities(_again(d));
      expect(now.map((e) => e.runtimeType), [
        CadHatch,
        CadPolyline,
        CadPolyline,
      ]);
      expect(_xy((now[0] as CadHatch).loops.single.take(4)), [
        [0, 0, 0],
        [4, 0, 0],
        [4, 3, 0],
        [0, 3, 0],
      ]);
    });

    List<CadPolylineVertex> box(double x, double y, double size) => [
      CadPolylineVertex(x, y),
      CadPolylineVertex(x + size, y),
      CadPolylineVertex(x + size, y + size),
      CadPolylineVertex(x, y + size),
    ];

    test('fills, one element with their outline', () {
      final d = readDgn(_file(const []));
      _entities(d)
        ..add(CadPolyline(_p, vertices: box(0, 0, 10), closed: true))
        ..add(CadHatch(_red, solid: true, loops: [box(0, 0, 10)]))
        ..add(CadCircle(_p, center: CadVec3(50, 0), radius: 5))
        ..add(
          CadHatch(
            _red,
            solid: true,
            loops: const [
              [
                CadPolylineVertex(45, 0, bulge: 1),
                CadPolylineVertex(55, 0, bulge: 1),
              ],
            ],
          ),
        )
        ..add(CadHatch(_red, solid: true, loops: const [[]]));
      final now = _entities(_again(d));
      expect(now.map((e) => e.runtimeType), [
        CadHatch,
        CadPolyline,
        CadHatch,
        CadEllipse,
      ]);
      expect(now[0].props.color.rgb, 0xFF0000);
      expect(now[1].props.color, CadColor.byLayer);
    });

    test('fills in the background, in any colour the drawing lists', () {
      final colours = {
        r'Dgn^NmA/$1': v8ExtendedColors(
          '<ExtendedColors><Entry Color="(9,9,9)"/>'
          '<Entry Color="(1,2,3)"/></ExtendedColors>',
        ),
      };
      final d = readDgn(_file(const [], extra: colours));
      for (final c in const [CadColor.background, CadTrueColor(0x010203)]) {
        _entities(d).add(
          CadHatch(
            CadEntityProps(layer: 'Walls', color: c),
            solid: true,
            loops: [box(0, 0, 10)],
          ),
        );
      }
      expect(
        _entities(_again(d)).whereType<CadHatch>().map((h) => h.props.color),
        const [CadColor.background, CadTrueColor(0x010203)],
      );
    });

    test('something new goes on top of what has a priority', () {
      Uint8List line(int id, int priority) => v8Element(
        type: 3,
        id: id,
        size: 0x88,
        level: 64,
        priority: priority,
        body: (w) => w.f64s(0x68, [0, 0, id * 1000, 0]),
      );
      final d = readDgn(_file([line(1, 300), line(2, 100)]));
      _entities(d)
          .add(const CadLine(_p, start: CadVec3.zero, end: CadVec3(9, 0)));
      expect(_entities(_again(d)).map((e) => (e as CadLine).end.x), [
        2000,
        1000,
        9,
      ]);
    });

    test('fills with holes, and islands in them', () {
      final d = readDgn(_file(const []));
      _entities(d).add(
        CadHatch(
          _red,
          solid: true,
          loops: [box(0, 0, 100), box(20, 20, 50), box(30, 30, 10)],
        ),
      );
      final fills = _entities(_again(d)).whereType<CadHatch>().toList();
      expect(fills.map((h) => h.loops.length), [2, 1]);
    });

    test('hatching keeps its angle, spacing and place', () {
      const line = CadHatchLine(
        angle: math.pi / 4,
        base: CadVec3(3, 1),
        offset: CadVec3(-2, 2),
        dashes: [],
      );
      final h = _back2(
        CadHatch(
          _red,
          solid: false,
          loops: [box(0, 0, 10)],
          patternLines: const [line],
        ),
      ).whereType<CadHatch>().single;
      final l = h.patternLines.single;
      expect(l.angle, closeTo(math.pi / 4, 1e-9));
      final across = CadVec3(-math.sqrt1_2, math.sqrt1_2);
      expect(l.offset.dot(across).abs(), closeTo(2 * math.sqrt2, 1e-9));
      final apart = (l.base - line.base).dot(across) / (2 * math.sqrt2);
      expect(apart, closeTo(apart.roundToDouble(), 1e-9));

      final d = readDgn(_file(const []));
      _entities(d)
        ..add(
          CadHatch(
            _red,
            solid: false,
            loops: [box(0, 0, 10)],
            patternLines: const [
              CadHatchLine(
                angle: 0,
                base: CadVec3.zero,
                offset: CadVec3(0, 1),
                dashes: [1, -1],
              ),
            ],
          ),
        )
        ..add(CadHatch(_red, solid: false, loops: [box(0, 0, 10)]));
      final save = encodeDgn(d);
      expect(save.simplified, {'HATCH': 1});
      expect(save.unsaved, {'HATCH': 1});
    });

    test('leaders and dimensions as what they draw', () {
      final d = readDgn(_file(const []));
      _entities(d)
        ..add(
          CadLeader(
            _p,
            vertices: const [CadVec3(0, 0), CadVec3(10, 0), CadVec3(10, 5)],
            arrowSize: 2,
          ),
        )
        ..add(
          CadLeader(
            _p,
            vertices: const [CadVec3(0, 0), CadVec3(10, 0), CadVec3(10, 5)],
            splined: true,
            arrow: false,
          ),
        )
        ..add(CadLeader(_p, vertices: const [CadVec3(0, 0)]))
        ..add(
          CadDimension(
            _p,
            kind: CadDimensionKind.linear,
            points: const [CadVec3(0, 0), CadVec3(8, 0), CadVec3(8, 3)],
            picture: [
              CadLine(
                const CadEntityProps(
                  layer: '0',
                  color: CadColor.byBlock,
                  linetype: CadLinetypeRef.byBlock,
                  lineweight: CadLineweight.byBlock,
                ),
                start: CadVec3(0, 3),
                end: CadVec3(8, 3),
              ),
            ],
          ),
        );
      final save = encodeDgn(d);
      expect(save.simplified, {'LEADER': 2, 'DIMENSION': 1});
      final now = _entities(readDgn(save.bytes));
      expect(now.last, isA<CadLine>());
      expect(now.last.props.layer, 'Walls');
      expect(now.whereType<CadHatch>(), hasLength(1));
    });

    test('blocks as cells, moved, turned and mirrored', () {
      final d = readDgn(_file(const []));
      d.blocks['Chair'] = CadBlock(
        'Chair',
        basePoint: CadVec3(1, 1),
        entities: [
          CadLine(_p, start: CadVec3(1, 1), end: CadVec3(3, 1)),
          CadCircle(_p, center: CadVec3(1, 3), radius: 1),
          CadArc(
            _p,
            center: CadVec3(1, 3),
            radius: 1,
            startAngle: 0,
            endAngle: 1,
          ),
          CadHatch(
            _red,
            solid: false,
            loops: [box(0, 0, 10)],
            patternLines: const [
              CadHatchLine(
                angle: 0,
                base: CadVec3.zero,
                offset: CadVec3(0, 1),
                dashes: [],
              ),
            ],
          ),
        ],
      );
      d.blocks['Empty'] = CadBlock('Empty', entities: []);
      _entities(d)
        ..add(
          CadInsert(
            _p,
            block: 'Chair',
            position: CadVec3(100, 50),
            rotation: math.pi / 2,
            scale: CadVec3(2, -2, 2),
            columns: 2,
            columnSpacing: 10,
          ),
        )
        ..add(CadInsert(_p, block: 'Empty', position: CadVec3.zero));
      final now = _entities(_again(d));
      final lines = now.whereType<CadLine>().toList();
      expect(lines.map((l) => l.start), [_at(100, 50), _at(100, 60)]);
      expect(lines.map((l) => l.end), [_at(100, 54), _at(100, 64)]);
      expect(now.whereType<CadEllipse>().first.center, _at(104, 50));
      expect(now.whereType<CadHatch>(), hasLength(2));
    });

    test('every kind of object in a block', () {
      final d = readDgn(_file(const []));
      const at = CadVec3(1, 2);
      d.blocks['Parts'] = CadBlock(
        'Parts',
        entities: [
          CadPoint(_p, position: at),
          CadPolyline(
            _p,
            vertices: const [
              CadPolylineVertex(0, 0, startWidth: 1, endWidth: 1),
              CadPolylineVertex(5, 0),
              CadPolylineVertex(5, 5),
            ],
          ),
          CadText(_p, text: 'A', position: at, height: 1),
          CadMText(_p, text: 'B', position: at, height: 1),
          CadSpline(
            _p,
            degree: 1,
            knots: const [0, 0, 1, 1],
            controlPoints: const [CadVec3.zero, CadVec3(5, 5)],
          ),
          CadSolid(
            _p,
            corners: const [
              CadVec3.zero,
              CadVec3(1, 0),
              CadVec3(0, 1),
              CadVec3(1, 1),
            ],
          ),
          CadFace(
            _p,
            corners: const [CadVec3.zero, CadVec3(1, 0), CadVec3(0, 1)],
          ),
          CadLeader(
            _p,
            vertices: const [CadVec3.zero, CadVec3(9, 0)],
            arrow: false,
          ),
          CadInsert(_p, block: 'Dot', position: at),
          CadDimension(
            _p,
            kind: CadDimensionKind.linear,
            points: const [CadVec3.zero, CadVec3(8, 0), CadVec3(8, 3)],
            picture: [CadPoint(_p, position: at)],
          ),
        ],
      );
      d.blocks['Dot'] = CadBlock(
        'Dot',
        entities: [CadPoint(_p, position: CadVec3.zero)],
      );
      _entities(d).add(CadInsert(_p, block: 'Parts', position: at));
      final save = encodeDgn(d);
      expect(save.unsaved, isEmpty);
      expect(save.simplified, {
        'POLYLINE': 1,
        'MTEXT': 1,
        'LEADER': 1,
        'DIMENSION': 1,
      });
      final now = _entities(readDgn(save.bytes));
      expect(now.map((e) => e.runtimeType), [
        CadPoint,
        CadPolyline,
        CadText,
        CadText,
        CadSpline,
        CadHatch,
        CadPolyline,
        CadPolyline,
        CadLine,
        CadPoint,
        CadPoint,
      ]);
      expect((now.first as CadPoint).position, _at(2, 4));
      expect((now[9] as CadPoint).position, _at(2, 4));
    });

    test('an arc on a slope is not saved as if it were level', () {
      final d = readDgn(_file(const []));
      _entities(d).add(
        CadPolyline(
          _p,
          vertices: const [
            CadPolylineVertex(0, 0, bulge: 1),
            CadPolylineVertex(5, 0),
          ],
          normal: const CadVec3(1, 0, 1),
        ),
      );
      expect(encodeDgn(d).unsaved, {'POLYLINE': 1});
    });

    test('attributes stay with their block; what a cell cannot be', () {
      final d = readDgn(_file(const []));
      d.blocks['Door'] = CadBlock(
        'Door',
        entities: [
          CadLine(_p, start: CadVec3.zero, end: CadVec3(1, 0)),
          CadRay(_p, start: CadVec3.zero, direction: CadVec3(1, 0)),
        ],
      );
      d.blocks['Label'] = CadBlock(
        'Label',
        entities: [CadText(_p, text: 'A', position: CadVec3.zero, height: 1)],
      );
      d.blocks['Loop'] = CadBlock('Loop', entities: []);
      _entities(
        d,
        'Loop',
      ).add(CadInsert(_p, block: 'Loop', position: CadVec3.zero));
      CadInsert at(String block, CadVec3 scale) =>
          CadInsert(_p, block: block, position: CadVec3.zero, scale: scale);
      _entities(d)
        ..add(
          CadInsert(
            _p,
            block: 'Door',
            position: CadVec3(5, 5),
            attributes: [
              CadAttribute(
                _p,
                tag: 'NO',
                text: '12',
                position: CadVec3(5, 6),
                height: 1,
              ),
            ],
          ),
        )
        // Stretched, mirrored letters, missing, itself, and a model.
        ..add(at('Door', CadVec3(1, 3, 1)))
        ..add(at('Label', CadVec3(1, -1, 1)))
        ..add(at('Nowhere', CadVec3(1, 1, 1)))
        ..add(at(_space, CadVec3(1, 1, 1)))
        ..add(
          CadInsert(_p, block: 'Door', position: CadVec3.zero, columns: 5000),
        );
      final save = encodeDgn(d);
      expect(save.unsaved, {'XLINE': 1, 'INSERT': 5});
      final now = _entities(readDgn(save.bytes));
      expect(now.map((e) => e.runtimeType), [CadLine, CadText]);
      _entities(d).add(at('Loop', CadVec3(1, 1, 1)));
      expect(encodeDgn(d).unsaved, {'XLINE': 1, 'INSERT': 6});
    });

    test('kinds with no counterpart are counted', () {
      final d = readDgn(_file(const []));
      _entities(d).addAll([
        CadViewport(
          _p,
          center: CadVec3.zero,
          width: 1,
          height: 1,
          viewCenter: CadVec3.zero,
          viewHeight: 1,
        ),
        CadImage(
          _p,
          path: 'a.png',
          position: CadVec3.zero,
          u: CadVec3(1, 0),
          v: CadVec3(0, 1),
          pixelWidth: 1,
          pixelHeight: 1,
        ),
        CadWipeout(_p, boundary: const [CadVec3.zero]),
        CadMLine(_p, vertices: const [], style: const CadMLineStyle('X')),
        CadTolerance(_p, text: 'x', position: CadVec3.zero),
      ]);
      expect(encodeDgn(d).unsaved, {
        'VIEWPORT': 1,
        'IMAGE': 1,
        'WIPEOUT': 1,
        'MLINE': 1,
        'TOLERANCE': 1,
      });
    });

    test('heights are lost in a flat model, and said so', () {
      final d = readDgn(_file(const []));
      _entities(d)
          .add(CadLine(_p, start: CadVec3(1, 2, 3), end: CadVec3(4, 5, 6)));
      final save = encodeDgn(d);
      expect(save.simplified, {'ELEVATION': 1});
      expect((_entities(readDgn(save.bytes)).single as CadLine).end, _at(4, 5));
    });
  });
}

/// Everything that [entity] is read back as.
List<CadEntity> _back2(CadEntity entity) {
  final d = readDgn(_file(const []));
  _entities(d).add(entity);
  return _entities(_again(d));
}
