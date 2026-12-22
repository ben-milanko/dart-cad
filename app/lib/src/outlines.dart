import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

/// Drawing units in a millimetre; drawings without units count as mm.
double unitsPerMm(CadUnits units) => switch (units) {
  CadUnits.inches => 1 / 25.4,
  CadUnits.feet => 1 / 304.8,
  CadUnits.miles => 1 / 1609344,
  CadUnits.centimeters => 0.1,
  CadUnits.meters => 0.001,
  CadUnits.kilometers => 1e-6,
  CadUnits.unitless || CadUnits.millimeters => 1,
};

/// A closed outline and the holes in it.
typedef Outline = ({Loop outline, List<Loop> holes});

/// The closed outlines drawn by [entities], loose lines and arcs that meet
/// end to end included, and the lines left over.
({List<Outline> outlines, List<CadLine> lines}) findOutlines(
  Iterable<CadEntity> entities,
) {
  final loops = <Loop>[];
  var open = <CadEntity>[];
  for (final e in entities) {
    final loop = loopFromEntity(e);
    loop == null ? open.add(e) : loops.add(loop);
  }
  final spare = <CadEntity>[];
  while (open.isNotEmpty) {
    final joined = joinEntities(open);
    if (joined == null) {
      spare.add(open.first);
      open = open.sublist(1);
      continue;
    }
    final (line, used) = joined;
    final loop = loopFromEntity(line);
    loop == null ? spare.addAll(used) : loops.add(loop);
    final gone = Set<CadEntity>.identity()..addAll(used);
    open = [
      for (final e in open)
        if (!gone.contains(e)) e,
    ];
  }
  loops.sort((a, b) => loopArea(b).abs().compareTo(loopArea(a).abs()));
  final flat = [for (final l in loops) flattenLoop(l)];
  final found = <int, Outline>{};
  final depths = <int>[];
  for (final (i, l) in loops.indexed) {
    // The larger loops around this one: every second level is a hole in the
    // one just outside it, and what is inside a hole is an outline again.
    final around = [
      for (var j = 0; j < i; j++)
        if (loopContains(flat[j], l.first.x, l.first.y)) j,
    ];
    depths.add(around.length);
    if (around.length.isEven) {
      found[i] = (outline: l, holes: []);
    } else {
      found[around.firstWhere((j) => depths[j] == around.length - 1)]!.holes
          .add(l);
    }
  }
  return (outlines: [...found.values], lines: [...spare.whereType<CadLine>()]);
}

/// The largest closed outline drawn by [entities], or null.
Outline? partOutline(Iterable<CadEntity> entities) =>
    findOutlines(entities).outlines.firstOrNull;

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
Loop movedLoop(Loop loop, CadVec3 origin) => [
  for (final v in loop)
    CadPolylineVertex(v.x - origin.x, v.y - origin.y, bulge: v.bulge),
];
