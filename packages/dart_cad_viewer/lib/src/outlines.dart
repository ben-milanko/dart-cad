import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

/// The closed outlines drawn by [entities], loose lines and curves that meet
/// end to end included, and the lines left over. Without [curves], those that
/// only have lines and arcs.
({List<Outline> outlines, List<CadLine> lines}) findOutlines(
  Iterable<CadEntity> entities, {
  bool curves = true,
}) {
  final (:loops, :spare) = outlinesOf([
    for (final e in entities)
      if (curves || e is! CadEllipse && e is! CadSpline) e,
  ]);
  return (outlines: nestLoops(loops), lines: [...spare.whereType<CadLine>()]);
}

/// The largest closed outline drawn by [entities], or null. Sheet metal has
/// only lines and arcs.
Outline? partOutline(Iterable<CadEntity> entities) =>
    findOutlines(entities, curves: false).outlines.firstOrNull;

/// The lower left corner of the box around [loops]' corners.
CadVec3 lowerLeft(Iterable<Loop> loops) {
  final b = CadBounds();
  for (final l in loops) {
    for (final v in l) {
      b.add(v.x, v.y);
    }
  }
  return CadVec3(b.minX, b.minY);
}

/// [loop] with [origin] moved to zero.
Loop movedLoop(Loop loop, CadVec3 origin) =>
    mapLoop(loop, (p) => p - CadVec3(origin.x, origin.y));
