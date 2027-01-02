import 'dart:convert';
import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_model/cad_model.dart';

import 'sample_drawings.dart';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/write_samples.dart OUT_DIR');
    exitCode = 64;
    return;
  }
  final dir = Directory(args.single)..createSync(recursive: true);
  final manifest = <String, Object>{};
  for (final entry in samples().entries) {
    final drawing = entry.value;
    final timer = Stopwatch()..start();
    final save = encodeDwg(drawing);
    timer.stop();
    final name = '${entry.key}.dwg';
    File('${dir.path}/$name').writeAsBytesSync(save.bytes);
    stdout.writeln(
      '$name: ${save.bytes.length} bytes, ${timer.elapsedMilliseconds} ms, omitted ${save.unsaved}, simplified ${save.simplified}',
    );
    manifest[name] = {
      'units': drawing.units.name,
      'layers': drawing.layers.keys.toList(),
      'model': describe(drawing.modelSpace),
      'blocks': {
        for (final b in drawing.blocks.values) b.name: describe(b.entities),
      },
      if (drawing.blocks.values.any((b) => b.isXref))
        'xrefs': [
          for (final b in drawing.blocks.values.where((b) => b.isXref))
            {
              'name': b.name,
              'path': b.xrefPath,
              'mode': b.isOverlay ? 'overlaid' : 'attached',
              'modelInsertions': [
                for (final e in drawing.modelSpace.whereType<CadInsert>())
                  if (e.block == b.name)
                    [e.position.x, e.position.y, e.position.z],
              ],
            },
        ],
      'sheets': [
        for (final l in drawing.layouts)
          {
            'name': l.name,
            'block': l.block,
            'mm': [l.page?.width, l.page?.height],
            'unitsPerMm': l.unitsPerMm,
          },
      ],
      'omitted': save.unsaved,
      'simplified': save.simplified,
    };
  }
  File('${dir.path}/expected.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(manifest)}\n',
  );
}

Map<String, Object> describe(List<CadEntity> entities) {
  final counts = <String, int>{};
  final samples = <String, Object>{};
  List<double> xyz(CadVec3 v) => [v.x, v.y, v.z];
  for (final e in entities) {
    final kind = switch (e) {
      CadDimension() => 'DIMENSION_${e.kind.name}',
      CadPolyline() => e.is3d ? 'POLYLINE_3D' : 'LWPOLYLINE',
      CadRay() => e.bothWays ? 'XLINE' : 'RAY',
      CadFace() => '3DFACE',
      CadAttributeDefinition() => 'ATTDEF',
      CadInsert() when e.rows * e.columns > 1 => 'MINSERT',
      _ => e.runtimeType.toString().substring(3).toUpperCase(),
    };
    counts[kind] = (counts[kind] ?? 0) + 1;
    samples.putIfAbsent(
      kind,
      () => switch (e) {
        CadLine() => [xyz(e.start), xyz(e.end)],
        CadCircle(:final center, :final radius) ||
        CadArc(
          :final center,
          :final radius,
        ) => {'center': xyz(center), 'radius': radius},
        CadEllipse() => xyz(e.center),
        CadRay() => xyz(e.start),
        CadPoint() => xyz(e.position),
        CadFace(:final corners) ||
        CadSolid(:final corners) => corners.map(xyz).toList(),
        CadPolyline() => [
          for (final v in e.vertices) [v.x, v.y, v.z],
        ],
        CadSpline() => e.controlPoints.map(xyz).toList(),
        CadDimension() => e.points.map(xyz).toList(),
        CadMLine() => [for (final v in e.vertices) xyz(v.point)],
        CadLeader() => e.vertices.map(xyz).toList(),
        CadHatch() => [
          for (final l in e.loops)
            [
              for (final v in l) [v.x, v.y],
            ],
        ],
        CadInsert() => {
          'point': xyz(e.position),
          'block': e.block,
          'attributes': e.attributes.map((a) => a.text).toList(),
        },
        CadText(:final position, :final text) ||
        CadMText(:final position, :final text) ||
        CadTolerance(
          :final position,
          :final text,
        ) => {'point': xyz(position), 'text': text},
        CadViewport() => xyz(e.center),
        _ => throw StateError(kind),
      },
    );
  }
  return {
    'counts': counts,
    'firstOfEachKind': samples,
    if (entities.length > 1000)
      'lastLineEnd': xyz((entities.last as CadLine).end),
  };
}
