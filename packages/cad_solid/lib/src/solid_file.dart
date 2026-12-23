import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'iges_read.dart';
import 'sat_read.dart';
import 'step_read.dart';

/// The extensions of the 3D files from other programs that [readSolidFile]
/// reads.
const solidFileExtensions = [
  'step',
  'stp',
  'igs',
  'iges',
  'sat',
  'sab',
  'smt',
  'smb',
];

/// Whether [bytes] are a file for [readSolidFile].
bool isSolidFile(Uint8List bytes) =>
    isStep(bytes) || isSat(bytes) || isIges(bytes);

/// The parts in a STEP, IGES or ACIS file, whatever it is called: see
/// [readStep], [readIges] and [readSat]. Throws a [FormatException] when it is
/// none of them.
CadDrawing readSolidFile(
  Uint8List bytes, {
  String name = 'Part',
  CadUnits units = CadUnits.millimeters,
}) => isSat(bytes)
    ? readSat(bytes, name: name, units: units)
    : isIges(bytes)
    ? readIges(bytes, name: name, units: units)
    : readStep(bytes, name: name, units: units);
