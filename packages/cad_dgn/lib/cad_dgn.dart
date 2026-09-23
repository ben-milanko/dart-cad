/// Pure-Dart reader for MicroStation DGN drawings.
library;

import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'src/v7.dart';

export 'src/v7.dart' show DgnFormatException, vaxDouble;

/// Reads a DGN file. V7 (ISFF) is supported; V8 returns an empty drawing
/// with an error diagnostic.
CadDrawing readDgn(Uint8List bytes) {
  final format = sniffCadFormat(bytes);
  if (format == CadFormat.dgnV7) return DgnV7Reader(bytes).read();
  return CadDrawing(format: format, diagnostics: [
    const CadDiagnostic(
        CadDiagnosticLevel.error, 'DGN V8 is not supported yet'),
  ]);
}
