/// Pure-Dart reader for MicroStation DGN drawings.
library;

import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// Reads a DGN file. Not implemented yet: returns an empty drawing with a
/// diagnostic so viewers can report it.
CadDrawing readDgn(Uint8List bytes) {
  final format = sniffCadFormat(bytes);
  return CadDrawing(format: format, diagnostics: [
    CadDiagnostic(CadDiagnosticLevel.error,
        '${format == CadFormat.dgnV8 ? 'DGN V8' : 'DGN V7'} is not supported yet'),
  ]);
}
