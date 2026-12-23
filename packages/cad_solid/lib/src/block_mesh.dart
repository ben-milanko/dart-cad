import 'package:cad_model/cad_model.dart';

import 'assembly.dart';
import 'foreign_solid.dart';
import 'frame.dart';
import 'mesh.dart';

/// The skin of the part that [block] draws, from its surfaces or, without
/// those, its faces, with that of the blocks it holds. [find] looks blocks
/// up by name. Empty when it is no solid.
///
/// Each surface is a face of the mesh. Points within [weld] of each other
/// become one: programs that draw parts from a picture round each face's
/// corners on its own.
TriMesh meshOfBlock(
  CadBlock block,
  CadBlock? Function(String name) find, {
  double weld = 1e-5,
}) {
  final b = MeshBuilder(weld: weld);
  void add(CadBlock block, List<CadVec3 Function(CadVec3)> out, int depth) {
    CadVec3 at(CadVec3 p) => out.reversed.fold(p, (p, f) => f(p));
    void fan(List<CadVec3> ring) {
      for (var i = 1; i + 1 < ring.length; i++) {
        b.triangle(ring[0], ring[i], ring[i + 1]);
      }
    }

    final surfaces = surfacesOf(block);
    for (final s in surfaces) {
      b.nextFace();
      final points = [for (final p in s.points) at(p)];
      for (final f in s.faces) {
        fan([for (final i in f) points[i]]);
      }
    }
    final faces = surfaces.isEmpty
        ? block.entities.whereType<CadFace>()
        : const <CadFace>[];
    if (faces.isNotEmpty) b.nextFace();
    for (final f in faces) {
      fan([for (final p in f.corners) at(p)]);
    }
    // A block that holds itself would never end.
    if (depth == 20) return;
    for (final i in block.entities.whereType<CadInsert>()) {
      final inner = find(i.block);
      if (inner == null) continue;
      final place = placeOfInsert(
        CadInsert(
          i.props,
          block: i.block,
          position: i.position,
          rotation: i.rotation,
          normal: i.normal,
        ),
        CadVec3.zero,
      )!;
      final base = inner.basePoint, s = i.scale;
      add(inner, [
        ...out,
        (p) => place.movePoint(
          CadVec3(
            (p.x - base.x) * s.x,
            (p.y - base.y) * s.y,
            (p.z - base.z) * s.z,
          ),
        ),
      ], depth + 1);
    }
  }

  add(block, const [], 0);
  return b.build();
}
