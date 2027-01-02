import 'dart:convert';
import 'dart:typed_data';

import 'bit_reader.dart';
import 'dwg_file.dart';
import 'objects.dart';

/// The same block extension dictionary entry as in DartCAD's DXF files.
/// Only the part tools interpret the design. Keep unknown versions intact.
const _key = 'DARTCAD';

/// Looks up the design by name in this block's own dictionary. Never infer
/// it from a block name, object order or another application's XRECORD.
String? readPartRecord(
  DwgObjectReader reader,
  DwgObject block, {
  void Function(int)? onRead,
}) {
  final dict = reader.open(block.dictionary)?.$1;
  if (dict == null || dict.type != DwgType.dictionary) return null;
  final count = dict.data.readBL();
  if (count == 0) return null;
  if (count < 0 || count > dict.handles.bitsRemaining ~/ 8) {
    throw DwgFormatException('invalid block dictionary size');
  }
  dict.data.readBS(); // cloning flag
  dict.data.readRC(); // hard owner flag
  int? handle;
  for (var i = 0; i < count; i++) {
    final name = dict.readTV();
    final entry = dict.readHandle();
    if (name.toUpperCase() != _key) continue;
    if (handle != null) throw DwgFormatException('duplicate $_key record');
    handle = entry;
  }
  if (handle == null) return null;
  if (dict.handle != block.dictionary || dict.owner != block.handle) {
    throw DwgFormatException('invalid $_key dictionary owner');
  }
  final record = reader.open(handle)?.$1;
  if (record == null ||
      record.type != DwgType.xrecord ||
      record.handle != handle ||
      record.owner != dict.handle) {
    throw DwgFormatException('invalid $_key record or owner');
  }
  final r = record.data;
  final size = r.readBL();
  if (size <= 0 || size > r.bitsRemaining ~/ 8) {
    throw DwgFormatException('invalid $_key record size');
  }
  // A group cannot borrow bytes from the cloning flag or the handle stream.
  r.bitLimit = r.bitPosition + size * 8;
  final text = StringBuffer();
  while (r.bitsRemaining > 0) {
    if (r.readRS() != 1) throw DwgFormatException('unexpected $_key group');
    final n = r.readRS() & 0xffff;
    if (!record.version.isR2007Plus) r.readRC(); // code page
    for (var i = 0; i < n; i++) {
      final c = record.version.isR2007Plus ? r.readRS() : r.readRC();
      if (c == 0 && i == n - 1) break;
      if (c < 0 || c > 127) throw DwgFormatException('non-ASCII $_key data');
      text.writeCharCode(c);
    }
  }
  try {
    // The Base64 codec also accepts URL escapes and missing padding. A
    // damaged record must not become editable through such a repair.
    final encoded = text.toString();
    final bytes = base64.decode(encoded);
    if (bytes.isEmpty || base64.encode(bytes) != encoded) {
      throw const FormatException();
    }
    final source = utf8.decode(bytes);
    onRead?.call(handle);
    return source;
  } on FormatException {
    throw DwgFormatException('damaged $_key data');
  }
}

/// Encodes only the data groups of a DWG design XRECORD. The enclosing
/// object writes their byte count and cloning flag. Group 1 strings are
/// inline here, even where ordinary DWG text has a separate string stream.
Uint8List encodePartRecord(String source, DwgVersion version) {
  if (!version.isR2000Plus) throw UnsupportedError('$_key in $version');
  final bytes = utf8.encode(source);
  // Encoding an unpaired surrogate silently substitutes a replacement
  // character. Reject any source the reader could not reproduce exactly.
  if (source.isEmpty || utf8.decode(bytes) != source) {
    throw ArgumentError('Expected a non-empty, lossless UTF-8 design');
  }
  final text = base64.encode(bytes);
  const chunk = 240; // Same split as the DXF writer.
  final wide = version.isR2007Plus;
  final count = (text.length + chunk - 1) ~/ chunk;
  final out = Uint8List(count * (wide ? 4 : 5) + text.length * (wide ? 2 : 1));
  var at = 0;
  for (var i = 0; i < text.length; i += chunk) {
    final n = (text.length - i).clamp(0, chunk);
    // Little-endian group code and length. Both fit in the low byte.
    out[at] = 1;
    out[at + 2] = n;
    at += 4;
    if (!wide) out[at++] = 30; // Windows-1252
    for (var j = 0; j < n; j++) {
      out[at] = text.codeUnitAt(i + j);
      at += wide ? 2 : 1;
    }
  }
  return out;
}
