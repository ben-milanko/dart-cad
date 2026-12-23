import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'profile.dart';
import 'ruled_shell.dart';
import 'sheet_form.dart';
import 'sheet_metal.dart';
import 'sheet_stiffener.dart';

/// A bend across a flat piece, along a line. What is past the line turns up,
/// with its holes, stamps and flanges; the blank stays as it is, with the
/// middle of the bend on the line.
///
/// Everything on the piece keeps its place in the piece's own coordinates, as
/// if it were still flat.
class SheetFold {
  const SheetFold({
    required this.edge,
    required this.distance,
    this.rotation = 0,
    this.angle = math.pi / 2,
    this.radius,
    this.down = false,
    this.allowance,
    this.unbent = false,
    this.stiffeners = const [],
  });

  /// The straight edge of the piece that the line is measured from. Its side
  /// turns up, except where the piece is a flange and that is the side with
  /// its own bend.
  final int edge;

  /// From the middle of the [edge] to the line, into the piece.
  final double distance;

  /// How far the line is turned from parallel to the [edge], radians,
  /// counter-clockwise.
  final double rotation;

  /// How far the sheet turns, radians, up to a half turn.
  final double angle;

  /// Inside radius; the part's default when null.
  final double? radius;

  /// Bends away from the top face instead of towards it.
  final bool down;

  /// The bend's flat length, overriding the part's rule.
  final double? allowance;

  /// Shown flat in the folded part.
  final bool unbent;

  /// Ribs pressed into it.
  final List<SheetStiffener> stiffeners;

  SheetFold copyWith({
    int? edge,
    double? distance,
    double? rotation,
    double? angle,
    double? radius,
    bool? down,
    double? allowance,
    bool? unbent,
    List<SheetStiffener>? stiffeners,
  }) => SheetFold(
    edge: edge ?? this.edge,
    distance: distance ?? this.distance,
    rotation: rotation ?? this.rotation,
    angle: angle ?? this.angle,
    radius: radius ?? this.radius,
    down: down ?? this.down,
    allowance: allowance ?? this.allowance,
    unbent: unbent ?? this.unbent,
    stiffeners: stiffeners ?? this.stiffeners,
  );

  /// This bend the other way.
  SheetFold get turnedOver => copyWith(down: !down);

  Map<String, Object?> toJson() => {
    'edge': edge,
    'distance': distance,
    if (rotation != 0) 'rotation': rotation,
    'angle': angle,
    'radius': ?radius,
    'down': down,
    'allowance': ?allowance,
    if (unbent) 'unbent': true,
    if (stiffeners.isNotEmpty)
      'stiffeners': [for (final s in stiffeners) s.toJson()],
  };

  /// Reads what [toJson] wrote. Throws a [TypeError] for anything else.
  static SheetFold fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    double? maybe(String key) => (m[key] as num?)?.toDouble();
    return SheetFold(
      edge: m['edge'] as int,
      distance: maybe('distance')!,
      rotation: maybe('rotation') ?? 0,
      angle: maybe('angle')!,
      radius: maybe('radius'),
      down: m['down'] as bool,
      allowance: maybe('allowance'),
      unbent: m['unbent'] as bool? ?? false,
      stiffeners: [
        for (final s in m['stiffeners'] as List? ?? const [])
          SheetStiffener.fromJson(s),
      ],
    );
  }
}

/// A flange on a region: its number among those of the piece, null for the
/// region past a fold, which is then [past].
typedef RegionFlange = ({int? index, SheetFlange flange, SheetRegion? past});

/// The part of a flat piece between its folds, with what is on it, in
/// coordinates of its own. A piece starts as one region.
class SheetRegion {
  SheetRegion._({
    required this.loop,
    required this.sources,
    required this.holes,
    required this.forms,
    required this.flanges,
    required this._lines,
    required this._moves,
    this.fold,
  });

  factory SheetRegion.of(
    Loop loop, {
    required List<Loop> holes,
    required List<SheetForm> forms,
    required List<(int?, SheetFlange)> flanges,
    required List<SheetFold> folds,
    List<ShellBend> shell = const [],
    required String name,
  }) => SheetRegion._(
    loop: loop,
    sources: [for (var i = 0; i < loop.length; i++) (edge: i, from: 0)],
    holes: holes,
    forms: forms,
    flanges: [for (final (i, f) in flanges) (index: i, flange: f, past: null)],
    lines: [
      for (final (i, f) in folds.indexed) _FoldLine.of(i, f, loop, name),
      for (final (i, b) in shell.indexed)
        _FoldLine(
          folds.length + i,
          b.fold,
          b.x,
          b.y,
          b.dx,
          b.dy,
          reach: b.length,
        ),
    ],
    moves: const [],
  );

  final Loop loop;

  /// Which of the piece's edges each edge of [loop] is part of, and how far
  /// along that it starts. Edge -1 is where the region was cut off.
  final List<({int edge, double from})> sources;
  final List<Loop> holes;
  final List<SheetForm> forms;
  final List<RegionFlange> flanges;
  final List<_FoldLine> _lines;

  /// Which fold of the piece it is past, for the region a fold turns up.
  /// Those of a [RuledShell] come after the piece's own.
  final int? fold;

  bool get folds => _lines.isNotEmpty;

  /// From the piece's coordinates to the region's, one after the other.
  final List<_Move> _moves;

  /// [v], in the piece's coordinates, in the region's.
  CadPolylineVertex place(CadPolylineVertex v) =>
      _moves.fold(v, (v, m) => m.point(v));

  /// How far [place] turns.
  double get turn => _moves.fold(0, (a, m) => a + m.turn);

  /// The piece's coordinates in space, when [f] is where the region's are.
  Frame3 frame(Frame3 f) {
    if (_moves.isEmpty) return f;
    CadVec3 at(double x, double y) {
      final v = place(CadPolylineVertex(x, y));
      return f.at(v.x, v.y);
    }

    final o = at(0, 0);
    return Frame3(o, at(1, 0) - o, at(0, 1) - o, f.z);
  }

  /// Splits the region at its first fold: what stays has a flange for what
  /// turns up. [attached] when edge 0 is the end of the region's own bend.
  SheetRegion split(
    SheetMetalPart part, {
    required bool attached,
    required String name,
  }) {
    var line = _lines.first;
    final f = line.fold;
    if (attached && line.side(loop[0]) + line.side(loop[1]) < 0) {
      line = line.reversed;
    }
    final radius = f.radius ?? part.radius;
    final allowance =
        f.allowance ??
        part.rule.allowance(
          angle: f.angle,
          radius: radius,
          thickness: part.thickness,
        );
    final half = allowance / 2;
    if (!(f.angle > 0) || f.angle > math.pi + 1e-9 || !(half > 0)) {
      throw SheetMetalException(
        'A bend turns more than 0 and at most 180 degrees',
      );
    }

    // Where the outline leaves what stays and where it comes back.
    // A corner may lie on either side of the bend.
    final (out, back) = line.crossing(loop, half - _close, name);
    if (line.crossing(loop, _close - half, name) != (out, back)) {
      throw SheetMetalException(
        'The bend line on $name is too close to a corner',
      );
    }
    if (attached && (out == 0 || back == 0)) {
      throw SheetMetalException(
        'The bend line on $name crosses the bend it hangs from',
      );
    }
    final n = loop.length;
    CadPolylineVertex on(int i, double level) {
      final a = loop[i], b = loop[(i + 1) % n];
      final p = line.side(a), q = line.side(b);
      final t = (level - p) / (q - p);
      return CadPolylineVertex(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);
    }

    double along(int i, CadPolylineVertex v) =>
        _distance(loop[i], v) + sources[i].from;

    // The vertices after edge i up to the start of edge j.
    Iterable<int> between(int i, int j) sync* {
      for (var k = (i + 1) % n; k != (j + 1) % n; k = (k + 1) % n) {
        yield k;
      }
    }

    final outer = on(out, half), inner = on(back, half);
    final (first, last) = (on(out, -half), on(back, -half));
    final stay = <(CadPolylineVertex, ({int edge, double from}))>[
      (outer, (edge: -1, from: 0)),
      (inner, (edge: sources[back].edge, from: along(back, inner))),
      for (final k in between(back, out)) (loop[k], sources[k]),
    ];
    // Which edge of the old outline each is on, for the flanges.
    final stayOn = [-1, back, ...between(back, out)];
    if (attached) {
      // The own bend stays edge 0.
      final k = stayOn.indexOf(0);
      stay.addAll(stay.sublist(0, k));
      stay.removeRange(0, k);
      stayOn.addAll(stayOn.sublist(0, k));
      stayOn.removeRange(0, k);
    }
    _dropShort(stay, stayOn);
    final move = _Move(
      inner.x + line.dy * allowance,
      inner.y - line.dx * allowance,
      -line.dx,
      -line.dy,
    );
    final go = <(CadPolylineVertex, ({int edge, double from}))>[
      (last, (edge: -1, from: 0)),
      (first, (edge: sources[out].edge, from: along(out, first))),
      for (final k in between(out, back)) (loop[k], sources[k]),
    ];
    final goOn = [-1, out, ...between(out, back)];
    _dropShort(go, goOn);

    final (staying, going) = line.reach == null
        ? (null, null)
        : ([for (final (v, _) in stay) v], [for (final (v, _) in go) v]);
    bool past(Loop shape, String what) {
      final points = flattenLoop(shape);
      if (staying != null) {
        bool within(Loop l) => points.every((v) => loopContains(l, v.x, v.y));
        if (within(staying)) return false;
        if (within(going!)) return true;
      }
      final sides = [for (final v in points) line.side(v)];
      if (sides.every((s) => s >= half - 1e-9)) return false;
      if (sides.every((s) => s <= 1e-9 - half)) return true;
      throw SheetMetalException('$what is in the way of the bend on $name');
    }

    final stays = <RegionFlange>[], goes = <RegionFlange>[];
    for (final g in flanges) {
      final e = g.flange.edge;
      if (e < 0 || e >= n) {
        throw SheetMetalException('There is no free edge $e on $name');
      }
      final from = g.flange.startInset;
      final whole = _distance(loop[e], loop[(e + 1) % n]);
      final to = whole - g.flange.endInset;
      RegionFlange? within(
        List<(CadPolylineVertex, ({int edge, double from}))> path,
        List<int> on,
      ) {
        final k = on.indexOf(e);
        if (k < 0) return null;
        final a = _distance(loop[e], path[k].$1);
        final b = _distance(loop[e], path[(k + 1) % path.length].$1);
        // One that goes on past the end of the whole edge is on it there.
        if (math.max(from, 0) < a - 1e-6 || math.min(to, whole) > b + 1e-6) {
          return null;
        }
        double inset(double v) => v.abs() < 1e-6 ? 0 : v;
        return (
          index: g.index,
          flange: g.flange.copyWith(
            edge: k,
            startInset: inset(from - a),
            endInset: inset(b - to),
          ),
          past: g.past,
        );
      }

      if (within(stay, stayOn) case final s?) {
        stays.add(s);
      } else if (within(go, goOn) case final s?) {
        goes.add(s);
      } else {
        throw SheetMetalException('A flange is across the bend on $name');
      }
    }

    final (holesStay, holesGo) = (<Loop>[], <Loop>[]);
    for (final h in holes) {
      past(h, 'A hole')
          ? holesGo.add([for (final v in h) move.point(v)])
          : holesStay.add(h);
    }
    final (formsStay, formsGo) = (<SheetForm>[], <SheetForm>[]);
    for (final g in forms) {
      past(g.footprint, 'A stamp, louvre or bead')
          ? formsGo.add(g.moved(move.point, move.turn))
          : formsStay.add(g);
    }
    final gone = {...between(out, back)};
    // Whether the point [v] of side i turns up; null on the bend.
    bool? turns(int i, CadPolylineVertex v) {
      if (i != out && i != back) return gone.contains(i);
      final side = line.side(v);
      return side >= half - _close
          ? false
          : side <= _close - half
          ? true
          : null;
    }

    final (linesStay, linesGo) = (<_FoldLine>[], <_FoldLine>[]);
    for (final l in _lines.skip(1)) {
      final (i, j) = l.crossing(loop, 0, name);
      switch ((turns(i, l.on(loop, i)), turns(j, l.on(loop, j)))) {
        case (false, false):
          linesStay.add(l);
        case (true, true):
          linesGo.add(l.moved(move));
        default:
          throw SheetMetalException('Two bends cross on $name');
      }
    }

    final turned = [for (final (v, _) in go) move.point(v)];
    final beyond = SheetRegion._(
      loop: turned,
      sources: [for (final (_, s) in go) s],
      holes: holesGo,
      forms: formsGo,
      flanges: goes,
      lines: linesGo,
      moves: [..._moves, move],
      fold: line.index,
    );
    return SheetRegion._(
      loop: [for (final (v, _) in stay) v],
      sources: [for (final (_, s) in stay) s],
      holes: holesStay,
      forms: formsStay,
      flanges: [
        ...stays,
        (
          index: null,
          flange: SheetFlange(
            edge: stayOn.indexOf(-1),
            length: 1,
            outline: turned,
            angle: f.angle,
            radius: radius,
            down: f.down,
            allowance: allowance,
            unbent: f.unbent,
            stiffeners: f.stiffeners,
            relief: BendRelief.none,
            bendStart: _end(turned[1].x - _distance(outer, inner)),
            bendEnd: _end(-turned[0].x),
          ),
          past: beyond,
        ),
      ],
      lines: linesStay,
      moves: _moves,
      fold: fold,
    );
  }

  static const _close = 1e-8;

  /// Takes out the sides that a corner next to the bend leaves no length.
  static void _dropShort(
    List<(CadPolylineVertex, ({int edge, double from}))> path,
    List<int> on,
  ) {
    for (var i = path.length - 1; i > 0; i--) {
      if (_distance(path[i].$1, path[(i + 1) % path.length].$1) > 10 * _close) {
        continue;
      }
      path.removeAt(i);
      on.removeAt(i);
    }
  }

  static BendEnd? _end(double flare) =>
      flare.abs() < 1e-9 ? null : BendEnd(flare: flare);
}

double _distance(CadPolylineVertex a, CadPolylineVertex b) =>
    math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));

/// To coordinates with their origin at [x], [y] and X along [dx], [dy].
class _Move {
  const _Move(this.x, this.y, this.dx, this.dy);

  final double x, y, dx, dy;

  double get turn => -math.atan2(dy, dx);

  CadPolylineVertex point(CadPolylineVertex v) => CadPolylineVertex(
    (v.x - x) * dx + (v.y - y) * dy,
    (v.y - y) * dx - (v.x - x) * dy,
    bulge: v.bulge,
  );
}

/// Where a fold is: a line with what stays on its left.
class _FoldLine {
  const _FoldLine(
    this.index,
    this.fold,
    this.x,
    this.y,
    this.dx,
    this.dy, {
    this.reach,
  });

  factory _FoldLine.of(int index, SheetFold fold, Loop loop, String name) {
    final e = fold.edge, n = loop.length;
    if (e < 0 || e >= n || loop[e].bulge != 0) {
      throw SheetMetalException('A bend needs a straight edge to measure from');
    }
    if (!fold.distance.isFinite || !fold.rotation.isFinite) {
      throw SheetMetalException('A bend line needs a place');
    }
    final a = loop[e], b = loop[(e + 1) % n];
    final l = _distance(a, b);
    final ux = (b.x - a.x) / l, uy = (b.y - a.y) / l;
    final c = math.cos(fold.rotation), s = math.sin(fold.rotation);
    return _FoldLine(
      index,
      fold,
      (a.x + b.x) / 2 - uy * fold.distance,
      (a.y + b.y) / 2 + ux * fold.distance,
      ux * c - uy * s,
      uy * c + ux * s,
    );
  }

  final int index;
  final SheetFold fold;
  final double x, y, dx, dy;

  /// How far it goes either way from [x], [y], when it doesn't go on for
  /// ever: a blank that curls round comes back across the line of its bends.
  final double? reach;

  _FoldLine get reversed =>
      _FoldLine(index, fold, x, y, -dx, -dy, reach: reach);

  _FoldLine moved(_Move m) {
    final p = m.point(CadPolylineVertex(x, y));
    final q = m.point(CadPolylineVertex(x + dx, y + dy));
    return _FoldLine(index, fold, p.x, p.y, q.x - p.x, q.y - p.y, reach: reach);
  }

  /// How far [v] is to the left of the line.
  double side(CadPolylineVertex v) => dx * (v.y - y) - dy * (v.x - x);

  /// The point of edge [i] of [loop] on the line.
  CadPolylineVertex on(Loop loop, int i) {
    final a = loop[i], b = loop[(i + 1) % loop.length];
    final t = side(a) / (side(a) - side(b));
    return CadPolylineVertex(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);
  }

  /// The edges of [loop] that cross the line [level] to its left: the one
  /// that goes to its right, and the one that comes back.
  (int, int) crossing(Loop loop, double level, String name) {
    int? out, back;
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i], b = loop[(i + 1) % loop.length];
      final before = side(a) >= level, after = side(b) >= level;
      if (a.bulge != 0) {
        final arc = flattenLoop([a, CadPolylineVertex(b.x, b.y)]);
        if (arc
            .take(arc.length - 1)
            .every((v) => (side(v) >= level) == before && before == after)) {
          continue;
        }
        throw SheetMetalException(
          'The bend line on $name has to cross straight edges',
        );
      }
      if (before == after) continue;
      if (reach case final reach?) {
        final p = side(a) - level, q = side(b) - level, t = p / (p - q);
        final along =
            (a.x + (b.x - a.x) * t - x) * dx + (a.y + (b.y - a.y) * t - y) * dy;
        if (along.abs() > reach) continue;
      }
      if ((before ? out : back) != null) {
        throw SheetMetalException('The bend line on $name crosses it twice');
      }
      before ? out = i : back = i;
    }
    if (out == null || back == null) {
      throw SheetMetalException('The bend line is not on $name');
    }
    return (out, back);
  }
}
