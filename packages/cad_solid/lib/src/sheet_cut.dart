part of 'sheet_metal.dart';

/// A solid cut out of the folded part.
///
/// The cut goes square through the sheet, as a laser makes it: its outline is
/// where the solid meets the middle of the sheet, also round a bend. A solid
/// that doesn't get as far as the middle doesn't cut.
class SheetCut {
  const SheetCut(this.solid);

  /// In the part's own coordinates, with every bend folded.
  final SolidFeature solid;

  /// The same cut in the opposite hand of a part this [thickness] thick.
  SheetCut mirrored(double thickness) => SheetCut(
    solid.mirrored(MirrorPlane(CadVec3(0, 0, thickness / 2), CadVec3.unitZ)),
  );

  Map<String, Object?> toJson() => solid.toJson();

  factory SheetCut.fromJson(Object? json) =>
      SheetCut(SolidFeature.fromJson(json));
}

/// A flat piece or a bend, on the flat pattern.
class _Cell {
  _Cell(this.at, this.outline, this.holes, {this.piece, this.bend, this.from});

  /// Its own coordinates on the flat pattern. A bend's have X back along the
  /// edge it is on and Y outwards.
  final _Flat at;

  /// On the flat pattern, counter-clockwise, and the holes clockwise.
  final Loop outline;
  final List<Loop> holes;

  final _Piece? piece;
  final _Bend? bend;

  /// The number of the cell it grows from.
  final int? from;

  /// The line it grows from, on the flat pattern.
  late final (CadVec3, CadVec3) joint;
}

/// Where a cell is in space.
typedef _Place = CadVec3 Function(double x, double y, double h);

/// A part of a cell that is left after cutting.
typedef _Region = ({Loop outer, List<Loop> holes});

/// The flat pattern with the cuts in it.
class _CutFlat {
  _CutFlat(this.cells, this.regions, this.outline, this.holes, this.tools);

  final List<_Cell> cells;

  /// What is left of each of the [cells].
  final List<List<_Region>> regions;

  /// The whole blank.
  final Loop outline;
  final List<Loop> holes;

  /// What each cut takes out of each of the [cells].
  final List<List<List<_Region>>> tools;
}

_Region _shifted(_Region r, _Flat at) => (
  outer: [for (final v in r.outer) at.vertex(v)],
  holes: [
    for (final h in r.holes) [for (final v in h) at.vertex(v)],
  ],
);

CadBounds _boxOf(Loop loop) {
  final b = CadBounds();
  for (final v in flattenLoop(loop, tolerance: 0.1)) {
    b.add(v.x, v.y);
  }
  return b;
}

bool _touch(CadBounds a, CadBounds b) =>
    a.minX <= b.maxX + 1e-6 &&
    b.minX <= a.maxX + 1e-6 &&
    a.minY <= b.maxY + 1e-6 &&
    b.minY <= a.maxY + 1e-6;

/// What of [from] is left without [cuts], by the solid engine: it keeps arcs
/// exact, and checks what it makes.
List<_Region> _less(_Region from, List<_Region> cuts) {
  final near = [for (final c in cuts) _boxOf(c.outer)];
  bool hit(Loop loop) {
    final box = _boxOf(loop);
    return near.any((b) => _touch(b, box));
  }

  // Holes that no cut comes near stay as they are.
  final (close, far) = (<Loop>[], <Loop>[]);
  for (final h in from.holes) {
    (hit(h) ? close : far).add(h);
  }
  // Heights of the size of the outline, for the engine's tolerance.
  final box = _boxOf(from.outer);
  final h = math.max(box.width, box.height) / 4;
  var solid = extrude(from.outer, h, holes: close);
  for (final (i, c) in cuts.indexed) {
    if (!_touch(near[i], box)) continue;
    solid = subtractSolids(
      solid,
      extrude(
        c.outer,
        3 * h,
        holes: c.holes,
        frame: Frame3(
          CadVec3(0, 0, -h),
          Frame3.world.x,
          Frame3.world.y,
          Frame3.world.z,
        ),
      ),
    );
  }
  final out = _sidesOf(
    solid,
    Frame3(CadVec3(0, 0, h), Frame3.world.x, Frame3.world.y, Frame3.world.z),
    1e-6 * h,
  );
  for (final hole in far) {
    final p = hole.first;
    for (final r in out) {
      if (loopContains(flattenLoop(r.outer), p.x, p.y)) r.holes.add(hole);
    }
  }
  return out;
}

/// The flat sides of [solid] in the [plane], facing the way of its Z axis.
List<_Region> _sidesOf(Solid solid, Frame3 plane, double near) {
  final out = <_Region>[];
  for (final f in solid.faces) {
    final s = f.surface;
    if (s is! PlaneSurface ||
        plane.local(s.frame.origin).z.abs() > near ||
        f.normal(s.frame.origin).dot(plane.z) < 1 - 1e-9) {
      continue;
    }
    final loops = [
      for (final l in f.loops) _loopOf(l, plane.local, arcs: true),
    ];
    out.add((outer: loops.first, holes: loops.skip(1).toList()));
  }
  return out;
}

/// [edges] drawn by [chart]. With [arcs], ones round the chart's Z axis stay
/// arcs; other curves become short lines.
Loop _loopOf(
  EdgeLoop edges,
  CadVec3 Function(CadVec3) chart, {
  bool arcs = false,
}) {
  final out = <CadPolylineVertex>[];
  for (final u in edges) {
    final a = chart(u.at(0)), b = chart(u.at(1));
    final curve = u.edge.curve;
    if (arcs && curve is EllipseCurve && (curve.a - curve.b).abs() < 1e-9) {
      final m = chart(u.at(0.5)), c = b - a;
      final sag = (c.x * (a.y - m.y) - c.y * (a.x - m.x)) / c.length;
      out.add(CadPolylineVertex(a.x, a.y, bulge: 2 * sag / c.length));
      continue;
    }
    out.add(CadPolylineVertex(a.x, a.y));
    if (curve is LineCurve && arcs) continue;
    void between(double f, CadVec3 a, double g, CadVec3 b, int depth) {
      final k = (f + g) / 2, m = chart(u.at(k));
      final q = chart(u.at(f + (g - f) * 0.3));
      double off(CadVec3 p) {
        final d = b - a;
        if (d.length < 1e-12) return (p - a).length;
        return (d.x * (p.y - a.y) - d.y * (p.x - a.x)).abs() / d.length;
      }

      if (depth > 8 || off(m) < 0.005 && off(q) < 0.005 && depth > 0) return;
      if (depth == 0 && off(m) < 1e-7 && off(q) < 1e-7) return;
      between(f, a, k, m, depth + 1);
      out.add(CadPolylineVertex(m.x, m.y));
      between(k, m, g, b, depth + 1);
    }

    between(0, a, 1, b, 0);
  }
  return cleanLoop(out);
}

/// [loop] without the corners that lie on a straight line between their
/// neighbours.
Loop _straightened(Loop loop) {
  final out = [...loop];
  for (var i = 0; i < out.length && out.length > 3;) {
    final a = out[(i - 1 + out.length) % out.length], b = out[i];
    final c = out[(i + 1) % out.length];
    final u = CadVec3(b.x - a.x, b.y - a.y), v = CadVec3(c.x - b.x, c.y - b.y);
    if (a.bulge == 0 &&
        b.bulge == 0 &&
        u.dot(v) > 0 &&
        (u.x * v.y - u.y * v.x).abs() < 1e-7 * (u.length + v.length)) {
      out.removeAt(i);
    } else {
      i++;
    }
  }
  return out;
}

extension on _Bend {
  /// How far it goes at most, along the side it is on.
  double get _low => -math.max(pastEnd(0), pastEnd(1));
  double get _high => width + math.max(pastStart(0), pastStart(1));
}

/// Makes corners of cuts one where they meet, at the ends of a bend.
void _weld(List<List<_Region>> regions) {
  final seen = <CadPolylineVertex>[];
  for (final r in regions.expand((r) => r)) {
    for (final l in [r.outer, ...r.holes]) {
      for (final (i, v) in l.indexed) {
        final same = seen
            .where((s) => (s.x - v.x).abs() < 1e-5 && (s.y - v.y).abs() < 1e-5)
            .firstOrNull;
        if (same == null) {
          seen.add(v);
        } else {
          l[i] = CadPolylineVertex(same.x, same.y, bulge: v.bulge);
        }
      }
    }
  }
}

extension _Cutting on SheetMetalPart {
  /// Every flat piece and bend, each after the one it grows from, with where
  /// it is at [fold]. [unbent] is false to fold also the bends that are shown
  /// flat.
  (List<_Cell>, List<_Place>, List<Frame3>) _cells(
    double fold, {
    bool unbent = true,
    double tolerance = 0.05,
  }) {
    final cells = <_Cell>[];
    final places = <_Place>[];
    final frames = <Frame3>[];
    void visit(_Piece piece, _Flat at, Frame3 f, int? from) {
      final me = cells.length;
      Loop flat(Loop l) => [for (final v in l) at.vertex(v)];
      cells.add(
        _Cell(
          at,
          flat([for (final s in piece.path) s.vertex]),
          [for (final h in piece.holes) flat(h)],
          piece: piece,
          from: from,
        ),
      );
      places.add(f.at);
      frames.add(f);
      for (final (i, s) in piece.path.indexed) {
        final bend = s.bend;
        if (bend == null) continue;
        final e = piece.path[(i + 1) % piece.path.length];
        final curve = _curve(bend, f, s.vertex, e.vertex, fold, unbent: unbent);
        final w = bend.width, ba = bend.allowance;
        final (dx, dy) = at.direction(-(e.x - s.x) / w, -(e.y - s.y) / w);
        final o = at.vertex(e.vertex);
        final strip = _Flat(o.x, o.y, dx, dy);
        final beyond = _Flat(o.x - dy * ba, o.y + dx * ba, dx, dy);
        final n = arcSteps(
          bend.radius + thickness,
          bend.flange.angle,
          tolerance,
        );
        final past = bend.pastStart(0) > 0, before = bend.pastEnd(0) > 0;
        final ends = [
          if (before) CadPolylineVertex(-bend.pastEnd(0), 0),
          CadPolylineVertex(0, 0),
          CadPolylineVertex(w, 0),
          if (past) CadPolylineVertex(w + bend.pastStart(0), 0),
          if (bend.start.miter != 0)
            for (var i = 1; i < n; i++)
              CadPolylineVertex(w + bend.pastStart(i / n), ba * i / n),
          CadPolylineVertex(w + bend.pastStart(1), ba),
          CadPolylineVertex(-bend.pastEnd(1), ba),
          if (bend.end.miter != 0)
            for (var i = n - 1; i > 0; i--)
              CadPolylineVertex(-bend.pastEnd(i / n), ba * i / n),
        ];
        CadVec3 on(_Flat f, double x) {
          final v = f.vertex(CadPolylineVertex(x, 0));
          return CadVec3(v.x, v.y);
        }

        final cell = _Cell(
          strip,
          [for (final v in ends) strip.vertex(v)],
          const [],
          bend: bend,
          from: me,
        )..joint = (on(strip, 0), on(strip, w));
        final k = cells.length;
        cells.add(cell);
        places.add((x, y, h) => curve.at(x, y / ba, h));
        frames.add(curve.from);
        final child = cells.length;
        visit(bend.child, beyond, curve.end, k);
        cells[child].joint = (
          on(beyond, -bend.pastEnd(1)),
          on(beyond, w + bend.pastStart(1)),
        );
      }
    }

    visit(_solved, _Flat.identity, Frame3.world, null);
    return (cells, places, frames);
  }

  /// The outlines, on the flat pattern, of where [tool] meets the middle of
  /// the sheet in the cell.
  List<_Region> _meeting(Solid tool, _Cell cell, Frame3 f) {
    final half = thickness / 2;
    final reach = Box3();
    if (cell.bend case final b?) {
      // The outer half of the bend, turned about its axis.
      final near = b._low, far = b._high;
      final down = b.flange.down, angle = b.flange.angle;
      final height = down ? -b.radius : b.radius + thickness;
      final middle = b.radius + half;
      for (final x in [near, far]) {
        reach.add(f.at(x, 0, height), b.radius + thickness);
      }
      if (!reach.touches(tool.bounds, 0)) return const [];
      final strip = _strip(b, f, down ? half : 0, half);
      final met = intersectSolids(tool, strip);
      CadVec3 unroll(CadVec3 p) {
        final q = f.local(p);
        var turn = math.atan2(q.y, down ? q.z - height : height - q.z);
        if (turn < -math.pi / 2) turn += 2 * math.pi;
        return CadVec3(q.x, turn / angle * b.allowance);
      }

      final axis = f.at(0, 0, height);
      return [
        for (final face in met.faces)
          if (face.surface case final CylinderSurface s
              when (s.radius - middle).abs() < 1e-6 * middle &&
                  s.frame.z.dot(f.x).abs() > 1 - 1e-9 &&
                  (axis - s.frame.origin).cross(f.x).length < 1e-6 * middle)
            _shifted(
              _facing([for (final l in face.loops) _loopOf(l, unroll)]),
              cell.at,
            ),
      ];
    }
    final own = [for (final s in cell.piece!.path) s.vertex];
    for (final v in flattenLoop(own)) {
      reach
        ..add(f.at(v.x, v.y, 0))
        ..add(f.at(v.x, v.y, thickness));
    }
    if (!reach.touches(tool.bounds, 0)) return const [];
    final met = intersectSolids(tool, extrude(own, half, frame: f));
    final plane = Frame3(f.at(0, 0, half), f.x, f.y, f.z);
    return [
      for (final r in _sidesOf(met, plane, 1e-6 * thickness))
        _shifted(r, cell.at),
    ];
  }

  /// The sheet of [b], a bend that starts at [f], from [low] above its
  /// underside and [deep].
  Solid _strip(_Bend b, Frame3 f, double low, double deep) {
    final down = b.flange.down;
    final height = down ? -b.radius : b.radius + thickness;
    final ends = [CadVec3(0, height), CadVec3(1, height)];
    return revolve(
      rectangleLoop(b._low, low, b._high - b._low, deep),
      axisFrom: ends[down ? 1 : 0],
      axisTo: ends[down ? 0 : 1],
      angle: b.flange.angle,
      frame: Frame3(f.origin, f.x, f.z, f.y * -1),
    );
  }

  /// Takes the cuts out of [whole], the exact solid of the part without.
  Solid _cutSolid(Solid whole) {
    final cut = _cut!;
    final (cells, _, shown) = _cells(1);
    final (_, _, frames) = _cells(1, unbent: false);
    var out = whole;
    for (final (n, c) in cuts.indexed) {
      final tool = c.solid.build();
      if (_goesSquare(tool, cut, n, frames)) {
        out = subtractSolids(out, tool);
        continue;
      }
      for (final (i, cell) in cells.indexed) {
        final f = shown[i];
        final regions = cut.tools[n][i];
        if (regions.isEmpty) continue;
        final bend = cell.bend;
        if (bend != null && !bend.flange.unbent) {
          final back = f.moveFrame(frames[i].inverse);
          final part = intersectSolids(
            tool,
            _strip(bend, frames[i], 0, thickness),
          );
          out = subtractSolids(out, part.moved(back));
          continue;
        }
        for (final r in regions) {
          Loop own(Loop l) => [for (final v in l) cell.at.local(v)];
          out = subtractSolids(
            out,
            extrude(
              own(r.outer),
              thickness,
              holes: [for (final h in r.holes) own(h)],
              frame: f,
            ),
          );
        }
      }
    }
    return out;
  }

  /// Whether the cut [n] is just what its [tool] takes away: it goes
  /// straight through every flat piece it touches.
  bool _goesSquare(Solid tool, _CutFlat cut, int n, List<Frame3> frames) {
    for (final (i, cell) in cut.cells.indexed) {
      final f = frames[i];
      if (cell.bend case final b?) {
        if (b.flange.unbent) return false;
        if (cut.tools[n][i].isEmpty &&
            intersectSolids(
              tool,
              _strip(b, f, 0, thickness),
            ).lumps.isNotEmpty) {
          return false;
        }
        continue;
      }
      final own = [for (final s in cell.piece!.path) s.vertex];
      final met = intersectSolids(tool, extrude(own, thickness, frame: f));
      if (met.lumps.isEmpty) continue;
      if (cut.tools[n][i].isEmpty) return false;
      final near = 1e-6 * thickness;
      for (final face in met.faces) {
        final square = switch (face.surface) {
          PlaneSurface(:final frame) => switch (f.local(frame.origin).z) {
            _ when frame.z.dot(f.z).abs() < 1e-9 => true,
            final h => h.abs() < near || (h - thickness).abs() < near,
          },
          CylinderSurface(:final frame) => frame.z.dot(f.z).abs() > 1 - 1e-9,
          _ => false,
        };
        if (!square) return false;
      }
    }
    return true;
  }

  static _Region _facing(List<Loop> loops) {
    loops.sort((a, b) => loopArea(b).abs().compareTo(loopArea(a).abs()));
    Loop turned(Loop l, bool left) =>
        loopArea(l) > 0 == left ? l : reverseLoop(l);
    return (
      outer: turned(loops.first, true),
      holes: [for (final l in loops.skip(1)) turned(l, false)],
    );
  }

  _CutFlat _cutFlat() {
    try {
      final (cells, _, frames) = _cells(1, unbent: false);
      final tools = [
        for (final c in cuts)
          () {
            final tool = c.solid.build();
            final out = [
              for (final (i, cell) in cells.indexed)
                _meeting(tool, cell, frames[i]),
            ];
            if (out.every((r) => r.isEmpty)) {
              throw SheetMetalException(
                'The solid does not go through the sheet',
              );
            }
            return out;
          }(),
      ];
      final by = [
        for (var i = 0; i < cells.length; i++) [for (final t in tools) ...t[i]],
      ];
      final forms = <FlatForm>[];
      _unfold(_solved, _Flat.identity, const [], [], [], [], forms, 0.05);
      final edges = [for (final r in by.expand((r) => r)) flattenLoop(r.outer)];
      for (final f in forms) {
        final rim = flattenLoop(f.outline);
        if (edges.any(
          (e) =>
              loopsCross(rim, e) ||
              loopContains(rim, e.first.x, e.first.y) ||
              loopContains(e, rim.first.x, rim.first.y),
        )) {
          throw SheetMetalException(
            'The solid runs into a stamp, louvre, bead or stiffener',
          );
        }
      }
      _weld(by);
      final outline = <CadPolylineVertex>[], holes = <Loop>[];
      _unfold(_solved, _Flat.identity, const [], outline, holes, [], [], 0.05);
      final left = _less((
        outer: cleanLoop(outline),
        holes: holes,
      ), by.expand((r) => r).toList());
      if (left.isEmpty) {
        throw SheetMetalException('The cut leaves nothing of the part');
      }
      if (left.length > 1) {
        throw SheetMetalException('The cut leaves the part in pieces');
      }
      return _CutFlat(
        cells,
        [
          for (final (i, cell) in cells.indexed)
            if (by[i].isEmpty)
              [(outer: cell.outline, holes: cell.holes)]
            else
              _less((outer: cell.outline, holes: cell.holes), by[i]),
        ],
        _straightened(left.single.outer),
        [for (final h in left.single.holes) _straightened(h)],
        tools,
      );
    } on SolidException catch (e) {
      throw SheetMetalException('The cut can\'t be made: ${e.message}');
    }
  }

  /// [bends] of the flat pattern where there is still sheet, in as many
  /// lengths as the cuts leave.
  List<FlatBend> _cutBends(List<FlatBend> bends, _CutFlat cut) {
    final loops = [
      for (final l in [cut.outline, ...cut.holes])
        flattenLoop(l, tolerance: 0.001),
    ];
    bool inside(CadVec3 p) =>
        loops.indexed.every((e) => loopContains(e.$2, p.x, p.y) == (e.$1 == 0));
    return [
      for (final b in bends)
        ...() {
          final d = b.end - b.start, stops = [0.0, 1.0];
          for (final l in loops) {
            for (var i = 0; i < l.length; i++) {
              final p = l[i], q = l[(i + 1) % l.length];
              double side(CadPolylineVertex v) =>
                  d.x * (v.y - b.start.y) - d.y * (v.x - b.start.x);
              final s = side(p), t = side(q);
              if (s * t > 0 || s == t) continue;
              final k = s / (s - t);
              final x = CadVec3(p.x + (q.x - p.x) * k, p.y + (q.y - p.y) * k);
              final at = (x - b.start).dot(d) / d.dot(d);
              if (at > 0 && at < 1) stops.add(at);
            }
          }
          stops.sort();
          final out = <(double, double)>[];
          for (var i = 0; i + 1 < stops.length; i++) {
            final a = stops[i], z = stops[i + 1];
            if ((z - a) * d.length < 1e-6 ||
                !inside(b.start + d * ((a + z) / 2))) {
              continue;
            }
            if (out.isNotEmpty && (a - out.last.$2) * d.length < 1e-6) {
              out.last = (out.last.$1, z);
            } else {
              out.add((a, z));
            }
          }
          return [
            for (final (a, z) in out)
              FlatBend(
                path: b.path,
                start: b.start + d * a,
                end: b.start + d * z,
                angle: b.angle,
                radius: b.radius,
                down: b.down,
                allowance: b.allowance,
                deduction: b.deduction,
              ),
          ];
        }(),
    ];
  }

  /// Whether a cut that isn't on a bend is close to one.
  bool _cutNearBend(_CutFlat cut) => cut.tools.any((regions) {
    for (final (i, cell) in cut.cells.indexed) {
      final piece = cell.piece;
      if (piece == null) continue;
      final onBend = cut.cells.indexed.any(
        (c) =>
            (c.$2.from == i || c.$1 == cell.from) && regions[c.$1].isNotEmpty,
      );
      if (onBend) continue;
      for (final r in regions[i]) {
        final loop = [for (final v in flattenLoop(r.outer)) cell.at.local(v)];
        if (_nearBend(piece, loop)) return true;
      }
    }
    return false;
  });

  /// The mesh of what is left of the cells.
  TriMesh _cutMesh(double tolerance, double fold) {
    // Cutting triangles at a slant can put points very close together. Those
    // that belong together are the same to the last few digits.
    final b = MeshBuilder(weld: 1e-9);
    _cutMeshInto(b, tolerance, fold);
    return b.build();
  }

  void _cutMeshInto(MeshBuilder b, double tolerance, double fold) {
    final cut = _cut!;
    final (cells, places, frames) = _cells(fold, tolerance: tolerance);
    // Straight sided, with the same points on both sides of every joint.
    final regions = [
      for (final list in cut.regions)
        [
          for (final r in list)
            [
              flattenLoop(r.outer, tolerance: tolerance),
              for (final h in r.holes) flattenLoop(h, tolerance: tolerance),
            ],
        ],
    ];
    for (final (i, cell) in cells.indexed) {
      if (cell.from case final from?) {
        _matchJoint(regions[from], regions[i], cell.joint);
      }
    }
    final open = [for (final _ in cells) <_FlatEdge>{}];
    for (final (i, cell) in cells.indexed) {
      if (cell.from case final from?) {
        _openJoint(regions[from], regions[i], open[from], open[i]);
      }
    }
    for (final (i, cell) in cells.indexed) {
      b.nextPlace();
      final forms = cell.piece?.forms ?? const <SheetForm>[];
      final rims = [for (final g in forms) g.rim(tolerance: tolerance)];
      final place = places[i];
      final steps = switch (cell.bend) {
        null => 1,
        final b when fold == 0 || b.flange.unbent => 1,
        final b => arcSteps(b.radius + thickness, b.flange.angle, tolerance),
      };
      final lines = [
        for (var k = 1; k < steps; k++) cell.bend!.allowance * k / steps,
      ];
      for (final region in regions[i]) {
        final loops = <Loop>[];
        final shut = <List<bool>>[];
        for (final l in region) {
          final own = <CadPolylineVertex>[], walls = <bool>[];
          for (var k = 0; k < l.length; k++) {
            final v = l[k], w = l[(k + 1) % l.length];
            final p = cell.at.local(v), q = cell.at.local(w);
            final wall = !open[i].contains((v.x, v.y, w.x, w.y));
            own.add(p);
            walls.add(wall);
            final between = [
              for (final y in lines)
                if (_side(p.y, y) * _side(q.y, y) < 0) y,
            ];
            for (final y in p.y < q.y ? between : between.reversed) {
              own.add(
                CadPolylineVertex(
                  p.x + (q.x - p.x) * (y - p.y) / (q.y - p.y),
                  y,
                ),
              );
              walls.add(wall);
            }
          }
          loops.add(own);
          shut.add(walls);
        }
        final inner = [
          ...loops.skip(1),
          for (final r in rims)
            if (loopContains(loops.first, r.first.x, r.first.y)) reverseLoop(r),
        ];
        final points = [...loops.first, for (final l in inner) ...l];
        var tris = triangulate(loops.first, inner);
        for (final y in lines) {
          tris = _split(points, tris, y);
        }
        CadVec3 at(CadPolylineVertex v, double h) => place(v.x, v.y, h);
        b.nextFace();
        for (var k = 0; k < tris.length; k += 3) {
          b.triangle(
            at(points[tris[k]], thickness),
            at(points[tris[k + 1]], thickness),
            at(points[tris[k + 2]], thickness),
          );
        }
        b.nextFace();
        for (var k = 0; k < tris.length; k += 3) {
          b.triangle(
            at(points[tris[k + 2]], 0),
            at(points[tris[k + 1]], 0),
            at(points[tris[k]], 0),
          );
        }
        for (final (n, l) in loops.indexed) {
          b.nextFace();
          for (var k = 0; k < l.length; k++) {
            if (!shut[n][k]) continue;
            final p = l[k], q = l[(k + 1) % l.length];
            b.quad(at(p, 0), at(q, 0), at(q, thickness), at(p, thickness));
          }
        }
      }
      for (final (k, g) in forms.indexed) {
        meshForm(
          b,
          g,
          frames[i],
          rim: rims[k],
          thickness: thickness,
          radius: g.radius ?? radius,
          tolerance: tolerance,
        );
      }
    }
  }
}

/// A side of an outline on the flat pattern, from its start to its end.
typedef _FlatEdge = (double, double, double, double);

/// Which side of [line] a height is on: -1, 0 or 1.
int _side(double y, double line) =>
    (y - line).abs() < 1e-9 ? 0 : (y - line).sign.toInt();

/// Gives outlines on both sides of a [joint] the same points along it.
void _matchJoint(
  List<List<Loop>> a,
  List<List<Loop>> b,
  (CadVec3, CadVec3) joint,
) {
  final (from, to) = joint;
  final d = (to - from).normalized();
  const near = 1e-5;
  // How far along the joint a point on its line is.
  double? along(CadPolylineVertex v) {
    final p = CadVec3(v.x, v.y) - from;
    return (d.x * p.y - d.y * p.x).abs() < near ? p.dot(d) : null;
  }

  final stops = <(double, CadPolylineVertex)>[];
  for (final loop in [...a, ...b].expand((r) => r)) {
    for (final (i, v) in loop.indexed) {
      final t = along(v);
      if (t == null) continue;
      final known = stops.where((s) => (s.$1 - t).abs() < near).firstOrNull;
      if (known == null) {
        stops.add((t, v));
      } else {
        loop[i] = known.$2;
      }
    }
  }
  stops.sort((p, q) => p.$1.compareTo(q.$1));
  for (final loop in [...a, ...b].expand((r) => r)) {
    for (var i = loop.length - 1; i >= 0; i--) {
      final s = along(loop[i]), t = along(loop[(i + 1) % loop.length]);
      if (s == null || t == null) continue;
      final between = [
        for (final (u, v) in stops)
          if (u > math.min(s, t) + near && u < math.max(s, t) - near) v,
      ];
      loop.insertAll(i + 1, s < t ? between : between.reversed);
    }
  }
}

/// Finds the sides that [a] and [b] share, where the sheet goes on.
void _openJoint(
  List<List<Loop>> a,
  List<List<Loop>> b,
  Set<_FlatEdge> openA,
  Set<_FlatEdge> openB,
) {
  Iterable<_FlatEdge> sides(List<List<Loop>> regions) sync* {
    for (final l in regions.expand((r) => r)) {
      for (var i = 0; i < l.length; i++) {
        final p = l[i], q = l[(i + 1) % l.length];
        yield (p.x, p.y, q.x, q.y);
      }
    }
  }

  final other = sides(b).toSet();
  for (final (x, y, u, v) in sides(a)) {
    if (!other.contains((u, v, x, y))) continue;
    openA.add((x, y, u, v));
    openB.add((u, v, x, y));
  }
}

/// [tris] cut along the line at height [y], with the new corners added to
/// [points].
List<int> _split(List<CadPolylineVertex> points, List<int> tris, double y) {
  final cuts = <(int, int), int>{};
  int cut(int i, int j) => cuts[i < j ? (i, j) : (j, i)] ??= () {
    final p = points[math.min(i, j)], q = points[math.max(i, j)];
    points.add(
      CadPolylineVertex(p.x + (q.x - p.x) * (y - p.y) / (q.y - p.y), y),
    );
    return points.length - 1;
  }();
  final out = <int>[];
  for (var k = 0; k < tris.length; k += 3) {
    // The corners on either side, each going round the same way.
    final under = <int>[], over = <int>[];
    for (var c = 0; c < 3; c++) {
      final i = tris[k + c], j = tris[k + (c + 1) % 3];
      final s = _side(points[i].y, y), t = _side(points[j].y, y);
      if (s <= 0) under.add(i);
      if (s >= 0) over.add(i);
      if (s * t < 0) {
        final x = cut(i, j);
        under.add(x);
        over.add(x);
      }
    }
    for (final part in [under, over]) {
      for (var c = 1; c + 1 < part.length; c++) {
        out.addAll([part[0], part[c], part[c + 1]]);
      }
    }
  }
  return out;
}

/// Takes the cuts of [part] out of [whole], its exact solid without them.
Solid cutSheetSolid(SheetMetalPart part, Solid whole) =>
    part._cut == null ? whole : part._cutSolid(whole);
