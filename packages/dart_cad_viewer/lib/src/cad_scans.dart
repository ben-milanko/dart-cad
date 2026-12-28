import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart' show CadDefinitions;
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart';
import 'package:cad_solid/cad_solid.dart'
    show Frame3, PartSource, placeOfInsert, unitsPerMm;
import 'package:flutter/foundation.dart';

import 'cad_document.dart';

/// Reads a scan by the name of its file, in the units and axes of the file,
/// off the UI thread where the platform allows it. Throws a [ScanException]
/// when it can't be read.
Future<CadScan> openCadScan(String name, Uint8List bytes) =>
    compute(_read, (name, bytes), debugLabel: 'openCadScan');

CadScan _read((String, Uint8List) file) => readScan(
  file.$2,
  scanFormatOf(file.$1) ??
      (throw const ScanException(ScanProblem.unknown, 'Not a scan')),
);

/// What the numbers in a scan file mean, which most of them don't say.
class CadScanSetup {
  const CadScanSetup({required this.units, required this.yUp});

  /// The likeliest: phone apps write metres with Y up, scanners for parts
  /// millimetres with Z up.
  factory CadScanSetup.guess(CadScanFormat format, CadScan scan) {
    final (low, high) = scan.box;
    final d = high - low;
    final longest = math.max(d.x, math.max(d.y, d.z));
    // A part of 30 mm, or a room of 30 m. STL comes from part scanners.
    final most = format == CadScanFormat.stl ? 3 : 30;
    return CadScanSetup(
      units: format == CadScanFormat.las || longest < most
          ? CadUnits.meters
          : CadUnits.millimeters,
      yUp: format.isYUp,
    );
  }

  final CadUnits units;

  /// Whether heights are along Y rather than Z.
  final bool yUp;

  CadScanSetup copyWith({CadUnits? units, bool? yUp}) =>
      CadScanSetup(units: units ?? this.units, yUp: yUp ?? this.yUp);

  /// [scan] in a drawing in [to].
  CadScan apply(CadScan scan, CadUnits to) =>
      scan.scaled(unitsPerMm(to) / unitsPerMm(units), yUp: yUp);
}

/// The [PartSource.kind] of a scan.
const cadScanKind = 'scan';

/// A block that shows [scan], as [CadScanSetup.apply] gives it, which is in
/// the file [file]. In plan, and without that file, it is the box around it.
CadBlock scanBlock(
  String name,
  CadScan scan, {
  required String file,
  required CadScanSetup setup,
  required CadUnits units,
}) {
  final (low, high) = scan.box;
  final a = low + scan.origin, b = high + scan.origin;
  CadVec3 corner(int i) => CadVec3(
    i & 1 == 0 ? a.x : b.x,
    i & 2 == 0 ? a.y : b.y,
    i & 4 == 0 ? a.z : b.z,
  );
  return CadBlock(
    name,
    scan: scan,
    entities: [
      for (var i = 0; i < 8; i++)
        for (final side in [1, 2, 4])
          if (i & side == 0)
            CadLine(
              const CadEntityProps(),
              start: corner(i),
              end: corner(i | side),
            ),
    ],
    source: PartSource(
      id: PartSource.newId(),
      kind: cadScanKind,
      units: units,
      data: {
        'file': file,
        'fileUnits': setup.units.name,
        if (setup.yUp) 'yUp': true,
      },
    ).encode(),
  );
}

/// A new drawing, in millimetres, of a scan from [file].
CadDrawing scanDrawing(String file, CadScan scan, CadScanSetup setup) {
  final d = CadDrawing(
    units: CadUnits.millimeters,
    layers: {'0': const CadLayer('0')},
  );
  final (insert, define) = scanInsert(d, file, scan, setup);
  return CadDrawing(
    units: d.units,
    layers: {...d.layers, for (final l in define.layers) l.name: l},
    blocks: {for (final b in define.blocks) b.name: b},
    modelSpace: [insert],
  );
}

/// What to add to [drawing] to show a scan from [file] in it. It goes where
/// its own coordinates put it, unless that is clear of [used], what is drawn
/// already: then it goes beside that.
(CadInsert, CadDefinitions) scanInsert(
  CadDrawing drawing,
  String file,
  CadScan scan,
  CadScanSetup setup, {
  CadBounds? used,
}) {
  final units = drawing.units == CadUnits.unitless
      ? CadUnits.millimeters
      : drawing.units;
  final dot = file.lastIndexOf('.');
  final own = (dot > 0 ? file.substring(0, dot) : file).replaceAll(
    // What the names of blocks can't have.
    RegExp(r'[<>/\\":;?*|,=`]'),
    '_',
  );
  final taken = {for (final n in drawing.blocks.keys) n.toLowerCase()};
  var name = own;
  for (var i = 2; taken.contains(name.toLowerCase()); i++) {
    name = '$own $i';
  }
  final block = scanBlock(
    name,
    setup.apply(scan, units),
    file: file,
    setup: setup,
    units: units,
  );
  var position = CadVec3.zero;
  if (used != null && !used.isEmpty) {
    final shown = block.scan!;
    final (low, high) = shown.box;
    final a = low + shown.origin, b = high + shown.origin;
    if (a.x > used.maxX ||
        b.x < used.minX ||
        a.y > used.maxY ||
        b.y < used.minY) {
      position = CadVec3(used.maxX + (b.x - a.x) * 0.1 - a.x, used.minY - a.y);
    }
  }
  return (
    CadInsert(
      const CadEntityProps(layer: 'Scan'),
      block: name,
      position: position,
    ),
    CadDefinitions(
      blocks: [block],
      layers: [
        if (!drawing.layers.containsKey('Scan'))
          const CadLayer('Scan', color: CadIndexColor(8)),
      ],
    ),
  );
}

/// The flat surface [hit] is on, by a point of it and which way it faces, in
/// the coordinates of the drawing. For a scan it is made of all the points
/// around, so it is far more exact than any one of them. Null where it
/// isn't flat, and for a line.
(CadVec3, CadVec3)? surfaceOf(CadSceneHit hit) {
  if (hit.item.primitive case CadScanSkin(:final scan, :final matrix)) {
    final found = flatSurfaceAt(scan, matrix.inverted().map(hit.point));
    if (found == null) return null;
    // Where it was asked, on the plane.
    final at = matrix.inverted().map(hit.point);
    final on = at - found.normal * found.heightOf(at);
    return (matrix.map(on), matrix.mapVector(found.normal).normalized());
  }
  final n = hit.normal;
  return n == null ? null : (hit.point, n);
}

/// Where [insert], of a scan, puts it, and how many times as large. Null when
/// it stretches or mirrors it, or shows it several times.
(Frame3, double)? scanPlace(CadInsert insert) {
  final s = insert.scale;
  if (s.x <= 0 ||
      (s.y - s.x).abs() > 1e-9 * s.x ||
      (s.z - s.x).abs() > 1e-9 * s.x ||
      insert.rows > 1 ||
      insert.columns > 1) {
    return null;
  }
  final place = placeOfInsert(
    CadInsert(
      insert.props,
      block: insert.block,
      position: insert.position,
      rotation: insert.rotation,
      normal: insert.normal,
    ),
    CadVec3.zero,
  );
  return place == null ? null : (place, s.x);
}

/// The file of the scan [block] shows; null when it shows none.
String? scanFileOf(CadBlock block) => _scanOf(block)?.data['file'] as String?;

PartSource? _scanOf(CadBlock block) {
  final s = PartSource.decode(block.source);
  return s != null && s.kind == cadScanKind && s.data['file'] is String
      ? s
      : null;
}

/// Fills [CadBlock.scan] from [find], for the blocks that name one.
void attachScans(CadDrawing drawing, CadReferenceLoader find) {
  final read = <String, CadScan?>{};
  final missing = <String>{};
  for (final block in drawing.blocks.values) {
    final source = _scanOf(block);
    if (source == null || block.scan != null) continue;
    // Never outside of the folder of the drawing.
    final file = '${source.data['file']}'.split(RegExp(r'[/\\]')).last;
    final scan = read.putIfAbsent(file.toLowerCase(), () {
      final format = scanFormatOf(file);
      final bytes = format == null ? null : find(file);
      if (bytes == null) return null;
      try {
        return readScan(bytes, format!);
      } on ScanException {
        return null;
      }
    });
    if (scan == null) {
      missing.add(file);
      continue;
    }
    final units = CadUnits.values.asNameMap()[source.data['fileUnits']];
    block.scan = CadScanSetup(
      units: units ?? CadUnits.millimeters,
      yUp: source.data['yUp'] == true,
    ).apply(scan, source.units);
  }
  if (missing.isEmpty) return;
  drawing.diagnostics.add(
    CadDiagnostic(
      CadDiagnosticLevel.info,
      'scan files not supplied: ${(missing.toList()..sort()).join(', ')}',
    ),
  );
}
