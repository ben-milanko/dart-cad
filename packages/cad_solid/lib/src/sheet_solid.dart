import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'frame.dart';
import 'outline.dart';
import 'profile.dart';
import 'self_crossing.dart';
import 'sheet_form.dart';
import 'sheet_metal.dart';
import 'solid.dart';
import 'solid_sweep.dart';
import 'solid_taper.dart';
import 'solid_tidy.dart';
import 'surface.dart';

/// The folded [part] as an exact solid: flat faces, round bends and round
/// holes, for STEP files and for combining with other solids.
///
/// Throws a [SolidException] or a [SheetMetalException] when it can't be
/// made, also when flanges run into each other. Ones that only touch, as in
/// a closed hem, are fine.
Solid solidOfSheetMetal(SheetMetalPart part) {
  final build = _SheetBuild(part);
  build.piece(part.folded(), null);
  final whole = Solid([SolidLump(SolidShell(build.faces))]);
  final out = tidySolid(whole, 1e-7 * whole.bounds.diagonal);
  if (out.problems().isNotEmpty) {
    throw const SolidException(
      'The sheet metal part could not be made into a solid.',
    );
  }
  if (selfCrossing(out) != null) {
    throw const SolidException(
      'Two pieces of the folded part run into each other.',
    );
  }
  return out;
}

/// The end of a bend, where the piece beyond starts. Lists have the
/// underside first.
class _Joint {
  _Joint(this.corners, this.edges, this.posts);

  /// At the start and end of the piece's first side.
  final List<List<SolidVertex>> corners;

  /// Along that side.
  final List<EdgeUse> edges;

  /// Through the sheet at both corners.
  final List<SolidEdge> posts;
}

class _SheetBuild {
  _SheetBuild(this.part) : t = part.thickness;

  final SheetMetalPart part;

  /// Thickness of the sheet.
  final double t;
  final faces = <SolidFace>[];

  void piece(FoldedPiece p, _Joint? joint) {
    final f = p.frame;
    checkedOutlines(p.outline, [
      ...p.holes,
      for (final g in p.forms) g.footprint,
    ]);
    // Arcs are cut to half turns, which moves the bends up.
    final outline = <CadPolylineVertex>[];
    final bends = <int, FoldedBend>{};
    for (final (i, v) in p.outline.indexed) {
      if (p.bends[i] case final b?) bends[outline.length] = b;
      final next = p.outline[(i + 1) % p.outline.length];
      outline.addAll(
        halfTurns([v, CadPolylineVertex(next.x, next.y)])..removeLast(),
      );
    }

    final under = <EdgeLoop>[], over = <EdgeLoop>[];
    for (final (k, loop) in [
      outline,
      for (final h in p.holes) halfTurns(h),
    ].indexed) {
      final n = loop.length;
      final own = k == 0 ? joint : null;
      final corners = [
        for (final z in [0.0, t])
          [for (final v in loop) SolidVertex(f.at(v.x, v.y, z))],
      ];
      final edges = <List<EdgeUse>>[];
      for (final side in [0, 1]) {
        if (own != null) corners[side].setRange(0, 2, own.corners[side]);
        edges.add([
          for (var i = 0; i < n; i++)
            own != null && i == 0
                ? own.edges[side]
                : EdgeUse(
                    outlineEdge(
                      f,
                      t * side,
                      loop[i],
                      loop[(i + 1) % n],
                      corners[side][i],
                      corners[side][(i + 1) % n],
                    ),
                  ),
        ]);
      }
      final posts = [
        for (var i = 0; i < n; i++)
          own != null && i < 2
              ? own.posts[i]
              : SolidEdge.line(corners[0][i], corners[1][i]),
      ];
      under.add([for (final u in edges[0].reversed) u.opposite]);
      over.add(edges[1]);
      for (var i = 0; i < n; i++) {
        if (own != null && i == 0) continue;
        final j = (i + 1) % n;
        if (k == 0) {
          if (bends[i] case final b?) {
            _bend(
              b,
              [
                for (final c in corners) [c[j], c[i]],
              ],
              [edges[0][i], edges[1][i]],
              [posts[j], posts[i]],
            );
            continue;
          }
        }
        faces.add(
          SolidFace(_wall(f, loop[i], loop[j]), [
            [
              edges[0][i],
              EdgeUse(posts[j]),
              edges[1][i].opposite,
              EdgeUse(posts[i], reversed: true),
            ],
          ], reversed: loop[i].bulge < 0),
        );
      }
    }
    for (final g in p.forms) {
      final (hollow, bulging) = _form(g, f);
      (g.down ? over : under).add(hollow);
      (g.down ? under : over).add(bulging);
    }
    faces
      ..add(
        SolidFace(
          PlaneSurface(Frame3(f.origin, f.x, f.y * -1, f.z * -1)),
          under,
        ),
      )
      ..add(
        SolidFace(PlaneSurface(Frame3(f.at(0, 0, t), f.x, f.y, f.z)), over),
      );
  }

  /// Adds [b] and all beyond it. [from], [along] and [posts] are the corners
  /// and edges it starts at: X 0 first, except that [along] runs the other
  /// way, as the piece has it.
  void _bend(
    FoldedBend b,
    List<List<SolidVertex>> from,
    List<EdgeUse> along,
    List<SolidEdge> posts,
  ) {
    if (!b.square) {
      throw const SolidException(
        'A bend whose ends aren\'t square can\'t be made into a solid yet.',
      );
    }
    final f = b.from, end = b.beyond.frame;
    final flat = b.angle == 0;
    // Which side of the sheet is on the inside, and where the axis is.
    final inside = b.down ? 0 : 1;
    final height = b.down ? -b.radius : b.radius + t;
    final out = b.down ? f.z : f.z * -1;
    double radius(int side) => side == inside ? b.radius : b.radius + t;
    final sharp = !flat && b.radius <= 1e-9 * t;

    final to = <List<SolidVertex>>[], across = <EdgeUse>[];
    // Round the bend on both sides of the sheet, at X 0 and at the width.
    final rounds = <List<SolidEdge?>>[];
    for (final side in [0, 1]) {
      if (sharp && side == inside) {
        to.add(from[side]);
        // Both flat pieces meet at this one line.
        across.add(along[side].opposite);
        rounds.add([null, null]);
        continue;
      }
      final corners = [
        for (final x in [0.0, b.width]) SolidVertex(end.at(x, 0, t * side)),
      ];
      to.add(corners);
      across.add(EdgeUse(SolidEdge.line(corners[0], corners[1])));
      rounds.add([
        for (final (k, x) in [0.0, b.width].indexed)
          flat
              ? SolidEdge.line(from[side][k], corners[k])
              : SolidEdge(
                  EllipseCurve.circle(
                    f.at(x, 0, height),
                    out,
                    f.y,
                    radius(side),
                  ),
                  0,
                  b.angle,
                  from[side][k],
                  corners[k],
                ),
      ]);
    }
    final ends = [
      for (final k in [0, 1]) SolidEdge.line(to[0][k], to[1][k]),
    ];

    for (final side in [0, 1]) {
      final [r0, r1] = rounds[side];
      if (r0 == null || r1 == null) continue;
      final over = [
        along[side].opposite,
        EdgeUse(r1),
        across[side].opposite,
        EdgeUse(r0, reversed: true),
      ];
      final middle = b.angle / 2;
      final z = side == 1 ? 1.0 : -1.0;
      faces.add(
        SolidFace(
          flat
              ? PlaneSurface(
                  Frame3(f.at(0, 0, t * side), f.x, f.y * z, f.z * z),
                )
              : CylinderSurface(
                  frameAt(
                    f.at(0, 0, height),
                    f.x,
                    out * math.cos(middle) + f.y * math.sin(middle),
                  ),
                  radius(side),
                ),
          [
            if (side == 1)
              over
            else
              [for (final u in over.reversed) u.opposite],
          ],
          reversed: !flat && side == inside,
        ),
      );
    }
    for (final k in [0, 1]) {
      final loop = [
        EdgeUse(posts[k]),
        if (rounds[1][k] case final e?) EdgeUse(e),
        EdgeUse(ends[k], reversed: true),
        if (rounds[0][k] case final e?) EdgeUse(e, reversed: true),
      ];
      final x = k == 0 ? -1.0 : 1.0;
      faces.add(
        SolidFace(PlaneSurface(frameAt(f.at(b.width * k, 0), f.x * x, f.y)), [
          if (k == 0) loop else [for (final u in loop.reversed) u.opposite],
        ]),
      );
    }
    piece(b.beyond, _Joint(to, across, ends));
  }

  /// Adds the walls and the middle of [form], pressed into the piece at
  /// [f]. Returns its rim on the side of the sheet that goes hollow and on
  /// the other, as holes in those faces.
  (EdgeLoop, EdgeLoop) _form(SheetForm form, Frame3 f) {
    // Always pressed upwards, from the side that goes hollow.
    var rim = form.footprint;
    final louvre = form is SheetLouvre;
    var g = f;
    if (form.down) {
      g = Frame3(f.at(0, 0, t), f.x, f.y * -1, f.z * -1);
      rim = mirroredLoop(rim);
      // The cut side of a louvre stays the first.
      if (louvre) {
        final n = rim.length - 2;
        rim = [...rim.skip(n), ...rim.take(n)];
      }
    }
    if (louvre) rim = [...rim.skip(1), rim.first];

    final open = form is SheetStamp && form.open;
    final a = form.angle, r = form.radius ?? part.radius;
    if (a > math.pi / 2 + 1e-9) {
      throw SheetMetalException('A wall can\'t lean over: 90 degrees at most');
    }
    final wall = OffsetBend(
      height: form.depth,
      angle: a,
      radius: r,
      thickness: t,
      single: open,
    ).wall;
    // Across the wall: X in from the rim, Y out of the sheet. [through] is 0
    // on the hollow side and 1 on the other.
    final sin = math.sin(a), cos = math.cos(a), bend = math.tan(a / 4);
    final (x1, y1) = ((r + t) * sin, (r + t) * (1 - cos));
    final (x2, y2) = (x1 + wall * cos, y1 + wall * sin);
    final (x3, y3) = (x2 + r * sin, y2 + r * (1 - cos));
    final section = cleanLoop([
      CadPolylineVertex(0, 0, bulge: bend),
      CadPolylineVertex(x1, y1),
      if (open) ...[
        CadPolylineVertex(x2, y2),
        CadPolylineVertex(x2 - t * sin, y2 + t * cos),
      ] else ...[
        CadPolylineVertex(x2, y2, bulge: -bend),
        CadPolylineVertex(x3, y3),
        CadPolylineVertex(x3, y3 + t, bulge: bend),
        CadPolylineVertex(x2 - t * sin, y2 + t * cos),
      ],
      CadPolylineVertex(x1 - t * sin, y1 + t * cos, bulge: -bend),
      CadPolylineVertex(0, t),
    ]);
    final path = outlinePath(rim, closed: !louvre, frame: g);
    final start = path.first;
    final Solid walls;
    try {
      walls = sweepInPieces(
        section,
        path,
        side: g.z.cross(start.curve.derivative(start.from)),
      );
    } on SolidException catch (e) {
      throw SheetMetalException('A stamp or louvre has no room: ${e.message}');
    }

    // The walls end square to the sheet and to the middle. Those ends join
    // on to other faces and go.
    double height(CadVec3 p) => (p - g.origin).dot(g.z);
    final near = 1e-7 * walls.bounds.diagonal;
    bool ends(SolidFace face, double z) =>
        face.normal(face.uses.first.at(0.5)).dot(g.z).abs() < 1e-9 &&
        face.uses.every((u) {
          final h = height(u.start.point);
          return (h - z).abs() <= near || (h - z - t).abs() <= near;
        }) &&
        face.uses.any((u) => (height(u.start.point) - z).abs() <= near) &&
        face.uses.any((u) => (height(u.start.point) - z - t).abs() <= near);
    // The ends of a louvre have the same heights, but not only those.
    final outer = <SolidFace>[], inner = <SolidFace>[];
    for (final face in walls.faces) {
      if (ends(face, 0)) {
        outer.add(face);
      } else if (!open && ends(face, y3)) {
        inner.add(face);
      } else {
        faces.add(face);
      }
    }

    // What is left bare at one end, as loops on the hollow side and on the
    // other. The cut side of a louvre closes them.
    (EdgeLoop, EdgeLoop) bare(List<SolidFace> gone, double z) {
      final level = [<EdgeUse>[], <EdgeUse>[]], posts = <EdgeUse>[];
      final count = <SolidEdge, int>{};
      for (final u in gone.expand((f) => f.uses)) {
        count[u.edge] = (count[u.edge] ?? 0) + 1;
      }
      for (final u in gone.expand((f) => f.uses)) {
        if (count[u.edge]! > 1) continue;
        final h = height(u.start.point), k = height(u.end.point);
        if ((h - k).abs() > near) {
          posts.add(u);
        } else {
          level[(h - z).abs() <= near ? 0 : 1].add(u);
        }
      }
      final loops = <EdgeLoop>[];
      final lines = <EdgeUse>[];
      for (final uses in level) {
        final loop = [uses.first];
        while (true) {
          final next = uses
              .where((u) => u.start == loop.last.end && !loop.contains(u))
              .firstOrNull;
          if (next == null) break;
          loop.add(next);
        }
        // Start where nothing comes before.
        while (true) {
          final before = uses
              .where((u) => u.end == loop.first.start && !loop.contains(u))
              .firstOrNull;
          if (before == null) break;
          loop.insert(0, before);
        }
        if (loop.last.end != loop.first.start) {
          final line = EdgeUse(SolidEdge.line(loop.last.end, loop.first.start));
          loop.add(line);
          lines.add(line.opposite);
        }
        loops.add(loop);
      }
      if (louvre) {
        // Through the sheet along the cut.
        final rest = [...lines, ...posts];
        final loop = [rest.removeAt(0)];
        while (rest.isNotEmpty) {
          final k = rest.indexWhere((u) => u.start == loop.last.end);
          loop.add(rest.removeAt(k));
        }
        final x = loop.first.end.point - loop.first.start.point;
        final up = loop[1].end.point - loop[1].start.point;
        faces.add(
          SolidFace(
            PlaneSurface(frameAt(loop.first.start.point, x.cross(up), x)),
            [loop],
          ),
        );
      }
      return (loops[0], loops[1]);
    }

    if (!open) {
      final (low, high) = bare(inner, y3);
      faces
        ..add(
          SolidFace(
            PlaneSurface(Frame3(g.at(0, 0, y3), g.x, g.y * -1, g.z * -1)),
            [low],
          ),
        )
        ..add(
          SolidFace(PlaneSurface(Frame3(g.at(0, 0, y3 + t), g.x, g.y, g.z)), [
            high,
          ]),
        );
    }
    return bare(outer, 0);
  }
}

/// The surface that the side from [a] to [b] of an outline on [f] makes
/// going up.
Surface _wall(Frame3 f, CadPolylineVertex a, CadPolylineVertex b) {
  if (a.bulge == 0) {
    final x = f.moveVector(CadVec3(b.x - a.x, b.y - a.y).normalized());
    return PlaneSurface(Frame3(f.at(a.x, a.y), x, f.z, x.cross(f.z)));
  }
  final arc = OutlineArc(a, b);
  return CylinderSurface(
    frameAt(
      f.at(arc.center.x, arc.center.y),
      f.z,
      f.moveVector(arc.direction(0.5)),
    ),
    arc.radius,
  );
}
