/// Pure-Dart reader for MicroStation DGN drawings.
library;

import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'src/v7.dart';
import 'src/v8.dart';

export 'src/default_colors.dart' show dgnLineweight;
export 'src/v7.dart' show DgnFormatException, vaxDouble;
export 'src/v8.dart' show DgnSave, DgnSaveException;

/// Reads a DGN file, V7 (ISFF) or V8 (OLE container).
///
/// A V8 drawing can reference other design files; pass their bytes in
/// [references], keyed by file name (see [dgnReferencedFiles]). Files it
/// references but that aren't supplied are listed in an info diagnostic.
///
/// Throws [DgnFormatException] if the bytes are not a readable DGN file.
CadDrawing readDgn(
  Uint8List bytes, {
  Map<String, Uint8List> references = const {},
}) {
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

/// Whether [drawing] was opened from a V8 file, which [encodeDgn] needs.
bool canEncodeDgn(CadDrawing drawing) => drawing.formatData is DgnV8Data;

/// [drawing], which was read from a V8 file and edited, as a V8 file.
///
/// It is the original file with the edited objects changed in it, so what
/// this package doesn't read is kept. An unedited drawing comes back byte
/// for byte. The result says which edits it couldn't hold. [modified] is
/// the time to put on what changed.
///
/// Throws [DgnSaveException] when [canEncodeDgn] is false, or when the new
/// file doesn't read back as it should.
DgnSave encodeDgn(CadDrawing drawing, {DateTime? modified}) =>
    saveDgnV8(drawing, modified: modified);
