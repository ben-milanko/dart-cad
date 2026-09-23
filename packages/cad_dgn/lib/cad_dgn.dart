/// Pure-Dart reader for MicroStation DGN drawings.
library;

import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'src/v7.dart';
import 'src/v8.dart';

export 'src/default_colors.dart' show dgnLineweight;
export 'src/v7.dart' show DgnFormatException, vaxDouble;

/// Reads a DGN file, V7 (ISFF) or V8 (OLE container).
///
/// A V8 drawing can reference other design files; pass their bytes in
/// [references], keyed by file name (see [dgnReferencedFiles]). Files it
/// references but that aren't supplied are listed in an info diagnostic.
///
/// Throws [DgnFormatException] if the bytes are not a readable DGN file.
CadDrawing readDgn(Uint8List bytes,
    {Map<String, Uint8List> references = const {}}) {
  final format = sniffCadFormat(bytes);
  if (format == CadFormat.dgnV8) {
    return DgnV8Reader(bytes, references: references).read();
  }
  return DgnV7Reader(bytes).read();
}

/// File names of the other design files a DGN drawing references, so a
/// caller can fetch them (from the same folder) before [readDgn].
List<String> dgnReferencedFiles(Uint8List bytes) =>
    sniffCadFormat(bytes) == CadFormat.dgnV8
        ? DgnV8Reader.referencedFiles(bytes)
        : const [];
