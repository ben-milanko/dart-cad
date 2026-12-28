import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dgn/src/v8.dart' show decodeDgnString;
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'dgn_builders.dart';

// Synthetic V8 design files. The default model header gives one UOR per
// master unit (mm), so coordinates are stored as-is.

Uint8List _file(
  List<Uint8List> graphics, {
  List<Uint8List> nonModel = const [],
  List<Uint8List> control = const [],
}) => v8File(
  nonModel: nonModel,
  models: [
    V8Model(
      header: v8ModelHeader(name: 'Default'),
      graphics: graphics,
      control: control,
    ),
  ],
);

CadDrawing _read(
  List<Uint8List> graphics, {
  List<Uint8List> nonModel = const [],
}) => readDgn(_file(graphics, nonModel: nonModel));

/// Signed area inside a loop, arcs included.
double _area(List<CadPolylineVertex> loop) {
  var sum = 0.0;
  for (var i = 0; i < loop.length; i++) {
    final a = loop[i], b = loop[(i + 1) % loop.length];
    sum += (a.x * b.y - b.x * a.y) / 2;
    final t = 4 * math.atan(a.bulge);
    if (t == 0) continue;
    final dx = b.x - a.x, dy = b.y - a.y;
    final r2 = (dx * dx + dy * dy) / (4 * math.pow(math.sin(t / 2), 2));
    sum += r2 * (t - math.sin(t)) / 2;
  }
  return sum;
}

Uint8List _line(
  List<double> a,
  List<double> b, {
  int level = 1,
  int id = 0,
  bool component = false,
  int color = 0,
  int style = 0,
  int weight = 0,
  int props = 0,
  List<Uint8List> linkages = const [],
}) {
  final is3d = a.length == 3;
  return v8Element(
    type: 3,
    size: is3d ? 0x98 : 0x88,
    level: level,
    id: id,
    component: component,
    is3d: is3d,
    color: color,
    style: style,
    weight: weight,
    props: props,
    linkages: linkages,
    body: (w) {
      w.f64s(0x68, a);
      w.f64s(is3d ? 0x80 : 0x78, b);
    },
  );
}

Uint8List _points(
  int type,
  List<List<double>> pts, {
  int id = 0,
  int level = 1,
  bool component = false,
  int props = 0,
  int color = 0,
  List<Uint8List> linkages = const [],
  int? count,
}) {
  final is3d = pts.isNotEmpty && pts.first.length == 3;
  final size = is3d ? 24 : 16;
  return v8Element(
    type: type,
    id: id,
    level: level,
    size: 0x70 + pts.length * size,
    is3d: is3d,
    component: component,
    props: props,
    color: color,
    linkages: linkages,
    body: (w) {
      w.u32(0x68, count ?? pts.length);
      for (var i = 0; i < pts.length; i++) {
        w.f64s(0x70 + i * size, pts[i]);
      }
    },
  );
}

Uint8List _header(
  int type,
  int n, {
  int size = 0x70,
  int id = 0,
  bool component = false,
  int level = 1,
  int props = 0,
  void Function(V8Body w)? body,
  List<Uint8List> linkages = const [],
}) => v8Element(
  type: type,
  size: size,
  id: id,
  level: level,
  header: true,
  component: component,
  props: props,
  linkages: linkages,
  body: (w) {
    w.u32(0x68, n);
    body?.call(w);
  },
);

/// Text: [height] in master units, 2D.
Uint8List _text(
  String s, {
  double height = 1,
  double width = 1,
  double rotation = 0,
  List<double> origin = const [0, 0],
  bool is3d = false,
  List<double> quat = const [1, 0, 0, 0],
  List<int>? raw,
  int font = 3,
  List<Uint8List> linkages = const [],
  bool component = false,
  int priority = 0,
}) {
  final str = raw ?? [...s.codeUnits, 0];
  final strAt = is3d ? 0xCA : 0xAA;
  return v8Element(
    type: 17,
    size: strAt + str.length,
    is3d: is3d,
    component: component,
    priority: priority,
    linkages: linkages,
    body: (w) {
      w.u16(0x68, font);
      w.u16(0x6E, str.length);
      w.f64(0x70, width * 1000 / 6);
      w.f64(0x78, height * 1000 / 6);
      if (is3d) {
        w.f64s(0x90, quat);
        w.f64s(0xB0, origin);
      } else {
        w.f64(0x90, rotation);
        w.f64s(0x98, origin);
      }
      w.bytesAt(strAt, str);
    },
  );
}

/// A font table entry; [kind] 4 is TrueType.
Uint8List _font(int number, int kind, String name) => v8Element(
  type: 95,
  level: 2,
  size: 0x2E + name.length * 2 + 2,
  body: (w) {
    w.u8(0x28, number);
    w.u8(0x29, kind);
    w.u16(0x2C, name.length * 2);
    for (final (i, c) in name.codeUnits.indexed) {
      w.u16(0x2E + i * 2, c);
    }
  },
);

/// Text settings (0x80D4): [flags], then a slant.
Uint8List _textSettings(int flags, [double slant = 0]) {
  final p = Uint8List(16);
  ByteData.sublistView(p)
    ..setUint16(0, flags, Endian.little)
    ..setFloat64(8, slant, Endian.little);
  return v8Linkage(0x80D4, p);
}

const _square = [
  [0.0, 0.0],
  [10.0, 0.0],
  [10.0, 10.0],
  [0.0, 10.0],
  [0.0, 0.0],
];

Uint8List _level(
  int id, {
  String? name,
  int colour = 3,
  int weight = 2,
  int style = 0,
  bool on = true,
}) => v8Element(
  type: 95,
  level: 1,
  size: 0x60,
  body: (w) {
    w.u32(0x20, id);
    w.u16(0x2A, on ? 0x60 : 0x20);
    w.i32(0x40, style);
    w.u32(0x44, weight);
    w.u32(0x48, colour);
  },
  linkages: [if (name != null) v8StringLinkage(1, name)],
);

Uint8List _styleName(int styleId, String name, int defId) {
  final units = name.codeUnits;
  return v8Element(
    type: 95,
    level: 7,
    size: 0x60 + units.length * 2 + 2,
    body: (w) {
      w.u32(0x50, defId);
      w.i32(0x5C, styleId);
      for (var i = 0; i < units.length; i++) {
        w.u16(0x60 + i * 2, units[i]);
      }
    },
  );
}

/// A line code component (kind 3): strokes of (length, dash?).
Uint8List _lineCode(int id, List<(double, bool)> strokes) => v8Element(
  type: 95,
  level: 8,
  id: id,
  size: 0x19C + strokes.length * 0x30,
  body: (w) {
    w.u16(0x42, 3);
    w.u32(0x198, strokes.length);
    for (var i = 0; i < strokes.length; i++) {
      w.f64(0x19C + i * 0x30, strokes[i].$1);
      w.u32(0x19C + i * 0x30 + 0x2C, strokes[i].$2 ? 1 : 0);
    }
  },
);

/// A compound component listing others by id.
Uint8List _compound(int id, List<int> refs) => v8Element(
  type: 95,
  level: 8,
  id: id,
  size: 0xC0 + refs.length * 4,
  body: (w) {
    w.u16(0x42, 1);
    for (var i = 0; i < refs.length; i++) {
      w.u32(0xC0 + i * 4, refs[i]);
    }
  },
);

void main() {
  test('decodeDgnString: Latin-1, FF FE 01 00 and UTF-16', () {
    expect(decodeDgnString(Uint8List.fromList([0x41, 0xE9, 0, 0x42])), 'Aé');
    expect(decodeDgnString(Uint8List.fromList([0x41, 0x42])), 'AB');
    expect(
      decodeDgnString(Uint8List.fromList([0xFF, 0xFE, 1, 0, 0x43, 0x44, 0])),
      'CD',
    );
    expect(
      decodeDgnString(Uint8List.fromList([0xFF, 0xFD, 0x3A, 0x04, 0, 0, 9])),
      '\u043A',
    );
    expect(
      decodeDgnString(Uint8List.fromList([0xFF, 0xFE, 0x41, 0x00, 0x42, 0])),
      'AB',
    );
  });

  test('lines, points and line strings', () {
    final d = _read([
      _line([0, 0], [3, 4]),
      _line([1, 1], [1, 1]),
      _line([0, 0, 0], [1, 2, 3]),
      _points(4, [
        [0, 0],
        [1, 0],
        [1, 1],
      ]),
      _points(4, [
        [5, 5],
      ]),
      _points(4, []),
      _points(22, [
        [0, 0],
        [2, 2],
      ]),
      _points(4, [
        [0, 0, 1],
        [1, 0, 2],
      ]),
      // More points claimed than stored.
      _points(4, [
        [0, 0],
        [9, 9],
      ], count: 50),
    ]);
    expect(d.format, CadFormat.dgnV8);
    expect(d.version, 'V8');
    final m = d.modelSpace;
    expect((m[0] as CadLine).end, const CadVec3(3, 4, 0));
    expect(m[1], isA<CadPoint>());
    expect((m[2] as CadLine).end, const CadVec3(1, 2, 3));
    expect((m[3] as CadPolyline).vertices.length, 3);
    expect((m[4] as CadPoint).position, const CadVec3(5, 5, 0));
    expect(m[5], isA<CadPoint>());
    expect(m[6], isA<CadPoint>());
    expect((m[7] as CadPolyline).vertices.last.z, 2);
    expect((m[8] as CadPolyline).vertices.length, 2);
    expect(m.length, 9);
    expect(d.layouts, isEmpty);
    expect(d.initialLayout, isNull);
  });

  test('shapes with fills and holes; curves', () {
    final pts7 = [
      for (var i = 0; i < 7; i++) [i.toDouble(), (i % 2).toDouble()],
    ];
    final d = _read([
      _points(6, _square),
      _points(6, _square, color: 2, linkages: [v8FillLinkage(0xFFFFFFFF)]),
      _points(6, _square, linkages: [v8FillLinkage(4)]),
      _points(6, _square, props: 0x8000, linkages: [v8FillLinkage(4)]),
      _points(6, [
        [0, 0],
      ]),
      _points(11, pts7),
      _points(11, pts7.sublist(0, 3)),
      _points(11, pts7.sublist(0, 1)),
    ]);
    final m = d.modelSpace;
    final outline = m[0] as CadPolyline;
    expect(outline.closed, isTrue);
    expect(outline.vertices.length, 4);
    final ownFill = m[1] as CadHatch;
    expect(ownFill.props.color, const CadTrueColor(0x00FF00));
    expect(m[2], isA<CadPolyline>());
    final fill = m[3] as CadHatch;
    expect(fill.props.color, const CadTrueColor(0xFFFF00));
    expect(m[4], isA<CadPolyline>());
    // A hole with nothing around it is a shape like any other.
    expect(m[5], isA<CadHatch>());
    expect(m[6], isA<CadPolyline>());
    final spline = m[7] as CadSpline;
    expect(spline.controlPoints.length, 7);
    expect(m[8], isA<CadPolyline>());
    expect(m.length, 9);
  });

  test('text takes its font from the font table', () {
    final d = _read(
      [
        _text('Narrow', font: 0x41C),
        _text('Stroked', font: 0x21C),
        _text('Unlisted', font: 0x409),
      ],
      nonModel: [_font(28, 4, 'Arial Narrow'), _font(28, 2, 'font028')],
    );
    final styles = [for (final e in d.modelSpace) (e as CadText).style];
    expect(styles, ['Arial Narrow', 'font 28', 'font 9']);
    expect(d.textStyles.keys, ['Arial Narrow']);
    expect(d.textStyles['Arial Narrow']!.font, 'Arial Narrow');
  });

  test('bold text takes the bold file of its font', () {
    final bold = v8Linkage(0x80D4, Uint8List(36)..[5] = 0x80);
    final d = _read(
      [
        _text('Heading', font: 0x41C, linkages: [bold]),
        _text('Heading', font: 0x41D, linkages: [bold]),
        _text('Heading', font: 0x409, linkages: [bold]),
      ],
      nonModel: [_font(28, 4, 'Arial Narrow'), _font(29, 4, 'Somebody Sans')],
    );
    expect(
      [for (final e in d.modelSpace) (e as CadText).style],
      ['Arial Narrow Bold', 'Somebody Sans', 'font 9'],
    );
    expect(d.textStyles['Arial Narrow Bold']!.font, 'arialnb.ttf');
  });

  test('text mirrored both ways is turned half round', () {
    final d = _read([_text('Label', width: -2, height: -2, rotation: 1)]);
    final t = d.modelSpace.single as CadText;
    expect(t.rotation, closeTo(1 + math.pi, 1e-9));
    expect(t.height, 2);
    expect(t.widthFactor, 1);
  });

  test('text settings underline and slant', () {
    final d = _read([
      _text('Plain', linkages: [_textSettings(0x8200)]),
      _text('NOTES:', linkages: [_textSettings(0x8204)]),
      _text('Title', linkages: [_textSettings(0x8208, 0.25)]),
    ]);
    final t = d.modelSpace.cast<CadText>().toList();
    expect([for (final e in t) e.text], ['Plain', '%%uNOTES:', 'Title']);
    expect([for (final e in t) e.oblique], [0, 0, 0.25]);
  });

  test('only one kind of fill linkage is a fill', () {
    final d = _read([
      _points(6, _square, linkages: [v8FillLinkage(4, kind: 0x10008)]),
    ]);
    expect(d.modelSpace.single, isA<CadPolyline>());
  });

  test('transparency, of an element and what fills it', () {
    final d = _read([
      _points(
        6,
        _square,
        linkages: [v8FillLinkage(4), v8TransparencyLinkage(0.8)],
      ),
      _line([0, 0], [1, 1], linkages: [v8TransparencyLinkage(7)]),
    ]);
    expect(
      [for (final e in d.modelSpace) e.props.opacity],
      [51, 51, CadOpacity.byLayer],
    );
  });

  test('colours outside the table', () {
    final d = readDgn(
      v8File(
        models: [
          V8Model(
            header: v8ModelHeader(name: 'Default'),
            graphics: [
              for (final c in [0x0105, 0x0200, 0x0304, 0x7F000000])
                _line([0, 0], [1, 1], color: c),
            ],
          ),
        ],
        extraStreams: {
          r'Dgn^NmA/$1': v8ExtendedColors(
            '<ExtendedColors><Entry Color="(1,2,3)"/>'
            '<Entry Book="B" Color="(255,255,255)" Name="n"/>'
            '</ExtendedColors>',
          ),
        },
      ),
    );
    expect(
      [for (final e in d.modelSpace) e.props.color],
      [
        const CadTrueColor(0x010203),
        // Really white, on white paper too.
        const CadTrueColor(0xFFFFFF),
        // Not in the list: the nearest in the table.
        const CadTrueColor(0xFFFF00),
        const CadIndexColor(7),
      ],
    );
  });

  test('display priority puts elements above later ones', () {
    Uint8List line(int y, int priority, {bool component = false}) => v8Element(
      type: 3,
      size: 0x88,
      component: component,
      priority: priority,
      body: (w) => w.f64s(0x68, [0, y * 1000, 1000, y * 1000]),
    );
    final d = _read([
      line(1, 200),
      line(2, 0),
      line(3, -0x80000000),
      // A cell has none itself; a chain's can be on its parts.
      _header(2, 5),
      line(4, -5, component: true),
      line(5, 200, component: true),
      _header(12, 2, component: true),
      line(6, 100, component: true),
      line(6, 100, component: true),
      v8Element(
        type: 3,
        size: 0x98,
        is3d: true,
        priority: 900,
        body: (w) => w.f64s(0x68, [0, 7000, 0, 1000, 7000, 0]),
      ),
    ]);
    expect(
      [
        for (final e in d.modelSpace)
          switch (e) {
            CadLine() => e.start.y,
            CadPolyline() => e.vertices.first.y,
            _ => null,
          },
      ],
      [4000, 2000, 3000, 7000, 6000, 1000, 5000],
    );
  });

  test('text goes over what shares its priority', () {
    Uint8List line(int priority) => v8Element(
      type: 3,
      size: 0x88,
      priority: priority,
      body: (w) => w.f64s(0x68, [0, 0, 1000, 0]),
    );
    List<Object?> order(List<Uint8List> els) => [
      for (final e in _read(els).modelSpace)
        e is CadText ? e.text : e.runtimeType,
    ];
    expect(order([_text('#1', priority: 100), line(100), line(200)]), [
      CadLine,
      '#1',
      CadLine,
    ]);
    // Without one, the order of the file stands.
    expect(order([_text('#1'), line(0), line(-1)]), [CadLine, '#1', CadLine]);
  });

  test('a count takes in what is inside the components', () {
    final d = _read([
      _header(2, 3),
      _header(12, 2, component: true),
      _line([0, 0], [1, 0], component: true),
      _line([1, 0], [2, 0], component: true),
      // Not in the cell, whatever it says itself.
      _header(12, 2, component: true),
      _line([5, 0], [6, 0], component: true),
      _line([6, 0], [7, 0], component: true),
    ]);
    expect(d.modelSpace, hasLength(2));
    for (final e in d.modelSpace) {
      expect((e as CadPolyline).vertices, hasLength(3));
    }
  });

  group('hatching', () {
    CadHatch hatch(Uint8List shape) =>
        _read([shape]).modelSpace.whereType<CadHatch>().single;

    test('runs across a shape from its first point, in its own colour', () {
      final h = hatch(
        _points(
          6,
          [
            [1, 1],
            [5, 1],
            [5, 5],
            [1, 5],
          ],
          linkages: [
            v8HatchLinkage(0.5, math.pi / 4, from: [2, 0]),
          ],
        ),
      );
      expect(h.solid, isFalse);
      expect(h.loops.single.length, 4);
      expect(h.props.color, const CadTrueColor(0xFFFF00));
      final line = h.patternLines.single;
      expect(line.angle, closeTo(math.pi / 4, 1e-9));
      expect(line.base, const CadVec3(3, 1, 0));
      expect(line.offset.length, closeTo(0.5, 1e-9));
      expect(line.offset.x, closeTo(-line.offset.y, 1e-9));
    });

    test('turns with the element', () {
      final h = hatch(
        _points(
          6,
          _square,
          linkages: [
            v8HatchLinkage(1, 3 * math.pi / 4, matrix: [0, -1, 1, 0]),
          ],
        ),
      );
      final angle = h.patternLines.single.angle;
      expect(math.tan(angle), closeTo(1, 1e-9));
    });

    test('starts from the low corner of a complex shape', () {
      final d = _read([
        v8Element(
          type: 14,
          size: 0x70,
          header: true,
          body: (w) {
            w.u32(0x68, 3);
            w.i64(56, -2);
            w.i64(64, 3);
          },
          linkages: [
            v8HatchLinkage(1, 0, from: [1, 1]),
          ],
        ),
        _line([0, 3], [2, 3], component: true),
        _line([2, 3], [-2, 5], component: true),
        _line([-2, 5], [0, 3], component: true),
      ]);
      final h = d.modelSpace.first as CadHatch;
      expect(h.patternLines.single.base, const CadVec3(-1, 4, 0));
      expect((d.modelSpace.last as CadPolyline).closed, isTrue);
    });

    test('keeps a fill, and both lose the holes in a cell', () {
      final d = _read([
        _header(2, 2),
        _points(
          6,
          _square,
          component: true,
          linkages: [v8FillLinkage(4), v8HatchLinkage(1, 0)],
        ),
        _points(6, _square, component: true, props: 0x8000),
      ]);
      final hatches = d.modelSpace.whereType<CadHatch>().toList();
      expect([for (final h in hatches) h.solid], [true, false]);
      expect([for (final h in hatches) h.loops.length], [2, 2]);
      expect(hatches.last.patternLines, hasLength(1));
    });

    test('is reported when it is a repeated cell or has no spacing', () {
      final d = _read([
        _points(6, _square, linkages: [v8HatchLinkage(1, 0, flags: 0x1F83)]),
        _points(6, _square, linkages: [v8HatchLinkage(0, 0)]),
      ]);
      expect(d.modelSpace, everyElement(isA<CadPolyline>()));
      expect(d.diagnostics.join(), contains('area pattern'));
    });
  });

  test('ellipses and arcs, 2D and 3D', () {
    Uint8List ellipse(
      double a,
      double b, {
      double rot = 0,
      bool is3d = false,
      List<Uint8List> linkages = const [],
    }) => v8Element(
      type: 15,
      size: is3d ? 0xB0 : 0x90,
      is3d: is3d,
      linkages: linkages,
      body: (w) {
        w.f64(0x68, a);
        w.f64(0x70, b);
        if (is3d) {
          w.f64s(0x78, [1, 0, 0, 0]);
          w.f64s(0x98, [1, 2, 3]);
        } else {
          w.f64(0x78, rot);
          w.f64s(0x80, [5, 6]);
        }
      },
    );
    Uint8List arc(double start, double sweep, {bool is3d = false}) => v8Element(
      type: 16,
      size: is3d ? 0xC0 : 0xA0,
      is3d: is3d,
      body: (w) {
        w.f64(0x68, start);
        w.f64(0x70, sweep);
        w.f64(0x78, 2);
        w.f64(0x80, 1);
        if (is3d) {
          // 90 degrees about z, stored as the inverse rotation.
          w.f64s(0x88, [math.sqrt1_2, 0, 0, -math.sqrt1_2]);
          w.f64s(0xA8, [0, 0, 7]);
        } else {
          w.f64(0x88, 0);
          w.f64s(0x90, [0, 0]);
        }
      },
    );
    final d = _read([
      ellipse(2, 1, rot: math.pi / 2),
      ellipse(2, 2, linkages: [v8FillLinkage(3)]),
      ellipse(-2, 1),
      ellipse(1, 2),
      ellipse(0, 0),
      ellipse(3, 1, is3d: true),
      arc(0, math.pi / 2),
      arc(math.pi, -math.pi / 2),
      arc(0, 0),
      arc(0, math.pi, is3d: true),
    ]);
    final m = d.modelSpace;
    final e = m[0] as CadEllipse;
    expect(e.center, const CadVec3(5, 6, 0));
    expect(e.majorAxis.y, closeTo(2, 1e-12));
    expect(e.ratio, 0.5);
    final filled = m[1] as CadHatch;
    expect(filled.loops.single.length, 48);
    expect(m[2], isA<CadEllipse>());
    final flipped = m[3] as CadEllipse;
    expect(flipped.majorAxis.x, -2);
    // Secondary larger than primary: axes swap.
    final swapped = m[4] as CadEllipse;
    expect(swapped.majorAxis.y, closeTo(2, 1e-12));
    expect(swapped.ratio, 0.5);
    expect(swapped.startParam, closeTo(-math.pi / 2, 1e-12));
    expect((m[5] as CadEllipse).ratio, 1);
    final e3 = m[6] as CadEllipse;
    expect(e3.center, const CadVec3(1, 2, 3));
    expect(e3.normal, const CadVec3(0, 0, 1));
    final a = m[7] as CadEllipse;
    expect(a.endParam, closeTo(math.pi / 2, 1e-12));
    final neg = m[8] as CadEllipse;
    expect(neg.startParam, closeTo(math.pi / 2, 1e-12));
    expect(neg.endParam, closeTo(math.pi, 1e-12));
    final full = m[9] as CadEllipse;
    expect(full.endParam, closeTo(2 * math.pi, 1e-12));
    final a3 = m[10] as CadEllipse;
    expect(a3.center.z, 7);
    expect(a3.majorAxis.x, closeTo(0, 1e-12));
    expect(a3.majorAxis.y, closeTo(2, 1e-12));
    expect(m.length, 11);
  });

  test('text: 2D, 3D, encodings, empty', () {
    final d = _read([
      _text('Hello', height: 2, width: 1, rotation: 0.5, origin: [1, 2]),
      _text(
        '',
        is3d: true,
        origin: [1, 2, 3],
        // 90 degrees about x, stored as the inverse rotation: the text
        // normal points along -y.
        quat: [math.sqrt1_2, -math.sqrt1_2, 0, 0],
        raw: [0xFF, 0xFE, 1, 0, ...'Tilted'.codeUnits, 0],
      ),
      _text('', is3d: true, raw: [...'Flat3d'.codeUnits, 0]),
      _text('  '),
      _text('Zero', height: 0),
    ]);
    final t = d.modelSpace.cast<CadText>().toList();
    expect(t[0].text, 'Hello');
    expect(t[0].height, closeTo(2, 1e-12));
    expect(t[0].widthFactor, closeTo(0.5, 1e-12));
    expect(t[0].rotation, 0.5);
    expect(t[0].position, const CadVec3(1, 2, 0));
    expect(t[0].style, 'font 3');
    expect(t[1].text, 'Tilted');
    expect(t[1].position, const CadVec3(1, 2, 3));
    expect(t[1].normal.y, closeTo(-1, 1e-12));
    expect(t[2].normal, CadVec3.unitZ);
    expect(t[3].widthFactor, 1);
    expect(t.length, 4);
  });

  test('tags: displayed, hidden, 3D, justification', () {
    Uint8List tag(
      String s, {
      int flags = 1,
      int just = 0,
      bool is3d = false,
      double height = 2,
      double angle = 0,
    }) {
      final str = [...s.codeUnits, 0];
      return v8Element(
        type: 37,
        size: 0x140 + str.length,
        is3d: is3d,
        body: (w) {
          w.u16(0x9A, flags);
          w.f64s(0xA0, [10, 20]);
          w.f64s(0xB8, [1, 2]);
          w.f64(0xF0, 1000 / 6);
          w.f64(0xF8, height * 1000 / 6);
          w.f64(0x100, angle);
          w.u8(0x12C, 5);
          w.u32(0x130, just);
          w.u32(0x138, str.length);
          w.bytesAt(0x140, str);
        },
      );
    }

    final d = _read([
      tag('A', just: 0),
      tag('B', just: 7, angle: 1.5),
      tag('C', just: 14),
      tag('Hidden', flags: 0),
      tag('Solid', is3d: true),
      tag(' '),
      tag('Z', height: 0),
    ]);
    final t = d.modelSpace.cast<CadText>().toList();
    expect(t.length, 4);
    expect(t[0].position, const CadVec3(11, 22, 0));
    expect(t[0].alignPoint, const CadVec3(11, 22, 0));
    expect(t[0].hAlign, CadTextHAlign.left);
    expect(t[0].vAlign, CadTextVAlign.top);
    expect(t[0].widthFactor, closeTo(0.5, 1e-12));
    expect(t[0].style, 'font 5');
    expect(t[1].hAlign, CadTextHAlign.center);
    expect(t[1].vAlign, CadTextVAlign.middle);
    expect([t[0].rotation, t[1].rotation], [0, 1.5]);
    expect(t[2].hAlign, CadTextHAlign.right);
    expect(t[2].vAlign, CadTextVAlign.bottom);
    expect(t[3].widthFactor, 1);
    expect(d.diagnostics.single.message, contains('3D tag x1'));
  });

  test('multilines draw their work line', () {
    Uint8List ml(List<List<double>> pts, {int lines = 2}) {
      final is3d = pts.isNotEmpty && pts.first.length == 3;
      final rec = is3d ? 40 : 32;
      final start = 0x80 + lines * 44;
      return v8Element(
        type: 36,
        size: start + pts.length * rec,
        is3d: is3d,
        body: (w) {
          w.u16(0x7C, pts.length);
          w.u16(0x7E, lines);
          for (var i = 0; i < pts.length; i++) {
            w.f64s(start + i * rec, pts[i]);
          }
        },
      );
    }

    final d = _read([
      ml([
        [0, 0],
        [5, 0],
        [5, 5],
      ]),
      ml([
        [0, 1, 2],
      ]),
      ml([]),
    ]);
    expect((d.modelSpace[0] as CadPolyline).vertices.length, 3);
    expect((d.modelSpace[1] as CadPoint).position, const CadVec3(0, 1, 2));
    expect(d.modelSpace.length, 2);
  });

  /// A dimension element. [points] are x, y and the value at 0x18 of the
  /// record; [flags] and [textIndexes] go with them.
  Uint8List dimension({
    int version = 11,
    int type = 0x35,
    required List<(double, double, double)> points,
    List<int> flags = const [],
    List<int> textIndexes = const [],
    double arrowLength = 1.8,
    double arrowWidth = 0.9,
    List<double> matrix = const [1, 0, 0, 1],
    double scale = 50,
    bool arrowsOutside = false,
    int format = 0x11,
    (int, int) accuracy = (0, 0),
    List<int> records = const [],
    String text = '',
    bool is3d = false,
    int? count,
  }) {
    final tail = 0x130 + points.length * 48;
    final end = tail + 0x60 + (text.isEmpty ? 0 : 4 + text.length + 1);
    return v8Element(
      type: 33,
      size: end + end % 2,
      is3d: is3d,
      body: (w) {
        w.f64s(0x78, [scale]);
        w.u8(0x84, version);
        w.u8(0x85, type);
        w.u8(0x87, count ?? points.length);
        w.f64s(0x98, [1.5, 2]); // text width, height
        w.u8(0xB4, accuracy.$1);
        w.u8(0xB9, accuracy.$2);
        w.f64s(0xC0, [1, 1, 0.5, 0.5, 4]); // gap, overshoot, margins, reach
        w.f64s(0xE8, [arrowLength, arrowWidth]);
        w.u8(0x10B, arrowsOutside ? 0x81 : 0x01);
        w.f64s(0x110, matrix);
        for (final (i, (x, y, extra)) in points.indexed) {
          final at = 0x130 + i * 48;
          w.f64s(at, [x, y, 0, extra]);
          w.u16(at + 0x28, i < textIndexes.length ? textIndexes[i] : 0xFFFF);
          w.u16(at + 0x2A, i < flags.length ? flags[i] : 0xA0);
        }
        w.u32(tail + 0x2C, format);
        w.bytesAt(tail, records);
        if (text.isNotEmpty) {
          w.bytesAt(tail + 0x60, [0xFF, 0xFE, 1, 0, ...text.codeUnits, 0]);
        }
      },
    );
  }

  void expectLine(CadEntity e, (double, double) start, (double, double) end) {
    final l = e as CadLine;
    expect(l.start.x, closeTo(start.$1, 1e-9));
    expect(l.start.y, closeTo(start.$2, 1e-9));
    expect(l.end.x, closeTo(end.$1, 1e-9));
    expect(l.end.y, closeTo(end.$2, 1e-9));
  }

  /// What a dimension draws, on its own.
  List<CadEntity> pictures(CadDrawing d) => [
    for (final e in d.modelSpace)
      if (e is CadDimension) ...e.picture else e,
  ];

  void expectArrow(CadEntity e, List<(double, double)> points) {
    final loop = (e as CadHatch).loops.single;
    expect(loop.length, points.length);
    for (final (i, (x, y)) in points.indexed) {
      expect(loop[i].x, closeTo(x, 1e-9));
      expect(loop[i].y, closeTo(y, 1e-9));
    }
  }

  test('dimensions: note leaders with arrowheads of the stored size', () {
    final d = _read([
      dimension(version: 8, points: [(0, 0, 0), (10, 0, 0)]),
      dimension(version: 9, points: [(0, 0, 0), (0, 1.6, 0)]),
      dimension(points: [(0, 0, 0), (10, 0, 0), (10, 5, 0)]),
      dimension(points: [(0, 0, 0), (10, 0, 0)], arrowLength: 0),
      dimension(points: [(0, 0, 0), (10, 0, 0)], arrowWidth: double.nan),
    ]);
    final m = d.modelSpace;
    // On a leader longer than the arrowhead and on one shorter than it.
    expectArrow(m[0], [(0, 0), (1.8, 0.45), (1.8, -0.45)]);
    expectLine(m[1], (0, 0), (10, 0));
    expectArrow(m[2], [(0, 0), (-0.45, 1.8), (0.45, 1.8)]);
    expectLine(m[3], (0, 0), (0, 1.6));
    // A leader with a landing.
    expectArrow(m[4], [(0, 0), (1.8, 0.45), (1.8, -0.45)]);
    expect((m[5] as CadPolyline).vertices.length, 3);
    // Without a usable size, only the leader.
    expect(m.skip(6), [isA<CadLine>(), isA<CadLine>()]);
    expect(d.diagnostics, isEmpty);
  });

  test('dimensions: those that cannot be read are skipped', () {
    final d = _read([
      dimension(points: [(1, 1, 0), (1, 1, 0)]),
      dimension(points: [(1, 1, 0), (double.nan, 1, 0)]),
      dimension(points: [(0, 0, 0)]),
      dimension(points: [(0, 0, 0), (10, 0, 0)], count: 200),
      dimension(points: [(0, 0, 0), (10, 0, 0)], textIndexes: [0]),
      dimension(points: [(0, 0, 0), (10, 0, 0)], version: 7),
      dimension(points: [(0, 0, 0), (10, 0, 0)], type: 0x02),
      dimension(points: [(0, 0, 0), (10, 0, 0)], type: 0x01, is3d: true),
      dimension(
        points: [(0, 0, 0), (10, 0, 0)],
        type: 0x01,
        matrix: [0, 0, 0, 0],
      ),
    ]);
    expect(d.modelSpace, isEmpty);
    expect(d.diagnostics.single.message, contains('type 33 x9'));
  });

  test('dimensions: a linear dimension', () {
    // The points differ in height: the distance is along the dimension.
    final d = _read([
      dimension(type: 0x01, points: [(0, 0, 6), (20.004, 2, 0)]),
    ]);
    final m = pictures(d);
    expect(m.length, 6);
    expectLine(m[0], (0, 1), (0, 7));
    expectLine(m[1], (20.004, 3), (20.004, 7));
    expectLine(m[2], (0, 6), (20.004, 6));
    expectArrow(m[3], [(0, 6), (1.8, 6.45), (1.8, 5.55)]);
    expectArrow(m[4], [(20.004, 6), (18.204, 5.55), (18.204, 6.45)]);
    final t = m[5] as CadText;
    expect(t.text, '1000');
    expect(t.hAlign, CadTextHAlign.center);
    expect(t.position.x, closeTo(10.002, 1e-9));
    expect(t.position.y, closeTo(6.5, 1e-9));
    expect(t.height, 2);
    expect(t.widthFactor, 0.75);
    expect(t.rotation, 0);
    // The parts take the colour and weight of the dimension.
    expect(m.map((e) => e.props.color).toSet(), {CadColor.byBlock});
  });

  test('dimensions: edited ones measure and draw again', () {
    final d = _read([
      dimension(
        type: 0x01,
        points: [(0, 0, 6), (20, 2, 0), (20, 2, 0), (50, 0, 0)],
        textIndexes: [0xFFFF, 0xFFFF, 0xFFFF, 0],
        text: '* TYP',
      ),
      dimension(
        type: 0x01,
        points: [(0, 20, 6), (0, 0, 3)],
        flags: [0xA0, 0x20],
        matrix: [0, -1, -1, 0],
      ),
    ]);
    final dims = d.modelSpace.whereType<CadDimension>().toList();
    expect(dims.map((e) => e.label), ['1000', '1500 TYP', '1000']);
    expect(dims.map((e) => e.textMoved), [false, false, true]);
    // The witness lines of the repeated point stay.
    expect(d.modelSpace.whereType<CadLine>().length, 2);

    CadMText text(CadDimension e) => e.picture.whereType<CadMText>().single;
    for (final e in dims) {
      final again = e.redrawn()!;
      expect(text(again).height, 2);
      expect(d.textStyles[text(again).style]!.widthFactor, 0.75);
      final was = e.textPosition!, now = again.textPosition!;
      expect((now - was).length, closeTo(0, 1e-9));
      // The same witness lines and dimension line, less the arrowheads.
      final before = e.picture.whereType<CadLine>().toList();
      final after = again.picture.whereType<CadLine>().toList();
      for (var i = 0; i < 2; i++) {
        expect((after[i].start - before[i].start).length, closeTo(0, 1e-9));
        expect((after[i].end - before[i].end).length, closeTo(0, 1e-9));
      }
      expect(again.picture.whereType<CadSolid>().length, 2);
    }

    final points = [...dims.first.points]..[1] = const CadVec3(30, 2);
    expect(text(dims.first.copyWith(points: points).redrawn()!).text, '1500');
  });

  test('dimensions: downward ones read upwards, on the left', () {
    final m = pictures(
      _read([
        dimension(
          type: 0x01,
          points: [(0, 20, 6), (0, 0, 0)],
          matrix: [0, -1, -1, 0],
        ),
        // Moved text: from a margin past the stored distance.
        dimension(
          type: 0x01,
          points: [(0, 20, 6), (0, 0, 3)],
          flags: [0xA0, 0x20],
          matrix: [0, -1, -1, 0],
        ),
        dimension(
          type: 0x01,
          points: [(0, 0, -6), (20, 0, 3)],
          flags: [0xA0, 0x20],
        ),
      ]),
    );
    expectLine(m[0], (-1, 20), (-7, 20));
    final centred = m[5] as CadText;
    expect(centred.rotation, closeTo(1.5707963267948966, 1e-9));
    expect(centred.position.x, closeTo(-6.5, 1e-9));
    expect(centred.position.y, closeTo(10, 1e-9));
    final moved = m[11] as CadText;
    expect(moved.hAlign, CadTextHAlign.right);
    expect(moved.position.y, closeTo(16.5, 1e-9));
    // Below the points, the witness lines go down.
    expectLine(m[12], (0, -1), (0, -7));
    final left = m[17] as CadText;
    expect(left.hAlign, CadTextHAlign.left);
    expect(left.position.x, closeTo(3.5, 1e-9));
    expect(left.position.y, closeTo(-5.5, 1e-9));
  });

  test('dimensions: arrowheads outside when told to or when short', () {
    for (final (length, forced) in [(20.0, true), (10.0, false)]) {
      final m = pictures(
        _read([
          dimension(
            type: 0x01,
            points: [(0, 0, 6), (length, 0, 0)],
            arrowsOutside: forced,
          ),
        ]),
      );
      expectLine(m[2], (-4, 6), (length + 4, 6));
      expectArrow(m[3], [(0, 6), (-1.8, 5.55), (-1.8, 6.45)]);
      expectArrow(m[4], [
        (length, 6),
        (length + 1.8, 6.45),
        (length + 1.8, 5.55),
      ]);
    }
  });

  test('dimensions: chains and labels', () {
    List<String> labels(Uint8List e) => [
      for (final t in pictures(_read([e])).whereType<CadText>()) t.text,
    ];
    const two = [(0.0, 0.0, 6.0), (20.0, 0.0, 0.0)];
    expect(
      labels(
        dimension(
          type: 0x01,
          // A repeated point measures nothing.
          points: [(0, 0, 6), (20, 1, 0), (20, 1, 0), (50, 2, 0)],
        ),
      ),
      ['1000', '1500'],
    );
    String label(String text, [int index = 0]) => labels(
      dimension(
        type: 0x01,
        points: two,
        textIndexes: [0xFFFF, index],
        text: text,
      ),
    ).join('|');
    expect(label('15m'), '15m');
    expect(label('* TYP'), '1000 TYP');
    // A second typed text isn't guessed.
    expect(label('15m', 1), '');
    // Other number formats have one decimal, zero or not.
    expect(
      labels(dimension(type: 0x01, points: two, scale: 0.137, format: 0)),
      ['2.7'],
    );
    expect(labels(dimension(type: 0x01, points: two, scale: 1, format: 0)), [
      '20.0',
    ]);
    // The dimension's own accuracy comes before the records.
    for (final (accuracy, scale, text) in [
      ((0x41, 0x81), 1.0, '20.0'),
      ((0x41, 0x00), 1.0, '20'),
      ((0x41, 0x00), 0.137, '2.7'),
      ((0x40, 0x00), 0.137, '3'),
      // Not seen, so not taken for granted.
      ((0x43, 0x81), 0.137, '3'),
    ]) {
      expect(
        labels(
          dimension(type: 0x01, points: two, scale: scale, accuracy: accuracy),
        ),
        [text],
      );
    }
    // The record that asks for whole units may come first.
    expect(
      labels(
        dimension(
          type: 0x01,
          points: two,
          scale: 1,
          format: 0,
          records: [0x1C, 9, 0, 0, 0x11],
        ),
      ),
      ['20'],
    );
    expect(
      labels(dimension(type: 0x01, points: two, scale: double.nan)),
      isEmpty,
    );
    expect(
      labels(
        dimension(
          type: 0x01,
          points: [(0, 0, 6), (20, 0, double.nan)],
          flags: [0xA0, 0x20],
        ),
      ),
      isEmpty,
    );
  });

  test('complex chains, shapes, cells and text nodes', () {
    final d = _read([
      _header(12, 3),
      _line([0, 0], [1, 0], component: true),
      _points(4, [
        [1, 0],
        [1, 1],
        [2, 1],
      ], component: true),
      v8Element(
        type: 16,
        size: 0xA0,
        component: true,
        body: (w) => w.f64(0x78, 1),
      ),
      // Complex shape of three lines, with a fill.
      _header(14, 3, linkages: [v8FillLinkage(1)]),
      _line([0, 0], [1, 0], component: true),
      _line([1, 0], [1, 1], component: true),
      _line([1, 1], [0, 0], component: true),
      // A cell whose components draw themselves.
      _header(2, 2),
      _line([0, 0], [5, 5], component: true),
      _text('In cell'),
      // Header claiming more components than follow.
      _header(12, 4),
      _line([0, 0], [1, 0], component: true),
      // A text node with nothing in it.
      _header(7, 0),
    ]);
    final m = d.modelSpace;
    expect((m[0] as CadPolyline).vertices.length, 4);
    expect(m[1], isA<CadEllipse>());
    expect(m[2], isA<CadHatch>());
    expect((m[3] as CadPolyline).closed, isTrue);
    expect(m[4], isA<CadLine>());
    expect(m[5], isA<CadText>());
    expect(m[6], isA<CadPolyline>());
    expect(m.length, 7);
  });

  group('complex shapes with curved edges', () {
    Uint8List arc(
      List<double> centre,
      double start,
      double sweep, {
      double rx = 1,
      double ry = 1,
      int color = 0,
    }) => v8Element(
      type: 16,
      size: 0xA0,
      component: true,
      color: color,
      body: (w) => w.f64s(0x68, [start, sweep, rx, ry, 0, ...centre]),
    );

    test('are filled, with arcs kept exact', () {
      // A slot: the second arc is stored clockwise from its far end.
      final d = _read([
        _header(14, 4, linkages: [v8FillLinkage(1)]),
        _line([0, 0], [4, 0], component: true),
        arc([4, 1], -math.pi / 2, math.pi),
        _line([4, 2], [0, 2], component: true),
        arc([0, 1], math.pi * 1.5, -math.pi),
      ]);
      final m = d.modelSpace;
      expect(m.map((e) => e.runtimeType), [CadHatch, CadPolyline]);
      final loop = (m[0] as CadHatch).loops.single;
      expect(loop.length, 6);
      expect(_area(loop), closeTo(8 + math.pi, 1e-9));
      final outline = m[1] as CadPolyline;
      expect(outline.closed, isTrue);
      expect(outline.vertices.map((v) => v.bulge), [
        0,
        closeTo(1, 1e-9),
        0,
        closeTo(1, 1e-9),
      ]);
      expect(_area(outline.vertices), closeTo(8 + math.pi, 1e-9));
    });

    test('an outline stays in pieces where one polyline would not do', () {
      List<Type> types(List<Uint8List> parts) => [
        for (final e in _read([_header(12, parts.length), ...parts]).modelSpace)
          e.runtimeType,
      ];
      final edge = _line([0, 0], [4, 0], component: true);
      // An elliptical arc, an arc of another colour, and one apart.
      expect(
        types([
          edge,
          arc([5, 0], math.pi, math.pi, ry: 2),
        ]),
        [CadPolyline, CadEllipse],
      );
      expect(
        types([
          edge,
          arc([5, 0], math.pi, math.pi, color: 3),
        ]),
        [CadPolyline, CadEllipse],
      );
      expect(
        types([
          edge,
          arc([9, 0], math.pi, math.pi),
        ]),
        [CadPolyline, CadEllipse],
      );
      // Nearly a whole turn takes more than one bulge.
      final d = _read([
        _header(12, 2),
        edge,
        arc([5, 0], math.pi, math.pi * 1.75),
      ]);
      expect((d.modelSpace.single as CadPolyline).vertices, hasLength(6));
    });

    test('two arcs make a circle; elliptical arcs become chords', () {
      final d = _read([
        _header(14, 2, linkages: [v8FillLinkage(1)]),
        arc([0, 0], 0, math.pi),
        arc([0, 0], math.pi, math.pi),
        _header(14, 2, linkages: [v8FillLinkage(1)]),
        arc([0, 0], 0, math.pi, rx: 2),
        _line([-2, 0], [2, 0], component: true),
        // The first arc runs away from the next edge, so it is turned.
        _header(14, 2, linkages: [v8FillLinkage(1)]),
        arc([0, 0], 0, math.pi),
        _line([1, 0], [-1, 0], component: true),
      ]);
      final fills = d.modelSpace.whereType<CadHatch>().toList();
      expect(_area(fills[0].loops.single).abs(), closeTo(math.pi, 1e-9));
      expect(_area(fills[1].loops.single), closeTo(math.pi, 0.01));
      expect(_area(fills[2].loops.single), closeTo(-math.pi / 2, 1e-9));
    });

    test('B-spline and point curve edges are filled', () {
      final d = _read([
        _header(14, 2, linkages: [v8FillLinkage(1)]),
        _points(11, [
          [-1, 0],
          [-1, 0],
          [0, 0],
          [1, 1],
          [2, 0],
          [3, 0],
          [3, 0],
        ], component: true),
        _line([2, 0], [0, 0], component: true),
      ]);
      final m = d.modelSpace;
      expect(m[0], isA<CadHatch>());
      expect(_area((m[0] as CadHatch).loops.single), lessThan(-0.9));
      expect(m[1], isA<CadSpline>());
      expect(m[2], isA<CadPolyline>());
    });

    test('closed components draw on their own', () {
      // Two filled squares and a nested complex shape inside one shape.
      final far = [
        for (final p in _square) [p[0] + 30, p[1]],
      ];
      final d = _read([
        _header(14, 7),
        _points(6, _square, component: true, linkages: [v8FillLinkage(2)]),
        _points(6, far, component: true, linkages: [v8FillLinkage(2)]),
        _header(14, 2, component: true, linkages: [v8FillLinkage(2)]),
        arc([20, 0], 0, math.pi),
        _line([19, 0], [21, 0], component: true),
        _line([0, -5], [9, -5], component: true),
        _line([9, -5], [9, -9], component: true),
      ]);
      final m = d.modelSpace;
      expect(m.whereType<CadHatch>().length, 3);
      // Its own edges stay apart from the letters: no line spans them.
      expect((m[0] as CadPolyline).vertices.map((v) => v.y), [-5, -5, -9]);
      for (final e in m.whereType<CadPolyline>()) {
        final xs = e.vertices.map((v) => v.x);
        expect(xs.reduce(math.max) - xs.reduce(math.min), lessThan(11));
      }
      // A single closed component is the whole path.
      final one = _read([
        _header(14, 1, linkages: [v8FillLinkage(1)]),
        _points(6, _square, component: true),
      ]).modelSpace;
      expect(one.map((e) => e.runtimeType), [CadHatch, CadPolyline]);
    });

    test('unfilled shapes stay outlines', () {
      final d = _read([
        _header(14, 2),
        arc([0, 0], 0, math.pi),
        _line([-1, 0], [1, 0], component: true),
      ]);
      expect(d.modelSpace.whereType<CadHatch>(), isEmpty);
    });

    test('3D arcs turned about z meet the lines next to them', () {
      // A letter c whose arc is drawn on axes turned a quarter turn.
      final d = _read([
        _header(14, 2, linkages: [v8FillLinkage(1)]),
        v8Element(
          type: 16,
          size: 0xC0,
          component: true,
          is3d: true,
          body: (w) {
            // Three quarters of a turn from the element's own x axis.
            w.f64s(0x68, [0, math.pi * 1.5, 1, 1]);
            w.f64s(0x88, [math.sqrt1_2, 0, 0, -math.sqrt1_2]);
          },
        ),
        _line([1, 0, 0], [0, 1, 0], component: true),
      ]);
      final loop = (d.modelSpace[0] as CadHatch).loops.single;
      expect(_area(loop), closeTo(math.pi * 0.75 + 0.5, 1e-9));
    });

    test('grouped holes are cut out of the fill', () {
      final outer = [
        for (final p in _square) [p[0] * 2 - 5, p[1] * 2 - 5],
      ];
      Uint8List solid({bool fill = true}) => _points(
        6,
        outer,
        component: true,
        linkages: [if (fill) v8FillLinkage(1)],
      );
      final hole = _points(6, _square, component: true, props: 0x8000);
      final round = v8Element(
        type: 15,
        size: 0x90,
        component: true,
        props: 0x8000,
        body: (w) => w.f64s(0x68, [1, 1, 0, 5, 5]),
      );
      final m = _read([_header(2, 3), solid(), hole, round]).modelSpace;
      final loops = (m[0] as CadHatch).loops;
      expect(loops.length, 3);
      expect(_area(loops[2]), closeTo(math.pi, 1e-9));
      expect(m.length, 4);
      // Without a fill there is nothing to cut.
      final bare = _read([_header(2, 2), solid(fill: false), hole]);
      expect(bare.modelSpace.whereType<CadHatch>(), isEmpty);
      // So a hole with a fill of its own has it, and can be cut in turn.
      final button = _points(
        6,
        outer,
        component: true,
        props: 0x8000,
        linkages: [v8FillLinkage(1)],
      );
      for (final before in [
        <Uint8List>[],
        [_text('#3', component: true)],
      ]) {
        final cell = _read([
          _header(2, before.length + 2),
          ...before,
          button,
          button,
        ]).modelSpace;
        expect((cell[before.length] as CadHatch).loops, hasLength(2));
        expect(cell.whereType<CadHatch>(), hasLength(1));
      }
      // Separate outlines can follow, but a hole after them is only drawn.
      final edge = _line([0, 0], [1, 1], component: true);
      final mixed = _read([_header(2, 4), solid(), hole, edge, hole]);
      expect((mixed.modelSpace[0] as CadHatch).loops.length, 2);
      expect(mixed.modelSpace.length, 5);
    });
  });

  test('B-spline curves', () {
    Uint8List curve({
      required int order,
      bool closed = false,
      bool rational = false,
      bool fullKnots = false,
      int nKnots = 0,
      int components = 2,
    }) => _header(
      27,
      components,
      size: 0x78,
      body: (w) {
        w.u8(0x6C, (order - 2) | (rational ? 0x80 : 0));
        w.u8(0x6D, closed ? 1 : 0);
        w.u8(0x6F, fullKnots ? 0x08 : 0);
        w.u32(0x70, 4);
        w.u32(0x74, nKnots);
      },
    );
    final poles = _points(21, [
      [0, 0],
      [1, 1],
      [2, 0],
      [3, 1],
    ], component: true);
    Uint8List doubles(int type, List<double> vs) => v8Element(
      type: type,
      size: 0x20 + vs.length * 8,
      component: true,
      body: (w) => w.f64s(0x20, vs),
    );

    final d = _read([
      // Uniform clamped cubic.
      curve(order: 4, components: 1),
      poles,
      // Interior knots stored.
      curve(order: 3, nKnots: 1, components: 2),
      poles,
      doubles(26, [0.25]),
      // Full knot vector and weights.
      curve(
        order: 2,
        fullKnots: true,
        rational: true,
        nKnots: 6,
        components: 3,
      ),
      poles,
      doubles(26, [0, 0, 1, 2, 3, 3]),
      doubles(28, [1, 2, 2, 1]),
      // Rational with too few weights: none used.
      curve(order: 2, rational: true, components: 2),
      poles,
      doubles(28, [1, 2]),
      // Closed (periodic) rational.
      curve(order: 3, closed: true, rational: true, components: 2),
      poles,
      doubles(28, [1, 1, 1, 1]),
      // No poles.
      curve(order: 3, components: 1),
      doubles(26, [0.5]),
      // Order higher than the pole count.
      curve(order: 6, components: 1),
      poles,
    ]);
    final s = d.modelSpace.cast<CadSpline>().toList();
    expect(s.length, 5);
    expect(s[0].degree, 3);
    expect(s[0].knots, [0, 0, 0, 0, 1, 1, 1, 1]);
    expect(s[1].knots, [0, 0, 0, 0.25, 1, 1, 1]);
    expect(s[2].knots, [0, 0, 1, 2, 3, 3]);
    expect(s[2].weights, [1, 2, 2, 1]);
    expect(s[3].weights, isEmpty);
    expect(s[3].knots, [0, 0, 1 / 3, 2 / 3, 1, 1]);
    expect(s[4].controlPoints.length, 6);
    expect(s[4].weights.length, 6);
    expect(s[4].knots.length, 9);
  });

  test('invisible, construction and unknown elements', () {
    final d = _read([
      _line([0, 0], [1, 1], props: 0x0080),
      _line([0, 0], [1, 1], props: 0x0002),
      v8Element(type: 99),
      v8Element(type: 99),
      v8Element(type: 34),
    ]);
    expect(d.modelSpace, isEmpty);
    expect(d.diagnostics.single.message, contains('type 99 x2'));
  });

  test('levels look as the drawing has them, not a reference', () {
    Uint8List table(int attachment) => v8Element(
      type: 96,
      level: 1,
      size: 0x40,
      body: (w) => w.u32(0x28, attachment),
    );
    final d = readDgn(
      v8File(
        nonModel: [
          table(900),
          _level(1, name: 'Old', weight: 2, on: false),
          _level(2, name: 'Theirs', weight: 1),
          table(0),
          _level(1, name: 'Ours', weight: 0),
        ],
        models: [
          V8Model(
            header: v8ModelHeader(name: 'Default'),
            graphics: [
              _line([0, 0], [1, 1], level: 1),
              _line([0, 0], [1, 1], level: 2),
            ],
          ),
        ],
      ),
    );
    final ours = d.layers['Ours']!, theirs = d.layers['Theirs']!;
    expect(d.layers.containsKey('Old'), isFalse);
    expect(ours.lineweight, dgnLineweight(0));
    // The first table still says what is shown.
    expect(ours.visible, isFalse);
    // A level only the reference has.
    expect(theirs.lineweight, dgnLineweight(1));
    expect(theirs.visible, isTrue);
  });

  test('levels, colour table and symbology', () {
    final colors = v8Element(
      type: 5,
      level: 1,
      size: 0x22 + 768,
      body: (w) {
        w.bytesAt(0x22, [9, 9, 9]);
        w.bytesAt(0x25 + 3 * 3, [0x11, 0x22, 0x33]);
      },
    );
    final d = _read(
      nonModel: [
        colors,
        // Too short a colour table: ignored.
        v8Element(type: 5, level: 1, size: 0x30),
        _level(10, name: 'Walls', colour: 3, weight: 4, style: 2),
        // A later copy of the same level is ignored.
        _level(10, name: 'Copy'),
        _level(11, on: false),
        _level(12, name: 'ByLevel', style: 0x7FFFFFFF),
      ],
      [
        _line([0, 0], [1, 0], level: 10, color: 3, weight: 5, style: 3),
        _line(
          [0, 0],
          [1, 0],
          level: 11,
          color: 0xFFFFFFFF,
          weight: 0xFFFFFFFF,
          style: 0x7FFFFFFF,
        ),
        _line([0, 0], [1, 0], level: 13, color: 255, style: 9),
        _line([0, 0], [1, 0], level: 12),
      ],
    );
    final walls = d.layer('Walls')!;
    expect(walls.color, const CadTrueColor(0x112233));
    expect(walls.lineweight, dgnLineweight(4));
    expect(walls.linetype, 'DGN_STYLE_2');
    expect(walls.on, isTrue);
    final hidden = d.layer('Level 11')!;
    expect(hidden.on, isFalse);
    final unknown = d.layer('Level 13')!;
    expect(unknown.color, const CadIndexColor(7));
    expect(unknown.linetype, 'Continuous');
    expect(d.layer('ByLevel')!.linetype, 'Continuous');
    final m = d.modelSpace;
    expect(m[0].props.layer, 'Walls');
    expect(m[0].props.color, const CadTrueColor(0x112233));
    expect(m[0].props.linetype.name, 'DGN_STYLE_3');
    expect(m[0].props.lineweight, dgnLineweight(5));
    expect(m[1].props.color, CadColor.byLayer);
    expect(m[1].props.linetype, CadLinetypeRef.byLayer);
    expect(m[1].props.lineweight, CadLineweight.byLayer);
    expect(m[2].props.color, CadColor.background);
    expect(m[2].props.linetype.name, 'Continuous');
  });

  test('custom line styles from line codes and compounds', () {
    final d = _read(
      nonModel: [
        _styleName(-5, 'Fence', 100),
        _styleName(-6, 'Cable', 200),
        _styleName(-7, 'External', 0),
        _styleName(-8, 'AllDash', 300),
        _lineCode(100, [(2, true), (1, false)]),
        // Compound 200 -> compound 201 (with a self reference) -> line code.
        _compound(200, [999, 201]),
        _compound(201, [201, 202]),
        _lineCode(202, [(3, true), (0.5, false), (0, true), (0.5, false)]),
        _lineCode(300, [(3, true), (1, true)]),
      ],
      [
        _line([0, 0], [1, 0], style: -5, linkages: [v8StyleScaleLinkage(2)]),
        _line([0, 0], [1, 0], style: -5),
        _line([0, 0], [1, 0], style: -6),
        _line([0, 0], [1, 0], style: -7),
        _line([0, 0], [1, 0], style: -8),
        // Unknown negative style.
        _line([0, 0], [1, 0], style: -99),
        // A zero scale linkage is ignored.
        _line([0, 0], [1, 0], style: -6, linkages: [v8StyleScaleLinkage(0)]),
      ],
    );
    final m = d.modelSpace;
    expect(m[0].props.linetype.name, 'Fence');
    expect(m[0].props.linetypeScale, 2);
    expect(d.linetypes['Fence']!.pattern, [2, -1]);
    expect(m[1].props.linetypeScale, 1);
    expect(m[2].props.linetype.name, 'Cable');
    expect(d.linetypes['Cable']!.pattern, [3, -0.5, 0, -0.5]);
    expect(m[3].props.linetype.name, 'Continuous');
    expect(m[4].props.linetype.name, 'Continuous');
    expect(m[5].props.linetype.name, 'Continuous');
    expect(m[5].props.linetypeScale, 1);
    expect(m[6].props.linetypeScale, 1);
  });

  test('shared cells place their definitions', () {
    Uint8List def(String? name, {int id = 0}) => _header(
      34,
      1,
      id: id,
      size: 0x100,
      body: (w) => w.f64s(0xE8, [1, 1, 0]),
      linkages: [if (name != null) v8StringLinkage(1, name)],
    );
    Uint8List instance(String name, List<double> m) => v8Element(
      type: 35,
      size: 0x100,
      body: (w) {
        w.f64s(0xA0, m);
        w.f64s(0xE8, [10, 20, 0]);
      },
      linkages: [v8StringLinkage(1, name)],
    );
    final d = _read(
      nonModel: [
        def('Logo', id: 50),
        _line([0, 0], [2, 2], component: true),
        def(null),
        _line([0, 0], [2, 2], component: true),
      ],
      [
        instance('Logo', [0, -2, 0, 2, 0, 0, 0, 0, 0]),
        instance('Logo', [-1, 0, 0, 0, 1, 0, 0, 0, 3]),
        instance('Missing', [1, 0, 0, 0, 1, 0, 0, 0, 1]),
      ],
    );
    final block = d.blocks['*Shared_Logo']!;
    expect(block.basePoint, const CadVec3(1, 1, 0));
    expect(block.entities.single, isA<CadLine>());
    final ins = d.modelSpace.cast<CadInsert>().toList();
    expect(ins.length, 2);
    expect(ins[0].block, '*Shared_Logo');
    expect(ins[0].position, const CadVec3(10, 20, 0));
    expect(ins[0].rotation, closeTo(math.pi / 2, 1e-12));
    expect(ins[0].scale, const CadVec3(2, 2, 1));
    expect(ins[1].scale.y, -1);
    expect(ins[1].scale.z, 3);
    expect(
      d.diagnostics.single.message,
      contains('shared cell without definition x1'),
    );
  });

  test('model headers: names, units, sheets, duplicates', () {
    final f = v8File(
      models: [
        V8Model(
          header: v8ModelHeader(
            name: 'Design',
            masterNum: 1,
            storagePerMetre: 1000,
            uorPerStorage: 10,
          ),
          graphics: [
            _line([0, 0], [10000, 0]),
          ],
        ),
        V8Model(
          header: v8ModelHeader(
            name: 'Sheet B',
            sheet: true,
            storagePerMetre: 10000,
          ),
          graphics: [
            _line([0, 0], [10, 0]),
          ],
        ),
        V8Model(header: v8ModelHeader(name: 'Sheet A', sheet: true)),
        V8Model(header: v8ModelHeader(name: 'Sheet A', sheet: true)),
        // No header stream: named by its folder number.
        V8Model(),
        // A header element with no name and bad units.
        V8Model(header: v8ModelHeader(masterNum: 0)),
        // A header stream too short to hold the element.
        V8Model(headerStream: v8Stream([])),
      ],
    );
    final d = readDgn(f);
    // 1 m master units, 10000 UOR/m.
    expect((d.modelSpace.single as CadLine).end.x, 1);
    expect(d.modelUnitsPerMm, closeTo(0.001, 1e-15));
    expect(d.layouts.map((l) => l.name), [
      'Sheet B',
      'Sheet A',
      'Sheet A (2)',
      'Model 4',
      'Model 5',
      'Model 6',
    ]);
    expect(d.layouts.first.unitsPerMm, 1);
    expect(d.initialLayout, 'Sheet A');
    final sheet = d.blocks['*Model_Sheet B']!;
    expect((sheet.entities.single as CadLine).end.x, 1);
    expect(d.blocks.keys, contains('*Model_Sheet A (2)'));
  });

  test('a file with only sheets uses the first as the design', () {
    final d = readDgn(
      v8File(
        models: [
          V8Model(header: v8ModelHeader(name: 'S1', sheet: true)),
          V8Model(header: v8ModelHeader(name: 'S2', sheet: true)),
        ],
      ),
    );
    expect(d.layouts.map((l) => l.name), ['S2']);
    expect(d.initialLayout, 'S2');
  });

  test('reference attachments within the file', () {
    Uint8List attach({
      required int id,
      String? model,
      List<List<double>> clip = const [],
      double scale = 0,
    }) => v8Element(
      type: 100,
      id: id,
      size: 0x170 + clip.length * 16,
      body: (w) {
        w.f64s(0xA8, [100, 0, 0]);
        w.f64s(0xC0, [50, 50, 0]);
        w.f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]);
        w.f64(0x120, scale);
        w.u16(0x16E, clip.length);
        for (var i = 0; i < clip.length; i++) {
          w.f64s(0x170 + i * 16, clip[i]);
        }
      },
      linkages: [if (model != null) v8StringLinkage(0x15, model)],
    );
    Uint8List dependency(int attachment, int shape) => v8Element(
      type: 66,
      size: 0x50,
      body: (w) {
        w.u32(0x3E, shape);
        w.u32(0x46, attachment);
      },
    );
    final f = v8File(
      nonModel: [_level(5, name: 'Frames')],
      models: [
        V8Model(
          header: v8ModelHeader(name: 'Default'),
          graphics: [
            _line([0, 0], [1, 1]),
            // The sheet frame, on its own level, bounds a reference.
            _header(12, 1, id: 70),
            _points(6, _square, id: 77, level: 5, component: true),
            _points(4, _square, id: 78, level: 5),
          ],
          control: [
            // The design shows itself again, somewhere else.
            attach(id: 1, model: 'Default'),
            // The design references the sheet too; its reference view
            // keeps that insert.
            attach(id: 6, model: 'Sheet'),
          ],
        ),
        V8Model(
          header: v8ModelHeader(name: 'Sheet', sheet: true),
          graphics: [
            _line([0, 0], [2, 2]),
          ],
          control: [
            attach(
              id: 2,
              clip: [
                [0, 0],
                [10, 0],
                [10, 10],
              ],
            ),
            attach(id: 3, model: 'Default', scale: 2),
            dependency(3, 77),
            // Dependencies on other attachments or non-shapes are ignored.
            dependency(99, 77),
            dependency(3, 78),
            dependency(3, 12345),
            attach(id: 4, model: 'No such model'),
            // Two clip points aren't a boundary.
            attach(
              id: 5,
              model: 'Default',
              clip: [
                [0, 0],
                [1, 1],
              ],
            ),
          ],
        ),
      ],
    );
    final d = readDgn(f);
    final sheet = d.blocks['*Model_Sheet']!.entities;
    final inserts = sheet.whereType<CadInsert>().toList();
    expect(inserts.length, 3);
    // Inserted in reverse order at the front of the sheet.
    final noClip = inserts[0];
    expect(noClip.clip, isEmpty);
    final framed = inserts[1];
    expect(framed.block, '*Model_Default (reference 2)');
    expect(framed.scale.x, 2);
    // refOrigin (100,0,0) * 2 lands on (50,50).
    expect(framed.position, const CadVec3(-150, 50, 0));
    expect(framed.clip.length, 5);
    final clipped = inserts[2];
    expect(clipped.block, '*Model_Default (reference 2)');
    expect(clipped.clip.length, 3);
    expect(clipped.clip[1], const CadVec3(60, 50, 0));
    expect(clipped.position, const CadVec3(-50, 50, 0));
    // The reference view leaves out the frame level.
    final refBlock = d.blocks['*Model_Default (reference 2)']!.entities;
    expect(refBlock.whereType<CadLine>(), hasLength(1));
    expect(refBlock.whereType<CadPolyline>(), isEmpty);
    // The design model itself still shows its frame.
    expect(d.modelSpace.whereType<CadPolyline>(), hasLength(2));
    expect(
      [for (final i in refBlock.whereType<CadInsert>()) i.block],
      ['*Model_Sheet', '*Model_Default (reference)'],
    );
    // As it shows itself, it doesn't do so again.
    final own = d.blocks['*Model_Default (reference)']!.entities;
    expect(own.whereType<CadInsert>().single.block, '*Model_Sheet');
  });

  group('references of what a reference shows', () {
    /// Shows [model], or the design, with [flags] at 0x38 and [asks] at 0x3A.
    Uint8List attach(int flags, int asks, [String? model]) => v8Element(
      type: 100,
      size: 0x170,
      body: (w) => w
        ..u16(0x38, flags)
        ..u16(0x3A, asks)
        ..f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
      linkages: [if (model != null) v8StringLinkage(0x15, model)],
    );
    // What the design shows of itself and of a detail, seen from a sheet.
    List<String> seen(int nested, int asks) {
      final d = readDgn(
        v8File(
          models: [
            V8Model(
              header: v8ModelHeader(name: 'Default'),
              graphics: [
                _line([0, 0], [1, 1]),
              ],
              control: [attach(0x0F, 0, 'Detail'), attach(nested, 0)],
            ),
            V8Model(header: v8ModelHeader(name: 'Detail')),
            V8Model(
              header: v8ModelHeader(name: 'Sheet', sheet: true),
              control: [attach(0x0E, asks)],
            ),
          ],
        ),
      );
      final block = (d.blocks['*Model_Sheet']!.entities.single as CadInsert);
      return [
        for (final i in d.blocks[block.block]!.entities.whereType<CadInsert>())
          i.block,
      ];
    }

    const both = ['*Model_Default (reference)', '*Model_Detail'];
    test('show unless the attachment leaves them out', () {
      expect(seen(0x0E, 0), both);
      expect(seen(0x0E, 0x0800), both);
      expect(seen(0x0E, 0x0024), ['*Model_Detail']);
    });
    test('show anyway when they say so', () {
      expect(seen(0x0F, 0x0024), both);
    });
  });

  test('a reference is cut to a shape on the sheet itself', () {
    Uint8List attach(int? shape) => v8Element(
      type: 100,
      size: 0x170,
      body: (w) => w.f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
      linkages: [
        if (shape != null)
          v8Linkage(0x56D0, [
            ...[0x10, 0x27, 2, 0, 1, 0, 1, 0],
            ...[shape & 0xFF, shape >> 8, 0, 0],
          ]),
        v8Linkage(0x56D0, const [0]),
      ],
    );
    final d = readDgn(
      v8File(
        models: [
          V8Model(
            header: v8ModelHeader(name: 'Default'),
            graphics: [
              _line([0, 0], [1, 1]),
            ],
          ),
          V8Model(
            header: v8ModelHeader(name: 'Sheet', sheet: true),
            graphics: [
              _points(6, _square, id: 700),
              _points(4, _square, id: 701),
            ],
            control: [attach(701), attach(999), attach(null), attach(700)],
          ),
        ],
      ),
    );
    final sheet = d.blocks['*Model_Sheet']!.entities;
    expect(
      [for (final i in sheet.whereType<CadInsert>()) i.clip.length],
      [5, 0, 0, 0],
    );
    // The frame plots with the sheet.
    expect(sheet.whereType<CadPolyline>(), hasLength(2));
  });

  group('levels of a reference', () {
    Uint8List attach(int id) => v8Element(
      type: 100,
      id: id,
      size: 0x170,
      body: (w) => w.f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
    );
    Uint8List cutTo(int attachment, int shape) => v8Element(
      type: 66,
      size: 0x50,
      body: (w) => w
        ..u32(0x3E, shape)
        ..u32(0x46, attachment),
    );
    Uint8List level(int id, int made) => v8Element(
      type: 95,
      id: made,
      size: 0x68,
      body: (w) => w
        ..u32(0x20, id)
        ..u16(0x2A, 0x60),
      linkages: [v8StringLinkage(1, 'L$id')],
    );
    CadDrawing read(
      List<Uint8List> control, {
      List<Uint8List> graphics = const [],
      List<Uint8List> other = const [],
    }) => readDgn(
      v8File(
        // Level 1 was made last.
        nonModel: [level(1, 300), level(2, 100), level(3, 200)],
        models: [
          V8Model(
            header: v8ModelHeader(name: 'Default'),
            graphics: [
              for (final l in [1, 2, 3]) _line([0, 0], [1, 1], level: l),
              ...graphics,
            ],
          ),
          V8Model(
            header: v8ModelHeader(name: 'Sheet', sheet: true),
            control: control,
          ),
          V8Model(
            header: v8ModelHeader(name: 'Other', sheet: true),
            control: other,
          ),
        ],
      ),
    );
    List<CadInsert> inserts(CadDrawing d, [String model = 'Sheet']) =>
        d.blocks['*Model_$model']!.entities.cast<CadInsert>().toList();
    Set<String> hidden(CadDrawing d, CadInsert i) =>
        d.blocks[i.block]!.hiddenLayers;

    test('come from the mask of its first view', () {
      final d = read([
        attach(5),
        v8LevelMask([2, 1, 0, 2, 1], view: 1),
        v8LevelMask([2, 0, 1, 2, 0]),
        attach(6),
        v8LevelMask([2, 1, 1, 2, 0]),
        // The same as the first.
        attach(7),
        v8LevelMask([0, 1, 0]),
        // As many levels as there aren't, and another kind of mask.
        attach(8),
        v8LevelMask([0, 0, 0, 0]),
        attach(9),
        v8LevelMask([0, 0, 0], bits: 1),
      ]);
      final i = inserts(d).reversed.toList();
      expect(hidden(d, i[0]), {'L2', 'L1'});
      expect(hidden(d, i[1]), {'L1'});
      expect(i[2].block, i[0].block);
      expect(
        [for (final e in d.blocks[i[0].block]!.entities) e.props.layer],
        ['L3'],
      );
      expect([i[3].block, i[4].block], everyElement('*Model_Default'));
    });

    test('go with the size of notes on paper', () {
      final paper = v8Linkage(
        0x56F3,
        Uint8List(20)..buffer.asByteData().setFloat64(4, 1, Endian.little),
      );
      List<Uint8List> note(List<Uint8List> linkages, {int level = 1}) => [
        _header(
          7,
          1,
          size: 0xA8,
          level: level,
          linkages: linkages,
          body: (w) => w.f64s(0x98, [100, 100]),
        ),
        _text('Note', origin: [104, 96], component: true),
      ];
      Uint8List attachAt(int id, double scale, {int flags = 0x0800}) =>
          v8Element(
            type: 100,
            id: id,
            size: 0x170,
            body: (w) => w
              ..u16(0x3A, flags)
              ..f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1])
              ..f64s(0x120, [scale]),
          );
      final d = read(
        [
          attachAt(5, 0.5),
          v8LevelMask([0, 1, 1]),
          attachAt(6, 0.5),
          attachAt(7, 0.5, flags: 0),
          attachAt(8, 1),
        ],
        graphics: [
          ...note([paper]),
          ...note([]),
        ],
      );
      final i = inserts(d).reversed.toList();
      List<(double, double, double)> texts(CadInsert i) => [
        for (final t in d.blocks[i.block]!.entities.whereType<CadText>())
          (t.height, t.position.x, t.position.y),
      ];
      const small = (1.0, 104.0, 96.0), large = (2.0, 108.0, 92.0);
      expect(texts(i[0]), [large, small]);
      expect(hidden(d, i[0]), {'L2'});
      expect(texts(i[1]), [large, small]);
      expect(i[1].block, isNot(i[0].block));
      // It scales with the rest where the reference doesn't say otherwise.
      expect([i[2].block, i[3].block], everyElement('*Model_Default'));
      expect(texts(i[2]), [small, small]);
      final MapEntry(:key, :value) =
          d.blocks[i[1].block]!.standIns.entries.single;
      expect(d.modelSpace, contains(same(key)));
      expect(d.blocks[i[1].block]!.entities, contains(same(value)));
    });

    test('stay when its frame is on the level of the design', () {
      final d = read(
        [attach(5), cutTo(5, 77)],
        graphics: [
          for (var i = 0; i < 5; i++) _line([0, 0], [1, 1], level: 2),
          _points(6, _square, id: 77, level: 2),
        ],
      );
      final i = inserts(d).single;
      expect(i.clip, isNotEmpty);
      expect(i.block, '*Model_Default');
    });

    test('a frame drawn again cuts what was cut to the old one', () {
      final d = read(
        [attach(5), cutTo(5, 77), cutTo(5, 70)],
        graphics: [
          _points(6, _square, id: 77, level: 2),
          _points(
            6,
            [
              for (final p in _square) [p[0] + 100, p[1]],
            ],
            id: 78,
            level: 2,
          ),
        ],
        other: [attach(6), cutTo(6, 70), cutTo(6, 71), cutTo(6, 78)],
      );
      expect(
        inserts(d).single.clip.map((p) => p.x),
        inserts(d, 'Other').single.clip.map((p) => p.x),
      );
    });
  });

  test('a reference is cut by its latest boundary only', () {
    Uint8List dependency(int shape) => v8Element(
      type: 66,
      size: 0x50,
      body: (w) {
        w.u32(0x3E, shape);
        w.u32(0x46, 3);
      },
    );
    final d = readDgn(
      v8File(
        models: [
          V8Model(
            header: v8ModelHeader(name: 'Default'),
            graphics: [
              _points(6, _square, id: 77),
              _points(6, [
                for (final p in _square) [p[0] + 100, p[1]],
              ], id: 78),
            ],
          ),
          V8Model(
            header: v8ModelHeader(name: 'Sheet', sheet: true),
            control: [
              v8Element(
                type: 100,
                id: 3,
                size: 0x170,
                body: (w) => w.f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
              ),
              dependency(78),
              dependency(77),
            ],
          ),
        ],
      ),
    );
    final view = d.blocks[d.layouts.single.block]!.entities
        .whereType<CadInsert>()
        .single;
    final square = d.modelSpace.whereType<CadPolyline>().first;
    expect(
      [for (final p in view.clip.take(4)) (p.x, p.y)],
      [for (final v in square.vertices.take(4)) (v.x, v.y)],
    );
    expect(view.clip.length, lessThan(6));
  });

  test('a reference view shares the objects of its model', () {
    final attachment = v8Element(
      type: 100,
      id: 3,
      size: 0x170,
      body: (w) => w.f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
    );
    final dependency = v8Element(
      type: 66,
      size: 0x50,
      body: (w) {
        w.u32(0x3E, 77);
        w.u32(0x46, 3);
      },
    );
    final d = readDgn(
      v8File(
        nonModel: [
          _level(1, name: 'Work'),
          _level(5, name: 'Frames'),
        ],
        models: [
          V8Model(
            header: v8ModelHeader(name: 'Default'),
            graphics: [
              _line([0, 0], [1, 1]),
              _points(6, _square, id: 77, level: 5),
              // A cell with one part on the frame level.
              _header(2, 2),
              _line([0, 0], [5, 5], component: true),
              _line([0, 0], [6, 6], component: true, level: 5),
              // A chain that is shorter without that level.
              _header(12, 2),
              _line([0, 0], [1, 0], component: true),
              _line([1, 0], [2, 0], component: true, level: 5),
            ],
          ),
          V8Model(
            header: v8ModelHeader(name: 'Sheet', sheet: true),
            control: [attachment, dependency],
          ),
        ],
      ),
    );
    final model = d.modelSpace;
    final view = d.blocks['*Model_Default (reference)']!;
    expect(view.viewOf, '*Model_Default');
    expect(view.hiddenLayers, {'Frames'});
    expect(d.block(view.viewOf!)!.entities, same(model));
    expect(view.entities, hasLength(3));
    expect(view.entities[0], same(model[0]));
    expect(view.entities[1], same(model[2]));
    expect((view.entities[2] as CadPolyline).vertices, hasLength(2));
    expect((model.last as CadPolyline).vertices, hasLength(3));
  });

  group('references to other files', () {
    Uint8List attachFile(String file, {String? model}) => v8Element(
      type: 100,
      size: 0x170,
      body: (w) => w.f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
      linkages: [
        v8StringLinkage(3, file),
        if (model != null) v8StringLinkage(0x15, model),
      ],
    );
    Uint8List host(List<Uint8List> control) => v8File(
      nonModel: [
        _styleName(-5, 'Fence', 100),
        _lineCode(100, [(1, true), (1, false)]),
      ],
      models: [
        V8Model(
          header: v8ModelHeader(name: 'Default'),
          graphics: [
            _line([0, 0], [1, 1], style: -5),
          ],
          control: control,
        ),
      ],
    );
    final other = v8File(
      nonModel: [_level(3, name: 'Other level')],
      models: [
        V8Model(
          header: v8ModelHeader(name: 'Main'),
          graphics: [
            _line([0, 0], [3, 3], level: 3),
          ],
        ),
        V8Model(
          header: v8ModelHeader(name: 'Plan'),
          graphics: [
            _line([0, 0], [4, 4]),
          ],
          // Plan references Main of the same file.
          control: [
            v8Element(
              type: 100,
              size: 0x170,
              body: (w) => w.f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
            ),
          ],
        ),
      ],
    );

    test('listed without reading graphics', () {
      final f = host([attachFile('C:\\work\\Other.dgn'), attachFile('')]);
      expect(dgnReferencedFiles(f), ['C:\\work\\Other.dgn']);
      expect(dgnReferencedFiles(Uint8List.fromList([1, 2, 3])), isEmpty);
      // A compound file signature on something unreadable.
      final bad = Uint8List(600)
        ..setAll(0, [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]);
      expect(dgnReferencedFiles(bad), isEmpty);
    });

    test('missing files are listed in a diagnostic', () {
      final d = readDgn(host([attachFile('Other.dgn')]));
      expect(d.modelSpace.whereType<CadInsert>(), isEmpty);
      expect(
        d.diagnostics.map((m) => m.message),
        contains('referenced files not supplied: Other.dgn'),
      );
    });

    test('supplied files become prefixed blocks', () {
      final d = readDgn(
        host([attachFile('Other.dgn'), attachFile('Other.dgn', model: 'Plan')]),
        references: {'dir/OTHER.dgn': other},
      );
      final ins = d.modelSpace.whereType<CadInsert>().toList();
      expect(ins.map((i) => i.block), [
        '*Ref[Other.dgn]*Model_Plan',
        '*Ref[Other.dgn]*Model_Main',
      ]);
      final plan = d.blocks['*Ref[Other.dgn]*Model_Plan']!.entities;
      // The referenced file's own reference, renamed too.
      expect(
        plan.whereType<CadInsert>().single.block,
        '*Ref[Other.dgn]*Model_Main',
      );
      expect(d.layer('Other level'), isNotNull);
      expect(d.linetypes.keys, contains('Fence'));
    });

    test('one file attached under two spellings resolves both inserts', () {
      final d = readDgn(
        host([attachFile('Other.dgn'), attachFile('other.DGN')]),
        references: {'Other.dgn': other},
      );
      for (final i in d.modelSpace.whereType<CadInsert>()) {
        expect(d.blocks[i.block], isNotNull, reason: i.block);
      }
    });

    test('unknown model, non-V8 and cyclic references', () {
      final notV8 = v7File([v7Tcb()]);
      final d = readDgn(
        host([
          attachFile('Other.dgn', model: 'Nope'),
          attachFile('Old.dgn'),
          attachFile('Self.dgn'),
        ]),
        references: {
          'Other.dgn': other,
          'Old.dgn': notV8,
          'Self.dgn': host([attachFile('Self.dgn')]),
        },
      );
      expect(
        d.diagnostics.map((m) => m.message),
        contains('reference Old.dgn is not a V8 design file; not drawn'),
      );
      final ins = d.modelSpace.whereType<CadInsert>().toList();
      expect(ins.single.block, '*Ref[Self.dgn]*Model_Default');
      // The nested copy's own self-reference is cut.
      expect(
        d.blocks['*Ref[Self.dgn]*Model_Default']!.entities
            .whereType<CadInsert>(),
        isEmpty,
      );
    });
  });

  test('malformed containers and streams', () {
    // Not a compound file at all (but sniffed as one).
    final notCfb = Uint8List(600)
      ..setAll(0, [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]);
    notCfb[0x20] = 7;
    expect(() => readDgn(notCfb), throwsA(isA<DgnFormatException>()));
    // A compound file with no models.
    expect(
      () => readDgn(buildCfb({'Other/x': Uint8List(10)})),
      throwsA(
        isA<DgnFormatException>().having(
          (e) => e.message,
          'message',
          'no models',
        ),
      ),
    );
    // Streams that aren't zlib, zlib from the start, corrupt zlib and
    // non-numbered names.
    final corrupt = Uint8List.fromList([
      ...Uint8List(16),
      0x78,
      0x9C,
      0xFF,
      0xFF,
      0xFF,
      0xFF,
    ]);
    final d = readDgn(
      v8File(
        models: [
          V8Model(
            header: v8ModelHeader(name: 'Default'),
            graphics: [
              _line([0, 0], [1, 1]),
            ],
          ),
        ],
        extraStreams: {
          r'Dgn-Md/#000000/Dgn^G/$2': v8Stream([
            _line([0, 0], [2, 2]),
          ], zlibOnly: true),
          r'Dgn-Md/#000000/Dgn^G/$3': Uint8List.fromList([1, 2, 3, 4]),
          r'Dgn-Md/#000000/Dgn^G/$4': corrupt,
          r'Dgn-Md/#000000/Dgn^G/$x': v8Stream([
            _line([0, 0], [3, 3]),
          ]),
          // Element words too small to be an element.
          r'Dgn-Md/#000000/Dgn^G/$5': v8Stream([
            Uint8List.fromList([3, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0]),
          ]),
        },
      ),
    );
    // The zlib decoder doesn't throw on corrupt data (it returns what it
    // could decode), so the stream simply reads empty.
    expect(d.modelSpace.length, 2);
    expect(d.diagnostics, isEmpty);
  });
}
