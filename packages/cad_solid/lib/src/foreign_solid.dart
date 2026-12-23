import 'package:cad_model/cad_model.dart';

import 'part_source.dart';

/// Whether [block] is a solid of another program: one of a DWG file, or a
/// part read from a file of another kind.
bool isForeignSolid(CadBlock block) => block.source == null
    ? block.hasSurfaces
    : PartSource.decode(block.source)?.kind == PartSource.importedKind;

final _surfaces = Expando<List<CadSurface>>();

/// The faces of the solid that [block] is, each by itself. Empty when it is
/// none of another program's.
List<CadSurface> surfacesOf(CadBlock block) {
  if (block.hasSurfaces) return block.surfaces;
  if (!isForeignSolid(block)) return const [];
  return _surfaces[block] ??= _imported(block);
}

List<CadSurface> _imported(CadBlock block) {
  final sizes = PartSource.decode(block.source)!.importedFaces;
  final all = [...block.entities.whereType<CadFace>()];
  // One that was changed since isn't the part any more.
  if (sizes.fold(0, (n, s) => n + s) != all.length) return const [];
  final out = <CadSurface>[];
  var next = 0;
  for (final size in sizes) {
    final faces = all.sublist(next, next += size);
    if (faces.isEmpty) continue;
    final points = <CadVec3>[], known = <CadVec3, int>{};
    out.add(
      CadSurface(
        faces.first.props,
        points: points,
        faces: [
          for (final f in faces)
            [
              for (final p in f.corners.take(3))
                known[p] ??= () {
                  points.add(p);
                  return points.length - 1;
                }(),
            ],
        ],
      ),
    );
  }
  return out;
}
