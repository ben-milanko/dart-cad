import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'sat_read.dart';
import 'step_read.dart';

/// The extensions of the 3D files from other programs that [readSolidFile]
/// reads.
const solidFileExtensions = ['step', 'stp', 'sat', 'sab', 'smt', 'smb'];

/// Whether [bytes] are a file for [readSolidFile].
bool isSolidFile(Uint8List bytes) => isStep(bytes) || isSat(bytes);

/// The parts in a STEP or ACIS file, whatever it is called: see [readStep]
/// and [readSat]. Throws a [FormatException] when it is neither.
CadDrawing readSolidFile(
  Uint8List bytes, {
  String name = 'Part',
  CadUnits units = CadUnits.millimeters,
}) => isSat(bytes)
    ? readSat(bytes, name: name, units: units)
    : readStep(bytes, name: name, units: units);
