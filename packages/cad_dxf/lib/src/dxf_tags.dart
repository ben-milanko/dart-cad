import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'dxf_common.dart';

/// One group code / value pair. Values stay as text; numbers parse on use.
class DxfTag {
  const DxfTag(this.code, this.value);
  final int code;
  final String value;
  @override
  String toString() => '$code: $value';
}

const _binarySentinel = 'AutoCAD Binary DXF\r\n\x1A\x00';

/// True when [bytes] start with the binary DXF sentinel.
bool isBinaryDxf(Uint8List bytes) {
  if (bytes.length < _binarySentinel.length) return false;
  for (var i = 0; i < _binarySentinel.length; i++) {
    if (bytes[i] != _binarySentinel.codeUnitAt(i)) return false;
  }
  return true;
}

/// Splits a DXF file into tags, reporting problems to [diag].
List<DxfTag> tokenizeDxf(Uint8List bytes, List<CadDiagnostic> diag) {
  if (isBinaryDxf(bytes)) {
    diag.add(const CadDiagnostic(CadDiagnosticLevel.info, 'binary DXF'));
    return _tokenizeBinary(bytes, diag);
  }
  final (text, utf8) = decodeDxfText(bytes);
  if (!utf8) {
    diag.add(
      const CadDiagnostic(
        CadDiagnosticLevel.info,
        'text is not UTF-8; decoded as Windows-1252',
      ),
    );
  }
  return _tokenizeAscii(text, diag);
}

List<DxfTag> _tokenizeAscii(String text, List<CadDiagnostic> diag) {
  final tags = <DxfTag>[];
  var start = 0;
  if (text.startsWith('﻿')) start = 1;
  final lines = <String>[];
  for (var i = start; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (c == 0x0A) {
      var end = i;
      if (end > start && text.codeUnitAt(end - 1) == 0x0D) end--;
      lines.add(text.substring(start, end));
      start = i + 1;
    }
  }
  if (start < text.length) {
    var last = text.substring(start);
    if (last.endsWith('\r')) last = last.substring(0, last.length - 1);
    lines.add(last);
  }
  var bad = 0;
  String? firstBad;
  var i = 0;
  while (i + 1 < lines.length) {
    final code = int.tryParse(lines[i].trim());
    if (code == null) {
      bad++;
      firstBad ??= 'line ${i + 1}: "${_clip(lines[i])}"';
      i++; // Resynchronise one line on.
      continue;
    }
    tags.add(DxfTag(code, lines[i + 1]));
    i += 2;
  }
  if (bad > 0) {
    diag.add(
      CadDiagnostic(
        CadDiagnosticLevel.warning,
        'skipped $bad malformed group code lines (first at $firstBad)',
      ),
    );
  }
  if (i < lines.length && lines[i].trim().isNotEmpty) {
    diag.add(
      const CadDiagnostic(
        CadDiagnosticLevel.warning,
        'file ends with a group code but no value',
      ),
    );
  }
  return tags;
}

String _clip(String s) => s.length > 40 ? '${s.substring(0, 40)}...' : s;

enum _Kind { string, double, int16, int32, int64, bool, binary }

_Kind _kindOf(int code) {
  if (code >= 10 && code <= 59) return _Kind.double;
  if (code >= 60 && code <= 79) return _Kind.int16;
  if (code >= 90 && code <= 99) return _Kind.int32;
  if (code >= 110 && code <= 149) return _Kind.double;
  if (code >= 160 && code <= 169) return _Kind.int64;
  if (code >= 170 && code <= 179) return _Kind.int16;
  if (code >= 210 && code <= 239) return _Kind.double;
  if (code >= 270 && code <= 289) return _Kind.int16;
  if (code >= 290 && code <= 299) return _Kind.bool;
  if (code >= 310 && code <= 319) return _Kind.binary;
  if (code >= 370 && code <= 389) return _Kind.int16;
  if (code >= 400 && code <= 409) return _Kind.int16;
  if (code >= 420 && code <= 429) return _Kind.int32;
  if (code >= 440 && code <= 459) return _Kind.int32;
  if (code >= 460 && code <= 469) return _Kind.double;
  if (code == 1004) return _Kind.binary;
  if (code >= 1010 && code <= 1059) return _Kind.double;
  if (code >= 1060 && code <= 1070) return _Kind.int16;
  if (code == 1071) return _Kind.int32;
  return _Kind.string;
}

/// Binary DXF: the same tags with typed little-endian values. R12 files
/// use one-byte group codes (255 escapes to a 16-bit code); R13+ files
/// use 16-bit codes throughout.
List<DxfTag> _tokenizeBinary(Uint8List bytes, List<CadDiagnostic> diag) {
  final data = ByteData.sublistView(bytes);
  var p = _binarySentinel.length;
  // R13+ starts with a 16-bit 0 code; R12 with a one-byte one.
  final wide = p + 1 < bytes.length && bytes[p] == 0 && bytes[p + 1] == 0;
  final tags = <DxfTag>[];
  final strings = <int>[];
  String cstr() {
    strings.clear();
    while (bytes[p] != 0) {
      strings.add(bytes[p++]);
    }
    p++;
    final raw = Uint8List.fromList(strings);
    return decodeDxfText(raw).$1;
  }

  try {
    while (p < bytes.length) {
      int code;
      if (wide) {
        code = data.getUint16(p, Endian.little);
        p += 2;
      } else {
        code = bytes[p++];
        if (code == 255) {
          code = data.getUint16(p, Endian.little);
          p += 2;
        }
      }
      String value;
      switch (_kindOf(code)) {
        case _Kind.string:
          value = cstr();
        case _Kind.double:
          value = formatDxfDouble(data.getFloat64(p, Endian.little));
          p += 8;
        case _Kind.int16:
          value = data.getInt16(p, Endian.little).toString();
          p += 2;
        case _Kind.int32:
          value = data.getInt32(p, Endian.little).toString();
          p += 4;
        case _Kind.int64:
          // Two 32-bit halves: getInt64 is unsupported on the web.
          final lo = data.getUint32(p, Endian.little);
          final hi = data.getInt32(p + 4, Endian.little);
          value = (hi * 4294967296 + lo).toString();
          p += 8;
        case _Kind.bool:
          value = bytes[p++].toString();
        case _Kind.binary:
          final n = bytes[p++];
          final hex = StringBuffer();
          for (var k = 0; k < n; k++) {
            hex.write(bytes[p + k].toRadixString(16).padLeft(2, '0'));
          }
          p += n;
          value = hex.toString().toUpperCase();
      }
      tags.add(DxfTag(code, value));
      if (code == 0 && value == 'EOF') break;
    }
  } on RangeError {
    diag.add(
      const CadDiagnostic(
        CadDiagnosticLevel.warning,
        'binary DXF is truncated',
      ),
    );
  }
  return tags;
}

/// Encodes [tags] as binary DXF (R13+ layout). Used by tests to build
/// binary fixtures from text ones.
Uint8List encodeBinaryDxf(List<DxfTag> tags) {
  final out = BytesBuilder();
  out.add(latin1.encode(_binarySentinel));
  final b = ByteData(8);
  for (final t in tags) {
    b.setUint16(0, t.code, Endian.little);
    out.add(b.buffer.asUint8List(0, 2));
    switch (_kindOf(t.code)) {
      case _Kind.string:
        out
          ..add(utf8.encode(t.value))
          ..addByte(0);
      case _Kind.double:
        b.setFloat64(0, double.tryParse(t.value.trim()) ?? 0, Endian.little);
        out.add(b.buffer.asUint8List(0, 8));
      case _Kind.int16:
        b.setInt16(0, int.tryParse(t.value.trim()) ?? 0, Endian.little);
        out.add(b.buffer.asUint8List(0, 2));
      case _Kind.int32:
        b.setInt32(0, int.tryParse(t.value.trim()) ?? 0, Endian.little);
        out.add(b.buffer.asUint8List(0, 4));
      case _Kind.int64:
        final v = int.tryParse(t.value.trim()) ?? 0;
        b
          ..setUint32(0, v % 4294967296, Endian.little)
          ..setInt32(4, (v / 4294967296).floor(), Endian.little);
        out.add(b.buffer.asUint8List(0, 8));
      case _Kind.bool:
        out.addByte(int.tryParse(t.value.trim()) ?? 0);
      case _Kind.binary:
        final hex = t.value.trim();
        out.addByte(hex.length ~/ 2);
        for (var k = 0; k + 1 < hex.length; k += 2) {
          out.addByte(int.parse(hex.substring(k, k + 2), radix: 16));
        }
    }
  }
  return out.toBytes();
}
