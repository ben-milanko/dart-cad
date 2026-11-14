import 'package:cad_dgn/cad_dgn.dart' as dgn;
import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:flutter/foundation.dart';

/// Thrown when bytes can't be opened as any supported drawing format.
class CadOpenException implements Exception {
  CadOpenException(this.message, {this.notCad = false});

  /// Why, in English (the readers' own wording).
  final String message;

  /// True when the bytes are no supported format at all, so a host can
  /// say so in the UI language.
  final bool notCad;

  @override
  String toString() => message;
}

/// Opens drawing bytes, detecting the format.
///
/// [references] holds other files the drawing references (DGN reference
/// attachments), keyed by file name; see [cadReferencedFiles]. Parsing
/// runs off the UI thread where the platform allows it.
Future<CadDrawing> openCadDrawing(
  Uint8List bytes, {
  Map<String, Uint8List> references = const {},
}) => compute(_parse, (bytes, references), debugLabel: 'openCadDrawing');

CadDrawing _parse((Uint8List, Map<String, Uint8List>) args) =>
    parseCadDrawing(args.$1, references: args.$2);

/// File names of other drawings [bytes] references, which a host can
/// fetch (usually from the same folder) and pass to [openCadDrawing].
List<String> cadReferencedFiles(Uint8List bytes) =>
    dgn.dgnReferencedFiles(bytes);

/// Synchronous version of [openCadDrawing].
CadDrawing parseCadDrawing(
  Uint8List bytes, {
  Map<String, Uint8List> references = const {},
}) {
  switch (sniffCadFormat(bytes)) {
    case CadFormat.dwg:
      try {
        return readDwg(bytes);
      } on DwgUnsupportedException catch (e) {
        throw CadOpenException(e.message);
      }
    case CadFormat.dgnV7:
    case CadFormat.dgnV8:
      return dgn.readDgn(bytes, references: references);
    case CadFormat.dxf:
      return readDxf(bytes);
    case CadFormat.unknown:
      throw CadOpenException('Not a DWG, DXF or DGN file', notCad: true);
  }
}
