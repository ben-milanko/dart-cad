import 'package:cad_dgn/cad_dgn.dart' as dgn;
import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_model/cad_model.dart';
import 'package:flutter/foundation.dart';

/// Thrown when bytes can't be opened as any supported drawing format.
class CadOpenException implements Exception {
  CadOpenException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Opens drawing bytes, detecting the format.
///
/// Parsing runs off the UI thread where the platform allows it.
Future<CadDrawing> openCadDrawing(Uint8List bytes) =>
    compute(_parse, bytes, debugLabel: 'openCadDrawing');

CadDrawing _parse(Uint8List bytes) => parseCadDrawing(bytes);

/// Synchronous version of [openCadDrawing].
CadDrawing parseCadDrawing(Uint8List bytes) {
  switch (sniffCadFormat(bytes)) {
    case CadFormat.dwg:
      try {
        return readDwg(bytes);
      } on DwgUnsupportedException catch (e) {
        throw CadOpenException(e.message);
      }
    case CadFormat.dgnV7:
    case CadFormat.dgnV8:
      return dgn.readDgn(bytes);
    case CadFormat.unknown:
      throw CadOpenException('Not a DWG or DGN file');
  }
}
