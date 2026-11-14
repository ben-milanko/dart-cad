import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'default_colors.dart';

/// Thrown when a V7 file can't be read at all.
class DgnFormatException implements Exception {
  DgnFormatException(this.message);
  final String message;
  @override
  String toString() => 'DgnFormatException: $message';
}

/// Element type numbers (ISFF).
abstract final class DgnType {
  static const cellHeader = 2;
  static const line = 3;
  static const lineString = 4;
  static const groupData = 5;
  static const shape = 6;
  static const textNode = 7;
  static const tcb = 9;
  static const curve = 11;
  static const complexChain = 12;
  static const complexShape = 14;
  static const ellipse = 15;
  static const arc = 16;
  static const text = 17;
  static const pointString = 22;
}

/// One raw element: header fields plus its bytes.
class _Element {
  _Element(this.bytes, this.offset, this.length);

  final Uint8List bytes;
  final int offset;

  /// Total size in bytes, including the two header words.
  final int length;

  int get _w0 => bytes[offset] | (bytes[offset + 1] << 8);
  int get level => _w0 & 0x3F;
  bool get isComplex => (_w0 >> 7) & 1 == 1;
  int get type => (_w0 >> 8) & 0x7F;
  bool get deleted => (_w0 >> 15) & 1 == 1;

  bool get hasDisplayHeader => length >= 36;
  int get props => u16(32);
  int get symbology => u16(34);
  int get color => (symbology >> 8) & 0xFF;
  int get weight => (symbology >> 3) & 0x1F;
  int get style => symbology & 0x07;

  /// The H bit: hole for closed shapes, infinite for lines.
  bool get hBit => props & 0x8000 != 0;

  int u8(int at) => bytes[offset + at];
  int u16(int at) => bytes[offset + at] | (bytes[offset + at + 1] << 8);
  int s16(int at) => u16(at).toSigned(16);

  /// A DGN "middle-endian" 32-bit integer: bytes B2 B3 B0 B1.
  int s32(int at) {
    final p = offset + at;
    return ((bytes[p] << 16) |
            (bytes[p + 1] << 24) |
            bytes[p + 2] |
            (bytes[p + 3] << 8))
        .toSigned(32);
  }

  /// A VAX D-float.
  double vax(int at) => vaxDouble(bytes, offset + at);

  bool inRange(int at, int n) => at + n <= length;

  /// Byte offset of the attribute linkage area, or null if none.
  int? get linkageStart {
    if (props & 0x0800 == 0 || !inRange(32, 0)) return null;
    final start = 32 + u16(30) * 2;
    return start < length ? start : null;
  }

  /// Fill colour from a 0x0041 user linkage, if present.
  int? get fillColor {
    var p = linkageStart;
    if (p == null) return null;
    while (p! + 4 <= length) {
      final header = u16(p);
      if (header == 0) break;
      final id = u16(p + 2);
      final words = (header & 0x1000) != 0 ? (header & 0xFF) + 1 : 4;
      if (id == 0x0041 && p + 9 <= length) return u8(p + 8);
      p += words * 2;
    }
    return null;
  }
}

/// Converts a VAX D-float at [p] to a double.
double vaxDouble(Uint8List b, int p) {
  // Stored as B6 B7 B4 B5 B2 B3 B0 B1; reorder to big-endian B7..B0.
  final hi = (b[p + 1] << 24) | (b[p] << 16) | (b[p + 3] << 8) | b[p + 2];
  final lo = (b[p + 5] << 24) | (b[p + 4] << 16) | (b[p + 7] << 8) | b[p + 6];
  final sign = (hi >> 31) & 1;
  final exp = (hi >> 23) & 0xFF;
  if (exp == 0) return 0.0;
  // 55-bit fraction with hidden bit: 1.f * 2^(exp - 129).
  final fracHi = (hi & 0x7FFFFF) | 0x800000;
  final mantissa = fracHi * 4294967296.0 + lo; // 56 significant bits
  final v = mantissa * math.pow(2.0, exp - 129 - 55);
  return sign == 1 ? -v : v;
}

/// Reads a MicroStation V7 (ISFF) design file.
class DgnV7Reader {
  DgnV7Reader(this.bytes);

  final Uint8List bytes;
  final _diag = <CadDiagnostic>[];
  final _skipped = <String, int>{};

  bool is3d = false;
  double _scale = 1;
  double _ox = 0, _oy = 0, _oz = 0;
  List<int> _colors = defaultDgnColors;

  CadDrawing read() {
    final elements = _scan();
    if (elements.isEmpty) throw DgnFormatException('no elements');

    for (final e in elements) {
      if (e.type == DgnType.tcb && !e.deleted) _readTcb(e);
      if (e.type == DgnType.groupData && e.level == 1 && !e.deleted) {
        _readColorTable(e);
      }
    }

    final model = <CadEntity>[];
    final levels = <int>{};
    var i = 0;
    while (i < elements.length) {
      final e = elements[i];
      i++;
      if (e.deleted || !e.hasDisplayHeader) continue;
      // Property bit 0x0080: invisible; class 2: construction geometry.
      if (e.props & 0x0080 != 0 || e.props & 0x000F == 2) continue;
      switch (e.type) {
        case DgnType.complexChain:
        case DgnType.complexShape:
          // Components follow with the complex bit set.
          final n = e.u16(38);
          final parts = <_Element>[];
          while (i < elements.length &&
              parts.length < n &&
              elements[i].isComplex) {
            parts.add(elements[i++]);
          }
          final ent = _complex(e, parts);
          if (ent != null) {
            model.addAll(ent);
            levels.add(e.level);
          }
          continue;
      }
      final ents = _element(e);
      if (ents.isNotEmpty) {
        model.addAll(ents);
        levels.add(e.level);
      }
    }

    if (_skipped.isNotEmpty) {
      final list = _skipped.entries.map((e) => '${e.key} x${e.value}');
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.info,
          'element types not drawn yet: ${list.join(', ')}',
        ),
      );
    }
    return CadDrawing(
      format: CadFormat.dgnV7,
      version: is3d ? 'V7 3D' : 'V7 2D',
      linetypes: {...dgnStandardLinetypes},
      layers: {
        for (final l in levels.toList()..sort())
          _levelName(l): CadLayer(_levelName(l), color: const CadIndexColor(7)),
      },
      modelSpace: model,
      diagnostics: _diag,
    );
  }

  static String _levelName(int level) => 'Level $level';

  List<_Element> _scan() {
    final out = <_Element>[];
    var p = 0;
    while (p + 4 <= bytes.length) {
      final w0 = bytes[p] | (bytes[p + 1] << 8);
      if (w0 == 0xFFFF) break;
      final words = bytes[p + 2] | (bytes[p + 3] << 8);
      final len = (words + 2) * 2;
      if (p + len > bytes.length) {
        _diag.add(
          CadDiagnostic(
            CadDiagnosticLevel.warning,
            'element at byte $p runs past the end of the file',
          ),
        );
        break;
      }
      out.add(_Element(bytes, p, len));
      p += len;
    }
    return out;
  }

  void _readTcb(_Element e) {
    if (!e.inRange(1264, 0)) return;
    // Only the first TCB defines the working units.
    if (_scale != 1 || _ox != 0) return;
    is3d = e.u8(1214) & 0x40 != 0 || e.u8(0) & 0x40 != 0;
    final uorPerSub = e.s32(1112);
    final subPerMaster = e.s32(1116);
    final uorPerMaster =
        (uorPerSub == 0 ? 1 : uorPerSub) *
        (subPerMaster == 0 ? 1 : subPerMaster);
    _scale = 1 / uorPerMaster;
    _ox = e.vax(1240) / uorPerMaster;
    _oy = e.vax(1248) / uorPerMaster;
    _oz = e.vax(1256) / uorPerMaster;
  }

  void _readColorTable(_Element e) {
    if (!e.inRange(38, 768)) return;
    // The first entry is the background and becomes index 255.
    final c = List<int>.filled(256, 0);
    int rgb(int at) => (e.u8(at) << 16) | (e.u8(at + 1) << 8) | e.u8(at + 2);
    c[255] = rgb(38);
    for (var i = 0; i < 255; i++) {
      c[i] = rgb(41 + i * 3);
    }
    _colors = c;
  }

  // --- coordinates ---

  int get _pointSize => is3d ? 12 : 8;

  CadVec3 _point(_Element e, int at) {
    final x = e.s32(at) * _scale - _ox;
    final y = e.s32(at + 4) * _scale - _oy;
    final z = is3d ? e.s32(at + 8) * _scale - _oz : 0.0;
    return CadVec3(x, y, z);
  }

  CadVec3 _dpoint(_Element e, int at) {
    final x = e.vax(at) * _scale - _ox;
    final y = e.vax(at + 8) * _scale - _oy;
    final z = is3d ? e.vax(at + 16) * _scale - _oz : 0.0;
    return CadVec3(x, y, z);
  }

  /// A 3x3 rotation (row-major, columns are the element's axes in design
  /// coordinates) from a stored quaternion (for 3D arcs, ellipses, text).
  ///
  /// Uses the ISFF formula with the stored order q1..q4, q4 being the real
  /// part; the document lists the matrix transposed.
  List<double> _quat(_Element e, int at) {
    final q = [for (var i = 0; i < 4; i++) e.s32(at + i * 4) / 2147483648.0];
    final q1 = q[0], q2 = q[1], q3 = q[2], q4 = q[3];
    final a = [
      q1 * q1 - q2 * q2 - q3 * q3 + q4 * q4, 2 * (q3 * q4 + q1 * q2),
      2 * (q1 * q3 - q2 * q4), //
      2 * (q1 * q2 - q3 * q4), -q1 * q1 + q2 * q2 - q3 * q3 + q4 * q4,
      2 * (q1 * q4 + q2 * q3), //
      2 * (q1 * q3 + q2 * q4), 2 * (q2 * q3 - q1 * q4),
      -q1 * q1 - q2 * q2 + q3 * q3 + q4 * q4,
    ];
    return [a[0], a[3], a[6], a[1], a[4], a[7], a[2], a[5], a[8]];
  }

  CadEntityProps _props(_Element e, {int? colorOverride}) {
    final idx = colorOverride ?? e.color;
    return CadEntityProps(
      layer: _levelName(e.level),
      color: dgnColor(_colors, idx.clamp(0, 255)),
      linetype: e.style == 0
          ? const CadLinetypeRef.named('Continuous')
          : CadLinetypeRef.named('DGN_STYLE_${e.style}'),
      // Working units vary; a master unit stands in for a plotted mm.
      lineweight: dgnLineweight(e.weight),
    );
  }

  List<CadVec3> _points(_Element e, int countAt, int at) {
    final n = e.u16(countAt);
    final out = <CadVec3>[];
    for (var i = 0; i < n && e.inRange(at + i * _pointSize, _pointSize); i++) {
      out.add(_point(e, at + i * _pointSize));
    }
    return out;
  }

  CadPolyline _poly(
    CadEntityProps p,
    List<CadVec3> pts, {
    bool closed = false,
  }) {
    if (closed && pts.length > 1 && pts.first == pts.last) {
      pts = pts.sublist(0, pts.length - 1);
    }
    return CadPolyline(
      p,
      vertices: [for (final v in pts) CadPolylineVertex(v.x, v.y, z: v.z)],
      closed: closed,
      is3d: true,
    );
  }

  List<CadEntity> _element(_Element e) {
    final p = _props(e);
    switch (e.type) {
      case DgnType.line:
        final a = _point(e, 36);
        final b = _point(e, 36 + _pointSize);
        return [CadLine(p, start: a, end: b)];
      case DgnType.lineString:
      case DgnType.pointString:
        final pts = _points(e, 36, 38);
        if (pts.isEmpty) return const [];
        if (e.type == DgnType.pointString && e.hBit) {
          return [for (final v in pts) CadPoint(p, position: v)];
        }
        if (pts.length == 1 || (pts.length == 2 && pts[0] == pts[1])) {
          return [CadPoint(p, position: pts.first)];
        }
        return [_poly(p, pts)];
      case DgnType.shape:
        final pts = _points(e, 36, 38);
        if (pts.length < 2) return const [];
        return _closed(e, p, pts);
      case DgnType.curve:
        final pts = _points(e, 36, 38);
        // The first two and last two points only set end tangents.
        if (pts.length < 6) return pts.length >= 2 ? [_poly(p, pts)] : const [];
        return [
          CadSpline(p, degree: 3, fitPoints: pts.sublist(2, pts.length - 2)),
        ];
      case DgnType.ellipse:
        return [_ellipse(e, p)];
      case DgnType.arc:
        return [_arc(e, p)];
      case DgnType.text:
        final t = _text(e, p);
        return t == null ? const [] : [t];
      case DgnType.cellHeader:
      case DgnType.textNode:
        // Components follow in design coordinates and draw themselves.
        return const [];
      case DgnType.tcb:
      case DgnType.groupData:
      case 8: // digitizer setup
      case 10: // level symbology
        return const [];
    }
    final name = 'type ${e.type}';
    _skipped[name] = (_skipped[name] ?? 0) + 1;
    return const [];
  }

  /// A closed outline, plus a solid fill when the element has a fill
  /// linkage.
  List<CadEntity> _closed(_Element e, CadEntityProps p, List<CadVec3> pts) {
    final outline = _poly(p, pts, closed: true);
    final fill = e.fillColor;
    if (fill == null || e.hBit) return [outline];
    final z = pts.first.z;
    return [
      CadHatch(
        _props(e, colorOverride: fill),
        loops: [
          [for (final v in pts) CadPolylineVertex(v.x, v.y)],
        ],
        solid: true,
        elevation: z,
      ),
      outline,
    ];
  }

  List<CadEntity>? _complex(_Element header, List<_Element> parts) {
    final p = _props(header);
    final pts = <CadVec3>[];
    final other = <CadEntity>[];
    for (final part in parts) {
      final ents = _element(part);
      for (final ent in ents) {
        switch (ent) {
          case CadLine(:final start, :final end):
            _append(pts, [start, end]);
          case CadPolyline(:final vertices):
            _append(pts, [for (final v in vertices) CadVec3(v.x, v.y, v.z)]);
          case CadArc() || CadEllipse() || CadSpline():
            other.add(ent);
          default:
            other.add(ent);
        }
      }
    }
    if (header.type == DgnType.complexShape &&
        other.isEmpty &&
        pts.length > 2) {
      return _closed(header, p, pts);
    }
    return [if (pts.length > 1) _poly(p, pts), ...other];
  }

  static void _append(List<CadVec3> pts, List<CadVec3> more) {
    if (more.isEmpty) return;
    if (pts.isNotEmpty && pts.last == more.first) {
      pts.addAll(more.skip(1));
    } else {
      pts.addAll(more);
    }
  }

  static const _angleScale = 360000.0;

  CadEllipse _ellipse(_Element e, CadEntityProps p) {
    final primary = e.vax(36) * _scale;
    final secondary = e.vax(44) * _scale;
    return _conic(e, p, primary, secondary, is3d ? 52 : 52, 0, 2 * math.pi);
  }

  CadEntity _arc(_Element e, CadEntityProps p) {
    final start = e.s32(36) / _angleScale * math.pi / 180;
    final rawSweep = e.s32(40);
    // Sign-magnitude sweep; 0 means a full turn.
    var sweep = (rawSweep & 0x7FFFFFFF) / _angleScale * math.pi / 180;
    if (rawSweep & 0x80000000 != 0) sweep = -sweep;
    if (sweep == 0) sweep = 2 * math.pi;
    final primary = e.vax(44) * _scale;
    final secondary = e.vax(52) * _scale;
    var a0 = start, a1 = start + sweep;
    if (sweep < 0) {
      a0 = start + sweep;
      a1 = start;
    }
    return _conic(e, p, primary, secondary, 60, a0, a1);
  }

  /// Shared ellipse/arc geometry: rotation (2D angle or 3D quaternion) at
  /// [rotAt], centre right after it.
  CadEllipse _conic(
    _Element e,
    CadEntityProps p,
    double primary,
    double secondary,
    int rotAt,
    double t0,
    double t1,
  ) {
    CadVec3 axisX, normal;
    int centerAt;
    if (is3d) {
      final m = _quat(e, rotAt);
      axisX = CadVec3(m[0], m[3], m[6]);
      normal = CadVec3(m[2], m[5], m[8]);
      centerAt = rotAt + 16;
    } else {
      final rot = e.s32(rotAt) / _angleScale * math.pi / 180;
      axisX = CadVec3(math.cos(rot), math.sin(rot));
      normal = CadVec3.unitZ;
      centerAt = rotAt + 4;
    }
    final center = _dpoint(e, centerAt);
    final ratio = primary == 0 ? 1.0 : secondary / primary;
    return CadEllipse(
      p,
      center: center,
      majorAxis: axisX * primary,
      ratio: ratio,
      startParam: t0,
      endParam: t1,
      normal: normal,
    );
  }

  CadText? _text(_Element e, CadEntityProps p) {
    final just = e.u8(37);
    final height = (e.s32(42) * 6 / 1000 * _scale).abs();
    final width = e.s32(38).abs() * 6 / 1000 * _scale;
    double rotation;
    CadVec3 origin;
    int n, strAt;
    if (is3d) {
      final m = _quat(e, 46);
      rotation = math.atan2(m[3], m[0]);
      origin = _point(e, 62);
      n = e.u8(74);
      strAt = 76;
    } else {
      rotation = e.s32(46) / _angleScale * math.pi / 180;
      origin = _point(e, 50);
      n = e.u8(58);
      strAt = 60;
    }
    if (!e.inRange(strAt, n)) n = math.max(0, e.length - strAt);
    final raw = Uint8List.sublistView(
      bytes,
      e.offset + strAt,
      e.offset + strAt + n,
    );
    final text = _decodeText(raw);
    if (text.trim().isEmpty) return null;
    // The stored origin is the lower-left corner regardless of
    // justification, so draw left/baseline from it.
    return CadText(
      p,
      text: text,
      position: origin,
      height: height,
      rotation: rotation,
      widthFactor: height == 0 ? 1 : (width / height).clamp(0.05, 20.0),
      style: 'font $just',
    );
  }

  static String _decodeText(Uint8List raw) {
    // 0xFF 0xFD starts a UTF-16LE string.
    if (raw.length >= 2 && raw[0] == 0xFF && raw[1] == 0xFD) {
      final units = <int>[];
      for (var i = 2; i + 1 < raw.length; i += 2) {
        final u = raw[i] | (raw[i + 1] << 8);
        if (u == 0) break;
        units.add(u);
      }
      return String.fromCharCodes(units);
    }
    var end = raw.indexOf(0);
    if (end < 0) end = raw.length;
    return String.fromCharCodes(raw.sublist(0, end));
  }
}
