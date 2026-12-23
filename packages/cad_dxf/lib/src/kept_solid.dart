import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'dxf_common.dart';

/// The solid that a block of another program's file is, as bytes to keep in
/// a DXF file: DXF itself has only the ACIS data of solids, which nothing
/// here writes. [readKeptSolid] reads them.
///
/// The numbers are exact, as the shape is recognised again from them.
Uint8List writeKeptSolid(CadBlock b) {
  final o = _Out()..count(_version);
  final box = modelExtents(b.entities);
  o.count(box == null ? 0 : 1);
  if (box case (final low, final high)?) {
    o
      ..vector(low)
      ..vector(high);
  }
  o.count(b.surfaces.length);
  for (final s in b.surfaces) {
    o
      ..props(s.props)
      ..count(s.points.length);
    s.points.forEach(o.vector);
    o.count(s.faces.length);
    for (final f in s.faces) {
      o.count(f.length);
      f.forEach(o.count);
    }
  }
  o.count(b.history.length);
  for (final f in b.history) {
    o
      ..text(f.name)
      ..text(f.kind.name)
      ..count(f.sizes.length);
    for (final s in f.sizes) {
      o
        ..text(s.name)
        ..number(s.value)
        ..text(s.expression);
    }
    // The only sorts that readers give.
    final edges = [
      for (final e in f.edges)
        if (e is CadLine || e is CadEllipse) e,
    ];
    o.count(edges.length);
    for (final e in edges) {
      switch (e) {
        case CadLine():
          o
            ..count(0)
            ..vector(e.start)
            ..vector(e.end);
        case CadEllipse():
          o
            ..count(1)
            ..vector(e.center)
            ..vector(e.majorAxis)
            ..number(e.ratio)
            ..number(e.startParam)
            ..number(e.endParam)
            ..vector(e.normal);
        default: // Left out above.
      }
    }
  }
  return o.bytes.takeBytes();
}

const _version = 1;

/// Reads what [writeKeptSolid] wrote. Null when the block shows something
/// else than it did, the [entities], as another program has changed it.
/// Throws a [FormatException] for damaged bytes.
({List<CadSurface> surfaces, List<CadFeature> history})? readKeptSolid(
  Uint8List bytes,
  List<CadEntity> entities,
) {
  final r = _In(bytes);
  if (r.count() != _version) {
    throw const FormatException('Not a solid this version knows');
  }
  final then = r.count() == 0 ? null : (r.vector(), r.vector());
  final now = modelExtents(entities);
  if ((then, now) case ((final a, final b)?, (final c, final d)?)) {
    final near = 1e-6 * (1 + (b - a).length + a.length);
    if ((a - c).length > near || (b - d).length > near) return null;
  } else if (then != null || now != null) {
    return null;
  }
  return (
    surfaces: [
      for (var n = r.count(); n > 0; n--)
        () {
          final props = r.props();
          final points = [for (var n = r.count(); n > 0; n--) r.vector()];
          return CadSurface(
            props,
            points: points,
            faces: [
              for (var n = r.count(); n > 0; n--)
                [
                  for (var n = r.count(); n > 0; n--)
                    switch (r.count()) {
                      final i when i < points.length => i,
                      _ => throw const FormatException('No such corner'),
                    },
                ],
            ],
          );
        }(),
    ],
    history: [
      for (var n = r.count(); n > 0; n--)
        CadFeature(
          name: r.text(),
          kind:
              CadFeatureKind.values.asNameMap()[r.text()] ??
              CadFeatureKind.other,
          sizes: [
            for (var n = r.count(); n > 0; n--)
              CadFeatureSize(r.text(), r.number(), expression: r.text()),
          ],
          edges: [
            for (var n = r.count(); n > 0; n--)
              if (r.count() == 0)
                CadLine(
                  const CadEntityProps(),
                  start: r.vector(),
                  end: r.vector(),
                )
              else
                CadEllipse(
                  const CadEntityProps(),
                  center: r.vector(),
                  majorAxis: r.vector(),
                  ratio: r.number(),
                  startParam: r.number(),
                  endParam: r.number(),
                  normal: r.vector(),
                ),
          ],
        ),
    ],
  );
}

class _Out {
  final bytes = BytesBuilder();
  final _eight = ByteData(8);

  /// Seven bits to a byte, the lowest first.
  void count(int v) {
    var n = v;
    while (n > 0x7F) {
      bytes.addByte(n & 0x7F | 0x80);
      n >>= 7;
    }
    bytes.addByte(n);
  }

  void number(double v) {
    _eight.setFloat64(0, v, Endian.little);
    for (var i = 0; i < 8; i++) {
      bytes.addByte(_eight.getUint8(i));
    }
  }

  void vector(CadVec3 v) {
    number(v.x);
    number(v.y);
    number(v.z);
  }

  void text(String s) {
    final b = utf8.encode(s);
    count(b.length);
    bytes.add(b);
  }

  void props(CadEntityProps p) {
    text(p.layer);
    switch (p.color) {
      case CadByLayer():
        count(0);
      case CadByBlock():
        count(1);
      case CadIndexColor(:final index):
        count(2);
        count(index);
      case CadTrueColor(:final rgb):
        count(3);
        count(rgb);
    }
    // The logical values are below zero.
    number(p.opacity.toDouble());
  }
}

class _In {
  _In(this._bytes) : _data = ByteData.sublistView(_bytes);

  final Uint8List _bytes;
  final ByteData _data;
  int _at = 0;

  int _take(int n) {
    final at = _at;
    if (n > _bytes.length - at) throw const FormatException('Cut short');
    _at += n;
    return at;
  }

  int count() {
    var v = 0;
    for (var shift = 0; shift < 35; shift += 7) {
      final b = _bytes[_take(1)];
      v |= (b & 0x7F) << shift;
      if (b < 0x80) return v;
    }
    throw const FormatException('Too large a number');
  }

  double number() => _data.getFloat64(_take(8), Endian.little);

  CadVec3 vector() => CadVec3(number(), number(), number());

  String text() {
    final n = count(), at = _take(n);
    return utf8.decode(Uint8List.sublistView(_bytes, at, at + n));
  }

  CadEntityProps props() => CadEntityProps(
    layer: text(),
    color: switch (count()) {
      0 => CadColor.byLayer,
      1 => CadColor.byBlock,
      2 => CadIndexColor(count()),
      _ => CadTrueColor(count()),
    },
    opacity: number().toInt(),
  );
}
