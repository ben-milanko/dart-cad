/// Pure-Dart reader for MicroStation DGN drawings.
library;

import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'src/v7.dart';
import 'src/v8.dart';

export 'src/v7.dart' show DgnFormatException, vaxDouble;

/// Reads a DGN file, V7 (ISFF) or V8 (OLE container).
///
/// Throws [DgnFormatException] if the bytes are not a readable DGN file.
CadDrawing readDgn(Uint8List bytes) {
  final format = sniffCadFormat(bytes);
  if (format == CadFormat.dgnV8) return DgnV8Reader(bytes).read();
  return DgnV7Reader(bytes).read();
}
