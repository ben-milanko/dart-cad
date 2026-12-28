import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'bit_reader.dart';

/// The types of a solid that keeps its history, and of each step of one.
const solidWithHistory = 'MCSPARAMETRIC3DSOLID';
const solidHistoryStep = 'MCSNOGRAPHICOBJECT';

/// The type of a 2D view of such solids.
const solidView = 'MCSDRAWINGVIEW3DSOLID';

/// The types of all that a history is made of. The last two are the outlines
/// that cut-outs are made with, and the sketches those are from.
const solidHistoryParts = {
  solidHistoryStep,
  'MCSSKETCHPROFILE',
  'MCSPLANARSKETCH',
};

/// Reads the history of a solid made with nanoCAD's 3D tools: its sheet,
/// bends, cut-outs and so on, in order. [solid] is what the solid's object
/// ([solidWithHistory]) holds and [others] what the objects with its steps and
/// sizes do ([solidHistoryParts]), each from after the common header.
///
/// Nothing describes these, so this goes by what real drawings hold. Each
/// has a stream of values that all start with a byte for their type, after a
/// 28 byte header of its own; values are nested by whole streams inside one
/// another. An object starts with its id and, before its own values, lists the
/// ids of those it depends on: a solid its steps, a step its sizes. What isn't
/// understood is left out.
List<CadFeature> readSolidHistory(Uint8List solid, SolidSteps others) {
  final base = _Object.read(solid);
  if (base == null) return const [];
  final byId = others._byId;
  final sizes = <CadFeatureSize>[], steps = <CadFeature>[];
  for (final id in base.uses) {
    final o = byId[id];
    if (o == null) continue;
    if (o.size case final size?) {
      sizes.add(size);
    } else if (_step(o, byId) case final step?) {
      steps.add(step);
    }
  }
  final sheet = sizes.any((s) => s.name == 'Thickness');
  return [
    CadFeature(
      name: base.name ?? '',
      kind: sheet ? CadFeatureKind.sheet : CadFeatureKind.other,
      sizes: sizes,
    ),
    ...steps,
  ];
}

/// The objects of a drawing that the histories of its solids name. They are
/// read once for all the solids, when the first history is.
class SolidSteps {
  SolidSteps(this._stored);

  final Iterable<Uint8List> _stored;
  late final Map<String, _Object> _byId = {
    for (final o in _stored.map(_Object.read).nonNulls) o.id: o,
  };
}

/// The solids of a drawing by the ids that its views name them with. They are
/// read once for all the views, when the first view is.
class SolidIds {
  SolidIds(this._stored);

  /// What the object of each solid holds, by the name of its block.
  final Map<String, Uint8List> _stored;
  late final Map<String, String> _blocks = {
    for (final MapEntry(key: name, value: data) in _stored.entries)
      ?_Object.read(data)?.id: name,
  };
}

/// How a 2D view ([solidView]) looks at its solids, from what its object holds
/// after the common header.
///
/// It names its solids, each with a box and what is known of its edges. Then
/// come three frames, each an origin with the directions of X and Y: where the
/// view is on the plane it is drawn on, where that is in the model, and where
/// the view it was made from is. The size is always the solid's own in the
/// drawings this was worked out from, and which lines show is only in the
/// picture.
class SolidViewPlace {
  SolidViewPlace._(
    this.at,
    this._origin,
    this._x,
    this._y,
    this._solids,
    this._isSection,
  );

  /// Null when it can't be told.
  static SolidViewPlace? read(Uint8List view) {
    final o = _Object.read(view);
    if (o == null || o.frames.isEmpty) return null;
    final [(at, ax, ay), (origin, x, y), _] = o.frames;
    bool square(CadVec3 a, CadVec3 b) =>
        (a.length - 1).abs() < 1e-6 &&
        (b.length - 1).abs() < 1e-6 &&
        a.dot(b).abs() < 1e-6;
    if (!square(ax, ay) || !square(x, y)) return null;
    if (!(at.length + origin.length).isFinite) return null;
    // The lists before the second mark are of other views.
    final solids = {
      ...o.values
          .skipWhile((v) => v.type != _Type.item)
          .skip(1)
          .skipWhile((v) => v.type != _Type.item)
          .where((v) => v.type == _Type.ids)
          .expand((v) => v.data! as List<String>),
    };
    if (solids.isEmpty) return null;
    return SolidViewPlace._(
      CadVec3(at.x, at.y),
      origin,
      // It can be turned on the plane, too.
      x * ax.x + y * ay.x,
      x * ax.y + y * ay.y,
      solids,
      (o.name ?? '').startsWith('Section'),
    );
  }

  /// Its middle, in the drawing.
  final CadVec3 at;
  final CadVec3 _origin, _x, _y;
  final Set<String> _solids;
  final bool _isSection;

  /// The view for a block with its base point at [at], less solids that
  /// aren't among [solids]: hidden ones have no block.
  CadSolidView? of(SolidIds solids) {
    final blocks = [for (final id in _solids) ?solids._blocks[id]];
    return blocks.isEmpty
        ? null
        : CadSolidView(
            origin: _origin,
            x: _x,
            y: _y,
            solids: blocks,
            isSection: _isSection,
            isWhole: blocks.length == _solids.length,
          );
  }
}

CadFeature? _step(_Object o, Map<String, _Object> byId) {
  final name = o.name;
  if (name == null) return null;
  var sizes = [for (final id in o.uses) ?byId[id]?.size];
  bool has(String name) => sizes.any((s) => s.name == name);
  final edges = o.values.indexWhere((v) => v.type == _Type.objects);
  // Only counted when it is there; -1 then takes all.
  final after = o.values.sublist(edges + 1);
  final kind = switch (o.toolId) {
    0x10000186 => CadFeatureKind.pattern,
    0x10000193 => CadFeatureKind.chamfer,
    0x10000194 => CadFeatureKind.fillet,
    // All the sheet metal tools.
    0x1000019b when has('Radius') && has('Angle') => CadFeatureKind.bend,
    0x1000019b when has('Clearance of chopped ending') => CadFeatureKind.corner,
    0x1000019b when name.startsWith('Flatten') => CadFeatureKind.flatten,
    0x1000019b => CadFeatureKind.cutout,
    _ => CadFeatureKind.other,
  };
  // These come without titles.
  final titles = switch (kind) {
    CadFeatureKind.fillet => const ['Radius'],
    CadFeatureKind.chamfer => const ['Distance'],
    CadFeatureKind.pattern => const [
      'Columns',
      'Rows',
      'Column spacing',
      'Row spacing',
    ],
    _ => const <String>[],
  };
  sizes = [
    for (final (i, s) in sizes.indexed)
      s.name.isEmpty && i < titles.length
          ? CadFeatureSize(titles[i], s.value, expression: s.expression)
          : s,
  ];
  if (kind == CadFeatureKind.bend && edges >= 0) {
    // Not a size with a name of its own.
    final k = after.where((v) => v.type == _Type.number).firstOrNull;
    if (k?.data case final double k when k > 0 && k <= 1) {
      sizes.add(CadFeatureSize('K-factor', k));
    }
  }
  final made = edges < 0
      ? const <CadEntity>[]
      : _edges(o.values[edges].data! as Uint8List);
  return CadFeature(
    name: name,
    kind: kind,
    sizes: sizes,
    edges: made.isEmpty && kind == CadFeatureKind.cutout
        ? _outlines(after, byId)
        : made,
  );
}

const _edge = CadEntityProps(
  color: CadColor.byBlock,
  linetype: CadLinetypeRef.byBlock,
  lineweight: CadLineweight.byBlock,
);

/// The outlines a cut-out was made with, as lines on the plane they were drawn
/// on: a step names its outlines, and they name their sketch, which has the
/// plane.
List<CadEntity> _outlines(List<_Value> step, Map<String, _Object> byId) {
  Iterable<_Object> named(Iterable<_Value> values) =>
      values.where((v) => v.type == _Type.id).map((v) => byId[v.data]).nonNulls;
  final profile = named(step).where((o) => o.outlines.isNotEmpty).firstOrNull;
  if (profile == null) return const [];
  final plane = named(profile.values).map((o) => o.plane).nonNulls.firstOrNull;
  if (plane == null) return const [];
  final (origin, x, y) = plane;
  return [
    for (final loop in profile.outlines)
      for (var i = 0; i < loop.length; i++)
        CadLine(
          _edge,
          start: origin + x * loop[i].x + y * loop[i].y,
          end:
              origin +
              x * loop[(i + 1) % loop.length].x +
              y * loop[(i + 1) % loop.length].y,
        ),
  ];
}

/// The curves in a list of them: straight ones with their ends, and round
/// ones with their centre, axis, start, angles and radius.
List<CadEntity> _edges(Uint8List list) {
  final out = <CadEntity>[];
  final points = <CadVec3>[];
  final directions = <CadVec3>[];
  final numbers = <double>[];
  void add() {
    switch ((points, directions, numbers)) {
      case ([final a, final b], [], []):
        out.add(CadLine(_edge, start: a, end: b));
      case ([final center], [final axis, final x], [final a, final b, final r]):
        out.add(
          CadEllipse(
            _edge,
            center: center,
            majorAxis: x * r,
            ratio: 1,
            startParam: a,
            endParam: b,
            normal: axis,
          ),
        );
    }
    points.clear();
    directions.clear();
    numbers.clear();
  }

  final r = _Reader(list)..count();
  for (final v in r.read()) {
    switch (v.type) {
      case _Type.item:
        add();
      case _Type.point:
        points.add(v.data! as CadVec3);
      case _Type.direction:
        directions.add(v.data! as CadVec3);
      case _Type.number:
        numbers.add(v.data! as double);
      default:
    }
  }
  add();
  return out;
}

/// What the first byte of a value says, with several for some.
enum _Type {
  number,
  point,
  direction,
  text,
  id,
  ids,
  objects,
  outline,
  stream,
  item,
  other,
}

class _Value {
  const _Value(this.type, [this.data]);
  final _Type type;
  final Object? data;
}

/// An object of its own in the drawing.
class _Object {
  _Object._(this.id, this.uses, this.values, this.outlines);

  static _Object? read(Uint8List data) {
    final stream = _find(data);
    if (stream == null) return null;
    final own = _Reader(stream).read();
    final id = own.where((v) => v.type == _Type.id).firstOrNull;
    if (id == null) return null;
    final uses = own.where((v) => v.type == _Type.ids).firstOrNull;
    final all = <_Value>[];
    void flatten(List<_Value> values) {
      for (final v in values) {
        final inner = v.type == _Type.stream ? v.data! as Uint8List : null;
        if (inner == null) {
          all.add(v);
        } else {
          flatten(_Reader(inner).read());
        }
      }
    }

    flatten([
      for (final v in own)
        if (v.type == _Type.stream) v,
    ]);
    return _Object._(
      id.data! as String,
      uses == null ? const [] : uses.data! as List<String>,
      all,
      [
        for (final v in own)
          if (v.type == _Type.objects)
            for (final o in (_Reader(v.data! as Uint8List)..count()).read())
              if (o.type == _Type.outline) o.data! as List<CadVec3>,
      ],
    );
  }

  final String id;
  final List<String> uses;

  /// Those in the streams inside its own.
  final List<_Value> values;

  /// When it is a sketch profile: the closed outlines it has, on the plane of
  /// its sketch.
  final List<List<CadVec3>> outlines;

  /// When it is a sketch: its origin and the directions of its axes.
  late final (CadVec3, CadVec3, CadVec3)? plane = () {
    for (var i = 0; i + 2 < values.length; i++) {
      if (values[i].type == _Type.point &&
          values[i + 1].type == _Type.direction &&
          values[i + 2].type == _Type.direction) {
        return (
          values[i].data! as CadVec3,
          values[i + 1].data! as CadVec3,
          values[i + 2].data! as CadVec3,
        );
      }
    }
    return null;
  }();

  /// Three frames in a row, each a point and two directions; none when it
  /// doesn't have those.
  List<(CadVec3, CadVec3, CadVec3)> get frames {
    const row = [_Type.point, _Type.direction, _Type.direction];
    for (var i = 0; i + 9 <= values.length; i++) {
      if ([for (var k = 0; k < 9; k++) values[i + k].type == row[k % 3]]
          .every((v) => v)) {
        return [
          for (var k = i; k < i + 9; k += 3)
            (
              values[k].data! as CadVec3,
              values[k + 1].data! as CadVec3,
              values[k + 2].data! as CadVec3,
            ),
        ];
      }
    }
    return const [];
  }

  Iterable<String> get _texts =>
      values.where((v) => v.type == _Type.text).map((v) => v.data! as String);

  /// Its name, when it is a solid or a step of one.
  String? get name => size == null ? _texts.firstOrNull : null;

  /// The tool that made a step.
  late final int? toolId = values
      .map((v) => v.data)
      .whereType<_ClassId>()
      .map((c) => c.value)
      .where((v) => v >= 0x10000000)
      .firstOrNull;

  /// A size has its name in formulas, its formula, its value in digits and
  /// mostly a title.
  late final CadFeatureSize? size = () {
    final texts = _texts.toList();
    final value = values.where((v) => v.type == _Type.number).firstOrNull;
    if (values.length > 60 || texts.length < 3 || value == null) return null;
    return CadFeatureSize(
      texts.length > 3 ? texts[3] : '',
      value.data! as double,
      expression: texts[1],
    );
  }();
}

class _ClassId {
  const _ClassId(this.value);
  final int value;
}

/// The stream in [data], which starts anywhere, at any bit: what follows a
/// header with its size, code page and other numbers.
Uint8List? _find(Uint8List data, {bool aligned = false}) {
  if (data.length < 28) return null;
  for (var shift = 0; shift < (aligned ? 1 : 8); shift++) {
    final Uint8List bytes;
    if (shift == 0) {
      bytes = data;
    } else {
      final r = BitReader(data, bitPosition: shift);
      bytes = r.readBytes(r.bitsRemaining ~/ 8);
    }
    final view = ByteData.sublistView(bytes);
    // Never far in.
    final end = math.min(bytes.length - 28, 1024);
    for (var i = 0; i <= end; i++) {
      if (bytes[i] == 6 &&
          view.getUint32(i, Endian.little) == 6 &&
          view.getUint32(i + 4, Endian.little) == 0 &&
          view.getUint32(i + 12, Endian.little) == 28) {
        final size = view.getUint32(i + 8, Endian.little);
        final from = i + 28;
        return Uint8List.sublistView(
          bytes,
          from,
          math.min(from + size, bytes.length),
        );
      }
    }
  }
  return null;
}

class _Reader {
  _Reader(this.bytes) : _view = ByteData.sublistView(bytes);

  final Uint8List bytes;
  final ByteData _view;
  int _at = 0;

  /// Every value up to the end, or to one of an unknown type, whose length
  /// can't be told.
  List<_Value> read() {
    final out = <_Value>[];
    try {
      while (_at < bytes.length) {
        final v = _value();
        if (v == null) break;
        out.add(v);
      }
    } on RangeError {
      // Cut short.
    }
    return out;
  }

  /// An integer without leading zeros: the number of bytes it takes, itself
  /// included, or the complement of that for a negative one.
  int count() {
    final n = bytes[_at++];
    final negative = n >= 0x80;
    final size = negative ? 0xFF - n : n - 1;
    var v = 0;
    // Longer ones than this are times, which nothing here needs; shifts of
    // 32 bits and more don't work on the web.
    for (var i = 0, unit = 1; i < size; i++, unit *= 256) {
      final b = bytes[_at++];
      if (i < 6) v += b * unit;
    }
    return negative ? -v : v;
  }

  Uint8List _block() {
    final size = count();
    final from = _at;
    _at += size;
    return Uint8List.sublistView(bytes, from, _at);
  }

  double? _number(int type) {
    switch (type) {
      case 0x06:
        _at += 8;
        return _view.getFloat64(_at - 8, Endian.little);
      case 0x25:
        return 0;
      case 0x26:
        return count().toDouble();
    }
    return null;
  }

  /// Points as plain numbers after their size in bytes, when this is that.
  List<CadVec3>? _corners() {
    // Three corners or more.
    if (bytes.length < 4 + 3 * 24 ||
        _view.getUint32(0, Endian.little) != bytes.length - 4 ||
        bytes.length % 24 != 4) {
      return null;
    }
    double at(int i) => _view.getFloat64(4 + i * 8, Endian.little);
    return [
      for (var i = 0; i < bytes.length ~/ 24; i++)
        CadVec3(at(i * 3), at(i * 3 + 1), at(i * 3 + 2)),
    ];
  }

  String _id() {
    _at += 16;
    return String.fromCharCodes(bytes, _at - 16, _at);
  }

  static const _other = _Value(_Type.other);

  _Value? _value() {
    final type = bytes[_at++];
    if (_number(type) case final v?) return _Value(_Type.number, v);
    switch (type) {
      case 0x02 || 0x03 || 0x05:
        count();
        return _other;
      case 0x14:
        _at += 1 + bytes[_at];
        return _other;
      case 0x09:
        final text = _Reader(_block());
        // Characters after a mark and their number, or alone.
        if (text.bytes.isNotEmpty && text.bytes.first == 0xEE) {
          text._at = 1;
          text.count();
        }
        return _Value(
          _Type.text,
          CadCodePage.windows1252.decode(
            Uint8List.sublistView(text.bytes, text._at),
          ),
        );
      case 0x0B || 0x0C:
        final r = _Reader(_block());
        final v = [
          for (var i = 0; i < 3; i++) r._number(r.bytes[r._at++]) ?? double.nan,
        ];
        return _Value(
          type == 0x0B ? _Type.point : _Type.direction,
          CadVec3(v[0], v[1], v[2]),
        );
      case 0x2C:
        return const _Value(_Type.point, CadVec3.zero);
      case 0x2D:
        return const _Value(_Type.direction, CadVec3.zero);
      case 0x2E:
        return const _Value(_Type.direction, CadVec3(1, 0));
      case 0x2F:
        return const _Value(_Type.direction, CadVec3(0, 1));
      case 0x30:
        return const _Value(_Type.direction, CadVec3.unitZ);
      case 0x0D:
        final id = _id();
        _at += 4;
        return _Value(_Type.id, id);
      case 0x0E:
        final r = _Reader(_block());
        final n = r.count();
        return _Value(_Type.ids, [
          for (var i = 0; i < n; i++)
            () {
              final id = r._id();
              r._at += 4;
              return id;
            }(),
        ]);
      case 0x10:
        return _Value(_Type.objects, _block());
      case 0x16:
        final inner = _find(_block(), aligned: true);
        return inner == null ? _other : _Value(_Type.stream, inner);
      case 0x13:
        final points = _Reader(_block())._corners();
        return points == null ? _other : _Value(_Type.outline, points);
      case 0x07 || 0x0F || >= 0x40 && < 0x60:
        _block();
        return _other;
      case 0x19:
        _at++;
        return _other;
      case 0x1F:
        _at++;
        return const _Value(_Type.item);
      case 0x20:
        _at += 2;
        return _other;
      case 0x1B:
        _at += 16 * 8;
        return _other;
      case 0x1C:
        _at += 16;
        // Theirs end alike: 1000019b-0018-aaaa-aaaa-050b00000000.
        return _view.getUint32(_at - 12, Endian.little) == 0xAAAA0018 &&
                _view.getUint32(_at - 8, Endian.little) == 0x0B05AAAA
            ? _Value(
                _Type.other,
                _ClassId(_view.getUint32(_at - 16, Endian.little)),
              )
            : _other;
      // Marks alone: the start and end of an object, nothing, and so on.
      case 0x11 || 0x1A || >= 0x21 && < 0x40:
        return _other;
    }
    return null;
  }
}
