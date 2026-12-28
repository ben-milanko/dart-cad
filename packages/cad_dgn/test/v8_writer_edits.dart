part of 'v8_writer_test.dart';

const _square = <double>[0, 0, 4, 0, 4, 4, 0, 4, 0, 0];

Uint8List _shape(
  int id, {
  List<Uint8List> linkages = const [],
  bool component = false,
  List<double> points = _square,
  int type = 6,
}) => _graphic(
  type,
  0x70 + points.length * 8,
  id,
  (w) => w
    ..u32(0x68, points.length ~/ 2)
    ..f64s(0x70, points),
  linkages: linkages,
  component: component,
);

Uint8List _text(
  int id,
  String t, {
  bool component = false,
  int font = 5,
  bool bold = false,
}) => _graphic(
  17,
  0xAA + t.length + 4,
  id,
  (w) => w
    ..u16(0x68, font)
    ..u16(0x6E, t.length + 4)
    ..f64s(0x70, [2000 / 6, 2000 / 6, 7.5, 2, 0, 1, 2])
    ..bytesAt(0xAA, [0xFF, 0xFE, 1, 0, ...t.codeUnits]),
  component: component,
  linkages: [v8Linkage(0x80D4, Uint8List(36)..[5] = bold ? 0x80 : 0)],
);

Uint8List _cell(int id, int n) => _graphic(
  2,
  0xC0,
  id,
  (w) => w
    ..u32(0x68, n)
    ..f64s(0x90, [1, 0, 0, 1, 0, 0]),
  header: true,
  linkages: [v8StringLinkage(1, 'Sign')],
);

/// A tag of element [host], at (11, 22).
Uint8List _tag(int id, int host) => _graphic(
  37,
  0x144,
  id,
  (w) => w
    ..u16(0x9A, 1)
    ..f64s(0xA0, [10, 20])
    ..f64s(0xB8, [1, 2])
    ..f64s(0xF0, [1000 / 6, 1000 / 6])
    ..u8(0x12C, 5)
    ..u32(0x138, 3)
    ..bytesAt(0x140, 'T-1'.codeUnits),
  linkages: [
    v8Linkage(0x56D0, [0x10, 0x27, ...Uint8List(14), host, 0, 0, 0]),
  ],
);

/// A TrueType entry of the font table.
Uint8List _fontName(int number, String name) => v8Element(
  type: 95,
  level: 2,
  size: 0x2E + name.length * 2 + 2,
  body: (w) {
    w
      ..u8(0x28, number)
      ..u8(0x29, 4)
      ..u16(0x2C, name.length * 2);
    for (final (i, c) in name.codeUnits.indexed) {
      w.u16(0x2E + i * 2, c);
    }
  },
);

Uint8List _dimension(int id) => _graphic(33, 0x130 + 2 * 48 + 0x68, id, (w) {
  w
    ..f64(0x78, 1)
    ..u8(0x84, 11)
    ..u8(0x85, 1)
    ..u8(0x87, 2)
    ..f64s(0x98, [1.5, 2])
    ..f64s(0xC0, [1, 1, 0.5, 0.5, 4])
    ..f64s(0xE8, [2, 1])
    ..u8(0x10B, 1)
    ..f64s(0x110, [1, 0, 0, 1])
    ..f64s(0x130, [0, 0, 0, 5])
    ..f64s(0x160, [30, 0, 0, 5]);
  for (final at in [0x130, 0x160]) {
    w
      ..u16(at + 0x28, 0xFFFF)
      ..u16(at + 0x2A, 0xA0);
  }
});

Uint8List _arc(int id) => _graphic(
  16,
  0xA0,
  id,
  (w) => w.f64s(0x68, [0, 2, 5, 5, 0.2, 10, 10]),
  component: id == 114,
);

/// One of each kind of element, with ids from 101.
List<Uint8List> _everything() => [
  _line(101, [0, 0], [5, 5]),
  _shape(102),
  _shape(103, linkages: [v8FillLinkage(2), v8HatchLinkage(2, 0.5)]),
  _shape(104, type: 4),
  _shape(105, type: 11, points: [0, 0, 1, 3, 4, 4, 6, 1, 8, 3, 9, 9, 12, 5]),
  _graphic(
    15,
    0x90,
    106,
    (w) => w.f64s(0x68, [5, 3, 0.2, 10, 10]),
    linkages: [v8HatchLinkage(2, 0.5)],
  ),
  _arc(107),
  _text(108, 'North'),
  _cell(109, 3),
  _line(110, [0, 0], [7, 0], component: true),
  _shape(111, component: true),
  _text(112, 'In', component: true),
  _graphic(
    14,
    0x70,
    113,
    (w) => w
      ..u32(0x68, 2)
      ..i64(56, 5)
      ..i64(64, 10),
    header: true,
    linkages: [v8HatchLinkage(2, 0.5)],
  ),
  _arc(114),
  _line(
    115,
    [10 + 5 * math.cos(2.2), 10 + 5 * math.sin(2.2)],
    [10 + 5 * math.cos(0.2), 10 + 5 * math.sin(0.2)],
    component: true,
  ),
  _graphic(
    27,
    0x78,
    116,
    (w) => w
      ..u32(0x68, 1)
      ..u8(0x6C, 2)
      ..u32(0x70, 4),
    header: true,
  ),
  _shape(117, type: 21, points: [0, 0, 3, 5, 6, -5, 9, 0], component: true),
  _graphic(
    22,
    0x80,
    118,
    (w) => w
      ..u32(0x68, 1)
      ..f64s(0x70, [3, 3]),
  ),
];

double _f64(ByteData e, int at) => e.getFloat64(at, Endian.little);
int _u32(ByteData e, int at) => e.getUint32(at, Endian.little);

void _edits() {
  for (final (name, m) in [
    ('moved', _Turn(1, 0, false, 100, -30)),
    ('turned', _Turn(1, 0.7, false, 100, -30)),
    ('scaled', _Turn(2.5, 0, false, 0, 0)),
    ('mirrored', _Turn(1, 0.7, true, 3, 4)),
  ]) {
    test('everything $name', () {
      final d = readDgn(_file(_everything()));
      expect(d.diagnostics, isEmpty);
      final before = _entities(d).toList();
      for (final (i, e) in before.indexed) {
        _edit(d, i, m.of(e));
      }
      final bytes = _save(d);
      final now = _entities(readDgn(bytes));
      expect(now.map((e) => e.runtimeType), before.map((e) => e.runtimeType));
      for (final (i, e) in before.indexed) {
        if (e is! CadLine) continue;
        final a = m.map(e.start), b = m.map(e.end);
        expect((now[i] as CadLine).start, _at(a.x, a.y));
        expect((now[i] as CadLine).end, _at(b.x, b.y));
      }
      // The same elements, so nothing they hold is lost.
      final ids = _ids(bytes);
      expect(
        [for (var i = 101; i <= 118; i++) i].where((i) => !ids.contains(i)),
        // A curve through points is another curve once it is turned.
        everyElement(105),
      );
    });
  }

  test('a cell moves its origin as a whole, its range in part', () {
    final parts = [
      _cell(1, 3),
      _line(2, [0, 0], [5, 5], component: true),
      _line(3, [0, 0], [7, 7], component: true),
      // Never shown, and goes where the cell goes.
      _graphic(
        3,
        0x88,
        4,
        (w) => w.f64s(0x68, [1, 1, 2, 2]),
        component: true,
        props: 0x0080,
      ),
    ];
    final d = readDgn(_file(parts));
    final m = _Turn(1, 0, false, 10, 20);
    _edit(d, 0, m.of(_entities(d)[0]));
    _edit(d, 1, m.of(_entities(d)[1]));
    var els = _elements(_save(d));
    expect([_f64(els[0], 0xB0), _f64(els[0], 0xB8)], [10, 20]);
    expect(_f64(els[3], 0x68), 11);

    final e = readDgn(_file(parts));
    _edit(e, 0, m.of(_entities(e)[0]));
    els = _elements(_save(e));
    expect(_f64(els[0], 0xB0), 0);
    expect(_u32(els[0], 80), 15);
    expect(_f64(els[3], 0x68), 1);

    // One part gone, then all that shows.
    _entities(e).removeAt(0);
    els = _elements(_save(e));
    expect(_u32(els[0], 0x68), 2);
    _entities(e).clear();
    expect(_ids(_save(e)), isEmpty);
  });

  test('text: words, size, underline, slant, and the other end', () {
    final d = readDgn(_file([_text(1, 'North')]));
    final t = _entities(d).single as CadText;
    CadText text(
      String s, {
      double oblique = 0,
      double height = 2,
      CadTextHAlign align = CadTextHAlign.left,
    }) => CadText(
      t.props,
      text: s,
      position: t.position,
      alignPoint: t.position,
      height: height,
      oblique: oblique,
      style: t.style,
      hAlign: align,
    );
    for (final now in [
      text('South'),
      text('%%uSouth-east', oblique: 0.2),
      text('北'),
      text('A', height: 5),
    ]) {
      _edit(d, 0, now);
      final bytes = _save(d);
      expect(_ids(bytes), [1]);
      final back = _entities(readDgn(bytes)).single as CadText;
      expect(back.text, now.text);
      expect(back.height, closeTo(now.height, 1e-9));
      expect(back.oblique, closeTo(now.oblique, 1e-9));
      expect(back.style, 'font 5');
    }
    _edit(d, 0, text('North', align: CadTextHAlign.right));
    final bytes = _save(d);
    expect(_ids(bytes), [1]);
    final back = _entities(readDgn(bytes)).single as CadText;
    expect(back.position, _at(1 - 7.5, 2));
  });

  test('text: bold and back', () {
    const name = 'Arial';
    final font = v8Element(
      type: 95,
      level: 2,
      size: 0x3A,
      body: (w) => w
        ..u16(0x28, 0x405)
        ..u16(0x2C, name.length * 2)
        ..bytesAt(0x2E, [
          for (final c in name.codeUnits) ...[c, 0],
        ]),
    );
    final d = readDgn(
      _file(
        [
          _text(1, 'Plain', font: 0x405),
          _text(2, 'Heading', font: 0x405, bold: true),
        ],
        shared: [font],
      ),
    );
    CadText like(CadText t, String style) => CadText(
      t.props,
      text: 'Now',
      position: t.position,
      height: t.height,
      style: style,
    );
    final [plain, heading] = _entities(d).cast<CadText>().toList();
    expect([plain.style, heading.style], ['Arial', 'Arial Bold']);
    _edit(d, 0, like(plain, 'Arial Bold'));
    _edit(d, 1, like(heading, 'Arial'));
    _entities(d)
      ..add(like(plain, 'Arial Bold'))
      ..add(like(plain, 'Arial'));
    expect(_entities(readDgn(_save(d))).map((e) => (e as CadText).style), [
      'Arial Bold',
      'Arial',
      'Arial Bold',
      'Arial',
    ]);
  });

  test('tags move with their cell, or on their own', () {
    final d = readDgn(
      _file([
        _cell(1, 1),
        _line(2, [0, 0], [5, 5], component: true),
        _tag(3, 1),
        _tag(4, 1),
        _tag(5, 1),
      ]),
    );
    final m = _Turn(1, 0, false, 7, 8);
    _edit(d, 0, m.of(_entities(d)[0]));
    _edit(d, 1, m.of(_entities(d)[1]));
    _edit(d, 2, _Turn(1, 0, false, 1, 0).of(_entities(d)[2]));
    final t = _entities(d)[3] as CadText;
    _edit(
      d,
      3,
      CadText(
        t.props,
        text: 'Größe',
        position: t.position,
        alignPoint: t.alignPoint,
        height: 4,
        widthFactor: t.widthFactor,
        vAlign: t.vAlign,
        style: t.style,
      ),
    );
    final bytes = _save(d);
    final els = _elements(bytes);
    List<double> at(int i, int o) => [_f64(els[i], o), _f64(els[i], o + 8)];
    expect(at(2, 0xA0), [17, 28]);
    expect(at(2, 0xB8), [1, 2]);
    expect(at(3, 0xA0), [10, 20]);
    expect(at(3, 0xB8), [2, 2]);
    expect((_entities(readDgn(bytes))[3] as CadText).text, 'Größe');

    // The angle of a tag isn't known, so a turned one is only text.
    _edit(d, 1, _Turn(1, 1, false, 0, 0).of(_entities(d)[1]));
    final save = encodeDgn(d);
    expect(save.simplified, {'ATTRIB': 1});
    expect(
      (_entities(readDgn(save.bytes))[1] as CadText).rotation,
      closeTo(1, 1e-9),
    );
  });

  test('colour, weight, style and layer', () {
    final d = readDgn(_file(_everything()));
    d.linetypes['Mine'] = const CadLinetype('Mine', pattern: [1, -1]);
    const now = CadEntityProps(
      layer: 'Default',
      color: CadTrueColor(0x0000FE),
      lineweight: 200,
      linetype: CadLinetypeRef.named('Mine'),
    );
    for (final (i, e) in _entities(d).toList().indexed) {
      _edit(d, i, _with(e, now));
    }
    final save = encodeDgn(d);
    expect(save.unsaved, isEmpty);
    expect(save.simplified.keys, unorderedEquals(['COLOR', 'LTYPE']));
    for (final e in _entities(readDgn(save.bytes))) {
      expect(e.props.layer, 'Default');
      expect(e.props.color.rgb, 0x0000FF);
      if (e is! CadHatch) expect(e.props.linetype.name, isNot('Continuous'));
    }
  });

  test('back to by layer, and to a standard style', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0], [5, 5]),
      ]),
    );
    for (final style in const [
      CadLinetypeRef.byLayer,
      CadLinetypeRef.named('DGN_STYLE_3'),
      CadLinetypeRef.named('Continuous'),
    ]) {
      _edit(
        d,
        0,
        _with(_entities(d)[0], CadEntityProps(layer: 'Walls', linetype: style)),
      );
      final back = _entities(readDgn(_save(d))).single.props;
      expect(back.linetype.name, style.name);
      expect(back.color, CadColor.byLayer);
      expect(back.lineweight, CadLineweight.byLayer);
    }
  });

  test('a fill or hatching taken away', () {
    final d = readDgn(
      _file([
        _shape(1, linkages: [v8FillLinkage(2), v8HatchLinkage(2, 0.5)]),
      ]),
    );
    expect(_entities(d), hasLength(3));
    _entities(d).removeAt(0);
    expect(_entities(readDgn(_save(d))).map((e) => e.runtimeType), [
      CadHatch,
      CadPolyline,
    ]);
    _entities(d).removeAt(0);
    expect(_entities(readDgn(_save(d))).single, isA<CadPolyline>());
  });

  test('objects given another shape', () {
    final d = readDgn(_file(_everything()));
    final list = _entities(d);
    for (final (i, e) in list.toList().indexed) {
      final p = e.props;
      final now = switch (e) {
        CadPolyline(:final vertices, :final closed) => CadPolyline(
          p,
          vertices: [...vertices.skip(1), const CadPolylineVertex(-9, 9)],
          closed: closed,
        ),
        CadEllipse(:final center) => CadCircle(p, center: center, radius: 1),
        CadLine(:final start) => CadLine(
          p,
          start: start,
          end: start + const CadVec3(1, 9),
        ),
        CadSpline() => CadSpline(
          p,
          degree: e.degree,
          knots: e.knots,
          controlPoints: [
            ...e.controlPoints.take(e.controlPoints.length - 1),
            const CadVec3(50, 50),
          ],
        ),
        _ => null,
      };
      if (now != null) _edit(d, i, now);
    }
    final save = encodeDgn(d);
    expect(save.unsaved, isEmpty);
    final now = _entities(readDgn(save.bytes));
    expect(
      now.whereType<CadSpline>().map((s) => s.controlPoints.last),
      everyElement(_at(50, 50)),
    );
    expect(now.whereType<CadLine>().first.end, _at(1, 9));
    expect(
      now.whereType<CadEllipse>().map((e) => e.majorAxis.length),
      everyElement(closeTo(1, 1e-9)),
    );
    expect(_ids(save.bytes), containsAll([101, 102, 104, 107, 116, 117]));
  });

  test('hatching stays put while its outline changes', () {
    final d = readDgn(
      _file([
        _shape(1, linkages: [v8HatchLinkage(2, 0)]),
      ]),
    );
    const loop = [
      CadPolylineVertex(1, 1),
      CadPolylineVertex(9, 1),
      CadPolylineVertex(9, 9),
    ];
    final h = _entities(d)[0] as CadHatch, o = _entities(d)[1];
    _edit(
      d,
      0,
      CadHatch(
        h.props,
        solid: false,
        loops: const [
          [...loop, CadPolylineVertex(1, 1)],
        ],
        patternLines: h.patternLines,
      ),
    );
    _edit(d, 1, CadPolyline(o.props, vertices: loop, closed: true));
    final bytes = _save(d);
    expect(_ids(bytes), [1]);
    final now = _entities(readDgn(bytes)).first as CadHatch;
    expect(now.patternLines.single.base.y % 2, closeTo(0, 1e-9));
  });

  test('a dimension measures again', () {
    final d = readDgn(_file([_dimension(1)]));
    final e = _entities(d).single as CadDimension;
    _edit(
      d,
      0,
      e.copyWith(points: const [CadVec3(0, 0), CadVec3(42, 0), CadVec3(42, 9)]),
    );
    var bytes = _save(d);
    expect(_ids(bytes), [1]);
    final back = _entities(readDgn(bytes)).single as CadDimension;
    expect(back.points[1], _at(42, 0));
    expect(back.points[2].y, closeTo(9, 1e-9));
    for (final m in [
      _Turn(1, 0, false, 5, 5),
      _Turn(2, 1, false, 5, 5),
      _Turn(1, 0, true, 5, 5),
    ]) {
      _edit(d, 0, m.of(e));
      bytes = _save(d);
      expect(_ids(bytes), [1]);
      final q = m.map(e.points[1]);
      final now = _entities(readDgn(bytes)).single as CadDimension;
      expect(now.points[1], _at(q.x, q.y));
    }
    // Told to measure along something else.
    _edit(
      d,
      0,
      e.copyWith(
        points: const [CadVec3(0, 0), CadVec3(30, 0), CadVec3(-4, 9)],
        angle: math.pi / 2,
      ),
    );
    expect(encodeDgn(d).unsaved, isEmpty);
  });

  test('objects in 3D', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0, 1], [5, 5, 2]),
        _graphic(
          15,
          0xB0,
          2,
          (w) => w.f64s(0x68, [5, 3, 1, 0, 0, 0, 1, 2, 3]),
          is3d: true,
        ),
        _graphic(
          17,
          0xD0,
          3,
          (w) => w
            ..u16(0x68, 5)
            ..u16(0x6E, 6)
            ..f64s(0x70, [2000 / 6, 2000 / 6, 2, 2, 1, 0, 0, 0, 1, 2, 3])
            ..bytesAt(0xCA, [0xFF, 0xFE, 1, 0, 65, 66]),
          is3d: true,
        ),
        _graphic(
          2,
          0x100,
          4,
          (w) => w
            ..u32(0x68, 1)
            ..f64s(0xA0, [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]),
          is3d: true,
          header: true,
        ),
        _graphic(
          6,
          0x70 + 96,
          5,
          (w) => w
            ..u32(0x68, 4)
            ..f64s(0x70, [0, 0, 1, 4, 0, 1, 4, 4, 1, 0, 0, 1]),
          is3d: true,
          component: true,
        ),
      ]),
    );
    final list = _entities(d);
    expect(list, hasLength(4));
    final m = _Turn(2, 0.5, false, 3, 4);
    for (final (i, e) in list.toList().indexed) {
      _edit(d, i, m.of(e));
    }
    final bytes = _save(d);
    expect(_ids(bytes), [1, 2, 3, 4, 5]);
    final now = _entities(readDgn(bytes));
    expect((now[0] as CadLine).end.z, closeTo(2, 1e-9));
    expect((now[2] as CadText).rotation, closeTo(0.5, 1e-9));
    _edit(
      d,
      3,
      CadPolyline(
        list[3].props,
        is3d: true,
        vertices: const [
          CadPolylineVertex(0, 0, z: 5),
          CadPolylineVertex(1, 0, z: 6),
        ],
      ),
    );
    final line = _entities(readDgn(_save(d))).last as CadPolyline;
    expect(line.vertices.last.z, 6);
    expect(line.closed, isFalse);
  });

  test('copies keep what their elements hold', () {
    final d = readDgn(_file([..._everything(), _tag(120, 1)]));
    final list = _entities(d);
    final m = _Turn(1, 0, false, 50, 50);
    for (final e in list.toList()) {
      final copy = m.of(e);
      recordReplacement(e, copy);
      list.add(copy);
    }
    final bytes = _save(d);
    final now = _entities(readDgn(bytes));
    expect(now.map((e) => e.runtimeType), list.map((e) => e.runtimeType));
    final ids = _ids(bytes);
    expect(ids.toSet(), hasLength(ids.length));
    // A part of a cell is copied by itself, without the cell.
    expect(ids, hasLength((_everything().length + 1) * 2 - 1));
  });

  test('what has no form in a DGN file stays as it was', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0], [5, 5]),
      ]),
    );
    _edit(
      d,
      0,
      CadMLine(_p, vertices: const [], style: const CadMLineStyle('X')),
    );
    final save = encodeDgn(d);
    expect(save.unsaved, {'MLINE': 1});
    expect(_entities(readDgn(save.bytes)).single, isA<CadLine>());
  });

  test('part of a cell in another form', () {
    final d = readDgn(
      _file([
        _cell(1, 2),
        _line(2, [0, 0], [5, 5], component: true),
        _line(3, [0, 0], [7, 7], component: true),
      ]),
    );
    _edit(d, 0, CadCircle(_p, center: CadVec3.zero, radius: 20));
    final els = _elements(_save(d));
    expect(els.map((e) => e.getUint8(0)), [2, 15, 3]);
    expect(_u32(els[0], 0x68), 2);
    expect(_u32(els[0], 80), 40);
    expect(els[1].getUint8(3) & 0x40, isNot(0));
  });

  test('a line in 3D raised at one end; a multiline moved', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0, 1], [5, 5, 2]),
        _graphic(
          36,
          0x80 + 2 * 40,
          2,
          (w) => w
            ..u16(0x7C, 2)
            ..f64s(0x80, [0, 0, 0])
            ..f64s(0x80 + 40, [5, 5, 0]),
          is3d: true,
        ),
      ]),
    );
    final list = _entities(d);
    _edit(
      d,
      0,
      CadLine(
        list[0].props,
        start: const CadVec3(0, 0, 1),
        end: const CadVec3(5, 5, 9),
      ),
    );
    _edit(d, 1, _Turn(1, 0, false, 3, 4).of(list[1]));
    final bytes = _save(d);
    expect(_ids(bytes), [1, 2]);
    final now = _entities(readDgn(bytes));
    expect((now[0] as CadLine).end.z, 9);
    expect((now[1] as CadPolyline).vertices.last.x, 8);
  });

  test('a file that names no style for the words in it', () {
    final d = readDgn(_file([_text(1, 'a'), _text(2, 'b')]));
    _entities(d).add(
      CadText(
        _p,
        text: 'c',
        position: CadVec3.zero,
        height: 1,
        style: 'Unheard of',
      ),
    );
    final now = _entities(readDgn(_save(d))).last as CadText;
    expect(now.style, 'font 5');
  });

  test('sheets added or set up differently are reported', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0], [5, 5]),
      ]),
    );
    d.layouts.add(const CadLayout('New', block: '*Paper_Space'));
    expect(encodeDgn(d).unsaved, {'LAYOUT': 1});
  });

  test('an object put before others is reported', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0], [1, 1]),
        _line(2, [0, 0], [2, 2]),
      ]),
    );
    final list = _entities(d);
    list.insert(0, list.removeLast());
    expect(encodeDgn(d).unsaved, {'DRAWORDER': 1});
  });

  test('a stream that cannot be followed is not written over', () {
    final d = readDgn(
      _file(
        const [],
        extra: {
          r'Dgn-Md/#000000/Dgn^G/$1': v8Stream([
            _line(1, [0, 0], [5, 5]),
            Uint8List(10),
          ]),
        },
      ),
    );
    _entities(d).clear();
    expect(
      () => encodeDgn(d),
      throwsA(
        isA<DgnSaveException>().having(
          (e) => e.message,
          'message',
          contains('damaged stream'),
        ),
      ),
    );
  });
}

void _layers() {
  test('renamed, recoloured and switched off', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0], [5, 5]),
      ]),
    );
    final old = d.layers.values.toList();
    d.layers.clear();
    for (final l in old) {
      final now = l.name != 'Walls'
          ? l
          : CadLayer(
              'Partitions',
              color: const CadTrueColor(0x00FF00),
              lineweight: dgnLineweight(4),
              on: false,
            );
      d.layers[now.name] = now;
    }
    _edit(
      d,
      0,
      _with(_entities(d)[0], const CadEntityProps(layer: 'Partitions')),
    );
    final now = readDgn(_save(d));
    final l = now.layers['Partitions']!;
    expect(l.color.rgb, 0x00FF00);
    expect(l.lineweight, dgnLineweight(4));
    expect(l.visible, isFalse);
    expect(_entities(now).single.props.layer, 'Partitions');
    // And on again.
    now.layers['Partitions'] = CadLayer(
      'Partitions',
      color: l.color,
      lineweight: l.lineweight,
      linetype: l.linetype,
    );
    expect(readDgn(_save(now)).layers['Partitions']!.visible, isTrue);
  });

  test('new ones follow the ones there are', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0], [5, 5]),
      ]),
    );
    d.layers['Roof'] = const CadLayer(
      'Roof',
      color: CadTrueColor(0x0000FF),
      lineweight: 0,
      on: false,
    );
    for (final name in ['Roof', 'Größe', 'Roof']) {
      _entities(d)
          .add(CadPoint(CadEntityProps(layer: name), position: CadVec3.zero));
    }
    final now = readDgn(_save(d));
    expect(_entities(now).map((e) => e.props.layer), [
      'Walls',
      'Roof',
      'Größe',
      'Roof',
    ]);
    expect(now.layers['Roof']!.color.rgb, 0x0000FF);
    expect(now.layers['Roof']!.visible, isFalse);
  });

  test('without a table there is nowhere to put them', () {
    final d = readDgn(
      _file([
        _line(1, [0, 0], [5, 5]),
      ], levels: const []),
    );
    final name = _entities(d).single.props.layer;
    d.layers[name] = CadLayer(name, on: false);
    _entities(
      d,
    ).add(CadPoint(const CadEntityProps(layer: 'New'), position: CadVec3.zero));
    final save = encodeDgn(d);
    expect(save.unsaved, {'LAYER': 1});
    expect(save.simplified, {'LAYER': 1});
    // Entries without a table's header can still be changed.
    final e = readDgn(
      _file(
        [
          _line(1, [0, 0], [5, 5]),
        ],
        levels: [_level(64, 'Walls')],
      ),
    );
    e.layers['Walls'] = const CadLayer('Walls', on: false);
    expect(readDgn(encodeDgn(e).bytes).layers['Walls']!.visible, isFalse);
  });
}

void _sharedCells() {
  final definition = [
    v8Element(
      type: 34,
      id: 200,
      size: 0x100,
      header: true,
      body: (w) => w
        ..u32(0x68, 2)
        ..f64s(0x70, [0, 0, 0, 4, 4, 0])
        ..f64s(0xA0, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
      linkages: [v8StringLinkage(1, 'Lamp')],
    ),
    _line(201, [0, 0], [4, 4], component: true),
    _line(202, [0, 4], [4, 0], component: true),
  ];
  final instance = _graphic(
    35,
    0x100,
    1,
    (w) => w
      ..f64s(0x70, [0, 0, 0, 4, 4, 0])
      ..f64s(0xA0, [1, 0, 0, 0, 1, 0, 0, 0, 1, 10, 20, 0]),
    linkages: [v8StringLinkage(1, 'Lamp')],
  );
  late CadDrawing d;
  late CadInsert e;
  setUp(() {
    d = readDgn(_file([instance], shared: definition));
    e = _entities(d).single as CadInsert;
  });

  test('are placed, turned and stretched', () {
    for (final now in [
      _Turn(2, 0.5, false, 1, 1).of(e) as CadInsert,
      _Turn(1, 0.5, true, 1, 1).of(e) as CadInsert,
      CadInsert(
        e.props,
        block: e.block,
        position: const CadVec3(5, 6),
        scale: const CadVec3(3, 1, 1),
        rotation: 0.4,
      ),
    ]) {
      _edit(d, 0, now);
      final bytes = _save(d);
      expect(_ids(bytes), [1]);
      final back = _entities(readDgn(bytes)).single as CadInsert;
      expect(back.position, _at(now.position.x, now.position.y));
      expect(back.scale.x, closeTo(now.scale.x, 1e-9));
      expect(back.scale.y, closeTo(now.scale.y, 1e-9));
    }
  });

  test('new ones, and another block in place of one', () {
    _entities(d).add(
      CadInsert(
        _p,
        block: e.block,
        position: const CadVec3(50, 60),
        columns: 2,
        columnSpacing: 10,
      ),
    );
    final now = _entities(readDgn(_save(d))).cast<CadInsert>();
    expect(now.map((i) => i.block).toSet(), {e.block});
    expect(now.last.position, _at(60, 60));
    d.blocks['Other'] = CadBlock(
      'Other',
      entities: [CadPoint(_p, position: CadVec3.zero)],
    );
    _edit(d, 0, CadInsert(_p, block: 'Other', position: const CadVec3(1, 1)));
    expect(_entities(readDgn(_save(d))).first, isA<CadPoint>());
  });

  test('change in every place they are', () {
    _entities(d, e.block)
      ..removeAt(0)
      ..add(CadLine(_p, start: CadVec3.zero, end: const CadVec3(9, 0)))
      ..add(CadLine(_p, start: CadVec3.zero, end: const CadVec3(8, 0)));
    _edit(d, 0, _Turn(1, 0, false, 1, 0).of(_entities(d, e.block)[0]), e.block);
    final bytes = _save(d);
    final now = _entities(readDgn(bytes), e.block).cast<CadLine>();
    expect(now.map((l) => l.end), [_at(5, 0), _at(9, 0), _at(8, 0)]);
    final file = CfbFile.open(bytes);
    final def = _split(file.read(file.entry(r'Dgn^Nm/$1')!))
        .firstWhere((e) => e.getUint8(0) == 34);
    expect(_u32(def, 0x68), 3);
    expect(_f64(def, 0x88), 9);
  });

  test('take on a style of the file by its name', () {
    final d = readDgn(_file([_text(1, 'a')], levels: [_fontName(9, 'Swiss')]));
    final t = _entities(d).single as CadText;
    _edit(
      d,
      0,
      CadText(
        t.props,
        text: t.text,
        position: t.position,
        height: t.height,
        style: 'Swiss',
      ),
    );
    // The level has no table to be in, which is as it was.
    final back = _entities(readDgn(encodeDgn(d).bytes)).single as CadText;
    expect(back.style, 'Swiss');
  });

  test('one that is gone from the drawing is reported', () {
    d.blocks.remove(e.block);
    expect(encodeDgn(d).unsaved, {'BLOCK': 1});
  });
}

/// The file [d] is saved as, which has to hold everything.
Uint8List _save(CadDrawing d) {
  final save = encodeDgn(d);
  expect(save.unsaved, isEmpty);
  expect(save.simplified, isEmpty);
  return save.bytes;
}

/// The elements in the graphics stream of a saved file.
List<ByteData> _elements(Uint8List file) {
  final cfb = CfbFile.open(file);
  return _split(cfb.read(cfb.entry(r'Dgn-Md/#000000/Dgn^G/$1')!));
}

List<ByteData> _split(Uint8List stream) {
  if (stream.length == 16) return const [];
  final data = Uint8List.fromList(
    const ZLibDecoder().decodeBytes(Uint8List.sublistView(stream, 16)),
  );
  final d = ByteData.sublistView(data);
  final out = <ByteData>[];
  for (var p = 0; p < data.length;) {
    expect(_u32(d, p), 0);
    final size = _u32(d, p + 8) * 2;
    out.add(ByteData.sublistView(data, p + 4, p + 4 + size));
    p += 4 + size;
  }
  expect(_u32(ByteData.sublistView(stream), 0), out.length);
  return out;
}

List<int> _ids(Uint8List file) => [
  for (final e in _elements(file)) _u32(e, 16),
];

/// Scales by [s], mirrors in the x axis, turns by [angle], then moves.
class _Turn {
  _Turn(this.s, this.angle, this.mirror, this.x, this.y);
  final double s, angle, x, y;
  final bool mirror;

  CadVec3 vector(CadVec3 v) {
    final c = math.cos(angle) * s, n = math.sin(angle) * s;
    final y = mirror ? -v.y : v.y;
    return CadVec3(c * v.x - n * y, n * v.x + c * y, v.z);
  }

  CadVec3 map(CadVec3 v) => vector(v) + CadVec3(x, y);

  double turned(double a) => (mirror ? -a : a) + angle;

  CadPolylineVertex vertex(CadPolylineVertex v) {
    final q = map(CadVec3(v.x, v.y, v.z));
    return CadPolylineVertex(
      q.x,
      q.y,
      z: q.z,
      bulge: mirror ? -v.bulge : v.bulge,
    );
  }

  CadEntity of(CadEntity e) => switch (e) {
    CadPoint() => CadPoint(e.props, position: map(e.position)),
    CadLine() => CadLine(e.props, start: map(e.start), end: map(e.end)),
    CadPolyline() => CadPolyline(
      e.props,
      vertices: e.vertices.map(vertex).toList(),
      closed: e.closed,
      is3d: e.is3d,
      elevation: e.elevation,
    ),
    CadEllipse() => CadEllipse(
      e.props,
      center: map(e.center),
      majorAxis: vector(e.majorAxis),
      ratio: e.ratio,
      startParam: mirror ? -e.endParam : e.startParam,
      endParam: mirror ? -e.startParam : e.endParam,
      normal: e.normal,
    ),
    // Letters stay readable: only their place is mirrored.
    CadText() => CadText(
      e.props,
      text: e.text,
      position: map(e.position),
      alignPoint: e.alignPoint == null ? null : map(e.alignPoint!),
      height: e.height * s,
      rotation: turned(e.rotation),
      widthFactor: e.widthFactor,
      hAlign: e.hAlign,
      vAlign: e.vAlign,
      style: e.style,
    ),
    CadSpline() => CadSpline(
      e.props,
      degree: e.degree,
      knots: e.knots,
      controlPoints: e.controlPoints.map(map).toList(),
      weights: e.weights,
    ),
    CadHatch() => CadHatch(
      e.props,
      loops: [for (final l in e.loops) l.map(vertex).toList()],
      solid: e.solid,
      pattern: e.pattern,
      patternLines: [
        for (final l in e.patternLines)
          CadHatchLine(
            angle: turned(l.angle),
            base: map(l.base),
            offset: vector(l.offset),
            dashes: l.dashes,
          ),
      ],
    ),
    CadInsert() => CadInsert(
      e.props,
      block: e.block,
      position: map(e.position),
      scale: CadVec3(
        e.scale.x * s,
        e.scale.y * (mirror ? -s : s),
        e.scale.z * s,
      ),
      rotation: turned(e.rotation),
    ),
    CadDimension() => e.copyWith(
      points: e.points.map(map).toList(),
      angle: turned(e.angle),
      textPosition: e.textPosition == null ? null : map(e.textPosition!),
    ),
    _ => throw ArgumentError('$e'),
  };
}

CadEntity _with(CadEntity e, CadEntityProps p) => switch (e) {
  CadPoint() => CadPoint(p, position: e.position),
  CadLine() => CadLine(p, start: e.start, end: e.end),
  CadPolyline() => CadPolyline(
    p,
    vertices: e.vertices,
    closed: e.closed,
    is3d: e.is3d,
    elevation: e.elevation,
  ),
  CadEllipse() => CadEllipse(
    p,
    center: e.center,
    majorAxis: e.majorAxis,
    ratio: e.ratio,
    startParam: e.startParam,
    endParam: e.endParam,
    normal: e.normal,
  ),
  CadText() => CadText(
    p,
    text: e.text,
    position: e.position,
    height: e.height,
    rotation: e.rotation,
    widthFactor: e.widthFactor,
    style: e.style,
  ),
  CadSpline() => CadSpline(
    p,
    degree: e.degree,
    knots: e.knots,
    controlPoints: e.controlPoints,
  ),
  CadHatch() => CadHatch(
    p,
    loops: e.loops,
    solid: e.solid,
    patternLines: e.patternLines,
  ),
  _ => throw ArgumentError('$e'),
};
