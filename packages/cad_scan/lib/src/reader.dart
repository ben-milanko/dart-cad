import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'las.dart';
import 'obj.dart';
import 'ply.dart';
import 'stl.dart';
import 'xyz.dart';

/// Why a scan can't be read.
enum ScanProblem {
  /// It isn't a scan this knows, or is too damaged to tell.
  unknown,

  /// A LAZ file, or a LAS file with compressed points.
  compressed,

  /// There is nothing in it.
  empty,
}

class ScanException implements Exception {
  const ScanException(this.problem, this.message);

  final ScanProblem problem;

  /// In English, for logs.
  final String message;

  @override
  String toString() => message;
}

enum CadScanFormat {
  stl,
  obj,
  ply,
  las,
  xyz;

  /// Whether files of this kind have heights in Y, as those of phone apps
  /// do, rather than in Z.
  bool get isYUp => this == obj;

  /// The endings of names of such files.
  static const extensions = {
    'stl': stl,
    'obj': obj,
    'ply': ply,
    'las': las,
    'laz': las,
    'xyz': xyz,
    'pts': xyz,
    'asc': xyz,
  };
}

/// What the name of a file says it is; null when that is no scan.
CadScanFormat? scanFormatOf(String name) =>
    CadScanFormat.extensions[name
        .substring(name.lastIndexOf('.') + 1)
        .toLowerCase()];

/// Reads a scan, in the units and axes of the file. Of more than [mostPoints]
/// it keeps an even part, unless they make a surface.
///
/// Throws a [ScanException] when there is nothing to show.
CadScan readScan(
  Uint8List bytes,
  CadScanFormat format, {
  int mostPoints = 20000000,
}) {
  final CadScan scan;
  try {
    scan = switch (format) {
      CadScanFormat.stl => readStl(bytes),
      CadScanFormat.obj => readObj(bytes, mostPoints),
      CadScanFormat.ply => readPly(bytes, mostPoints),
      CadScanFormat.las => readLas(bytes, mostPoints),
      CadScanFormat.xyz => readXyz(bytes, mostPoints),
    };
  } on RangeError {
    throw ScanException(ScanProblem.unknown, 'Damaged ${format.name} file');
  }
  if (scan.isEmpty) {
    throw ScanException(ScanProblem.empty, 'No points in the file');
  }
  return scan;
}
