import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'boolean.dart';
import 'curve.dart';
import 'frame.dart';
import 'outline.dart';
import 'profile.dart';
import 'self_crossing.dart';
import 'sheet_form.dart';
import 'sheet_metal.dart';
import 'solid.dart';
import 'solid_build.dart';
import 'solid_mesh.dart';
import 'solid_sweep.dart';
import 'solid_taper.dart';
import 'solid_tidy.dart';
import 'surface.dart';

/// The folded [part] as an exact solid: flat faces, round bends and round
/// holes, for STEP files and for combining with other solids.
///
/// Throws a [SolidException] or a [SheetMetalException] when it can't be
/// made, also when flanges run into each other. Ones that only touch, as in
/// a closed hem, are fine, and ones that overlap by a sliver, as where two
/// flared bends meet at a mitre, are joined there.
Solid solidOfSheetMetal(SheetMetalPart part) =>
    joinSheetBodies(part, solidOfSheet(part));

/// [solidOfSheetMetal] without the solids joined to it.
Solid solidOfSheet(SheetMetalPart part) {
  final folded = part.folded();
  // Bends to take what is beyond them off at, by [_SheetBuild.path].
  final cuts = <String>{};
  while (true) {
    final builds = [_SheetBuild(part, cuts)..piece(folded, null)];
    for (var i = 0; i < builds.length; i++) {
      for (final (path, bend) in builds[i].off) {
        builds.add(_SheetBuild(part, cuts)..branch(path, bend));
      }
    }
    final pieces = <Solid>[];
    String? cut;
    for (final b in builds) {
      final whole = Solid([SolidLump(SolidShell(b.faces))]);
      final out = tidySolid(whole, 1e-7 * whole.bounds.diagonal);
      if (out.problems().isNotEmpty) {
        throw const SolidException(
          'The sheet metal part could not be made into a solid.',
        );
      }
      if (selfCrossing(out) != null) {
        cut = b.between(whole);
        if (cut == null) throw _runInto;
        break;
      }
      pieces.add(out);
    }
    if (cut == null) {
      return cutSheetSolid(
        part,
        ribSheetSolid(part, folded, _joined(pieces, part)),
      );
    }
    cuts.add(cut);
  }
}

const _runInto = SolidException(
  'Two pieces of the folded part run into each other.',
);

/// [pieces] as one, each of which starts at the end of one before it. They
/// may share no more than slivers, which are small next to a corner of the
/// sheet as wide as a bend.
Solid _joined(List<Solid> pieces, SheetMetalPart part) {
  final t = part.thickness, bend = part.radius + t;
  final most = 0.1 * t * bend * bend;
  var out = pieces.first;
  for (final p in pieces.skip(1)) {
    final Solid shared;
    try {
      shared = intersectSolids(out, p);
      out = uniteSolids(out, p);
    } on SolidException {
      throw _runInto;
    }
    if (shared.lumps.any((l) => meshSolid(Solid([l])).volume > most)) {
      throw _runInto;
    }
  }
  if (pieces.length > 1 && selfCrossing(out) != null) throw _runInto;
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
  _SheetBuild(this.part, this.cuts) : t = part.thickness;

  final SheetMetalPart part;

  /// Thickness of the sheet.
  final double t;
  final faces = <SolidFace>[];

  /// Where to stop, and the bends that were left off there.
  final Set<String> cuts;
  final off = <(String, FoldedBend)>[];

  /// The way from the base to the piece or bend being made: the numbers of
  /// the sides that the bends are on, each with a slash after it.
  var path = '';

  /// The [path] that each face is on, up to the same place in [faces].
  final _paths = <(int, String)>[];

  String _pathOf(SolidFace f) {
    final i = faces.indexOf(f);
    return _paths.firstWhere((e) => i < e.$1).$2;
  }

  void _done() => _paths.add((faces.length, path));

  /// Where to cut so that the pieces of [whole] that run into each other are
  /// apart. Null when they are one piece, or can't be told.
  String? between(Solid whole) {
    final hit = findCrossing(whole);
    if (hit == null) return null;
    final a = _pathOf(hit.face);
    for (final f in whole.faces) {
      if (!f.uses.any((u) => u.edge == hit.edge)) continue;
      final b = _pathOf(f);
      if (a == b) continue;
      // The first bend that only one of them is beyond.
      final far = a.startsWith(b) ? a : b, other = far == a ? b : a;
      var k = 0;
      for (var i = 0; i < far.length; i++) {
        if (i >= other.length || far[i] != other[i]) break;
        if (far[i] == '/') k = i + 1;
      }
      return far.substring(0, far.indexOf('/', k) + 1);
    }
    return null;
  }

  /// Bend [b] and all beyond it, closed where it starts.
  void branch(String at, FoldedBend b) {
    path = at;
    final f = b.from;
    final corners = [
      for (final z in [0.0, t])
        [
          for (final x in [0.0, b.width]) SolidVertex(f.at(x, 0, z)),
        ],
    ];
    final sides = [for (final c in corners) SolidEdge.line(c[0], c[1])];
    final posts = [
      for (final k in [0, 1]) SolidEdge.line(corners[0][k], corners[1][k]),
    ];
    faces.add(
      SolidFace(PlaneSurface(Frame3(f.origin, f.x, f.z, f.y * -1)), [
        [
          EdgeUse(sides[0]),
          EdgeUse(posts[1]),
          EdgeUse(sides[1], reversed: true),
          EdgeUse(posts[0], reversed: true),
        ],
      ]),
    );
    _bend(b, corners, [
      for (final e in sides) EdgeUse(e, reversed: true),
    ], posts);
  }

  void piece(FoldedPiece p, _Joint? joint) {
    final here = path;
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
          final on = '$here$i/';
          if (bends[i] case final b? when cuts.contains(on)) {
            off.add((on, b));
          } else if (bends[i] case final b?) {
            _done();
            path = on;
            _bend(
              b,
              [
                for (final c in corners) [c[j], c[i]],
              ],
              [edges[0][i], edges[1][i]],
              [posts[j], posts[i]],
            );
            path = here;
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
    _done();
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
    final f = b.from, end = b.beyond.frame;
    final flat = b.flat;
    // Which side of the sheet is on the inside, and where the axis is.
    final inside = b.down ? 0 : 1;
    final height = b.down ? -b.radius : b.radius + t;
    final out = b.down ? f.z : f.z * -1;
    double radius(int side) => side == inside ? b.radius : b.radius + t;
    final sharp = !flat && b.radius <= 1e-9 * t;

    // Where its ends are, [turn] (0 to 1) of the way round.
    double at(int k, double turn) => k == 0
        ? -b.end.at(turn, b.angle, b.radius)
        : b.width + b.start.at(turn, b.angle, b.radius);
    bool wider(int k) => (at(k, 0) - b.width * k).abs() > 1e-9 * t;
    if (sharp &&
        [0, 1].any((k) => wider(k) || (at(k, 1) - at(k, 0)).abs() > 1e-9 * t)) {
      throw const SolidException(
        'A bend without a radius can\'t be made into a solid unless its ends '
        'are square.',
      );
    }

    // The bend can start wider than the side it is on. What sticks out is
    // bare there.
    final first = [
      for (final c in from) [...c],
    ];
    final starts = [
      for (final u in along) [u.opposite],
    ];
    final through = [...posts];
    for (final k in [0, 1]) {
      if (!wider(k)) continue;
      final sides = <EdgeUse>[];
      for (final side in [0, 1]) {
        final corner = SolidVertex(f.at(at(k, 0), 0, t * side));
        first[side][k] = corner;
        // Both run the way of X.
        final edge = EdgeUse(
          k == 0
              ? SolidEdge.line(corner, from[side][k])
              : SolidEdge.line(from[side][k], corner),
        );
        starts[side].insert(k == 0 ? 0 : starts[side].length, edge);
        sides.add(edge);
      }
      through[k] = SolidEdge.line(first[0][k], first[1][k]);
      final (left, right) = k == 0
          ? (through[k], posts[k])
          : (posts[k], through[k]);
      faces.add(
        SolidFace(PlaneSurface(Frame3(first[0][k].point, f.x, f.z, f.y * -1)), [
          [
            sides[0],
            EdgeUse(right),
            sides[1].opposite,
            EdgeUse(left, reversed: true),
          ],
        ]),
      );
    }

    final to = <List<SolidVertex>>[], across = <EdgeUse>[];
    // Round the bend on both sides of the sheet, at both ends.
    final rounds = <List<SolidEdge?>>[];
    // Angles go up from the start of the bend about this axis.
    final axis = out.cross(f.y), middle = b.angle / 2;
    final ahead = out * math.cos(middle) + f.y * math.sin(middle);
    CylinderSurface round(int side) =>
        CylinderSurface(frameAt(f.at(0, 0, height), axis, ahead), radius(side));
    final slants = [
      for (final k in [0, 1])
        if ((k == 0 ? b.end : b.start) case final e
            when !flat && (e.flare != 0 || e.miter != 0 && !sharp))
          () {
            // Out from the bend is down its axis at one end.
            final up = (k == 0 ? -1.0 : 1.0) * axis.dot(f.x).sign;
            return BendEndSurface(
              frameAt(f.at(at(k, 0), 0, height), axis, ahead),
              inner: b.radius,
              outer: b.radius + t,
              angle: b.angle,
              flare: up * e.flare / b.angle,
              miter: up * e.miter * b.radius,
            );
          }()
        else
          null,
    ];
    SolidEdge arc(int side, int k, SolidVertex a, SolidVertex z) {
      final e = k == 0 ? b.end : b.start, r = radius(side);
      final center = f.at(at(k, 0), 0, height);
      if (slants[k] case final slant? when e.flare != 0) {
        final n = math.max(4, (b.angle / 0.1).ceil());
        final curve = CrossingCurve(round(side), slant, [
          a.point,
          for (var i = 1; i < n; i++)
            center +
                out * (r * math.cos(b.angle * i / n)) +
                f.y * (r * math.sin(b.angle * i / n)) +
                f.x * (at(k, i / n) - at(k, 0)),
          z.point,
        ], closed: false);
        return SolidEdge(curve, 0, curve.length, a, z);
      }
      // A plane cuts a cylinder there, though another one on each side of
      // the sheet.
      final lean = slants[k] == null
          ? 0.0
          : (k == 0 ? -1 : 1) * e.miter * b.radius;
      final y = f.y * r + f.x * lean;
      return SolidEdge(
        lean == 0
            ? EllipseCurve.circle(center, out, f.y, r)
            : EllipseCurve(center, out, y.normalized(), r, y.length),
        0,
        b.angle,
        a,
        z,
      );
    }

    for (final side in [0, 1]) {
      if (sharp && side == inside) {
        to.add(from[side]);
        // Both flat pieces meet at this one line.
        across.add(along[side].opposite);
        rounds.add([null, null]);
        continue;
      }
      final corners = [
        for (final k in [0, 1]) SolidVertex(end.at(at(k, 1), 0, t * side)),
      ];
      to.add(corners);
      across.add(EdgeUse(SolidEdge.line(corners[0], corners[1])));
      rounds.add([
        for (final k in [0, 1])
          flat
              ? SolidEdge.line(first[side][k], corners[k])
              : arc(side, k, first[side][k], corners[k]),
      ]);
    }
    final ends = [
      for (final k in [0, 1]) SolidEdge.line(to[0][k], to[1][k]),
    ];

    for (final side in [0, 1]) {
      final [r0, r1] = rounds[side];
      if (r0 == null || r1 == null) continue;
      final over = [
        ...starts[side],
        EdgeUse(r1),
        across[side].opposite,
        EdgeUse(r0, reversed: true),
      ];
      final z = side == 1 ? 1.0 : -1.0;
      faces.add(
        SolidFace(
          flat
              ? PlaneSurface(
                  Frame3(f.at(0, 0, t * side), f.x, f.y * z, f.z * z),
                )
              : round(side),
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
        EdgeUse(through[k]),
        if (rounds[1][k] case final e?) EdgeUse(e),
        EdgeUse(ends[k], reversed: true),
        if (rounds[0][k] case final e?) EdgeUse(e, reversed: true),
      ];
      final x = k == 0 ? -1.0 : 1.0;
      final slant = slants[k];
      final way = first[0][k].point, on = to[0][k].point - way;
      faces.add(
        SolidFace(
          // Shown flat, it is cut straight from one side to the other.
          slant ??
              PlaneSurface(
                frameAt(way, flat ? on.cross(f.z) * x : f.x * x, f.y),
              ),
          [
            if (k == 0) loop else [for (final u in loop.reversed) u.opposite],
          ],
          reversed: slant != null && axis.dot(f.x) * x < 0,
        ),
      );
    }
    piece(b.beyond, _Joint(to, across, ends));
  }

  /// Adds the walls and the middle of [form], pressed into the piece at
  /// [f]. Returns its rim on the side of the sheet that goes hollow and on
  /// the other, as holes in those faces.
  (EdgeLoop, EdgeLoop) _form(SheetForm form, Frame3 f) {
    // Always pressed upwards, from the side that goes hollow.
    final louvre = form is SheetLouvre;
    final g = form.down ? Frame3(f.at(0, 0, t), f.x, f.y * -1, f.z * -1) : f;
    final r = form.radius ?? part.radius;
    final Solid walls;
    // A bead closes over the middle itself, as an open stamp leaves it.
    final bool open;
    final double y3;
    try {
      if (form is SheetBead) {
        open = true;
        y3 = 0;
        walls = _beadWalls(form, form.across(thickness: t, radius: r), g);
      } else {
        final section = FormSection.of(form, thickness: t, radius: r);
        open = section.open;
        y3 = section.height;
        var rim = form.footprint;
        if (form.down) {
          rim = mirroredLoop(rim);
          // The cut side of a louvre stays the first.
          if (louvre) {
            final n = rim.length - 2;
            rim = [...rim.skip(n), ...rim.take(n)];
          }
        }
        if (louvre) rim = [...rim.skip(1), rim.first];
        final path = outlinePath(rim, closed: !louvre, frame: g);
        final start = path.first;
        walls = sweepInPieces(
          section.outline(),
          path,
          side: g.z.cross(start.curve.derivative(start.from)),
        );
      }
    } on SolidException catch (e) {
      throw SheetMetalException(
        'A stamp, louvre or bead has no room: ${e.message}',
      );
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

/// The whole of [bead], pressed upwards from [g] on: along its line, and
/// half a turn at both ends. Only good for its faces.
Solid _beadWalls(SheetBead bead, FormSection section, Frame3 g) {
  final h = bead.width / 2;
  // From one rim to the middle, on the hollow side and back on the other.
  final half = section.outline(reach: h);
  final k = half.indexWhere((v) => (v.x - h).abs() < 1e-9);
  // The other half, by how far it is from the middle, where it starts.
  final turned = reverseLoop([
    for (final (i, v) in half.indexed)
      CadPolylineVertex(
        i == k || i == k + 1 ? 0 : h - v.x,
        v.y,
        bulge: -v.bulge,
      ),
  ]);
  final n = half.length, first = n - 1 - k;
  final other = [for (var i = 0; i < n; i++) turned[(first + i) % n]];
  final whole = [
    for (final v in half.take(k))
      CadPolylineVertex(v.x - h, v.y, bulge: v.bulge),
    ...other.take(n - 1),
    CadPolylineVertex(0, other.last.y, bulge: half[k + 1].bulge),
    for (final v in half.skip(k + 2))
      CadPolylineVertex(v.x - h, v.y, bulge: v.bulge),
  ];

  var line = bead.centerLine;
  if (bead.down) {
    line = [
      for (final v in line) CadPolylineVertex(v.x, -v.y, bulge: -v.bulge),
    ];
  }
  final path = outlinePath(line, frame: g);
  CadVec3 along(PathPiece p, double t) => p.curve.derivative(t).normalized();
  final a = path.first, b = path.last;
  final from = along(a, a.from), to = along(b, b.to);
  final faces = [
    // Without the ends, which come first.
    ...sweepInPieces(whole, path, side: g.z.cross(from)).faces.skip(2),
  ];
  for (final (at, ahead) in [
    (b.curve.at(b.to), to),
    (a.curve.at(a.from), from * -1),
  ]) {
    final side = ahead.cross(g.z);
    final end = revolve(
      other,
      axisFrom: CadVec3.zero,
      axisTo: const CadVec3(0, 1),
      angle: math.pi,
      frame: Frame3(at, side, g.z, side.cross(g.z)),
    ).faces;
    faces.addAll(end.take(end.length - 2));
  }
  return Solid([SolidLump(SolidShell(_sewn(faces, 1e-7 * h)))]);
}

/// [faces] with one edge in place of those that are the same within [near].
List<SolidFace> _sewn(List<SolidFace> faces, double near) {
  final corners = <SolidVertex>[], edges = <SolidEdge>[];
  final corner = <SolidVertex, SolidVertex>{}, edge = <SolidEdge, EdgeUse>{};
  SolidVertex at(SolidVertex v) => corner[v] ??= corners.firstWhere(
    (c) => (c.point - v.point).length <= near,
    orElse: () {
      corners.add(v);
      return v;
    },
  );
  EdgeUse on(SolidEdge e) => edge[e] ??= () {
    final a = at(e.start), b = at(e.end);
    for (final o in edges) {
      if ((o.middle - e.middle).length > near) continue;
      if (o.start == a && o.end == b) return EdgeUse(o);
      if (o.start == b && o.end == a) return EdgeUse(o, reversed: true);
    }
    final own = SolidEdge(e.curve, e.from, e.to, a, b);
    edges.add(own);
    return EdgeUse(own);
  }();
  return [
    for (final f in faces)
      SolidFace(f.surface, [
        for (final l in f.loops)
          [
            for (final u in l)
              if (on(u.edge) case final o) u.reversed ? o.opposite : o,
          ],
      ], reversed: f.reversed),
  ];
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
