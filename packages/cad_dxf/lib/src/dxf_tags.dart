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
  final String text;
  if (_isPureAscii(bytes)) {
    text = const Latin1Decoder().convert(bytes);
  } else {
    var decoded = decodeUtf8(bytes);
    if (decoded == null || _isDoubleByteText(bytes, [decoded])) {
      decoded = _codePageOf(bytes, diag).decode(bytes);
    }
    text = decoded;
  }
  return _tokenizeAscii(text, diag);
}

bool _isPureAscii(Uint8List bytes) {
  final len = bytes.length;
  var i = 0;
  final aligned = (bytes.offsetInBytes & 3) == 0
      ? 0
      : 4 - (bytes.offsetInBytes & 3);
  final head = aligned < len ? aligned : len;
  for (; i < head; i++) {
    if (bytes[i] >= 0x80) return false;
  }
  final words = (len - i) >> 2;
  if (words > 0) {
    final u32 = Uint32List.view(bytes.buffer, bytes.offsetInBytes + i, words);
    for (var w = 0; w < words; w++) {
      if ((u32[w] & 0x80808080) != 0) return false;
    }
    i += words << 2;
  }
  for (; i < len; i++) {
    if (bytes[i] >= 0x80) return false;
  }
  return true;
}

/// Whether text that is valid UTF-8 is really in the double-byte code page
/// the file declares.
///
/// Common characters in those pages (GBK `C7 BD`) are also valid two-byte
/// UTF-8, so a file with little text can pass for it. Real UTF-8 in these
/// languages has three-byte characters, and only R2007+ files should be
/// UTF-8 at all.
bool _isDoubleByteText(Uint8List bytes, Iterable<String> utf8) {
  var twoByte = false;
  for (final s in utf8) {
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (c >= 0x800) return false;
      if (c >= 0x80) twoByte = true;
    }
  }
  return twoByte &&
      !isR2007Dxf(bytes) &&
      (CadCodePage.named(declaredCodePage(bytes) ?? '')?.isDoubleByte ?? false);
}

/// The code page for a file whose text is not UTF-8, reported to [diag].
CadCodePage _codePageOf(Uint8List bytes, List<CadDiagnostic> diag) {
  final name = declaredCodePage(bytes);
  final page = name == null ? null : CadCodePage.named(name);
  final used = page ?? CadCodePage.windows1252;
  final unsupported = name != null && page == null;
  diag.add(
    CadDiagnostic(
      unsupported ? CadDiagnosticLevel.warning : CadDiagnosticLevel.info,
      unsupported
          ? 'code page $name is not supported; text decoded as ${used.name}'
          : 'text is not UTF-8; decoded as ${used.name}',
    ),
  );
  return used;
}

/// Fast inline ASCII integer parse for group-code lines; falls back to
/// [int.tryParse] only on non-ASCII whitespace.
int? _parseCode(String text, int start, int end) {
  var p = start;
  while (p < end) {
    final c = text.codeUnitAt(p);
    if (c > 0x20) break;
    p++;
  }
  var q = end;
  while (q > p) {
    final c = text.codeUnitAt(q - 1);
    if (c > 0x20) break;
    q--;
  }
  if (p >= q) return null;
  var neg = false;
  var c = text.codeUnitAt(p);
  if (c == 0x2D) {
    neg = true;
    p++;
  } else if (c == 0x2B) {
    p++;
  }
  if (p >= q) return null;
  var acc = 0;
  for (var i = p; i < q; i++) {
    c = text.codeUnitAt(i);
    if (c < 0x30 || c > 0x39) {
      if (c >= 0x80) return int.tryParse(text.substring(start, end).trim());
      return null;
    }
    acc = acc * 10 + (c - 0x30);
    if (acc > 0x3FFFFFFF) {
      return int.tryParse(text.substring(start, end).trim());
    }
  }
  return neg ? -acc : acc;
}

bool _isBlank(String text, int start, int end) {
  for (var i = start; i < end; i++) {
    final c = text.codeUnitAt(i);
    if (c > 0x20) {
      if (c >= 0x80) return text.substring(start, end).trim().isEmpty;
      return false;
    }
  }
  return true;
}

List<DxfTag> _tokenizeAscii(String text, List<CadDiagnostic> diag) {
  final tags = <DxfTag>[];
  final len = text.length;
  var pos = 0;
  if (len > 0 && text.codeUnitAt(0) == 0xFEFF) pos = 1;
  var bad = 0;
  String? firstBad;
  var lineNo = 0;

  while (pos < len) {
    // Line 1: group code.
    final cStart = pos;
    var cEnd = pos;
    while (cEnd < len && text.codeUnitAt(cEnd) != 0x0A) {
      cEnd++;
    }
    final nextPos = cEnd < len ? cEnd + 1 : len;
    var cTrim = cEnd;
    if (cTrim > cStart && text.codeUnitAt(cTrim - 1) == 0x0D) cTrim--;
    lineNo++;

    if (nextPos >= len) {
      // Last line with no value line after it.
      if (!_isBlank(text, cStart, cTrim)) {
        diag.add(
          const CadDiagnostic(
            CadDiagnosticLevel.warning,
            'file ends with a group code but no value',
          ),
        );
      }
      break;
    }

    final code = _parseCode(text, cStart, cTrim);
    if (code == null) {
      bad++;
      firstBad ??= 'line $lineNo: "${_clip(text.substring(cStart, cTrim))}"';
      pos = nextPos; // Resynchronise one line on.
      continue;
    }

    // Line 2: tag value.
    final vStart = nextPos;
    var vEnd = nextPos;
    while (vEnd < len && text.codeUnitAt(vEnd) != 0x0A) {
      vEnd++;
    }
    pos = vEnd < len ? vEnd + 1 : len;
    var vTrim = vEnd;
    if (vTrim > vStart && text.codeUnitAt(vTrim - 1) == 0x0D) vTrim--;
    lineNo++;

    tags.add(DxfTag(code, text.substring(vStart, vTrim)));
  }

  if (bad > 0) {
    diag.add(
      CadDiagnostic(
        CadDiagnosticLevel.warning,
        'skipped $bad malformed group code lines (first at $firstBad)',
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
  // Strings outside ASCII, by tag index: they decode once all are known.
  final pending = <int, Uint8List>{};
  String cstr() {
    final start = p;
    var ascii = true;
    while (bytes[p] != 0) {
      if (bytes[p++] >= 0x80) ascii = false;
    }
    final raw = Uint8List.sublistView(bytes, start, p++);
    if (ascii) return String.fromCharCodes(raw);
    pending[tags.length] = raw;
    return '';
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
  _decodePending(tags, pending, bytes, diag);
  return tags;
}

/// Fills in the [pending] strings of a binary DXF.
void _decodePending(
  List<DxfTag> tags,
  Map<int, Uint8List> pending,
  Uint8List bytes,
  List<CadDiagnostic> diag,
) {
  final decoded = pending.map((i, raw) => MapEntry(i, decodeUtf8(raw)));
  if (decoded.containsValue(null) ||
      _isDoubleByteText(bytes, decoded.values.nonNulls)) {
    final page = _codePageOf(bytes, diag);
    // A short code page string can pass for UTF-8, so before R2007 one
    // string that isn't UTF-8 settles it for all of them.
    final utf8File = isR2007Dxf(bytes);
    pending.forEach((i, raw) {
      if (!utf8File || decoded[i] == null) decoded[i] = page.decode(raw);
    });
  }
  decoded.forEach((i, s) => tags[i] = DxfTag(tags[i].code, s!));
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
