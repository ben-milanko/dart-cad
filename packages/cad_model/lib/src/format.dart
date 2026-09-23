import 'dart:typed_data';

/// The on-disk formats this toolkit reads.
enum CadFormat { dwg, dgnV7, dgnV8, unknown }

/// Sniffs the format from the first bytes of a file.
///
/// DWG starts with an ASCII version tag (`AC1015`, `AC1032`, ...). DGN V8 is
/// an OLE compound file. DGN V7 (ISFF) starts with a type-9 TCB element
/// header (`0x08 0x09`) or a 3D variant (`0xC8 0x09`).
CadFormat sniffCadFormat(Uint8List bytes) {
  if (bytes.length >= 6 && bytes[0] == 0x41 && bytes[1] == 0x43) {
    final tag = String.fromCharCodes(bytes.sublist(0, 6));
    if (RegExp(r'^AC\d{4}$').hasMatch(tag)) return CadFormat.dwg;
  }
  const ole = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
  if (bytes.length >= ole.length) {
    var isOle = true;
    for (var i = 0; i < ole.length; i++) {
      if (bytes[i] != ole[i]) {
        isOle = false;
        break;
      }
    }
    if (isOle) return CadFormat.dgnV8;
  }
  if (bytes.length >= 2 &&
      (bytes[0] == 0x08 || bytes[0] == 0xC8) &&
      bytes[1] == 0x09) {
    return CadFormat.dgnV7;
  }
  return CadFormat.unknown;
}
