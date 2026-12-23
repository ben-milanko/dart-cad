part of 'v8.dart';

// Saves an edited V8 drawing by changing a copy of the file it came from.
//
// The format has no specification, so the file is never written from the
// model alone. The original is read again, each object that was edited is
// traced to its element, and only that element's bytes change: what we
// don't know about it, and everything else in the file, stays. A changed
// element is converted again and has to draw as the edited object does; if
// it doesn't, a new element takes its place.
//
// What the 23 samples showed beyond the notes in v8.dart:
//
// - The u32 at the start of inflated data stands before every element, not
//   only the first, and is 0. An element is 2 * its size in words, from its
//   type on.
// - The first u32 of a stream's header counts all its elements, components
//   included. Where the fourth isn't 0 it is the same count.
// - `Dgn~H` is a 20-byte header and zlib data, with the highest element id
//   used so far at 0x128 and the time of the last save at 0x130, in
//   milliseconds since 1970 like the times in elements.
// - The element in `Dgn~Mh` has the model's range at 0x90 (low x, y, z then
//   high x, y, z).
// - A stored range is the exact one rounded outwards to whole UORs.
// - A level table is a type 96 element with the number of its entries at
//   0x20 and at 0x28 the id of the attachment whose levels it holds, or 0
//   for the drawing's own.

/// What the V8 reader keeps in [CadDrawing.formatData] for saving.
class DgnV8Data {
  DgnV8Data(this.bytes, this.references, this.lists, this.layers, this.layouts);

  /// The file, and the ones it references, as they were read.
  final Uint8List bytes;
  final Map<String, Uint8List> references;

  /// The entities read into each block that can be saved.
  final Map<String, List<CadEntity>> lists;
  final Map<String, CadLayer> layers;
  final List<CadLayout> layouts;
}

/// A saved DGN file, with what it doesn't show as the drawing does.
class DgnSave {
  DgnSave(this.bytes, {this.unsaved = const {}, this.simplified = const {}});

  final Uint8List bytes;

  /// Changes the file doesn't have, counted by the kind of object.
  final Map<String, int> unsaved;

  /// Objects saved in a plainer form (a multi-line text as lines of text),
  /// counted likewise.
  final Map<String, int> simplified;
}

/// Thrown when a drawing can't be saved as DGN at all.
class DgnSaveException implements Exception {
  DgnSaveException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// See `encodeDgn`.
DgnSave saveDgnV8(CadDrawing drawing, {DateTime? modified}) {
  final data = drawing.formatData;
  if (data is! DgnV8Data) {
    throw DgnSaveException('only a drawing opened from a DGN V8 file can be');
  }
  return _V8Writer(drawing, data, modified).save();
}

/// An element being edited: its bytes, without the u32 before it.
class _Node {
  _Node(this.bytes, this.stream);

  factory _Node.of(_El e, Map<_El, _Node> all) {
    final size = math.min(e.u32(4) * 2, e.b.length - e.p);
    final n = _Node(
      Uint8List.sublistView(e.b, e.p, e.p + size),
      e.stream ?? '',
    );
    all[e] = n;
    for (final c in e.children) {
      n.add(_Node.of(c, all));
    }
    return n;
  }

  Uint8List bytes;
  final String stream;
  final children = <_Node>[];
  _Node? parent;
  bool removed = false;

  /// Whether entities came from it, or from anything in it.
  bool drawn = false;

  /// How it was moved, once its entities were compared; null in [moved]
  /// when it changed in another way.
  bool compared = false;
  _Move? moved;

  void add(_Node child, [int? at]) {
    child.parent = this;
    children.insert(at ?? children.length, child);
  }

  _Node copy() => _in(stream);

  /// A copy for another stream.
  _Node _in(String stream) {
    final n = _Node(bytes, stream);
    for (final c in children) {
      n.add(c._in(stream));
    }
    return n;
  }

  /// Takes on what was done to a [copy].
  void become(_Node edited) {
    bytes = edited.bytes;
    children.clear();
    edited.children.toList().forEach(add);
  }

  _El get el {
    final e = _El(bytes, ByteData.sublistView(bytes), 0, bytes.length);
    for (final c in children) {
      e.children.add(c.el);
    }
    return e;
  }

  int get type => bytes[0];

  /// How many elements are left inside it, at any depth.
  int get size => children.fold(0, (n, c) => c.removed ? n : n + 1 + c.size);

  Iterable<_Node> get all sync* {
    yield this;
    for (final c in children) {
      yield* c.all;
    }
  }

  /// Changes a copy of the bytes, which can be the file's own.
  void edit(void Function(_Bytes b) change) {
    final b = _Bytes(Uint8List.fromList(bytes));
    change(b);
    bytes = b.b;
  }
}

/// Writes little-endian fields.
class _Bytes {
  _Bytes(this.b) : d = ByteData.sublistView(b);
  final Uint8List b;
  final ByteData d;

  void u16(int at, int v) => d.setUint16(at, v, Endian.little);
  void u32(int at, int v) => d.setUint32(at, v, Endian.little);
  void i32(int at, int v) => d.setInt32(at, v, Endian.little);
  void f64(int at, double v) => d.setFloat64(at, v, Endian.little);

  /// Two halves, as the web has no 64-bit integers.
  void i64(int at, num v) {
    final high = (v / 0x100000000).floor();
    u32(at, (v - high * 0x100000000).toInt());
    i32(at + 4, high);
  }

  void point(int at, CadVec3 v, bool is3d) {
    f64(at, v.x);
    f64(at + 8, v.y);
    if (is3d) f64(at + 16, v.z);
  }
}

/// A move in the plane that keeps shapes: turned, scaled evenly, mirrored.
class _Move {
  const _Move(this.a, this.b, this.c, this.d, this.x, this.y);
  static const none = _Move(1, 0, 0, 1, 0, 0);

  /// x' = a x + b y + [x], y' = c x + d y + [y].
  final double a, b, c, d, x, y;

  bool get mirrors => a * d - b * c < 0;
  double get scale => math.sqrt((a * d - b * c).abs());
  double get angle => math.atan2(c, a);
  bool get isShift => a == 1 && b == 0 && c == 0 && d == 1;

  CadVec3 map(CadVec3 v) =>
      CadVec3(a * v.x + b * v.y + x, c * v.x + d * v.y + y, v.z);
  CadVec3 turn(CadVec3 v) => CadVec3(a * v.x + b * v.y, c * v.x + d * v.y, v.z);

  /// The same move in units [s] times smaller.
  _Move inUnits(double s) => _Move(a, b, c, d, x * s, y * s);

  bool same(_Move o) {
    bool near(double p, double q, double t) => (p - q).abs() <= t;
    final reach = 1e-7 * (1 + x.abs() + y.abs());
    return near(a, o.a, 1e-9) &&
        near(b, o.b, 1e-9) &&
        near(c, o.c, 1e-9) &&
        near(d, o.d, 1e-9) &&
        near(x, o.x, reach) &&
        near(y, o.y, reach);
  }

  /// The moves that could take [from] to [to], the simplest first.
  static Iterable<_Move> between(List<CadVec3> from, List<CadVec3> to) sync* {
    if (from.isEmpty || from.length != to.length) return;
    var size = 0.0;
    for (final v in [...from, ...to]) {
      size = math.max(size, math.max(v.x.abs(), v.y.abs()));
    }
    final near = 1e-9 * (1 + size);
    bool fits(_Move m) {
      for (var i = 0; i < from.length; i++) {
        final d = m.map(from[i]) - to[i];
        if (!(d.x.abs() <= near && d.y.abs() <= near && d.z.abs() <= near)) {
          return false;
        }
      }
      return true;
    }

    final p = from.first, q = to.first;
    final shift = _Move(1, 0, 0, 1, q.x - p.x, q.y - p.y);
    if (fits(shift)) yield shift;
    var far = p, farTo = q;
    for (var i = 1; i < from.length; i++) {
      if ((from[i] - p).length > (far - p).length) {
        far = from[i];
        farTo = to[i];
      }
    }
    final v = far - p, w = farTo - q;
    final l = v.x * v.x + v.y * v.y;
    if (l == 0) return;
    final re = (w.x * v.x + w.y * v.y) / l, im = (w.y * v.x - w.x * v.y) / l;
    final re2 = (w.x * v.x - w.y * v.y) / l, im2 = (w.y * v.x + w.x * v.y) / l;
    for (final (a, b, c, d) in [(re, -im, im, re), (re2, im2, im2, -re2)]) {
      final m = _Move(
        a,
        b,
        c,
        d,
        q.x - a * p.x - b * p.y,
        q.y - c * p.x - d * p.y,
      );
      if (m.scale > 0 && fits(m)) yield m;
    }
  }
}

/// A model's elements, or those of a shared cell definition.
class _Space {
  _Space(
    this.block,
    this.roots, {
    required this.stream,
    this.scale = 1,
    this.lineScale = 1,
    this.folder,
    this.cell,
  }) {
    final graphic = roots.where((n) => n.type < 60).toList();
    is3d = graphic.where((n) => n.el.is3d).length * 2 > graphic.length;
    priority = is3d
        ? 0
        : graphic
              .expand((n) => n.all)
              .fold(0, (top, n) => math.max(top, n.el.priority));
  }

  final String block;
  final List<_Node> roots;

  /// Where new elements go.
  final String stream;

  /// UORs per unit of its entities.
  final double scale, lineScale;

  /// The model's storage; null for a cell definition, whose element is
  /// [cell].
  final String? folder;
  final _Node? cell;
  late final bool is3d;

  /// The highest display priority in it, for new elements to be on top.
  late final int priority;

  /// What was added or changed, in whole UORs.
  _Range? grown;
}

/// A box in UORs.
class _Range {
  _Range(this.low, this.high);

  _Range.of(Iterable<CadVec3> points)
    : low = points.reduce(
        (a, b) =>
            CadVec3(math.min(a.x, b.x), math.min(a.y, b.y), math.min(a.z, b.z)),
      ),
      high = points.reduce(
        (a, b) =>
            CadVec3(math.max(a.x, b.x), math.max(a.y, b.y), math.max(a.z, b.z)),
      );

  /// As stored in [e]; null where it is unset or can't be one.
  static _Range? read(_El e, [int at = 56]) {
    if (!e.has(at, 48)) return null;
    final v = [for (var i = 0; i < 6; i++) e.i64(at + i * 8).toDouble()];
    if (v.any((x) => x.abs() > 1e15) || v.skip(3).any((x) => x < 0)) {
      return null;
    }
    return _Range(
      CadVec3(v[0], v[1], v[2]),
      CadVec3(v[0] + v[3], v[1] + v[4], v[2] + v[5]),
    );
  }

  final CadVec3 low, high;

  List<CadVec3> get corners => [
    low,
    CadVec3(high.x, low.y, low.z),
    CadVec3(low.x, high.y, high.z),
    high,
  ];

  _Range operator +(_Range? o) =>
      o == null ? this : _Range.of([low, high, o.low, o.high]);

  void write(_Bytes b) {
    // Something a rounding error past a whole UOR is on it.
    double down(double v) => (v + 1e-6).floorToDouble();
    double up(double v) => (v - 1e-6).ceilToDouble();
    final l = [down(low.x), down(low.y), down(low.z)];
    final h = [up(high.x), up(high.y), up(high.z)];
    for (var i = 0; i < 3; i++) {
      b
        ..i64(56 + i * 8, l[i])
        ..i64(80 + i * 8, math.max(0, h[i] - l[i]));
    }
  }
}

class _V8Writer {
  _V8Writer(this.drawing, this.data, this.modified)
    : reader = DgnV8Reader(data.bytes, references: data.references)
        .._origin = Map.identity();

  final CadDrawing drawing;
  final DgnV8Data data;
  final DateTime? modified;

  /// Reads the original again, and converts changed elements to check them.
  final DgnV8Reader reader;

  final nodes = Map<_El, _Node>.identity();
  late final List<_Node> tables;
  final dirty = <String>{};
  final streams = <String, Uint8List>{};
  final unsaved = <String, int>{}, simplified = <String, int>{};
  late int nextId;

  /// The drawing's own level table: its header, then entries by level id.
  _Node? levelTable;
  final levels = <int, _Node>{};

  /// The first entry in the file for each level, which says whether it
  /// shows (see [DgnV8Reader._levelShown]).
  final shown = <int, _Node>{};
  final levelIds = <String, int>{};

  /// What top-level elements did, for the tags that belong to them.
  final moves = <int, _Move>{};

  void _count(Map<String, int> into, String what) =>
      into[what] = (into[what] ?? 0) + 1;

  static String _kind(CadEntity e) => switch (e) {
    CadPoint() => 'POINT',
    CadLine() => 'LINE',
    CadPolyline() => 'POLYLINE',
    CadCircle() => 'CIRCLE',
    CadArc() => 'ARC',
    CadEllipse() => 'ELLIPSE',
    CadSpline() => 'SPLINE',
    CadText() => 'TEXT',
    CadMText() => 'MTEXT',
    CadHatch() => 'HATCH',
    CadInsert() => 'INSERT',
    CadDimension() => 'DIMENSION',
    CadLeader() => 'LEADER',
    CadSolid() => 'SOLID',
    CadFace() => '3DFACE',
    CadViewport() => 'VIEWPORT',
    CadImage() => 'IMAGE',
    CadWipeout() => 'WIPEOUT',
    CadRay() => 'XLINE',
    CadMLine() => 'MLINE',
    CadTolerance() => 'TOLERANCE',
  };

  DgnSave save() {
    final fresh = reader.read();
    tables = [for (final e in reader._tables) _Node.of(e, nodes)];
    final models = [
      for (final m in reader._models)
        _Space(
          m.blockName,
          [for (final e in m.graphics) _Node.of(e, nodes)],
          stream: _lastStream('${m.folder}/Dgn^G'),
          scale: m.uorPerMaster,
          lineScale: m.masterPerMm >= 0.1 ? m.masterPerMm : 1,
          folder: m.folder,
        ),
    ];
    final cells = [
      for (final def in reader._sharedDefs.entries)
        () {
          final n = nodes[def.value]!;
          return _Space(
            reader._sharedBlockName(def.key),
            n.children,
            stream: n.stream,
            cell: n,
          );
        }(),
    ];
    final control = [
      for (final m in reader._models)
        for (final e in m.control) _Node.of(e, nodes),
    ];
    nextId = _highestId(
      [tables, control, for (final s in models) s.roots].expand((n) => n),
    );

    _readLevelTable();
    _syncLevels();
    for (final s in [...cells, ...models]) {
      _space(s, fresh);
    }
    // A sheet is a model of its own, whose settings are only partly known.
    final added = Set<CadLayout>.identity()..addAll(drawing.layouts);
    final gone = data.layouts.where((l) => !added.remove(l)).length;
    final changed = math.max(added.length, gone);
    if (changed > 0) unsaved['LAYOUT'] = changed;
    if (dirty.isEmpty) {
      return DgnSave(data.bytes, unsaved: unsaved, simplified: simplified);
    }

    _write(tables);
    for (final s in models) {
      _write(s.roots, s.stream);
      _growModel(s);
    }
    _writeFileHeader();
    final bytes = rewriteCfb(reader._cfb, streams);
    _check(bytes, [...cells, ...models]);
    return DgnSave(bytes, unsaved: unsaved, simplified: simplified);
  }

  // --- streams ---

  String _lastStream(String folder) =>
      reader._numbered(folder).lastOrNull?.path ?? '$folder/\$1';

  /// Writes the changed streams that hold [roots], and [also].
  void _write(List<_Node> roots, [String? also]) {
    final contents = <String, List<_Node>>{};
    void visit(_Node n) {
      if (n.removed) return;
      if (dirty.contains(n.stream)) (contents[n.stream] ??= []).add(n);
      n.children.forEach(visit);
    }

    roots.forEach(visit);
    for (final n in roots.expand((n) => n.all)) {
      if (dirty.contains(n.stream)) contents[n.stream] ??= [];
    }
    if (also != null && dirty.contains(also)) contents[also] ??= [];
    contents.forEach((path, elements) {
      streams[path] = _stream(path, elements);
    });
  }

  Uint8List _stream(String path, List<_Node> elements) {
    final entry = reader._cfb.entry(path);
    final header = Uint8List(16);
    var old = 0;
    if (entry == null) {
      // 3 marks the last stream of a model, 2 the ones before it.
      ByteData.sublistView(header).setUint32(4, 3, Endian.little);
    } else {
      final raw = reader._cfb.read(entry);
      if (raw.length < 16) throw DgnSaveException('unknown stream: $path');
      header.setRange(0, 16, raw);
      if (raw.length > 18) {
        if (raw[16] != 0x78) throw DgnSaveException('unknown stream: $path');
        final els = <_El>[];
        final inflated = reader._inflate(raw);
        reader._split(inflated, 4, els);
        // Rewriting a stream that wasn't understood to its end would lose
        // the rest of it.
        final end = els.isEmpty ? 0 : els.last.p + els.last.u32(4) * 2;
        if (end != inflated.length) {
          throw DgnSaveException('damaged stream: $path');
        }
        old = els.length;
      }
    }
    final h = ByteData.sublistView(header);
    final mirrors = h.getUint32(12, Endian.little) == old && old != 0;
    h.setUint32(0, elements.length, Endian.little);
    if (mirrors) h.setUint32(12, elements.length, Endian.little);
    if (elements.isEmpty) return header;
    final body = BytesBuilder(copy: false);
    for (final n in elements) {
      body
        ..add(Uint8List(4))
        ..add(n.bytes);
    }
    return Uint8List.fromList([...header, ..._deflate(body.takeBytes())]);
  }

  static List<int> _deflate(Uint8List bytes) =>
      const ZLibEncoder().encodeBytes(bytes);

  /// The zlib data of the stream at [path] that starts by [within], changed
  /// by [change], which returns whether it did anything.
  void _patch(String path, int within, bool Function(_Bytes b) change) {
    final entry = reader._cfb.entry(path);
    if (entry == null) return;
    final raw = reader._cfb.read(entry);
    final at = raw.indexOf(0x78);
    if (at < 0 || at > within) return;
    final data = reader._inflate(raw, at);
    final b = _Bytes(Uint8List.fromList(data));
    if (!change(b)) return;
    streams[path] = Uint8List.fromList([
      ...Uint8List.sublistView(raw, 0, at),
      ..._deflate(b.b),
    ]);
  }

  int _highestId(Iterable<_Node> roots) {
    var top = 0;
    void visit(_Node n) {
      final e = n.el;
      if (e.id > top) top = e.id;
      n.children.forEach(visit);
    }

    roots.forEach(visit);
    _patch('Dgn~H', 20, (b) {
      if (b.b.length >= 0x138) {
        top = math.max(top, b.d.getUint32(0x128, Endian.little));
      }
      return false;
    });
    return top + 1;
  }

  void _writeFileHeader() => _patch('Dgn~H', 20, (b) {
    if (b.b.length < 0x138) return false;
    b.i64(0x128, nextId - 1);
    if (modified case final time?) {
      b.f64(0x130, time.millisecondsSinceEpoch.toDouble());
    }
    return true;
  });

  /// Makes the model's stored range include what [s] has grown by.
  void _growModel(_Space s) {
    final grown = s.grown;
    if (grown == null) return;
    _patch('${s.folder}/Dgn~Mh', 16, (b) {
      if (b.b.length < 0x1004 + 0xC0) return false;
      final e = _El(b.b, b.d, 0x1004, b.b.length - 0x1004);
      final v = [for (var i = 0; i < 6; i++) e.i64(0x90 + i * 8).toDouble()];
      if (v.any((x) => x.abs() > 1e15) || v[0] > v[3] || v[1] > v[4]) {
        return false;
      }
      final low = [grown.low.x, grown.low.y, if (s.is3d) grown.low.z];
      final high = [grown.high.x, grown.high.y, if (s.is3d) grown.high.z];
      for (final (i, x) in low.indexed) {
        b.i64(0x1004 + 0x90 + i * 8, math.min(v[i], x.floorToDouble()));
      }
      for (final (i, x) in high.indexed) {
        b.i64(0x1004 + 0xA8 + i * 8, math.max(v[i + 3], x.ceilToDouble()));
      }
      return true;
    });
  }

  // --- levels ---

  void _readLevelTable() {
    for (final n in tables) {
      final e = n.el;
      if (e.type == _T.tableEntry && e.level == 1) {
        shown.putIfAbsent(e.u32(0x20), () => n);
      }
    }
    for (final own in const [true, false]) {
      _Node? table;
      for (final n in tables) {
        final e = n.el;
        if (e.type == 96) {
          table = e.level == 1 && (e.u32(0x28) == 0) == own ? n : null;
          if (table != null && own) levelTable = table;
        } else if (table != null && e.type == _T.tableEntry && e.level == 1) {
          levels.putIfAbsent(e.u32(0x20), () => n);
        } else {
          table = null;
        }
      }
    }
    // A bare table entry, without its header.
    for (final n in tables) {
      final e = n.el;
      if (e.type == _T.tableEntry && e.level == 1) {
        levels.putIfAbsent(e.u32(0x20), () => n);
      }
    }
    for (final l in reader._levels.values) {
      levelIds[l.name.toUpperCase()] = l.id;
    }
    reader._unknownLevelNames.forEach((id, name) {
      levelIds.putIfAbsent(name.toUpperCase(), () => id);
    });
  }

  /// Brings changed layers to the level table. A renamed one is known by
  /// its place in the table, which renaming keeps.
  void _syncLevels() {
    final before = data.layers.values.toList();
    final after = drawing.layers.values.toList();
    for (final (i, old) in before.indexed) {
      var now = drawing.layers[old.name];
      if (now == null &&
          i < after.length &&
          !data.layers.containsKey(after[i].name)) {
        now = after[i];
      }
      if (now == null || identical(now, old)) continue;
      final id = levelIds[old.name.toUpperCase()];
      final node = levels[id];
      if (id == null || node == null) {
        _count(unsaved, 'LAYER');
        continue;
      }
      _setLevel(node, old, now);
      // Switched in the drawing's own table too, whichever a program heeds.
      if (old.visible != now.visible) _switch(shown[id]!, now.visible);
      levelIds[now.name.toUpperCase()] = id;
      reader._renameLevel(id, now.name);
    }
  }

  void _setLevel(_Node n, CadLayer? old, CadLayer now) {
    dirty.add(n.stream);
    n.edit((b) {
      if (old?.lineweight != now.lineweight) {
        b.u32(0x44, _weight(now.lineweight));
      }
      if (old?.color != now.color) b.u32(0x48, _color(now.color));
      if (old?.linetype != now.linetype) {
        b.i32(0x40, _style(CadLinetypeRef.named(now.linetype)));
      }
    });
    if (old?.visible != now.visible) _switch(n, now.visible);
    if (old?.name != now.name) _setString(n, 1, now.name);
  }

  void _switch(_Node n, bool on) {
    dirty.add(n.stream);
    final flags = n.el.u16(0x2A);
    n.edit((b) => b.u16(0x2A, on ? flags | 0x60 : flags & ~0x40));
  }

  /// The level for [layer], made after the drawing's own ones when it isn't
  /// in the file yet.
  int _level(String layer) {
    final known = levelIds[layer.toUpperCase()];
    if (known != null) return known;
    final table = levelTable;
    final like = levels[64] ?? levels.values.firstOrNull;
    if (table == null || like == null || !levels.values.contains(like)) {
      _count(simplified, 'LAYER');
      return levels.keys.firstOrNull ?? 64;
    }
    final id = math.max(64, levels.keys.reduce(math.max)) + 1;
    final own = levels.values.where(
      (n) => n.stream == table.stream && !n.removed,
    );
    final last = own.lastWhere((n) => _tableOf(n) == table, orElse: () => like);
    final n = _Node(like.bytes, last.stream);
    n.edit((b) {
      b
        ..i64(16, nextId++)
        ..u32(0x20, id)
        ..u32(0x5C, 0);
    });
    final l = drawing.layer(layer) ?? CadLayer(layer);
    _setLevel(n, null, CadLayer(layer, color: l.color, on: l.visible));
    tables.insert(tables.indexOf(last) + 1, n);
    table.edit((b) => b.u32(0x20, table.el.u32(0x20) + 1));
    dirty.add(table.stream);
    levels[id] = n;
    reader._renameLevel(id, layer);
    return levelIds[layer.toUpperCase()] = id;
  }

  _Node? _tableOf(_Node entry) {
    for (var i = tables.indexOf(entry); i >= 0; i--) {
      if (tables[i].type == 96) return tables[i];
    }
    return null;
  }

  // --- symbology ---

  int _color(CadColor c) {
    final rgb = c.rgb;
    if (rgb == null) return 0xFFFFFFFF;
    if (c is CadBackgroundColor) return 255;
    final extended = c is CadTrueColor
        ? reader._extendedColors.indexOf(rgb)
        : -1;
    final table = reader._colors;
    var best = 0, bestGap = double.infinity;
    for (var i = 0; i < math.min(255, table.length); i++) {
      if (extended < 0 && dgnColor(table, i) == c) return i;
      double part(int shift) =>
          (((table[i] >> shift) & 0xFF) - ((rgb >> shift) & 0xFF)).toDouble();
      final gap =
          part(16) * part(16) + part(8) * part(8) + part(0) * part(0) + 0.0;
      if (gap < bestGap) (best, bestGap) = (i, gap);
    }
    if (extended >= 0) return (extended + 1) << 8 | best;
    if (bestGap > 0) _count(simplified, 'COLOR');
    return best;
  }

  static int _weight(int w) {
    if (w == CadLineweight.byLayer || w == CadLineweight.byBlock) {
      return 0xFFFFFFFF;
    }
    if (w < 0) return 0;
    var best = 0;
    for (var i = 1; i < 32; i++) {
      if ((dgnLineweight(i) - w).abs() < (dgnLineweight(best) - w).abs()) {
        best = i;
      }
    }
    return best;
  }

  int _style(CadLinetypeRef t) {
    final name = t.name;
    if (name == null) return 0x7FFFFFFF;
    final standard = DgnV8Reader._standardStyleNames.indexOf(name);
    if (standard >= 0) return standard + 1;
    if (name.toUpperCase() == 'CONTINUOUS') return 0;
    for (final MapEntry(:key, :value) in reader._styleNames.entries) {
      if (value.$1 == name) return key;
    }
    _count(simplified, 'LTYPE');
    // Dashes of some kind are nearer to it than a solid line.
    return drawing.linetypes[name]?.pattern.isEmpty ?? true ? 0 : 2;
  }

  // --- comparing ---

  void _space(_Space s, CadDrawing fresh) {
    final before = data.lists[s.block];
    final read = fresh.blocks[s.block]?.entities;
    final now = drawing.blocks[s.block]?.entities;
    if (before == null || read == null || before.length != read.length) {
      throw DgnSaveException('the file reads differently: ${s.block}');
    }
    if (now == null) {
      _count(unsaved, 'BLOCK');
      return;
    }
    if (now.length == before.length) {
      var same = true;
      for (var i = 0; same && i < now.length; i++) {
        same = identical(now[i], before[i]);
      }
      if (same) return;
    }

    final index = Map<CadEntity, int>.identity();
    for (final (i, e) in before.indexed) {
      index[e] = i;
    }
    final target = List<CadEntity?>.filled(before.length, null);
    final added = <CadEntity>[];
    var last = -1, moved = false;
    for (final e in now) {
      final i = index[originalEntity(e)];
      if (i == null || target[i] != null) {
        added.add(e);
        continue;
      }
      target[i] = e;
      if (i < last) moved = true;
      last = i;
    }
    if (moved) _count(unsaved, 'DRAWORDER');

    reader
      .._scale = s.scale
      .._ltScale = s.lineScale;
    final groups = Map<_Node, List<int>>.identity();
    for (var i = 0; i < before.length; i++) {
      final from = reader._origin![read[i]];
      if (from == null) {
        // A reference to another model or file.
        if (!identical(target[i], before[i])) _count(unsaved, 'REFERENCE');
        continue;
      }
      final n = nodes[from]!;
      for (_Node? p = n; p != null && !p.drawn; p = p.parent) {
        p.drawn = true;
      }
      (groups[n] ??= []).add(i);
    }
    final touched = Set<_Node>.identity();
    groups.forEach((n, at) {
      if (at.every((i) => identical(target[i], before[i]))) return;
      _element(
        s,
        n,
        [for (final i in at) read[i]],
        [for (final i in at) target[i]],
      );
      var top = n;
      while (top.parent != null && top.parent != s.cell) {
        top = top.parent!;
      }
      touched.add(top);
    });
    touched.forEach(_finish);
    for (final n in touched) {
      if (!n.removed) s.grown = _rangeOf(n)! + s.grown;
    }
    _tags(s);

    // A copy of something in the file is a copy of its element, which can
    // hold more than we know of. A tag belongs to one cell, so it becomes
    // text.
    final others = <CadEntity>[];
    void encode() {
      for (final (made, e) in _encodeAll(s, others)) {
        if (made == null) _count(unsaved, _kind(e));
        for (final n in made ?? const <_Node>[]) {
          _append(s, n);
        }
      }
      others.clear();
    }

    for (var k = 0; k < added.length; k++) {
      final i = index[originalEntity(added[k])];
      final from = i == null ? null : reader._origin![read[i]];
      final at = groups[nodes[from]] ?? const <int>[];
      var whole = from != null && from.type != _T.tag;
      for (var j = 0; whole && j < at.length; j++) {
        whole =
            k + j < added.length &&
            index[originalEntity(added[k + j])] == at[j];
      }
      if (whole) {
        final copy = _Node.of(from!, Map.identity())._in(s.stream);
        for (final n in copy.all) {
          n.edit((b) => b.i64(16, nextId++));
        }
        copy.edit((b) => b.b[3] &= ~0x40);
        final to = added.sublist(k, k + at.length);
        if (_fit(s, copy, [for (final j in at) read[j]], to)) {
          encode();
          _append(s, copy);
          k += at.length - 1;
          continue;
        }
      }
      others.add(added[k]);
    }
    encode();
    _stampCell(s);
  }

  void _append(_Space s, _Node n) {
    dirty.add(s.stream);
    if (s.cell case final cell?) {
      cell.add(n);
      _markComponent(n);
    } else {
      s.roots.add(n);
    }
    s.grown = _rangeOf(n)! + s.grown;
  }

  static void _markComponent(_Node n) => n.edit((b) => b.b[3] |= 0x40);

  /// Counts a shared cell's elements again, and stretches its range.
  void _stampCell(_Space s) {
    final cell = s.cell;
    if (cell == null || !dirty.contains(cell.stream)) return;
    final e = cell.el;
    final count = cell.size;
    final range = _Range.read(e), grown = s.grown;
    cell.edit((b) {
      b.u32(0x68, count);
      if (range != null && grown != null) (range + grown).write(b);
      if (grown == null) return;
      for (var i = 0; i < 3; i++) {
        double part(CadVec3 v) => [v.x, v.y, v.z][i];
        final origin = e.f64(0xE8 + i * 8);
        final low = 0x70 + i * 8, high = 0x88 + i * 8;
        b
          ..f64(low, math.min(e.f64(low), part(grown.low) - origin))
          ..f64(high, math.max(e.f64(high), part(grown.high) - origin));
      }
    });
  }

  // --- one element ---

  /// Makes element [n], which was read as [from], draw [to]: the same
  /// entities edited, null where one was deleted.
  void _element(_Space s, _Node n, List<CadEntity> from, List<CadEntity?> to) {
    dirty.add(n.stream);
    n.compared = true;
    if (to.every((e) => e == null)) {
      n.removed = true;
      return;
    }
    if (_fit(s, n, from, to)) return;

    // New elements in its place.
    if (n.type == _T.tag) _count(simplified, 'ATTRIB');
    final made = <_Node>[];
    for (final (nodes, e) in _encodeAll(s, [for (final e in to) ?e])) {
      if (nodes == null) {
        _count(unsaved, _kind(e));
        return;
      }
      made.addAll(nodes);
    }
    n.removed = true;
    final siblings = n.parent?.children ?? s.roots;
    var at = siblings.indexOf(n) + 1;
    for (final m in made) {
      // In the stream of the element it replaces, to keep the order.
      final placed = m._in(n.stream)
        ..drawn = true
        ..compared = true;
      if (n.parent case final p?) {
        _markComponent(placed);
        p.add(placed, at++);
      } else {
        siblings.insert(at++, placed);
        s.grown = _rangeOf(placed)! + s.grown;
      }
    }
  }

  /// Changes [n] in place to draw [to] instead of [from]. False, with [n] as
  /// it was, when it can't.
  bool _fit(_Space s, _Node n, List<CadEntity> from, List<CadEntity?> to) {
    if (n.type == _T.text) {
      to = [for (final e in to) e is CadText ? _leftText(n, e) : e];
    }
    final kept = [for (final e in to) ?e];
    final edited = n.copy();
    _setProps(edited, from, to);
    _setFills(edited, from, to);
    bool matches(_Node n) => _draws(n, kept);
    if (matches(edited)) {
      n
        ..become(edited)
        ..moved = _Move.none;
      _stamp(n);
      return true;
    }
    final a = [
      for (final (i, e) in from.indexed)
        if (to[i] != null) ..._anchors(e),
    ];
    final b = [for (final e in kept) ..._anchors(e)];
    for (final m in _Move.between(a, b)) {
      final moved = edited.copy();
      if (!_apply(moved, m.inUnits(s.scale)) || !matches(moved)) continue;
      n
        ..become(moved)
        ..moved = m;
      _stamp(n);
      return true;
    }
    final main = to[_main(from)];
    if (main != null && _reshape(s, edited, main) && matches(edited)) {
      n.become(edited);
      _stamp(n);
      return true;
    }
    return false;
  }

  void _stamp(_Node n) {
    final time = modified;
    if (time == null) return;
    n.edit((b) => b.f64(24, time.millisecondsSinceEpoch.toDouble()));
  }

  /// Which of an element's entities has its own outline: the one after any
  /// fills.
  static int _main(List<CadEntity> from) {
    final i = from.indexWhere((e) => e is! CadHatch);
    return i < 0 ? 0 : i;
  }

  void _setProps(_Node n, List<CadEntity> from, List<CadEntity?> to) {
    final i = _main(from);
    final now = to[i] ?? to.firstWhere((e) => e != null)!;
    final p = from[i].props, q = now.props;
    if (identical(p, q)) return;
    final level = p.layer == q.layer ? null : _level(q.layer);
    final color = p.color == q.color ? null : _color(q.color);
    final weight = p.lineweight == q.lineweight ? null : _weight(q.lineweight);
    final style =
        p.linetype.name == q.linetype.name &&
            p.linetype.isByLayer == q.linetype.isByLayer
        ? null
        : _style(q.linetype);
    if (level == null && color == null && weight == null && style == null) {
      return;
    }
    for (final e in n.all) {
      if (_isNumbers(e.type)) continue;
      e.edit((b) {
        if (level != null) b.u32(12, level);
        if (style != null) b.i32(44, style);
        if (weight != null) b.u32(48, weight);
        if (color != null) b.u32(52, color);
      });
    }
  }

  /// Knots and weights hold numbers where other elements have a range.
  static bool _isNumbers(int type) =>
      type == _T.bsplineKnots || type == _T.bsplineWeights;

  void _setFills(_Node n, List<CadEntity> from, List<CadEntity?> to) {
    for (final (i, e) in from.indexed) {
      if (e is! CadHatch) continue;
      final now = to[i];
      bool isFill(_El el, ({int id, int at, int length}) l) =>
          e.solid ? l.id == 0x0041 && el.u32(l.at + 4) == 8 : l.id == 0x7D28;
      if (now == null) {
        _setLinkages(n, (el, l) => isFill(el, l) ? Uint8List(0) : null);
      } else if (now.props.color != e.props.color) {
        final color = _color(now.props.color);
        _setLinkages(n, (el, l) {
          if (!isFill(el, l)) return null;
          final bytes = Uint8List.fromList(
            Uint8List.sublistView(el.b, l.at, l.at + l.length),
          );
          _Bytes(bytes).u32(e.solid ? 8 : 0x20, color);
          return bytes;
        });
      }
    }
  }

  /// Rebuilds [n] with each linkage as [change] returns it: null keeps it,
  /// no bytes drop it.
  static void _setLinkages(
    _Node n,
    Uint8List? Function(_El e, ({int id, int at, int length}) l) change, [
    Uint8List? add,
  ]) {
    final e = n.el;
    final out = BytesBuilder()
      ..add(Uint8List.sublistView(n.bytes, 0, e.linkageStart));
    var end = e.linkageStart;
    for (final l in e.linkages) {
      end = math.min(l.at + l.length, n.bytes.length);
      out.add(change(e, l) ?? Uint8List.sublistView(n.bytes, l.at, end));
    }
    if (add != null) out.add(add);
    out.add(Uint8List.sublistView(n.bytes, end));
    n.bytes = out.takeBytes();
    n.edit((b) => b.u32(4, n.bytes.length ~/ 2));
  }

  static void _setString(_Node n, int subtype, String s) {
    final linkage = _stringLinkage(subtype, s);
    var had = false;
    _setLinkages(n, (e, l) {
      if (l.id != 0x56D2 || e.u32(l.at + 4) != subtype) return null;
      had = true;
      return linkage;
    });
    if (!had) _setLinkages(n, (e, l) => null, linkage);
  }

  /// [n] with its body, up to the linkages, replaced by [body].
  static void _setBody(_Node n, Uint8List body) {
    final e = n.el;
    final padded = Uint8List((body.length + 1) & ~1)
      ..setRange(0, body.length, body);
    n.bytes = Uint8List.fromList([
      ...padded,
      ...Uint8List.sublistView(n.bytes, e.linkageStart),
    ]);
    n.edit((b) {
      b
        ..u32(4, n.bytes.length ~/ 2)
        ..u32(8, padded.length ~/ 2);
    });
  }

  /// Whether [n] converts to entities placed like [to].
  bool _draws(_Node n, List<CadEntity> to) {
    final out = <CadEntity>[];
    try {
      out.addAll(reader._convert(n.el));
    } on Object {
      return false;
    }
    if (out.length != to.length) return false;
    for (var i = 0; i < out.length; i++) {
      if (!_alike(out[i], to[i])) return false;
    }
    return true;
  }

  // --- after the parts of a cell ---

  /// Brings the headers over [n]'s changed components up to date. Returns
  /// how all that shows in it moved, or null when it didn't move as one.
  _Move? _finish(_Node n) {
    if (n.compared) return n.moved;
    if (n.removed || !n.drawn || !_isGroup(n.type)) return _Move.none;
    final moves = <_Move?>[];
    for (final c in n.children) {
      final m = _finish(c);
      if (c.drawn && !c.removed) moves.add(m);
    }
    if (moves.isEmpty) {
      // All that showed is gone, so what never showed goes too.
      n.removed = true;
      dirty.add(n.stream);
      for (final c in n.all) {
        dirty.add(c.stream);
      }
      return null;
    }
    final first = moves.first;
    final together =
        first != null && moves.every((m) => m != null && m.same(first));
    if (together && !first.same(_Move.none)) {
      final uor = first.inUnits(reader._scale);
      final trial = n.copy();
      var works = _applyOne(trial, uor);
      for (final (i, c) in trial.children.indexed) {
        if (works && !n.children[i].drawn) works = _apply(c, uor);
      }
      if (works) {
        n.bytes = trial.bytes;
        for (final (i, c) in n.children.indexed) {
          if (!c.drawn) {
            c.become(trial.children[i]);
            dirty.add(c.stream);
          }
        }
      }
    }
    final count = n.size;
    final range = _unionOf(n);
    n.edit((b) {
      b.u32(0x68, count);
      range?.write(b);
    });
    dirty.add(n.stream);
    _stamp(n);
    return n.moved = together ? first : null;
  }

  /// Whether the things in an element of [type] are objects of their own.
  static bool _isGroup(int type) =>
      type == _T.cellHeader || type == _T.textNode || type == _T.sharedCellDef;

  static _Range? _unionOf(_Node n) {
    _Range? all;
    for (final c in n.children) {
      if (c.removed || _isNumbers(c.type)) continue;
      final r = _Range.read(c.el);
      if (r != null) all = r + all;
    }
    return all;
  }

  static _Range? _rangeOf(_Node n) =>
      _Range.read(n.el) ?? _Range(CadVec3.zero, CadVec3.zero);

  /// A tag stores the origin of the element it belongs to and its own place
  /// from there. Moved together with that element the origin moves; alone,
  /// the place does.
  void _tags(_Space s) {
    for (final n in s.roots) {
      final id = n.el.id;
      final m = n.moved;
      if (!n.removed && m != null && !m.same(_Move.none)) moves[id] = m;
    }
    for (final n in s.roots) {
      final m = n.moved;
      if (n.removed || n.type != _T.tag || m == null || !m.isShift) continue;
      final e = n.el;
      for (final l in e.linkages) {
        if (l.id != 0x56D0 || e.u16(l.at + 4) != 0x2710) continue;
        final host = moves[e.u32(l.at + 20)];
        if (host == null || !host.same(m)) continue;
        n.edit((b) {
          for (final (i, by) in [m.x * s.scale, m.y * s.scale].indexed) {
            b
              ..f64(0xA0 + i * 8, e.f64(0xA0 + i * 8) + by)
              ..f64(0xB8 + i * 8, e.f64(0xB8 + i * 8) - by);
          }
        });
        break;
      }
    }
  }

  // --- moving elements ---

  /// Applies [m], in UORs, to [n] and all in it. False when how is unknown.
  static bool _apply(_Node n, _Move m) =>
      n.children.every((c) => _apply(c, m)) && _applyOne(n, m);

  static bool _applyOne(_Node n, _Move m) {
    final e = n.el;
    final is3d = e.is3d;
    final old = _Range.read(e);
    CadVec3 at(int o, [bool? z]) =>
        CadVec3(e.f64(o), e.f64(o + 8), (z ?? is3d) ? e.f64(o + 16) : 0);
    final b = _Bytes(Uint8List.fromList(n.bytes));
    void movePoint(int o, [bool? z]) => b.point(o, m.map(at(o, z)), z ?? is3d);
    void points(int count, int o, [int? stride]) {
      final size = stride ?? (is3d ? 24 : 16);
      for (var i = 0; i < count && e.has(o + i * size, is3d ? 24 : 16); i++) {
        movePoint(o + i * size);
      }
    }

    void sizes(List<int> at) {
      for (final o in at) {
        b.f64(o, e.f64(o) * m.scale);
      }
    }

    // A row-major matrix of [w] columns whose columns are axes.
    void matrix(int o, int w) {
      for (var c = 0; c < w; c++) {
        final v = m.turn(CadVec3(e.f64(o + c * 8), e.f64(o + (w + c) * 8)));
        b
          ..f64(o + c * 8, v.x)
          ..f64(o + (w + c) * 8, v.y);
      }
    }

    // Where the hatching of an element starts, before its body changes.
    final hatch = _hatchBase(e);

    switch (e.type) {
      case _T.line:
        points(2, 0x68);
      case _T.lineString ||
          _T.shape ||
          _T.curve ||
          _T.bsplinePoles ||
          _T.pointString:
        points(e.u32(0x68), 0x70);
      case _T.ellipse || _T.arc:
        final arc = e.type == _T.arc;
        final radii = arc ? 0x78 : 0x68;
        final turned = radii + 16;
        sizes([radii, radii + 8]);
        if (is3d) {
          final (x, _, z) = _DgnAxes.of(e, turned);
          _DgnAxes.write(b, turned, m.turn(x), m.turn(z.cross(x)));
          movePoint(turned + 32);
        } else {
          final x = m.turn(
            CadVec3(math.cos(e.f64(turned)), math.sin(e.f64(turned))),
          );
          if (!m.isShift) b.f64(turned, math.atan2(x.y, x.x));
          movePoint(turned + 8);
          if (arc && m.mirrors) {
            b
              ..f64(0x68, -e.f64(0x68))
              ..f64(0x70, -e.f64(0x70));
          }
        }
      case _T.text || _T.textNode:
        // Mirrored letters aren't how the edit leaves them.
        if (m.mirrors) return false;
        sizes([
          if (e.type == _T.text) ...[0x70, 0x78],
          0x80,
          0x88,
        ]);
        if (is3d) {
          final (x, _, z) = _DgnAxes.of(e, 0x90);
          _DgnAxes.write(b, 0x90, m.turn(x), m.turn(z.cross(x)));
          movePoint(0xB0);
        } else {
          b.f64(0x90, e.f64(0x90) + m.angle);
          movePoint(0x98);
        }
      case _T.cellHeader:
        if (is3d) {
          matrix(0xA0, 3);
          movePoint(0xE8);
        } else {
          matrix(0x90, 2);
          movePoint(0xB0);
        }
      case _T.sharedCell:
        matrix(0xA0, 3);
        // Three coordinates even in 2D, where the third is noise.
        movePoint(0xE8, false);
      case _T.complexChain ||
          _T.complexShape ||
          _T.bsplineCurve ||
          _T.bsplineKnots ||
          _T.bsplineWeights:
        break;
      case _T.dimension when !is3d:
        final n = e.u8(0x87);
        points(n, 0x130, 48);
        matrix(0x110, 2);
        final s = m.scale;
        for (var i = 0; i < 4; i++) {
          final o = 0x110 + i * 8;
          b.f64(o, b.d.getFloat64(o, Endian.little) / s);
        }
        sizes([
          0x98,
          0xA0,
          for (var o = 0xC0; o < 0x108; o += 8) o,
          for (var i = 0; i < n; i++) 0x148 + i * 48,
        ]);
      case _T.tag when m.isShift && !is3d:
        // See [_tags].
        b
          ..f64(0xB8, e.f64(0xB8) + m.x)
          ..f64(0xC0, e.f64(0xC0) + m.y);
      case _T.multiline when m.isShift:
        points(e.u16(0x7C), 0x80 + e.u16(0x7E) * 44, is3d ? 40 : 32);
      default:
        return false;
    }
    n.bytes = b.b;
    if (_isNumbers(e.type)) return true;
    final range =
        _exactRange(n.el) ??
        _unionOf(n) ??
        (old == null ? null : _Range.of(old.corners.map(m.map)));
    if (range != null) n.edit(range.write);
    if (hatch != null) {
      n.edit((b) => _moveHatch(n.el, b, hatch, m));
    }
    return true;
  }

  /// A point on a hatching line of [e] in UORs (see [DgnV8Reader._hatching]),
  /// or null without hatching.
  static CadVec3? _hatchBase(_El e) {
    for (final l in e.linkages) {
      if (l.id != 0x7D28 || l.length < 0x54) continue;
      return _hatchFrom(e) + CadVec3(e.f64(l.at + 0x44), e.f64(l.at + 0x4C));
    }
    return null;
  }

  /// What the place of hatching is measured from.
  static CadVec3 _hatchFrom(_El e) => switch (e.type) {
    _T.complexShape => CadVec3(e.i64(56).toDouble(), e.i64(64).toDouble()),
    // The reader draws an ellipse from the end of its first axis.
    _T.ellipse =>
      CadVec3(e.f64(0x80), e.f64(0x88)) +
          CadVec3(math.cos(e.f64(0x78)), math.sin(e.f64(0x78))) * e.f64(0x68),
    _ => CadVec3(e.f64(0x70), e.f64(0x78)),
  };

  static void _moveHatch(_El e, _Bytes b, CadVec3 base, _Move m) {
    for (final l in e.linkages) {
      if (l.id != 0x7D28 || l.length < 0x54) continue;
      final s = m.scale;
      b.f64(l.at + 0x08, e.f64(l.at + 0x08) * s);
      for (var c = 0; c < 2; c++) {
        final x = l.at + 0x24 + c * 8, y = x + 16;
        final v = m.turn(CadVec3(e.f64(x), e.f64(y))) * (1 / s);
        b
          ..f64(x, v.x)
          ..f64(y, v.y);
      }
      final from = m.map(base) - _hatchFrom(e);
      b
        ..f64(l.at + 0x44, from.x)
        ..f64(l.at + 0x4C, from.y);
    }
  }

  /// The range of a lone element from its own geometry, where that is known.
  static _Range? _exactRange(_El e) {
    final is3d = e.is3d;
    CadVec3 at(int o) =>
        CadVec3(e.f64(o), e.f64(o + 8), is3d ? e.f64(o + 16) : 0);
    final size = is3d ? 24 : 16;
    switch (e.type) {
      case _T.line:
        return _Range.of([at(0x68), at(0x68 + size)]);
      case _T.lineString || _T.shape || _T.bsplinePoles:
        final n = e.u32(0x68);
        if (n == 0) return null;
        return _Range.of([for (var i = 0; i < n; i++) at(0x70 + i * size)]);
      case _T.ellipse || _T.arc when !is3d:
        final arc = e.type == _T.arc;
        final radii = arc ? 0x78 : 0x68;
        final r1 = e.f64(radii), r2 = e.f64(radii + 8);
        final turn = e.f64(radii + 16), c = at(radii + 24);
        final x = CadVec3(math.cos(turn), math.sin(turn)) * r1;
        final y = CadVec3(-math.sin(turn), math.cos(turn)) * r2;
        CadVec3 on(double t) => c + x * math.cos(t) + y * math.sin(t);
        var from = arc ? e.f64(0x68) : 0.0;
        var sweep = arc ? e.f64(0x70) : 2 * math.pi;
        if (sweep == 0) sweep = 2 * math.pi;
        if (sweep < 0) (from, sweep) = (from + sweep, -sweep);
        final out = [on(from), on(from + sweep)];
        // Where it is furthest along each axis.
        for (final t in [math.atan2(y.x, x.x), math.atan2(y.y, x.y)]) {
          for (var k = 0; k < 2; k++) {
            if ((t + k * math.pi - from) % (2 * math.pi) <= sweep) {
              out.add(on(t + k * math.pi));
            }
          }
        }
        return _Range.of(out);
      case _T.text when !is3d:
        final x = CadVec3(math.cos(e.f64(0x90)), math.sin(e.f64(0x90)));
        final across = x * e.f64(0x80);
        final up = CadVec3(-x.y, x.x) * e.f64(0x88);
        final o = at(0x98);
        return _Range.of([o, o + across, o + up, o + across + up]);
    }
    return null;
  }

  // --- changing an element's shape ---

  /// Gives [n] the shape of [to], keeping the rest of it. False when its
  /// type can't have that shape.
  bool _reshape(_Space s, _Node n, CadEntity to) {
    final e = n.el;
    final is3d = e.is3d;
    CadVec3 uor(CadVec3 v) => v * s.scale;
    if (!is3d && !_isFlat(to)) return false;
    final hatch = _hatchBase(e);
    switch ((e.type, to)) {
      case (_T.line, CadLine(:final start, :final end)):
        n.edit((b) {
          b
            ..point(0x68, uor(start), is3d)
            ..point(is3d ? 0x80 : 0x78, uor(end), is3d);
        });
      case (_T.lineString || _T.shape, final CadPolyline line):
        final w = _world(line);
        if (w == null || w.any((v) => v.bulge != 0)) return false;
        final closed = line.closed;
        final pts = [
          for (final v in w) uor(CadVec3(v.x, v.y, v.z)),
          if (closed) uor(CadVec3(w.first.x, w.first.y, w.first.z)),
        ];
        final size = is3d ? 24 : 16;
        final body = Uint8List(0x70 + pts.length * size)
          ..setRange(0, 0x68, n.bytes);
        final b = _Bytes(body);
        b.b[0] = closed ? _T.shape : _T.lineString;
        b.u32(0x68, pts.length);
        for (final (i, v) in pts.indexed) {
          b.point(0x70 + i * size, v, is3d);
        }
        _setBody(n, body);
      case (_T.ellipse || _T.arc, CadEllipse() || CadCircle() || CadArc())
          when !is3d:
        final body = _conicBody(_ellipse(to)!, s, n.bytes, false);
        _setBody(n, body);
      case (_T.text, final CadText t) when !is3d:
        _setText(n, t, s);
      case (_T.tag, final CadText t) when !is3d:
        _setTag(n, t, s);
      case (_T.sharedCell, final CadInsert i):
        if (i.block != reader._sharedBlockName(e.name())) return false;
        _placeCell(n, i, s);
      case (_T.bsplineCurve, final CadSpline c):
        final poles = n.children.where((c) => c.type == _T.bsplinePoles);
        if (poles.isEmpty ||
            poles.first.el.u32(0x68) != c.controlPoints.length ||
            poles.first.el.is3d != is3d) {
          return false;
        }
        poles.first.edit((b) {
          for (final (i, v) in c.controlPoints.indexed) {
            b.point(0x70 + i * (is3d ? 24 : 16), uor(v), is3d);
          }
        });
        final range = _exactRange(poles.first.el);
        if (range != null) {
          poles.first.edit(range.write);
          n.edit(range.write);
        }
      case (_T.dimension, final CadDimension d) when !is3d && e.u8(0x87) == 2:
        final [p, q, on] = d.points;
        final along = CadVec3(e.f64(0x110), e.f64(0x120));
        final away = CadVec3(e.f64(0x118), e.f64(0x128));
        // Either sense of the measured direction reads the same.
        var x = CadVec3(math.cos(d.angle), math.sin(d.angle));
        if (x.dot(along) < 0) x = x * -1;
        var y = CadVec3(-x.y, x.x);
        if (along.x * away.y - along.y * away.x < 0) y = y * -1;
        n.edit((b) {
          b
            ..point(0x130, uor(p), false)
            ..point(0x160, uor(q), false)
            ..f64(0x110, x.x)
            ..f64(0x120, x.y)
            ..f64(0x118, y.x)
            ..f64(0x128, y.y)
            ..f64(0x148, (on - p).dot(y) * s.scale);
        });
        // What it draws, as the text and arrows reach past the points.
        final made = reader._convert(n.el).firstOrNull;
        final range = made is CadDimension ? _drawnRange(made, s) : null;
        if (range != null) n.edit(range.write);
      default:
        return false;
    }
    final range = _exactRange(n.el);
    if (range != null) n.edit(range.write);
    // The lines stay where they are while the outline changes.
    if (hatch != null) {
      n.edit((b) => _moveHatch(n.el, b, hatch, _Move.none));
    }
    return true;
  }

  static bool _isFlat(CadEntity e) =>
      _anchors(e).every((v) => v.z.abs() < 1e-9);

  static _Range? _drawnRange(CadDimension e, _Space s) {
    final points = [for (final p in e.picture) ..._anchors(p)];
    return points.isEmpty ? null : _Range.of(points.map((v) => v * s.scale));
  }

  // --- text ---

  /// [text] without control codes, and whether it is underlined.
  static (String, bool) _plain(String text) {
    final line = text.toLowerCase().startsWith('%%u');
    final out = text
        .replaceAllMapped(
          RegExp(r'%%([dDpPcC%]|\d{3})'),
          (m) => switch (m[1]!.toLowerCase()) {
            'd' => '°',
            'p' => '±',
            'c' => 'Ø',
            '%' => '%',
            final n => String.fromCharCode(int.parse(n)),
          },
        )
        .replaceAll(RegExp('%%[uUoOkK]'), '');
    return (out, line);
  }

  /// A string as V8 text stores it: single bytes after FF FE 01 00, or
  /// UTF-16 after FF FD where those don't do.
  static Uint8List _string(String s) {
    final units = s.codeUnits;
    if (units.every((u) => u < 0x80 || (u >= 0xA0 && u <= 0xFF))) {
      return Uint8List.fromList([0xFF, 0xFE, 1, 0, ...units]);
    }
    return Uint8List.fromList([
      0xFF,
      0xFD,
      for (final u in units) ...[u & 0xFF, u >> 8],
    ]);
  }

  static Uint8List _stringLinkage(int subtype, String s) {
    final text = s.codeUnits.every((u) => u < 0x80)
        ? [...s.codeUnits, 0]
        : [..._string(s), 0, 0];
    final size = (12 + text.length + 7) & ~7;
    final b = _Bytes(Uint8List(size));
    b
      ..u16(0, 0x1000 | (size ~/ 2 - 1))
      ..u16(2, 0x56D2)
      ..u32(4, subtype)
      ..u32(8, text.length)
      ..b.setRange(12, 12 + text.length, text);
    return b.b;
  }

  int _font(String style) {
    for (final MapEntry(:key, :value) in reader._fontStyles.entries) {
      if (value == style || reader._boldStyles[value] == style) return key;
    }
    return -1;
  }

  /// Whether [style] was made here. The file can only keep fonts it has.
  bool _isOwnStyle(String style) =>
      style != 'Standard' &&
      drawing.textStyles.containsKey(style) &&
      !reader._textStyles.containsKey(style) &&
      !reader._referenceTextStyles.containsKey(style);

  /// Whether [style] is the bold one of a font.
  bool _isBold(String style) => reader._boldStyles.containsValue(style);

  /// Where a text starts, in its own units, and how wide it is.
  static (CadVec3, double) _textPlace(
    CadText t,
    String plain, [
    double? known,
  ]) {
    final width =
        known ?? approximateTextWidth(plain) * t.height * t.widthFactor;
    final left = t.hAlign == CadTextHAlign.left;
    final base =
        (left && t.vAlign == CadTextVAlign.baseline ? null : t.alignPoint) ??
        t.position;
    final x = CadVec3(math.cos(t.rotation), math.sin(t.rotation));
    final y = CadVec3(-x.y, x.x);
    final back = switch (t.hAlign) {
      CadTextHAlign.center || CadTextHAlign.middle => width / 2,
      CadTextHAlign.right => width,
      _ => 0.0,
    };
    final down = switch (t.vAlign) {
      _ when t.hAlign == CadTextHAlign.middle => t.height / 2,
      CadTextVAlign.middle => t.height / 2,
      CadTextVAlign.top => t.height,
      _ => 0.0,
    };
    // Aligned and fitted text starts at its first point.
    final start = switch (t.hAlign) {
      CadTextHAlign.aligned || CadTextHAlign.fit => t.position,
      _ => base,
    };
    return (start - x * back - y * down, width);
  }

  /// [t] placed by its lower left corner, as the reader has all texts. Its
  /// width is the one stored in [n] where the words are the same.
  static CadText _leftText(_Node n, CadText t) {
    if (t.hAlign == CadTextHAlign.left && t.vAlign == CadTextVAlign.baseline) {
      return t;
    }
    final e = n.el;
    final (plain, _) = _plain(t.text);
    final wide = e.f64(0x80) / e.f64(0x88);
    final known = plain == e._string(0xAA, e.u16(0x6E)) && wide.isFinite;
    final (at, _) = _textPlace(t, plain, known ? wide.abs() * t.height : null);
    return CadText(
      t.props,
      text: t.text,
      position: at,
      height: t.height,
      rotation: t.rotation,
      widthFactor: t.widthFactor,
      oblique: t.oblique,
      style: t.style,
      normal: t.normal,
    );
  }

  void _setText(_Node n, CadText t, _Space s) {
    final e = n.el;
    final (plain, underlined) = _plain(t.text);
    final old = e._string(0xAA, e.u16(0x6E));
    final (at, width) = _textPlace(t, plain);
    final string = old == plain
        ? Uint8List.sublistView(e.b, 0xAA, 0xAA + e.u16(0x6E))
        : _string(plain);
    final font = _font(t.style);
    if (font < 0 && _isOwnStyle(t.style)) _count(simplified, 'STYLE');
    final body = Uint8List(0xAA + string.length)
      ..setRange(0, 0xA8, n.bytes)
      ..setRange(0xAA, 0xAA + string.length, string);
    final b = _Bytes(body);
    final size = s.scale / DgnV8Reader._textUnit;
    if (font >= 0 && _font(reader._fontStyle(e.u16(0x68))) != font) {
      b.u16(0x68, font);
    }
    // Laid out by the program that made it, so scale what it found.
    final before = approximateTextWidth(old) * e.f64(0x70);
    final laidOut = before == 0 || e.f64(0x80) == 0
        ? width * s.scale
        : e.f64(0x80) *
              (approximateTextWidth(plain) * t.height * t.widthFactor * size) /
              before.abs();
    b
      ..u16(0x6E, string.length)
      ..f64(0x70, t.height * t.widthFactor * size)
      ..f64(0x78, t.height * size)
      ..f64(0x80, laidOut)
      ..f64(0x88, t.height * s.scale)
      ..f64(0x90, t.rotation)
      ..point(0x98, at * s.scale, false);
    _setBody(n, body);
    _setLinkages(n, (e, l) {
      if (l.id != 0x80D4 || l.length < 0x20) return null;
      final b = _Bytes(
        Uint8List.fromList(Uint8List.sublistView(e.b, l.at, l.at + l.length)),
      );
      var flags = e.u16(l.at + 4) & ~0x000C;
      if (underlined) flags |= 0x0004;
      if (t.oblique != 0) flags |= 0x0008;
      b
        ..u16(4, flags)
        ..u16(8, e.u16(l.at + 8) & ~0x8000 | (_isBold(t.style) ? 0x8000 : 0))
        ..u32(0x18, string.length);
      if (t.oblique != 0) b.f64(0x0C, t.oblique);
      return b.b;
    });
  }

  void _setTag(_Node n, CadText t, _Space s) {
    final e = n.el;
    final (plain, _) = _plain(t.text);
    final string = plain.codeUnits.every((u) => u < 0x80)
        ? Uint8List.fromList(plain.codeUnits)
        : _string(plain);
    final body = Uint8List(0x140 + string.length + 2)
      ..setRange(0, 0x140, n.bytes)
      ..setRange(0x140, 0x140 + string.length, string);
    final size = s.scale / DgnV8Reader._textUnit;
    final offset =
        (t.alignPoint ?? t.position) * s.scale -
        CadVec3(e.f64(0xA0), e.f64(0xA8));
    _Bytes(body)
      ..u32(0x138, string.length)
      ..f64(0xB8, offset.x)
      ..f64(0xC0, offset.y)
      ..f64(0xF0, t.height * t.widthFactor * size)
      ..f64(0xF8, t.height * size);
    _setBody(n, body);
  }

  // --- new elements ---

  double get _now =>
      (modified ?? DateTime.utc(1970)).millisecondsSinceEpoch.toDouble();

  /// An element of [body] bytes that [fill] writes from 0x68 on.
  _Node _new(
    _Space s,
    int type,
    CadEntityProps p,
    int size, {
    bool header = false,
    bool hole = false,
    List<Uint8List> linkages = const [],
    required void Function(_Bytes b) fill,
  }) {
    size = (size + 1) & ~1;
    final extra = linkages.fold(0, (n, l) => n + l.length);
    final n = _Node(Uint8List(size + extra), s.stream);
    n.edit((b) {
      b
        ..u32(0, type | 0x10C00000 | (header ? 0x20000000 : 0))
        ..u32(4, b.b.length ~/ 2)
        ..u32(8, size ~/ 2)
        ..u32(12, _level(p.layer))
        ..i64(16, nextId++)
        ..f64(24, _now)
        ..u32(36, s.priority > 0 ? s.priority : 0x80000000)
        ..u16(40, 0x0200 | (s.is3d ? 0x0800 : 0) | (hole ? 0x8000 : 0))
        ..i32(44, _style(p.linetype))
        ..u32(48, _weight(p.lineweight))
        ..u32(52, _color(p.color));
      fill(b);
      var at = size;
      for (final l in linkages) {
        b.b.setRange(at, at + l.length, l);
        at += l.length;
      }
    });
    final range = _exactRange(n.el);
    if (range != null) n.edit(range.write);
    return n;
  }

  /// A header over [children].
  _Node _group(
    _Space s,
    int type,
    CadEntityProps p,
    int size,
    List<_Node> children, {
    List<Uint8List> linkages = const [],
    bool hole = false,
    void Function(_Bytes b, _Range range)? fill,
  }) {
    _Range? range;
    for (final c in children) {
      range = _rangeOf(c)! + range;
    }
    final n = _new(
      s,
      type,
      p,
      size,
      header: true,
      hole: hole,
      linkages: linkages,
      fill: (b) {
        b.u32(0x68, children.fold(0, (n, c) => n + 1 + c.size));
        range!.write(b);
        fill?.call(b, range);
      },
    );
    for (final c in children) {
      _markComponent(c);
      n.add(c);
    }
    return n;
  }

  _Node _cell(_Space s, CadEntityProps p, List<_Node> parts, String name) =>
      _group(
        s,
        _T.cellHeader,
        p,
        s.is3d ? 0x100 : 0xC0,
        parts,
        linkages: [if (name.isNotEmpty) _stringLinkage(1, name)],
        fill: (b, r) {
          final size = r.high - r.low;
          b
            ..u32(36, 0)
            ..u32(0x6C, 1)
            ..u16(40, 0x4600 | (s.is3d ? 0x0800 : 0))
            ..point(s.is3d ? 0x88 : 0x80, size, s.is3d)
            ..f64(s.is3d ? 0xA0 : 0x90, 1)
            ..f64(s.is3d ? 0xC0 : 0xA8, 1)
            ..point(s.is3d ? 0xE8 : 0xB0, r.low, s.is3d);
          if (s.is3d) b.f64(0xE0, 1);
        },
      );

  static Uint8List _fillLinkage(int color) {
    final b = _Bytes(Uint8List(16));
    b
      ..u16(0, 0x1007)
      ..u16(2, 0x0041)
      ..u32(4, 8)
      ..u32(8, color);
    return b.b;
  }

  _Node _points(
    _Space s,
    CadEntityProps p,
    List<CadVec3> points, {
    required bool closed,
    bool hole = false,
    List<Uint8List> linkages = const [],
  }) {
    final z = s.is3d;
    final size = z ? 24 : 16;
    if (points.length == 2 && !closed) {
      return _new(
        s,
        _T.line,
        p,
        0x68 + 2 * size,
        fill: (b) {
          b
            ..point(0x68, points[0], z)
            ..point(0x68 + size, points[1], z);
        },
      );
    }
    final all = [
      ...points,
      if (closed && points.first != points.last) points[0],
    ];
    return _new(
      s,
      closed ? _T.shape : _T.lineString,
      p,
      0x70 + all.length * size,
      hole: hole,
      linkages: linkages,
      fill: (b) {
        b.u32(0x68, all.length);
        for (final (i, v) in all.indexed) {
          b.point(0x70 + i * size, v, z);
        }
      },
    );
  }

  /// MicroStation's limit on the points of one element.
  static const _maxPoints = 5000;

  /// [vertices], in UORs, as one element: a string of points, or a complex
  /// one where there are arcs or too many of them.
  _Node _path(
    _Space s,
    CadEntityProps p,
    List<CadPolylineVertex> vertices, {
    required bool closed,
    bool hole = false,
    List<Uint8List> linkages = const [],
  }) {
    CadVec3 at(CadPolylineVertex v) => CadVec3(v.x, v.y, v.z);
    if (closed) {
      if (_circle(vertices) case (final center, final radius)?) {
        return _arc(
          s,
          p,
          center: center,
          x: CadVec3(radius, 0),
          y: CadVec3(0, radius),
          hole: hole,
          linkages: linkages,
        );
      }
    }
    final curved = vertices.any((v) => v.bulge != 0);
    if (!curved && vertices.length < _maxPoints) {
      return _points(
        s,
        p,
        vertices.map(at).toList(),
        closed: closed && vertices.length > 2,
        hole: hole,
        linkages: linkages,
      );
    }
    final parts = <_Node>[];
    var run = <CadVec3>[];
    void flush() {
      if (run.length > 1) parts.add(_points(s, p, run, closed: false));
      run = [];
    }

    final n = closed ? vertices.length : vertices.length - 1;
    for (var i = 0; i < n; i++) {
      final a = vertices[i], b = vertices[(i + 1) % vertices.length];
      if (run.isEmpty) run.add(at(a));
      if (a.bulge == 0) {
        run.add(at(b));
        if (run.length == _maxPoints) flush();
        continue;
      }
      flush();
      if (a.x == b.x && a.y == b.y) continue;
      final (c, r) = _arcOf(a, b);
      parts.add(
        _arc(
          s,
          p,
          center: c,
          x: CadVec3(r, 0),
          y: CadVec3(0, r),
          start: math.atan2(a.y - c.y, a.x - c.x),
          sweep: 4 * math.atan(a.bulge),
        ),
      );
    }
    flush();
    if (parts.isEmpty) {
      return _points(s, p, [
        at(vertices.first),
        at(vertices.last),
      ], closed: false);
    }
    return _group(
      s,
      closed ? _T.complexShape : _T.complexChain,
      p,
      0x70,
      parts,
      hole: hole,
      linkages: linkages,
    );
  }

  /// The arc `center + x cos t + y sin t`, in UORs.
  _Node _arc(
    _Space s,
    CadEntityProps p, {
    required CadVec3 center,
    required CadVec3 x,
    required CadVec3 y,
    double start = 0,
    double sweep = 2 * math.pi,
    bool hole = false,
    List<Uint8List> linkages = const [],
  }) {
    final full = sweep.abs() >= 2 * math.pi - 1e-9;
    final n = _new(
      s,
      full ? _T.ellipse : _T.arc,
      p,
      (full ? 0x68 : 0x78) + 16 + (s.is3d ? 56 : 24),
      hole: hole,
      linkages: linkages,
      fill: (b) => _writeConic(b, full, s.is3d, center, x, y, start, sweep),
    );
    if (s.is3d) {
      final r = CadVec3(
        math.sqrt(x.x * x.x + y.x * y.x),
        math.sqrt(x.y * x.y + y.y * y.y),
        math.sqrt(x.z * x.z + y.z * y.z),
      );
      n.edit(_Range(center - r, center + r).write);
    }
    return n;
  }

  static void _writeConic(
    _Bytes b,
    bool full,
    bool is3d,
    CadVec3 center,
    CadVec3 x,
    CadVec3 y,
    double start,
    double sweep,
  ) {
    final o = full ? 0x68 : 0x78;
    // Seen from below in a flat drawing, it runs the other way.
    final flip = !is3d && x.x * y.y - x.y * y.x < 0;
    if (!full) {
      b
        ..f64(0x68, flip ? -start : start)
        ..f64(0x70, flip ? -sweep : sweep);
    }
    b
      ..f64(o, x.length)
      ..f64(o + 8, y.length);
    if (is3d) {
      _DgnAxes.write(b, o + 16, x, y);
      b.point(o + 48, center, true);
    } else {
      b
        ..f64(o + 16, math.atan2(x.y, x.x))
        ..point(o + 24, center, false);
    }
  }

  /// The body of a 2D element for [e], after the common part of [like].
  static Uint8List _conicBody(
    CadEllipse e,
    _Space s,
    Uint8List like,
    bool is3d,
  ) {
    final (x, y) = _axes(e);
    final sweep = e.endParam - e.startParam;
    final full = sweep >= 2 * math.pi - 1e-9;
    final body = Uint8List(full ? 0x90 : 0xA0)..setRange(0, 0x68, like);
    body[0] = full ? _T.ellipse : _T.arc;
    _writeConic(
      _Bytes(body),
      full,
      is3d,
      e.center * s.scale,
      x * s.scale,
      y * s.scale,
      e.startParam,
      sweep,
    );
    return body;
  }

  static (CadVec3, CadVec3) _axes(CadEllipse e) =>
      (e.majorAxis, e.normal.normalized().cross(e.majorAxis) * e.ratio);

  /// [entities] and the elements for each. The outline of an area is one
  /// element with its fill, as a filled element always shows its own.
  Iterable<(List<_Node>?, CadEntity)> _encodeAll(
    _Space s,
    List<CadEntity> entities,
  ) sync* {
    final outlined = Set<CadEntity>.identity();
    final outlines = Map<CadHatch, CadEntity>.identity();
    for (final h in entities.whereType<CadHatch>()) {
      if (h.loops.length != 1 || !h.normal.isUnitZ) continue;
      for (final e in entities) {
        if (e.props.layer != h.props.layer || outlined.contains(e)) continue;
        final path = switch (e) {
          CadPolyline(closed: true) => _world(e),
          CadCircle() || CadEllipse() => (DgnPath()..add(_ellipse(e)!)).loop(),
          _ => null,
        };
        if (path == null || !_sameArea(path, h)) continue;
        outlined.add(e);
        outlines[h] = e;
        break;
      }
    }
    for (final e in entities) {
      if (outlined.contains(e)) continue;
      yield (
        e is CadHatch ? _newHatch(s, e, outline: outlines[e]) : _encode(s, e),
        e,
      );
    }
  }

  static bool _sameArea(List<CadPolylineVertex> path, CadHatch h) =>
      path.isNotEmpty &&
      path.every((v) => (v.z - h.elevation).abs() < 1e-9) &&
      (_sameLoop(path, h.loops.single) ||
          switch ((_circle(path), _circle(h.loops.single))) {
            ((final a, final p), (final b, final q)) =>
              (a.x - b.x).abs() + (a.y - b.y).abs() + (p - q).abs() <= 1e-8 * p,
            _ => false,
          });

  /// Elements that draw [e], or null when there is no way to write it.
  List<_Node>? _encode(_Space s, CadEntity e, [int depth = 0]) {
    final p = e.props;
    CadVec3 uor(CadVec3 v) => CadVec3(v.x, v.y, s.is3d ? v.z : 0) * s.scale;
    if (!s.is3d && !_isFlat(e)) _count(simplified, 'ELEVATION');
    switch (e) {
      case CadPoint(:final position):
        final at = uor(position);
        return [
          _points(s, p, [at, at], closed: false),
        ];
      case CadLine(:final start, :final end):
        return [
          _points(s, p, [uor(start), uor(end)], closed: false),
        ];
      case CadPolyline(:final vertices):
        if (vertices.isEmpty) return const [];
        if (e.constantWidth > 0 ||
            vertices.any((v) => v.startWidth > 0 || v.endWidth > 0)) {
          _count(simplified, 'POLYLINE');
        }
        final w = _world(e);
        if (w == null) return null;
        final path = w.length == 1 ? [w.first, w.first] : w;
        return [
          _path(s, p, [for (final v in path) _uor(s, v)], closed: e.closed),
        ];
      case CadCircle() || CadArc() || CadEllipse():
        final c = _ellipse(e)!;
        final (x, y) = _axes(c);
        return [
          _arc(
            s,
            p,
            center: uor(c.center),
            x: uor(x),
            y: uor(y),
            start: c.startParam,
            sweep: c.endParam - c.startParam,
          ),
        ];
      case CadText():
        return _newText(s, e);
      case CadMText():
        _count(simplified, 'MTEXT');
        return [for (final t in _lines(e)) ...?_newText(s, t)];
      case CadSpline():
        return _newSpline(s, e);
      case CadSolid(:final corners, :final normal):
        final (x, y, z) = ocsAxes(normal);
        final at = [
          for (final i in const [0, 1, 3, 2])
            uor(x * corners[i].x + y * corners[i].y + z * corners[i].z),
        ];
        return [
          _points(
            s,
            p,
            at,
            closed: true,
            linkages: [_fillLinkage(_color(p.color))],
          ),
        ];
      case CadFace(:final corners):
        return [_points(s, p, corners.map(uor).toList(), closed: true)];
      case CadHatch():
        return _newHatch(s, e);
      case CadLeader(:final vertices):
        if (vertices.length < 2) return const [];
        _count(simplified, 'LEADER');
        final line = e.splined
            ? splinePoints(CadSpline(p, degree: 3, fitPoints: vertices))
            : vertices;
        final dir = (vertices[1] - vertices[0]).normalized() * e.arrowSize;
        final side = CadVec3(-dir.y, dir.x) * (1 / 6);
        return [
          _points(s, p, line.map(uor).toList(), closed: false),
          if (e.drawsArrow)
            _points(
              s,
              p,
              [
                uor(vertices[0]),
                uor(vertices[0] + dir + side),
                uor(vertices[0] + dir - side),
              ],
              closed: true,
              linkages: [_fillLinkage(_color(p.color))],
            ),
        ];
      case CadDimension(:final picture):
        _count(simplified, 'DIMENSION');
        return _parts(s, p, picture, '', depth);
      case CadInsert():
        return _newInsert(s, e, depth);
      case _:
        return null;
    }
  }

  /// [parts] of a block, or of a dimension, as one cell. Layer 0 and
  /// ByBlock in them mean those of [p].
  List<_Node>? _parts(
    _Space s,
    CadEntityProps p,
    List<CadEntity> parts,
    String name,
    int depth,
  ) {
    if (depth > 8) return null;
    final out = <_Node>[];
    for (final e in parts) {
      final q = e.props;
      final made = _encode(
        s,
        _withProps(
          e,
          CadEntityProps(
            layer: q.layer == '0' ? p.layer : q.layer,
            color: q.color is CadByBlock ? p.color : q.color,
            linetype: q.linetype.isByBlock ? p.linetype : q.linetype,
            linetypeScale: q.linetypeScale,
            lineweight: q.lineweight == CadLineweight.byBlock
                ? p.lineweight
                : q.lineweight,
          ),
        ),
        depth + 1,
      );
      if (made == null) {
        _count(unsaved, _kind(e));
      } else {
        out.addAll(made);
      }
    }
    return out.isEmpty ? const [] : [_cell(s, p, out, name)];
  }

  List<_Node>? _newText(_Space s, CadText t) {
    final (plain, underlined) = _plain(t.text);
    if (plain.trim().isEmpty) return const [];
    final string = _string(plain);
    final (at, width) = _textPlace(t, plain);
    final size = s.scale / DgnV8Reader._textUnit;
    final font = _font(t.style);
    if (font < 0 && _isOwnStyle(t.style)) _count(simplified, 'STYLE');
    final z = s.is3d;
    final settings = _Bytes(Uint8List(40));
    settings
      ..u16(0, 0x1013)
      ..u16(2, 0x80D4)
      ..u16(
        4,
        0x8200 | (underlined ? 0x0004 : 0) | (t.oblique != 0 ? 0x0008 : 0),
      )
      ..u16(8, _isBold(t.style) ? 0x8000 : 0)
      ..f64(0x0C, t.oblique)
      ..u32(0x14, 1252)
      ..u32(0x18, string.length);
    final (x, y, _) = ocsAxes(t.normal);
    final cos = math.cos(t.rotation), sin = math.sin(t.rotation);
    final body = z ? 0xCA : 0xAA;
    return [
      () {
        final n = _new(
          s,
          _T.text,
          t.props,
          body + string.length,
          linkages: [settings.b],
          fill: (b) {
            b
              ..u16(0x68, font >= 0 ? font : _anyFont)
              // The lower left corner, which is what the origin is.
              ..u16(0x6C, 2)
              ..u16(0x6E, string.length)
              ..f64(0x70, t.height * t.widthFactor * size)
              ..f64(0x78, t.height * size)
              ..f64(0x80, width * s.scale)
              ..f64(0x88, t.height * s.scale)
              ..b.setRange(body, body + string.length, string);
            if (z) {
              _DgnAxes.write(b, 0x90, x * cos + y * sin, y * cos - x * sin);
              b.point(0xB0, at * s.scale, true);
            } else {
              b
                ..f64(0x90, t.rotation)
                ..point(0x98, at * s.scale, false);
            }
          },
        );
        if (z) {
          final o = at * s.scale;
          final reach = CadVec3(1, 1) * ((width + t.height) * s.scale);
          n.edit(_Range(o - reach, o + reach).write);
        }
        return n;
      }(),
    ];
  }

  /// The font most of the drawing's own texts are in, for a new one whose
  /// style the file doesn't have.
  late final int _anyFont = () {
    final uses = <int, int>{};
    for (final m in reader._models) {
      void visit(_El e) {
        if (e.type == _T.text) {
          uses.update(e.u16(0x68), (n) => n + 1, ifAbsent: () => 1);
        }
        e.children.forEach(visit);
      }

      m.graphics.forEach(visit);
    }
    if (uses.isEmpty) return reader._fontStyles.keys.firstOrNull ?? 1;
    return uses.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }();

  /// The lines of a multi-line text, each as text of its own.
  static Iterable<CadText> _lines(CadMText m) sync* {
    final plain = m.text
        .replaceAll(r'\~', ' ')
        .replaceAll(RegExp(r'\\[ACFHQTWacfhqtwp][^;]*;'), '')
        .replaceAllMapped(RegExp(r'\\S([^;]*);'), (m) => m[1]!)
        .replaceAll(RegExp(r'\\[LlOoKk]'), '')
        .replaceAllMapped(RegExp(r'(?<!\\)[{}]'), (_) => '')
        .replaceAllMapped(RegExp(r'\\([{}\\])'), (m) => m[1]!);
    final lines = <String>[];
    for (final paragraph in plain.split(RegExp(r'\\P|\n'))) {
      var line = '';
      for (final word in paragraph.split(' ')) {
        final longer = line.isEmpty ? word : '$line $word';
        if (m.width > 0 &&
            line.isNotEmpty &&
            approximateTextWidth(longer) * m.height > m.width) {
          lines.add(line);
          line = word;
        } else {
          line = longer;
        }
      }
      lines.add(line);
    }
    final x = m.xAxis.normalized();
    final y = m.normal.normalized().cross(x);
    final step = m.height * 5 / 3;
    final tall = m.height + step * (lines.length - 1);
    final row = (m.attachment - 1) ~/ 3, column = (m.attachment - 1) % 3;
    final top = tall * row / 2 - m.height;
    for (final (i, line) in lines.indexed) {
      final at = m.position + y * (top - step * i);
      yield CadText(
        m.props,
        text: line,
        position: at,
        alignPoint: at,
        height: m.height,
        rotation: math.atan2(x.y, x.x),
        hAlign: const [
          CadTextHAlign.left,
          CadTextHAlign.center,
          CadTextHAlign.right,
        ][column],
        style: m.style,
      );
    }
  }

  List<_Node>? _newSpline(_Space s, CadSpline given) {
    var c = given;
    if (c.controlPoints.length < 2) c = splineThroughFitPoints(c) ?? c;
    final n = c.controlPoints.length;
    CadVec3 uor(CadVec3 v) => CadVec3(v.x, v.y, s.is3d ? v.z : 0) * s.scale;
    final order = c.degree + 1;
    if (n < order ||
        c.degree < 1 ||
        c.degree > 14 ||
        c.closed ||
        n > _maxPoints ||
        c.knots.length != n + order ||
        c.weights.any((w) => w != c.weights.first)) {
      // How weights are stored isn't certain, so draw it with short lines.
      _count(simplified, 'SPLINE');
      final pts = splinePoints(c);
      if (pts.length < 2) return null;
      return [
        _path(s, c.props, [
          for (final v in pts.map(uor)) CadPolylineVertex(v.x, v.y, z: v.z),
        ], closed: false),
      ];
    }
    final z = s.is3d;
    final size = z ? 24 : 16;
    final poles = _new(
      s,
      _T.bsplinePoles,
      c.props,
      0x70 + n * size,
      fill: (b) {
        b.u32(0x68, n);
        for (final (i, v) in c.controlPoints.indexed) {
          b.point(0x70 + i * size, uor(v), z);
        }
      },
    );
    final knots = _Node(Uint8List(0x20 + c.knots.length * 8), s.stream);
    knots.edit((b) {
      b
        ..u32(0, _T.bsplineKnots | 0x00C00000)
        ..u32(4, b.b.length ~/ 2)
        ..u32(8, b.b.length ~/ 2)
        ..i64(16, nextId++)
        ..f64(24, _now);
      for (final (i, v) in c.knots.indexed) {
        b.f64(0x20 + i * 8, v);
      }
    });
    return [
      _group(
        s,
        _T.bsplineCurve,
        c.props,
        0x78,
        [knots, poles],
        fill: (b, _) {
          b
            // Bit 0x20 is on every curve in the samples: draw the curve.
            ..b[0x6C] = (order - 2) | 0x20
            ..b[0x6F] = 0x08
            ..u32(0x70, n)
            ..u32(0x74, c.knots.length);
          _rangeOf(poles)!.write(b);
        },
      ),
    ];
  }

  static CadPolylineVertex _uor(_Space s, CadPolylineVertex v) =>
      CadPolylineVertex(
        v.x * s.scale,
        v.y * s.scale,
        z: s.is3d ? v.z * s.scale : 0,
        bulge: v.bulge,
      );

  /// [h] as elements that are filled or hatched. They show an outline too:
  /// that of [outline], or else one as thin as can be.
  List<_Node>? _newHatch(_Space s, CadHatch h, {CadEntity? outline}) {
    final p =
        outline?.props ??
        CadEntityProps(
          layer: h.props.layer,
          color: h.props.color,
          linetype: const CadLinetypeRef.named('Continuous'),
          lineweight: 0,
        );
    if (!h.normal.isUnitZ || (!h.solid && (h.patternLines.isEmpty || s.is3d))) {
      return null;
    }
    if (h.patternLines.any((l) => l.dashes.isNotEmpty)) {
      _count(simplified, 'HATCH');
    }
    final loops = [
      for (final l in h.loops)
        if (l.length > 2 || (l.length == 2 && l.any((v) => v.bulge != 0)))
          [
            for (final v in l)
              _uor(
                s,
                CadPolylineVertex(v.x, v.y, z: h.elevation, bulge: v.bulge),
              ),
          ],
    ];
    if (loops.isEmpty) return const [];
    // How many other loops each one is inside. An even number is an area,
    // cut by the loops one deeper that are in it.
    bool inside(List<CadPolylineVertex> a, List<CadPolylineVertex> b) =>
        !identical(a, b) && _contains(b, a.first);
    final depth = [
      for (final a in loops) loops.where((b) => inside(a, b)).length,
    ];
    final color = _color(h.props.color);
    final out = <_Node>[];
    for (final (i, outer) in loops.indexed) {
      if (depth[i].isOdd) continue;
      final holes = [
        for (final (k, l) in loops.indexed)
          if (depth[k] == depth[i] + 1 && inside(l, outer)) l,
      ];
      for (final line
          in h.solid ? const <CadHatchLine?>[null] : h.patternLines) {
        final area = _path(
          s,
          p,
          outer,
          closed: true,
          linkages: [
            if (line == null)
              _fillLinkage(color)
            else
              _hatchLinkage(s, h, line),
          ],
        );
        if (line != null) {
          final base = CadVec3(line.base.x, line.base.y) * s.scale;
          area.edit((b) => _moveHatch(area.el, b, base, _Move.none));
        }
        out.add(
          holes.isEmpty
              ? area
              : _cell(s, p, [
                  area,
                  for (final l in holes)
                    _path(s, p, l, closed: true, hole: true),
                ], ''),
        );
      }
    }
    return out;
  }

  /// Hatching along [line], still to be placed.
  Uint8List _hatchLinkage(_Space s, CadHatch h, CadHatchLine line) {
    final spacing =
        (line.offset.y * math.cos(line.angle) -
                line.offset.x * math.sin(line.angle))
            .abs();
    final b = _Bytes(Uint8List(96));
    b
      ..u16(0, 0x102F)
      ..u16(2, 0x7D28)
      ..u32(4, 0x81B83)
      ..f64(0x08, spacing * s.scale)
      ..f64(0x10, line.angle)
      ..i32(0x18, 0)
      ..u32(0x1C, _weight(h.props.lineweight))
      ..u32(0x20, _color(h.props.color))
      ..f64(0x24, 1)
      ..f64(0x3C, 1);
    return b.b;
  }

  static bool _contains(List<CadPolylineVertex> loop, CadPolylineVertex p) {
    var inside = false;
    for (var i = 0, j = loop.length - 1; i < loop.length; j = i++) {
      final a = loop[i], b = loop[j];
      if ((a.y > p.y) != (b.y > p.y) &&
          p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
        inside = !inside;
      }
    }
    return inside;
  }

  List<_Node>? _newInsert(_Space s, CadInsert e, int depth) {
    final block = drawing.block(e.block);
    if (block == null || !e.normal.isUnitZ || e.clip.isNotEmpty) return null;
    if (e.columns * e.rows > 1000) return null;
    final def = reader._sharedDefs.entries
        .where((d) => reader._sharedBlockName(d.key) == e.block)
        .firstOrNull;
    final cos = math.cos(e.rotation), sin = math.sin(e.rotation);
    final out = <_Node>[];
    for (var c = 0; c < math.max(1, e.columns); c++) {
      for (var r = 0; r < math.max(1, e.rows); r++) {
        final dx = c * e.columnSpacing, dy = r * e.rowSpacing;
        final at =
            e.position + CadVec3(dx * cos - dy * sin, dx * sin + dy * cos);
        if (def != null) {
          final n = _new(
            s,
            _T.sharedCell,
            e.props,
            0x100,
            linkages: [_stringLinkage(1, def.key)],
            fill: (b) {
              b
                ..u16(0x6E, 1)
                ..b.setRange(
                  0x70,
                  0xA0,
                  Uint8List.sublistView(nodes[def.value]!.bytes, 0x70),
                );
            },
          );
          _placeCell(n, _movedTo(e, at), s);
          out.add(n);
          continue;
        }
        if (block.name.startsWith('*Model_') ||
            block.name.startsWith('*Ref[')) {
          return null;
        }
        final sx = e.scale.x, sy = e.scale.y;
        if (sx == 0 || (sx.abs() - sy.abs()).abs() > 1e-9 * sx.abs()) {
          return null;
        }
        final base = block.basePoint;
        final m = _Move(cos * sx, -sin * sy, sin * sx, cos * sy, 0, 0);
        final shift = at - m.map(base);
        final parts = _parts(
          s,
          e.props,
          block.entities,
          block.isAnonymous ? '' : block.name,
          depth,
        );
        if (parts == null) return null;
        for (final n in parts) {
          if (!_apply(
            n,
            _Move(m.a, m.b, m.c, m.d, shift.x, shift.y).inUnits(s.scale),
          )) {
            return null;
          }
          out.add(n);
        }
      }
    }
    for (final a in e.shownAttributes) {
      out.addAll(_newText(s, a) ?? const []);
    }
    return out;
  }

  static CadInsert _movedTo(CadInsert e, CadVec3 at) => CadInsert(
    e.props,
    block: e.block,
    position: at,
    scale: e.scale,
    rotation: e.rotation,
  );

  /// Writes the matrix, origin and range of shared cell [n].
  static void _placeCell(_Node n, CadInsert i, _Space s) {
    final cos = math.cos(i.rotation), sin = math.sin(i.rotation);
    final e = n.el;
    final k = s.scale;
    final m = _Move(
      cos * i.scale.x * k,
      -sin * i.scale.y * k,
      sin * i.scale.x * k,
      cos * i.scale.y * k,
      i.position.x * k,
      i.position.y * k,
    );
    // The definition's own box, from its origin.
    final box = _Range(
      CadVec3(e.f64(0x70), e.f64(0x78)),
      CadVec3(e.f64(0x88), e.f64(0x90)),
    );
    final range = _Range.of([for (final c in box.corners) m.map(c)]);
    n.edit((b) {
      b
        ..f64(0xA0, m.a)
        ..f64(0xA8, m.b)
        ..f64(0xB8, m.c)
        ..f64(0xC0, m.d)
        ..f64(0xE0, i.scale.z * k)
        ..point(0xE8, i.position * k, e.is3d);
      range.write(b);
    });
  }

  // --- the result ---

  /// Reads the new file, which has to have the same models and objects in
  /// it as were written.
  void _check(Uint8List bytes, List<_Space> spaces) {
    final CadDrawing again;
    try {
      again = DgnV8Reader(bytes, references: data.references).read();
    } on Object catch (e) {
      throw DgnSaveException('the new file could not be read back: $e');
    }
    for (final s in spaces) {
      final made = <CadEntity>[];
      reader
        .._scale = s.scale
        .._ltScale = s.lineScale;
      for (final n in s.roots) {
        if (!n.removed) reader._convertOne(_withoutRemoved(n).el, made);
      }
      final expected = reader._inOrder(made);
      final references = data.lists[s.block]!
          .takeWhile((e) => e is CadInsert && _isReference(e.block))
          .length;
      final read = again.blocks[s.block]?.entities.skip(references).toList();
      if (read == null || read.length != expected.length) {
        throw DgnSaveException('the new file reads differently: ${s.block}');
      }
      for (final (i, e) in read.indexed) {
        if (!_alike(e, expected[i])) {
          throw DgnSaveException('the new file reads differently: ${s.block}');
        }
      }
    }
  }

  static bool _isReference(String block) =>
      block.startsWith('*Model_') || block.startsWith('*Ref[');

  static _Node _withoutRemoved(_Node n) {
    final out = _Node(n.bytes, n.stream);
    for (final c in n.children) {
      if (!c.removed) out.add(_withoutRemoved(c));
    }
    return out;
  }
}

/// Axes as the quaternion V8 stores: see [DgnV8Reader._quat].
abstract final class _DgnAxes {
  static (CadVec3, CadVec3, CadVec3) of(_El e, int at) =>
      DgnV8Reader._quat(e, at);

  /// Stores the directions [x] and [y], which are at a right angle.
  static void write(_Bytes b, int at, CadVec3 x, CadVec3 y) {
    final i = x.normalized();
    final k = i.cross(y).normalized();
    final j = k.cross(i);
    // Of the four ways to get it, the one that divides by the largest.
    final ways = [
      i.x + j.y + k.z,
      i.x - j.y - k.z,
      j.y - i.x - k.z,
      k.z - i.x - j.y,
    ];
    final best = ways.indexOf(ways.reduce(math.max));
    final r = math.sqrt(1 + ways[best]) / 2, f = 1 / (4 * r);
    final (w, qx, qy, qz) = switch (best) {
      0 => (r, (j.z - k.y) * f, (k.x - i.z) * f, (i.y - j.x) * f),
      1 => ((j.z - k.y) * f, r, (i.y + j.x) * f, (k.x + i.z) * f),
      2 => ((k.x - i.z) * f, (i.y + j.x) * f, r, (j.z + k.y) * f),
      _ => ((i.y - j.x) * f, (k.x + i.z) * f, (j.z + k.y) * f, r),
    };
    b
      ..f64(at, w)
      ..f64(at + 8, -qx)
      ..f64(at + 16, -qy)
      ..f64(at + 24, -qz);
  }
}

/// [e], which must be a circle, an arc or an ellipse, as an ellipse with a
/// sweep of at most one turn.
CadEllipse? _ellipse(CadEntity e) {
  CadEllipse round(CadVec3 c, double r, CadVec3 n, double a, double b) {
    final (x, y, z) = ocsAxes(n);
    return CadEllipse(
      e.props,
      center: x * c.x + y * c.y + z * c.z,
      majorAxis: x * r,
      ratio: 1,
      startParam: a,
      endParam: b,
      normal: z,
    );
  }

  double after(double a, double b) {
    final sweep = (b - a) % (2 * math.pi);
    return a + (sweep <= 1e-12 ? 2 * math.pi : sweep);
  }

  switch (e) {
    case CadCircle(:final center, :final radius, :final normal):
      return round(center, radius, normal, 0, 2 * math.pi);
    case CadArc(:final center, :final radius, :final normal):
      return round(
        center,
        radius,
        normal,
        e.startAngle,
        after(e.startAngle, e.endAngle),
      );
    case CadEllipse(:final startParam, :final endParam):
      return CadEllipse(
        e.props,
        center: e.center,
        majorAxis: e.majorAxis,
        ratio: e.ratio,
        startParam: startParam,
        endParam: after(startParam, endParam),
        normal: e.normal,
      );
    case _:
      return null;
  }
}

/// The vertices of [p] in WCS with their bulges as seen from above; null
/// where a tilted plane has arcs.
List<CadPolylineVertex>? _world(CadPolyline p) {
  if (p.is3d) return p.vertices;
  final (x, y, z) = ocsAxes(p.normal);
  final level = z.x.abs() < 1e-9 && z.y.abs() < 1e-9;
  if (!level && p.vertices.any((v) => v.bulge != 0)) return null;
  return [
    for (final v in p.vertices)
      () {
        final q = x * v.x + y * v.y + z * p.elevation;
        return CadPolylineVertex(
          q.x,
          q.y,
          z: q.z,
          bulge: z.z < 0 ? -v.bulge : v.bulge,
        );
      }(),
  ];
}

/// Points that pin down where [e] is: what a move takes from one version of
/// it to another, in order.
List<CadVec3> _anchors(CadEntity e) {
  switch (e) {
    case CadPoint(:final position):
      return [position];
    case CadLine(:final start, :final end):
      return [start, end];
    case CadPolyline():
      return [for (final v in _world(e) ?? e.vertices) CadVec3(v.x, v.y, v.z)];
    case CadCircle() || CadArc() || CadEllipse():
      final c = _ellipse(e)!;
      final minor = c.normal.normalized().cross(c.majorAxis) * c.ratio;
      return [
        c.center,
        c.center + c.majorAxis,
        c.center - minor,
        c.center + minor,
      ]..length = 2;
    case CadText(:final position, :final rotation, :final height):
      return [
        position,
        position + CadVec3(math.cos(rotation), math.sin(rotation)) * height,
      ];
    case CadMText(:final position):
      return [position];
    case CadSpline(:final controlPoints, :final fitPoints):
      return controlPoints.isEmpty ? fitPoints : controlPoints;
    case CadHatch(:final loops, :final elevation):
      return [
        for (final l in loops)
          for (final v in l) CadVec3(v.x, v.y, elevation),
      ];
    case CadInsert(:final position, :final rotation, :final scale):
      final x = CadVec3(math.cos(rotation), math.sin(rotation));
      return [
        position,
        position + x * scale.x,
        position + CadVec3(-x.y, x.x) * scale.y,
      ];
    case CadDimension(:final points):
      return points;
    case CadLeader(:final vertices):
      return vertices;
    case CadSolid(:final corners) || CadFace(:final corners):
      return corners;
    case _:
      return const [];
  }
}

/// Whether [a] and [b] draw the same shape in the same place. Colours and
/// the like are written as given, so they aren't compared.
bool _alike(CadEntity a, CadEntity b) {
  bool near(double p, double q) =>
      (p - q).abs() <= 1e-8 * (1 + p.abs() + q.abs());
  bool at(CadVec3 p, CadVec3 q) {
    final reach = 1e-8 * (1 + p.length + q.length);
    return (p - q).length <= reach;
  }

  bool all(List<CadVec3> p, List<CadVec3> q) {
    if (p.length != q.length) return false;
    for (var i = 0; i < p.length; i++) {
      if (!at(p[i], q[i])) return false;
    }
    return true;
  }

  bool turned(double p, double q) => (math.sin((p - q) / 2)).abs() < 1e-8;

  final ea = _ellipse(a), eb = _ellipse(b);
  if (ea != null || eb != null) {
    if (ea == null || eb == null) return false;
    CadVec3 on(CadEllipse e, double t) =>
        e.center +
        e.majorAxis * math.cos(t) +
        e.normal.normalized().cross(e.majorAxis) * (e.ratio * math.sin(t));
    if (!at(ea.center, eb.center)) return false;
    double sweep(CadEllipse e) => e.endParam - e.startParam;
    if (!near(sweep(ea), sweep(eb))) return false;
    if (sweep(ea) > 2 * math.pi - 1e-6) {
      final x = ea.majorAxis, y = eb.majorAxis;
      return near(x.length, y.length) &&
          near(ea.ratio, eb.ratio) &&
          ((ea.ratio - 1).abs() < 1e-8 ||
              (x.normalized().dot(y.normalized()).abs() - 1).abs() < 1e-8);
    }
    final p = on(ea, ea.startParam), q = on(ea, ea.endParam);
    final r = on(eb, eb.startParam), t = on(eb, eb.endParam);
    final m = (ea.startParam + ea.endParam) / 2;
    final n = (eb.startParam + eb.endParam) / 2;
    return at(on(ea, m), on(eb, n)) &&
        ((at(p, r) && at(q, t)) || (at(p, t) && at(q, r)));
  }
  switch ((a, b)) {
    case (final CadPolyline p, final CadPolyline q):
      final v = _world(p), w = _world(q);
      if (p.closed != q.closed || v == null || w == null) return false;
      if (q.constantWidth > 0 || w.any((v) => v.startWidth > 0)) return false;
      if (!all(_anchors(p), _anchors(q))) return false;
      for (var i = 0; i < v.length; i++) {
        if (!near(v[i].bulge, w[i].bulge)) return false;
      }
      return true;
    case (final CadText p, final CadText q):
      return p.text == q.text &&
          at(p.position, q.position) &&
          near(p.height, q.height) &&
          near(p.widthFactor, q.widthFactor) &&
          near(p.oblique, q.oblique) &&
          turned(p.rotation, q.rotation) &&
          p.style == q.style &&
          p.hAlign == q.hAlign &&
          p.vAlign == q.vAlign;
    case (final CadHatch p, final CadHatch q):
      if (p.solid != q.solid || p.loops.isEmpty || q.loops.isEmpty) {
        return false;
      }
      // A cell cuts holes in it that the element alone doesn't have.
      if (!near(p.elevation, q.elevation) ||
          !_sameLoop(p.loops.first, q.loops.first)) {
        return false;
      }
      if (p.patternLines.length != q.patternLines.length) return false;
      for (final (i, l) in p.patternLines.indexed) {
        final m = q.patternLines[i];
        final across = CadVec3(-math.sin(l.angle), math.cos(l.angle));
        final gap = l.offset.dot(across).abs();
        final apart = (l.base - m.base).dot(across) / gap;
        if ((math.sin(l.angle - m.angle)).abs() > 1e-8 ||
            !near(gap, m.offset.dot(across).abs()) ||
            (apart - apart.round()).abs() > 1e-5) {
          return false;
        }
      }
      return true;
    case (final CadSpline p, final CadSpline q):
      if (p.degree != q.degree || p.knots.length != q.knots.length) {
        return false;
      }
      return all(p.controlPoints, q.controlPoints);
    case (final CadInsert p, final CadInsert q):
      return p.block == q.block && all(_anchors(p), _anchors(q));
    case (final CadDimension p, final CadDimension q):
      final x = p.textPosition, y = q.textPosition;
      return p.kind == q.kind &&
          p.text == q.text &&
          p.label == q.label &&
          all(p.points, q.points) &&
          p.textMoved == q.textMoved &&
          (!p.textMoved || x == null || y == null || at(x, y));
    case (CadPoint(), CadPoint()) || (CadLine(), CadLine()):
      return all(_anchors(a), _anchors(b));
    case _:
      return false;
  }
}

/// [e] with other properties, for the parts of a block.
CadEntity _withProps(CadEntity e, CadEntityProps p) => switch (e) {
  CadPoint() => CadPoint(p, position: e.position),
  CadLine() => CadLine(p, start: e.start, end: e.end),
  CadPolyline() => CadPolyline(
    p,
    vertices: e.vertices,
    closed: e.closed,
    is3d: e.is3d,
    elevation: e.elevation,
    constantWidth: e.constantWidth,
    normal: e.normal,
  ),
  CadCircle() || CadArc() || CadEllipse() => () {
    final c = _ellipse(e)!;
    return CadEllipse(
      p,
      center: c.center,
      majorAxis: c.majorAxis,
      ratio: c.ratio,
      startParam: c.startParam,
      endParam: c.endParam,
      normal: c.normal,
    );
  }(),
  CadText() => CadText(
    p,
    text: e.text,
    position: e.position,
    height: e.height,
    alignPoint: e.alignPoint,
    rotation: e.rotation,
    widthFactor: e.widthFactor,
    oblique: e.oblique,
    hAlign: e.hAlign,
    vAlign: e.vAlign,
    style: e.style,
    normal: e.normal,
  ),
  CadMText() => CadMText(
    p,
    text: e.text,
    position: e.position,
    height: e.height,
    xAxis: e.xAxis,
    width: e.width,
    attachment: e.attachment,
    style: e.style,
    normal: e.normal,
  ),
  CadSpline() => CadSpline(
    p,
    degree: e.degree,
    knots: e.knots,
    controlPoints: e.controlPoints,
    weights: e.weights,
    fitPoints: e.fitPoints,
    startTangent: e.startTangent,
    endTangent: e.endTangent,
    spacing: e.spacing,
    closed: e.closed,
  ),
  CadSolid() => CadSolid(p, corners: e.corners, normal: e.normal),
  CadFace() => CadFace(p, corners: e.corners, hiddenEdges: e.hiddenEdges),
  CadHatch() => CadHatch(
    p,
    loops: e.loops,
    solid: e.solid,
    pattern: e.pattern,
    patternLines: e.patternLines,
    elevation: e.elevation,
    normal: e.normal,
  ),
  CadInsert() => CadInsert(
    p,
    block: e.block,
    position: e.position,
    scale: e.scale,
    rotation: e.rotation,
    columns: e.columns,
    rows: e.rows,
    columnSpacing: e.columnSpacing,
    rowSpacing: e.rowSpacing,
    attributes: e.attributes,
    normal: e.normal,
    clip: e.clip,
  ),
  CadDimension() => e.copyWith(props: p),
  _ => e,
};

/// Whether two loops are the same outline, wherever each one starts and
/// whichever way it goes.
bool _sameLoop(List<CadPolylineVertex> a, List<CadPolylineVertex> b) {
  final n = a.length;
  if (n != b.length) return false;
  bool at(CadPolylineVertex p, CadPolylineVertex q) {
    final reach = 1e-8 * (1 + p.x.abs() + p.y.abs() + q.x.abs() + q.y.abs());
    return (p.x - q.x).abs() <= reach && (p.y - q.y).abs() <= reach;
  }

  bool follows(int from, int step) {
    for (var i = 0; i < n; i++) {
      final k = (from + i * step) % n;
      if (!at(a[i], b[k])) return false;
      // A bulge belongs to the side after its vertex.
      final bulge = step > 0 ? b[k].bulge : -b[(k - 1) % n].bulge;
      if ((a[i].bulge - bulge).abs() > 1e-8) return false;
    }
    return true;
  }

  for (var k = 0; k < n; k++) {
    if (at(a.first, b[k]) && (follows(k, 1) || follows(k, -1))) return true;
  }
  return n == 0;
}

/// The centre and radius of [loop] when it is a circle in arcs.
(CadVec3, double)? _circle(List<CadPolylineVertex> loop) {
  (CadVec3, double)? all;
  var turn = 0.0;
  for (var i = 0; i < loop.length; i++) {
    final a = loop[i], b = loop[(i + 1) % loop.length];
    if (a.bulge == 0) return null;
    final (c, r) = _arcOf(a, b);
    all ??= (c, r);
    if (!((all.$1 - c).length + (all.$2 - r).abs() <= 1e-8 * r)) return null;
    turn += 4 * math.atan(a.bulge);
  }
  return (turn.abs() - 2 * math.pi).abs() < 1e-8 ? all : null;
}

/// The centre and radius of the arc from [a], which has a bulge, to [b].
(CadVec3, double) _arcOf(CadPolylineVertex a, CadPolylineVertex b) {
  final dx = b.x - a.x, dy = b.y - a.y;
  // The centre is on the chord's perpendicular through its middle.
  final off = (1 - a.bulge * a.bulge) / (4 * a.bulge);
  final c = CadVec3(
    (a.x + b.x) / 2 - dy * off,
    (a.y + b.y) / 2 + dx * off,
    a.z,
  );
  return (c, math.sqrt(math.pow(a.x - c.x, 2) + math.pow(a.y - c.y, 2)));
}
