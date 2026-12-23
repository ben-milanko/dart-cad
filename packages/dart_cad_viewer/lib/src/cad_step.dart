import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart';

/// Reads the parts in a STEP file into a drawing in [units], off the UI
/// thread where the platform allows it. [name] is for a part without one.
/// See [readStep], and [isStep] for whether [bytes] are such a file.
Future<CadDrawing> openStep(
  Uint8List bytes, {
  required String name,
  CadUnits units = CadUnits.millimeters,
}) => compute(_read, (bytes, name, units), debugLabel: 'openStep');

CadDrawing _read((Uint8List, String, CadUnits) file) =>
    readStep(file.$1, name: file.$2, units: file.$3);
