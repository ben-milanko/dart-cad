import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'bend_rule.dart';
import 'frame.dart';
import 'profile.dart';
import 'sheet_fold.dart';
import 'sheet_metal.dart';

/// A sheet bent between two outlines at different heights, such as a duct
/// that goes from square to round.
///
/// It is made of flat faces with straight bends between them, as a press
/// brake makes it. Each face touches both outlines along the same direction,
/// so that it is truly flat and the blank is exact. Arcs become
/// a row of faces that touch them. A corner that several bends run to gets a
/// small round, as they can't all meet in a point.
class RuledShell {
  const RuledShell({
    required this.bottom,
    required this.top,
    required this.height,
    this.closed = true,
    this.outside = false,
    this.step = math.pi / 8,
    this.gap = 1,
    this.seam,
    this.turned = false,
  });

  /// The outlines, seen from above, at 0 and at the [height]. They turn only
  /// one way, and both the same when they aren't [closed]. The bulge of the
  /// last point of an open one says nothing.
  final Loop bottom, top;
  final double height;

  /// Whether the outlines close. Open ones have to start in the same
  /// direction, and end in the same.
  final bool closed;

  /// Whether the outlines are the outer side of the sheet, rather than its
  /// inner side.
  final bool outside;

  /// The most that one bend turns where an arc is, seen from above, radians.
  final double step;

  /// How wide the seam of a closed one is open.
  final double gap;

  /// The side the seam is on: the direction it faces from the middle, seen
  /// from above, radians. The widest face when null.
  final double? seam;

  /// Bent the other way from the same blank: its mirror image.
  final bool turned;

  RuledShell get turnedOver => copyWith(turned: !turned);

  RuledShell copyWith({
    Loop? bottom,
    Loop? top,
    double? height,
    bool? outside,
    double? step,
    double? gap,
    double? seam,
    bool? turned,
  }) => RuledShell(
    bottom: bottom ?? this.bottom,
    top: top ?? this.top,
    height: height ?? this.height,
    closed: closed,
    outside: outside ?? this.outside,
    step: step ?? this.step,
    gap: gap ?? this.gap,
    seam: seam ?? this.seam,
    turned: turned ?? this.turned,
  );

  Map<String, Object?> toJson() => {
    'bottom': loopToJson(bottom),
    'top': loopToJson(top),
    'height': height,
    'closed': closed,
    'outside': outside,
    'step': step,
    'gap': gap,
    'seam': ?seam,
    if (turned) 'turned': true,
  };

  /// Reads what [toJson] wrote. Throws a [TypeError] or a [FormatException]
  /// for anything else.
  factory RuledShell.fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    double number(String key) => (m[key] as num).toDouble();
    return RuledShell(
      bottom: loopFromJson(m['bottom']),
      top: loopFromJson(m['top']),
      height: number('height'),
      closed: m['closed'] as bool,
      outside: m['outside'] as bool,
      step: number('step'),
      gap: number('gap'),
      seam: (m['seam'] as num?)?.toDouble(),
      turned: m['turned'] as bool? ?? false,
    );
  }

  /// The blank and its bends. Throws a [SheetMetalException] when the
  /// outlines can't be joined by a bent sheet.
  ShellLayout layout({
    required double thickness,
    required double radius,
    required BendRule rule,
  }) {
    if (!(height > 0) || !height.isFinite) {
      throw SheetMetalException('A ruled shell needs a height');
    }
    if (!(step > 0) || step > math.pi / 2 + 1e-9) {
      throw SheetMetalException(
        'A bend of a ruled shell turns more than 0 and at most 90 degrees',
      );
    }
    if (!(gap >= 0) || !gap.isFinite) {
      throw SheetMetalException('The gap can\'t be negative');
    }
    final sides = [_Side.of(bottom, closed), _Side.of(top, closed)];
    // Straight ones don't say which way they run.
    if (!closed &&
        sides.every((s) => s.corners.isEmpty) &&
        _turn(sides[0].start, sides[1].start).abs() > math.pi / 2) {
      sides[1] = _Side.of(_Side._reversed(top), closed);
    }
    final way = _directions(sides);
    final drawn = radius + (outside ? thickness : 0);
    var faces = _fitted(sides, way, drawn);
    var at = 0;
    if (closed) {
      at = _seamFace(faces);
      if (faces[at].strip.narrowest < _room) {
        faces = _fitted(sides, way, drawn, split: at);
      }
    }
    return _unrolled(faces, at, thickness, radius, rule);
  }

  /// The directions of the faces, in order, seen from above.
  List<double> _directions(List<_Side> sides) {
    final from = sides[0].start;
    if (!closed) {
      double off(double a, double b) => _turn(a, b).abs();
      if (off(from, sides[1].start) > 1e-4 ||
          (sides[0].sweep - sides[1].sweep).abs() > 2e-4) {
        throw SheetMetalException(
          'Open outlines have to start and end in the same directions',
        );
      }
    }
    final whole = closed ? 2 * math.pi : sides[0].sweep;
    // How far each is past the first, from 0 up to the whole turn.
    double past(double a) {
      final d = (a - from) % (2 * math.pi);
      if (2 * math.pi - d < 1e-4) return 0;
      return closed ? d : math.min(d, whole);
    }

    final own = [
      for (final s in sides)
        for (final a in s.straight) past(a),
      if (!closed) ...[0.0, whole],
    ]..sort();
    final kept = <double>[];
    for (final a in own) {
      if (kept.isEmpty || a - kept.last > 1e-4) kept.add(a);
    }
    if (closed) {
      if (kept.isEmpty) kept.add(0);
      kept.add(kept.first + 2 * math.pi);
    }
    final all = <double>[];
    for (var i = 0; i < kept.length - 1; i++) {
      final a = kept[i], b = kept[i + 1];
      final middle = from + (a + b) / 2;
      final round = sides.any((s) => s.isRound(middle));
      final n = round ? ((b - a) / step - 1e-9).ceil() : 1;
      for (var k = 0; k < n; k++) {
        all.add(from + a + (b - a) * k / n);
      }
    }
    if (!closed) all.add(from + kept.last);
    return all;
  }

  /// The faces in the directions [way], with the corners rounded as much as
  /// bends of [radius] on the drawn side need.
  /// The face number [split] gets room for the seam.
  List<_Face> _fitted(
    List<_Side> sides,
    List<double> way,
    double radius, {
    int? split,
  }) {
    for (final s in sides) {
      for (final c in s.corners) {
        // One bend can run to a corner as it is.
        if (c.drawn == 0) {
          c.radius = way.where((a) => c.within(a)).isEmpty ? 0 : radius;
        }
      }
    }
    for (var tries = 0; ; tries++) {
      final faces = [
        for (var i = 0; i < way.length; i++)
          _Face(way[i], sides[0].line(way[i]), sides[1].line(way[i]), height),
      ];
      final n = faces.length;
      for (var i = 0; i < (closed ? n : n - 1); i++) {
        final a = faces[i], b = faces[(i + 1) % n];
        final angle = math.acos(a.normal.dot(b.normal).clamp(-1.0, 1.0));
        final from = _meet(sides[0], a.way, b.way, 0);
        final to = _meet(sides[1], a.way, b.way, height);
        a.end(from, to, angle, radius * math.tan(angle / 2));
        b.start(from, to, angle, radius * math.tan(angle / 2));
      }
      if (!closed) {
        faces.first.start(
          _at(sides[0].first, 0),
          _at(sides[1].first, height),
          0,
          0,
        );
        faces.last.end(_at(sides[0].last, 0), _at(sides[1].last, height), 0, 0);
      }
      // A bend needs a flat bit on both sides of it.
      final least = 0.05 * radius + 1e-6 * height;
      final tight = <_Corner>{};
      var stuck = false;
      for (final (i, f) in faces.indexed) {
        for (final (s, width) in [
          (sides[0], f.strip.low),
          (sides[1], f.strip.high),
        ]) {
          if (width >= (i == split ? math.max(least, _room) : least)) continue;
          final c = s.corners
              .where((c) => c.drawn == 0 && c.within(f.way))
              .firstOrNull;
          c == null ? stuck = true : tight.add(c);
        }
      }
      if (stuck || tries > 60 || sides.any((s) => !s.fits)) {
        throw SheetMetalException(
          'The bends don\'t fit on the outlines: '
          'use a smaller bend radius or fewer bends',
        );
      }
      if (tight.isEmpty) return faces;
      for (final c in tight) {
        c.radius = math.max(c.radius, least) * 1.15;
      }
    }
  }

  static CadVec3 _at((double, double) p, double z) => CadVec3(p.$1, p.$2, z);

  /// Where the faces in the directions [a] and [b] meet on [side].
  static CadVec3 _meet(_Side side, double a, double b, double z) {
    final (px, py) = side.line(a);
    final (qx, qy) = side.line(b);
    final ax = math.cos(a), ay = math.sin(a);
    final bx = math.cos(b), by = math.sin(b);
    final t = ((qx - px) * by - (qy - py) * bx) / (ax * by - ay * bx);
    return CadVec3(px + ax * t, py + ay * t, z);
  }

  ShellLayout _unrolled(
    List<_Face> faces,
    int seam,
    double thickness,
    double radius,
    BendRule rule,
  ) {
    final strips = <_Strip>[for (final f in faces) f.strip];
    if (closed) {
      // The face with the seam is in two halves, at the start and the end.
      final (first, second) = strips[seam].split(gap);
      final order = [...strips.skip(seam + 1), ...strips.take(seam)];
      strips
        ..clear()
        ..add(second)
        ..addAll(order)
        ..add(first);
    }
    // The middle one stays; those beside it follow from it both ways.
    final base = strips.length ~/ 2;
    final places = List.filled(strips.length, _Place.identity);
    final lines = <ShellBend>[];
    void bend(int from, int to) {
      final ahead = to > from;
      final a = strips[from], b = strips[to];
      final angle = ahead ? a.endAngle : a.startAngle;
      final back = ahead ? a.endTrim : a.startTrim;
      final allowance = rule.allowance(
        angle: angle,
        radius: radius,
        thickness: thickness,
      );
      final (p, q) = ahead ? a.endLine : a.startLine;
      final (u, v) = ahead ? b.startLine : b.endLine;
      final here = places[from];
      final foot = here.point(p), up = here.point(q);
      final l = _length(up.$1 - foot.$1, up.$2 - foot.$2);
      final dx = (up.$1 - foot.$1) / l, dy = (up.$2 - foot.$2) / l;
      // Away from the face that it is folded from. X runs against the
      // outlines, so the next face is to the left of the way up.
      final side = ahead ? -1.0 : 1.0;
      final nx = dy * side, ny = -dx * side;
      final apart = allowance - 2 * back;
      final turn = math.atan2(dy, dx) - math.atan2(v.$2 - u.$2, v.$1 - u.$1);
      places[to] = _Place.onto(u, (
        foot.$1 + nx * apart,
        foot.$2 + ny * apart,
      ), turn);
      final middle = allowance / 2 - back;
      lines.add(
        ShellBend(
          SheetFold(edge: 0, distance: 0, angle: angle, down: turned),
          (foot.$1 + up.$1) / 2 + nx * middle,
          (foot.$2 + up.$2) / 2 + ny * middle,
          // What stays is on the left.
          dx * side,
          dy * side,
          l / 2 + 4 * allowance + back,
        ),
      );
    }

    for (var i = base; i < strips.length - 1; i++) {
      bend(i, i + 1);
    }
    for (var i = base; i > 0; i--) {
      bend(i, i - 1);
    }
    CadPolylineVertex vertex(int i, (double, double) p) {
      final (x, y) = places[i].point(p);
      return CadPolylineVertex(x, y);
    }

    // Counter-clockwise: X runs against the faces, so back along the bottom.
    final outline = <CadPolylineVertex>[
      for (var i = strips.length - 1; i >= 0; i--) ...[
        vertex(i, strips[i].endCut.$1),
        vertex(i, strips[i].startCut.$1),
      ],
      for (var i = 0; i < strips.length; i++) ...[
        vertex(i, strips[i].startCut.$2),
        vertex(i, strips[i].endCut.$2),
      ],
    ];
    // The drawn side is the top of the sheet, or its underside.
    final f = strips[base].frame;
    final low = outside ? f.origin : f.at(0, 0, -thickness);
    var frame = Frame3(low, f.x, f.y, f.z);
    if (turned) {
      frame = MirrorPlane(
        CadVec3.zero,
        const CadVec3(1, 0),
      ).alongZ(Frame3(frame.at(0, 0, thickness), frame.x, frame.y, frame.z));
    }
    return ShellLayout(
      outline: outline,
      bends: lines,
      frame: frame,
      seam: closed ? _turn(0, faces[seam].way - math.pi / 2) : null,
    );
  }

  /// How wide a face has to be for the seam to run through it.
  double get _room => gap * 1.1 + 1e-6 * height;

  /// The face to have the seam: the one that faces [seam] the most, or the
  /// widest that has room for it.
  int _seamFace(List<_Face> faces) {
    final to = seam;
    double rank(_Face f) => to == null
        ? f.strip.area * (f.strip.narrowest < _room ? 1e-3 : 1)
        // They face the right of the way they run.
        : -_turn(f.way - math.pi / 2, to).abs();
    var best = 0;
    for (var i = 1; i < faces.length; i++) {
      // The first of several as good.
      final a = rank(faces[i]), b = rank(faces[best]);
      if (a > b + 1e-9 * (1 + b.abs())) best = i;
    }
    return best;
  }
}

/// What a [RuledShell] is bent from.
class ShellLayout {
  const ShellLayout({
    required this.outline,
    required this.bends,
    required this.frame,
    this.seam,
  });

  /// The direction that the face with the seam is on the side of, radians.
  final double? seam;

  /// The blank, seen from the inside of the shell. The face that stays where
  /// it is lies as it does in [frame].
  final Loop outline;
  final List<ShellBend> bends;

  /// Where the blank's coordinates are for the shell to stand on its bottom
  /// outline.
  final Frame3 frame;
}

/// A bend of a [ShellLayout]: a line with what stays on its left.
class ShellBend {
  const ShellBend(this.fold, this.x, this.y, this.dx, this.dy, this.length);
  final SheetFold fold;

  /// The middle of the line, and its direction.
  final double x, y, dx, dy;

  /// The most it goes either way from there.
  final double length;
}

double _length(double x, double y) => math.sqrt(x * x + y * y);

/// How far it is from direction [a] to [b], within half a turn either way.
double _turn(double a, double b) => (b - a + math.pi) % (2 * math.pi) - math.pi;

/// A corner or an arc of an outline: a round about [x], [y] that turns by
/// [sweep] from the direction [from].
class _Corner {
  _Corner(this.x, this.y, this.from, this.sweep, this.drawn) : radius = drawn;

  /// The corner itself when it is sharp, and the centre of an arc.
  final double x, y;
  final double from, sweep;

  /// Its radius as drawn, 0 for a sharp one.
  final double drawn;

  /// What it is rounded to.
  double radius;

  /// Whether [next] is more of the same arc.
  bool goesOnIn(_Corner next) {
    final near = 1e-9 * (drawn + 1);
    return drawn > 0 &&
        next.drawn > 0 &&
        sweep * next.sweep > 0 &&
        (x - next.x).abs() < near &&
        (y - next.y).abs() < near &&
        (drawn - next.drawn).abs() < near;
  }

  _Corner joined(_Corner next) =>
      _Corner(x, y, from, sweep + next.sweep, drawn);

  /// What a rounded corner takes off the sides beside it.
  double get cut => drawn > 0 ? 0 : radius * math.tan(sweep / 2);

  /// Whether a face in the direction [way] touches it other than at its ends.
  bool within(double way) {
    final d = (way - from) % (2 * math.pi);
    return d > 1e-6 && d < sweep - 1e-6;
  }

  /// A point of the line that touches it in the direction [way].
  (double, double) touch(double way) {
    var cx = x, cy = y;
    if (drawn == 0 && radius > 0) {
      final far = radius / math.cos(sweep / 2), m = from + sweep / 2;
      cx -= math.sin(m) * far;
      cy += math.cos(m) * far;
    }
    return (cx + math.sin(way) * radius, cy - math.cos(way) * radius);
  }
}

/// An outline that turns left all the way.
class _Side {
  _Side(
    this.corners,
    this.sides,
    this.start,
    this.sweep,
    this.first,
    this.last,
  );

  factory _Side.of(Loop loop, bool closed) {
    if (hasSplines(loop)) {
      throw SheetMetalException(
        'Sheet metal can\'t have free curves; draw them as arcs',
      );
    }
    var path = closed ? cleanLoop(loop) : _cleanPath(loop);
    if (path.length < 2) {
      throw SheetMetalException('An outline of the shell has no length');
    }
    var turned = _corners(path, closed);
    if (turned.fold(0.0, (s, c) => s + c.sweep) < 0) {
      path = closed ? reverseLoop(path) : _reversed(path);
      turned = _corners(path, closed);
    }
    final whole = turned.fold(0.0, (s, c) => s + c.sweep);
    if (turned.any((c) => c.sweep < 0 || c.drawn == 0 && c.sweep > 3.1) ||
        whole > 2 * math.pi + 1e-6 ||
        !closed && whole > 2 * math.pi - 1e-3) {
      throw SheetMetalException(
        'The outlines of a ruled shell can only turn one way',
      );
    }
    final n = closed ? path.length : path.length - 1;
    final lengths = <(double, double)>[
      for (var i = 0; i < n; i++)
        if (path[i].bulge == 0) _run(path[i], path[(i + 1) % path.length]),
    ];
    return _Side(
      turned,
      lengths,
      _heading(path[0], path[1 % path.length], atEnd: false),
      whole,
      (path.first.x, path.first.y),
      (path.last.x, path.last.y),
    );
  }

  final List<_Corner> corners;

  /// The direction and the length of its straight sides.
  final List<(double, double)> sides;

  /// The direction it starts in, and how much it turns.
  final double start, sweep;
  final (double, double) first, last;

  /// The directions its faces have to include: of the straight sides, and
  /// where an arc starts or ends.
  Iterable<double> get straight sync* {
    for (final (way, _) in sides) {
      yield way;
    }
    for (final c in corners) {
      if (c.drawn == 0 || c.sweep > 2 * math.pi - 1e-6) continue;
      yield c.from;
      yield c.from + c.sweep;
    }
  }

  /// Whether an arc is drawn where it runs in the direction [way].
  bool isRound(double way) => corners.any(
    (c) => c.drawn > 0 && (c.sweep > 2 * math.pi - 1e-6 || c.within(way)),
  );

  /// A point of the line that touches it in the direction [way].
  (double, double) line(double way) {
    if (corners.isEmpty) return first;
    _Corner? best;
    var off = double.infinity;
    for (final c in corners) {
      final d = (way - c.from) % (2 * math.pi);
      final o = d <= c.sweep ? 0.0 : math.min(d - c.sweep, 2 * math.pi - d);
      if (o < off) (best, off) = (c, o);
    }
    return best!.touch(way);
  }

  /// Whether the rounds leave something of the straight sides.
  bool get fits {
    for (final (way, length) in sides) {
      var cut = 0.0;
      for (final c in corners) {
        if (_turn(c.from, way).abs() < 1e-6) cut += c.cut;
        if (_turn(c.from + c.sweep, way).abs() < 1e-6) cut += c.cut;
      }
      if (cut > length + 1e-9) return false;
    }
    return true;
  }

  static (double, double) _run(CadPolylineVertex a, CadPolylineVertex b) =>
      (math.atan2(b.y - a.y, b.x - a.x), _length(b.x - a.x, b.y - a.y));

  static double _heading(
    CadPolylineVertex a,
    CadPolylineVertex b, {
    required bool atEnd,
  }) =>
      math.atan2(b.y - a.y, b.x - a.x) +
      2 * math.atan(a.bulge) * (atEnd ? 1 : -1);

  static List<_Corner> _corners(Loop path, bool closed) {
    final n = path.length, out = <_Corner>[];
    for (var i = 0; i < (closed ? n : n - 1); i++) {
      final a = path[i], b = path[(i + 1) % n];
      if (a.bulge != 0) {
        final h = (1 - a.bulge * a.bulge) / (4 * a.bulge);
        final d = _length(b.x - a.x, b.y - a.y);
        final arc = _Corner(
          (a.x + b.x) / 2 - (b.y - a.y) * h,
          (a.y + b.y) / 2 + (b.x - a.x) * h,
          _heading(a, b, atEnd: false),
          4 * math.atan(a.bulge),
          d * (1 + a.bulge * a.bulge) / (4 * a.bulge.abs()),
        );
        // One that goes on where the last one stopped is part of it.
        if (out.isNotEmpty && out.last.goesOnIn(arc)) {
          out.add(out.removeLast().joined(arc));
        } else {
          out.add(arc);
        }
      }
      if (!closed && i == n - 2) break;
      final from = _heading(a, b, atEnd: true);
      final turn = _turn(from, _heading(b, path[(i + 2) % n], atEnd: false));
      if (turn.abs() > 1e-6) out.add(_Corner(b.x, b.y, from, turn, 0));
    }
    if (closed && out.length > 1 && out.last.goesOnIn(out.first)) {
      out.add(out.removeLast().joined(out.removeAt(0)));
    }
    return out;
  }

  static Loop _cleanPath(Loop path) => [
    for (var i = 0; i < path.length; i++)
      if (i == 0 ||
          _length(path[i].x - path[i - 1].x, path[i].y - path[i - 1].y) > 1e-9)
        path[i],
  ];

  static Loop _reversed(Loop path) => [
    for (var i = path.length - 1; i >= 0; i--)
      CadPolylineVertex(
        path[i].x,
        path[i].y,
        bulge: i == 0 ? 0 : -path[i - 1].bulge,
      ),
  ];
}

/// A flat face of a shell while it is worked out.
class _Face {
  _Face(this.way, (double, double) low, (double, double) high, double height)
    : _low = CadVec3(low.$1, low.$2),
      _along = CadVec3(math.cos(way), math.sin(way)) {
    final d = CadVec3(high.$1, high.$2, height) - _low;
    _up = (d - _along * d.dot(_along)).normalized();
    normal = _up.cross(_along);
  }

  /// The direction it runs in, seen from above.
  final double way;
  final CadVec3 _low, _along;
  late final CadVec3 _up;

  /// To the inside of the shell.
  late final CadVec3 normal;

  late ((double, double), (double, double)) _startLine, _endLine;
  double _startAngle = 0, _endAngle = 0, _startTrim = 0, _endTrim = 0;

  /// The blank is seen from the inside, so X runs against the outline.
  (double, double) _local(CadVec3 p) {
    final d = p - _low;
    return (-d.dot(_along), d.dot(_up));
  }

  void start(CadVec3 low, CadVec3 high, double angle, double trim) {
    _startLine = (_local(low), _local(high));
    _startAngle = angle;
    _startTrim = trim;
  }

  void end(CadVec3 low, CadVec3 high, double angle, double trim) {
    _endLine = (_local(low), _local(high));
    _endAngle = angle;
    _endTrim = trim;
  }

  late final strip = _Strip(
    way: way,
    frame: Frame3(_low, _along * -1, _up, normal),
    startLine: _startLine,
    endLine: _endLine,
    startAngle: _startAngle,
    endAngle: _endAngle,
    startTrim: _startTrim,
    endTrim: _endTrim,
  );
}

/// A flat face in coordinates of its own: Y up it, X against the outlines.
class _Strip {
  _Strip({
    required this.way,
    required this.frame,
    required this.startLine,
    required this.endLine,
    required this.startAngle,
    required this.endAngle,
    required this.startTrim,
    required this.endTrim,
  });

  final double way;
  final Frame3 frame;

  /// Where its plane meets those of its neighbours, from the bottom up.
  final ((double, double), (double, double)) startLine, endLine;
  final double startAngle, endAngle;

  /// How far from there the bend starts.
  final double startTrim, endTrim;

  /// Its flat part's sides.
  late final startCut = _cut(startLine, -startTrim);
  late final endCut = _cut(endLine, endTrim);

  static ((double, double), (double, double)) _cut(
    ((double, double), (double, double)) line,
    double trim,
  ) {
    final ((ax, ay), (bx, by)) = line;
    // Across a line that slants it is further along the edge.
    final along = trim * _length(bx - ax, by - ay) / (by - ay);
    return ((ax + along, ay), (bx + along, by));
  }

  /// How wide it is flat at the bottom and at the top.
  double get low => startCut.$1.$1 - endCut.$1.$1;
  double get high => startCut.$2.$1 - endCut.$2.$1;
  double get narrowest => math.min(low, high);
  double get area => (low + high) / 2 * (startCut.$2.$2 - startCut.$1.$2);

  /// Its two halves with a seam of [gap] between them.
  (_Strip, _Strip) split(double gap) {
    (double, double) half((double, double) a, (double, double) b) =>
        ((a.$1 + b.$1) / 2, a.$2);
    final middle = (half(startCut.$1, endCut.$1), half(startCut.$2, endCut.$2));
    return (
      _Strip(
        way: way,
        frame: frame,
        startLine: startLine,
        endLine: middle,
        startAngle: startAngle,
        endAngle: 0,
        startTrim: startTrim,
        endTrim: gap / 2,
      ),
      _Strip(
        way: way,
        frame: frame,
        startLine: middle,
        endLine: endLine,
        startAngle: 0,
        endAngle: endAngle,
        startTrim: gap / 2,
        endTrim: endTrim,
      ),
    );
  }
}

/// Where a strip lies in the blank.
class _Place {
  const _Place(this._x, this._y, this._c, this._s);

  /// Turned by [angle], with [from] on [to].
  factory _Place.onto(
    (double, double) from,
    (double, double) to,
    double angle,
  ) {
    final c = math.cos(angle), s = math.sin(angle);
    return _Place(
      to.$1 - from.$1 * c + from.$2 * s,
      to.$2 - from.$1 * s - from.$2 * c,
      c,
      s,
    );
  }

  static const identity = _Place(0, 0, 1, 0);

  final double _x, _y, _c, _s;

  (double, double) point((double, double) p) =>
      (_x + p.$1 * _c - p.$2 * _s, _y + p.$1 * _s + p.$2 * _c);
}
