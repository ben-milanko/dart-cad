import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mesh.dart';
import 'outline.dart';
import 'profile.dart';
import 'sheet_metal.dart';
import 'triangulate.dart';

/// A shape pressed into a flat piece of a sheet metal part. The sheet keeps
/// its thickness, so a cross-section is two bends with a straight wall
/// between them.
///
/// Positions are in the piece's own coordinates, as for its holes.
sealed class SheetForm {
  const SheetForm({
    required this.depth,
    this.angle = math.pi / 2,
    this.radius,
    this.cornerRadius = 0,
    this.down = false,
  });

  /// How far the middle is moved out of the sheet.
  final double depth;

  /// How steep the wall is, radians: a quarter turn is straight up.
  final double angle;

  /// Inside radius of both bends; the part's default when null.
  final double? radius;

  /// Rounding of the outline's sharp corners.
  final double cornerRadius;

  /// Pressed away from the top face instead of out of it.
  final bool down;

  /// What of the sheet is pressed: counter-clockwise, corners rounded.
  Loop get footprint;

  /// The [footprint] in straight steps, with the points that its walls start
  /// from.
  Loop rim({double tolerance = 0.05}) =>
      flattenLoop(footprint, tolerance: tolerance);

  /// The same form where [move] takes its points, turned by [turn].
  SheetForm moved(
    CadPolylineVertex Function(CadPolylineVertex) move,
    double turn,
  );

  /// The same form pressed the other way.
  SheetForm get turnedOver;

  Map<String, Object?> toJson();

  Map<String, Object?> get _sizes => {
    'depth': depth,
    'angle': angle,
    'radius': ?radius,
    'cornerRadius': cornerRadius,
    'down': down,
  };

  /// Reads what [toJson] wrote. Throws a [TypeError] or an [ArgumentError]
  /// for anything else.
  static SheetForm fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    double number(String key) => (m[key] as num).toDouble();
    final radius = (m['radius'] as num?)?.toDouble();
    return switch (m['form']) {
      'stamp' => SheetStamp(
        outline: loopFromJson(m['outline']),
        open: m['open'] as bool,
        depth: number('depth'),
        angle: number('angle'),
        radius: radius,
        cornerRadius: number('cornerRadius'),
        down: m['down'] as bool,
      ),
      'louvre' => SheetLouvre(
        x: number('x'),
        y: number('y'),
        length: number('length'),
        width: number('width'),
        rotation: number('rotation'),
        depth: number('depth'),
        angle: number('angle'),
        radius: radius,
        cornerRadius: number('cornerRadius'),
        down: m['down'] as bool,
      ),
      'bead' => SheetBead(
        path: loopFromJson(m['path']),
        width: number('width'),
        section: BeadSection.values.byName(m['section'] as String),
        depth: number('depth'),
        angle: number('angle'),
        radius: radius,
        cornerRadius: number('cornerRadius'),
        down: m['down'] as bool,
      ),
      final other => throw ArgumentError.value(other, 'form'),
    };
  }
}

/// A dish or boss of any outline, with a flat bottom or an open one.
class SheetStamp extends SheetForm {
  const SheetStamp({
    required this.outline,
    this.open = false,
    required super.depth,
    super.angle,
    super.radius,
    super.cornerRadius,
    super.down,
  });

  final Loop outline;

  /// Has no bottom: the wall stops at [depth], as round a burred hole.
  final bool open;

  @override
  Loop get footprint {
    final clean = cleanLoop(outline);
    if (clean.length < 2 || loopArea(clean).abs() < 1e-9) {
      throw SheetMetalException('A stamp needs an outline with an area');
    }
    final loop = loopArea(clean) > 0 ? clean : reverseLoop(clean);
    if (loopsCross(flattenLoop(loop))) {
      throw SheetMetalException('The outline of a stamp crosses itself');
    }
    return _rounded(loop, cornerRadius);
  }

  SheetStamp copyWith({
    Loop? outline,
    bool? open,
    double? depth,
    double? angle,
    double? radius,
    double? cornerRadius,
    bool? down,
  }) => SheetStamp(
    outline: outline ?? this.outline,
    open: open ?? this.open,
    depth: depth ?? this.depth,
    angle: angle ?? this.angle,
    radius: radius ?? this.radius,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    down: down ?? this.down,
  );

  @override
  SheetStamp get turnedOver => copyWith(down: !down);

  @override
  SheetStamp moved(
    CadPolylineVertex Function(CadPolylineVertex) move,
    double turn,
  ) => copyWith(outline: [for (final v in outline) move(v)]);

  @override
  Map<String, Object?> toJson() => {
    'form': 'stamp',
    ..._sizes,
    'outline': loopToJson(outline),
    'open': open,
  };
}

/// A ventilation slot: a rectangle cut along one long side and pressed out
/// there, closed on the other three.
class SheetLouvre extends SheetForm {
  const SheetLouvre({
    required this.x,
    required this.y,
    required this.length,
    required this.width,
    this.rotation = 0,
    required super.depth,
    super.angle,
    super.radius,
    super.cornerRadius,
    super.down,
  });

  /// The middle of the rectangle.
  final double x, y;

  /// Along the cut, and across it.
  final double length, width;

  /// Direction of the cut, radians. At 0 it is the side with the lowest Y.
  final double rotation;

  /// Starts with the cut side.
  @override
  Loop get footprint {
    if (!(length > 0) || !(width > 0)) {
      throw SheetMetalException('A louvre needs a length and a width');
    }
    final c = math.cos(rotation), s = math.sin(rotation);
    CadPolylineVertex at(double u, double v) =>
        CadPolylineVertex(x + u * c - v * s, y + u * s + v * c);
    final l = length / 2, w = width / 2;
    return _rounded(
      [at(-l, -w), at(l, -w), at(l, w), at(-l, w)],
      cornerRadius,
      from: 2,
    );
  }

  SheetLouvre copyWith({
    double? x,
    double? y,
    double? length,
    double? width,
    double? rotation,
    double? depth,
    double? angle,
    double? radius,
    double? cornerRadius,
    bool? down,
  }) => SheetLouvre(
    x: x ?? this.x,
    y: y ?? this.y,
    length: length ?? this.length,
    width: width ?? this.width,
    rotation: rotation ?? this.rotation,
    depth: depth ?? this.depth,
    angle: angle ?? this.angle,
    radius: radius ?? this.radius,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    down: down ?? this.down,
  );

  @override
  SheetLouvre get turnedOver => copyWith(down: !down);

  @override
  SheetLouvre moved(
    CadPolylineVertex Function(CadPolylineVertex) move,
    double turn,
  ) {
    final p = move(CadPolylineVertex(x, y));
    return copyWith(x: p.x, y: p.y, rotation: rotation + turn);
  }

  @override
  Map<String, Object?> toJson() => {
    'form': 'louvre',
    ..._sizes,
    'x': x,
    'y': y,
    'length': length,
    'width': width,
    'rotation': rotation,
  };
}

/// The cross-section of a bead.
enum BeadSection {
  /// One arc from side to side.
  round,

  /// Two walls with a flat bottom between them.
  flat,

  /// Two walls that meet in a bend.
  v,
}

/// A long groove with round ends, pressed into the sheet along a line to
/// stiffen it.
class SheetBead extends SheetForm {
  const SheetBead({
    required this.path,
    required this.width,
    this.section = BeadSection.round,
    required super.depth,
    super.angle,
    super.radius,
    super.cornerRadius,
    super.down,
  });

  /// A straight one about ([x], [y]), [length] from end to end.
  factory SheetBead.straight({
    required double x,
    required double y,
    required double length,
    required double width,
    double rotation = 0,
    BeadSection section = BeadSection.round,
    required double depth,
    double angle = math.pi / 2,
    double? radius,
    bool down = false,
  }) => SheetBead(
    path: _straight(x, y, length - width, rotation),
    width: width,
    section: section,
    depth: depth,
    angle: angle,
    radius: radius,
    down: down,
  );

  static Loop _straight(double x, double y, double length, double rotation) {
    // Keeps its direction when there is nothing left of it.
    final l = math.max(length, 1e-6) / 2;
    final dx = l * math.cos(rotation), dy = l * math.sin(rotation);
    return [
      CadPolylineVertex(x - dx, y - dy),
      CadPolylineVertex(x + dx, y + dy),
    ];
  }

  /// What the middle of the groove follows, from the center of one round end
  /// to that of the other: lines and arcs, open. The last bulge means
  /// nothing. Arcs have to run on smoothly from what is next to them.
  final Loop path;

  /// Across the groove, between the lines where the sheet starts to bend.
  final double width;

  /// [angle] and the bottom only shape a [BeadSection.flat] one: the others
  /// are as steep as [width] and [depth] make them.
  final BeadSection section;

  /// Its middle, length from end to end and direction when it is straight.
  ({double x, double y, double length, double rotation})? get straight {
    if (path.length != 2 || path.first.bulge != 0) return null;
    final [a, b] = path;
    final dx = b.x - a.x, dy = b.y - a.y;
    return (
      x: (a.x + b.x) / 2,
      y: (a.y + b.y) / 2,
      length: math.sqrt(dx * dx + dy * dy) + width,
      rotation: math.atan2(dy, dx),
    );
  }

  /// From end to end along the middle.
  double get length {
    final line = centerLine;
    var out = width;
    for (var i = 0; i + 1 < line.length; i++) {
      final a = line[i], half = 2 * math.atan(a.bulge);
      final chord = _far(a, line[i + 1]);
      out += half == 0 ? chord : chord * half / math.sin(half);
    }
    return out;
  }

  /// This one with another width, and when it is [straight] another place.
  /// The [length] of a straight one stays with its width.
  SheetBead place({
    double? x,
    double? y,
    double? length,
    double? width,
    double? rotation,
  }) {
    final s = straight;
    if (s == null) return copyWith(width: width);
    return copyWith(
      path: _straight(
        x ?? s.x,
        y ?? s.y,
        (length ?? s.length) - (width ?? this.width),
        rotation ?? s.rotation,
      ),
      width: width,
    );
  }

  /// The path with its corners rounded.
  Loop get centerLine {
    if (!(width > 0) || !width.isFinite) {
      throw SheetMetalException('A bead needs a width');
    }
    final clean = <CadPolylineVertex>[];
    for (final (i, v) in path.indexed) {
      if (clean.isNotEmpty && _far(clean.last, v) < 1e-9) clean.removeLast();
      clean.add(
        CadPolylineVertex(v.x, v.y, bulge: i == path.length - 1 ? 0 : v.bulge),
      );
    }
    var length = 0.0;
    for (var i = 0; i + 1 < clean.length; i++) {
      length += _far(clean[i], clean[i + 1]);
    }
    if (length < 1e-5) {
      throw SheetMetalException('A bead has to be longer than it is wide');
    }
    return _rounded(clean, cornerRadius, from: 1, closed: false);
  }

  @override
  Loop get footprint {
    final line = centerLine;
    final right = <CadPolylineVertex>[], left = <CadPolylineVertex>[];
    for (final (i, (x, y)) in _across(line).indexed) {
      final v = line[i];
      final h = width / 2;
      right.add(CadPolylineVertex(v.x + x * h, v.y + y * h, bulge: v.bulge));
      left.add(
        CadPolylineVertex(
          v.x - x * h,
          v.y - y * h,
          bulge: i == 0 ? 0 : -line[i - 1].bulge,
        ),
      );
    }
    final out = [
      ...right.take(right.length - 1),
      CadPolylineVertex(right.last.x, right.last.y, bulge: 1),
      ...left.skip(1).toList().reversed,
      CadPolylineVertex(left.first.x, left.first.y, bulge: 1),
    ];
    if (loopsCross(flattenLoop(out))) {
      throw SheetMetalException('A bead runs into itself');
    }
    return out;
  }

  /// To the right at every corner of [line], as far as a side that is 1 away
  /// has its corner.
  List<(double, double)> _across(Loop line) {
    final n = line.length - 1;
    final starts = <(double, double)>[], ends = <(double, double)>[];
    final used = List.filled(n, 0.0);
    for (var i = 0; i < n; i++) {
      final a = line[i], b = line[i + 1];
      final l = _far(a, b), half = 2 * math.atan(a.bulge);
      final dx = (b.x - a.x) / l, dy = (b.y - a.y) / l;
      final c = math.cos(half), s = math.sin(half);
      starts.add((dx * c + dy * s, dy * c - dx * s));
      ends.add((dx * c - dy * s, dy * c + dx * s));
      if (a.bulge != 0 && l / (2 * math.sin(half).abs()) <= width / 2 + 1e-6) {
        throw SheetMetalException(
          'A bead can\'t turn that sharply: make its corner radius more than '
          'half its width',
        );
      }
    }
    final out = [(starts.first.$2, -starts.first.$1)];
    for (var i = 1; i < n; i++) {
      final (ax, ay) = ends[i - 1];
      final (bx, by) = starts[i];
      final k = 1 + ax * bx + ay * by;
      final turn = math.atan2(ax * by - ay * bx, k - 1).abs();
      if (turn > 1e-6 && (line[i - 1].bulge != 0 || line[i].bulge != 0)) {
        throw SheetMetalException(
          'An arc of a bead has to run on smoothly from what is next to it',
        );
      }
      if (k < 1e-3) {
        throw SheetMetalException('A corner of a bead is too sharp');
      }
      used[i - 1] += width / 2 * math.tan(turn / 2);
      used[i] += width / 2 * math.tan(turn / 2);
      out.add(((ay + by) / k, -(ax + bx) / k));
    }
    for (var i = 0; i < n; i++) {
      if (used[i] > _far(line[i], line[i + 1]) - 1e-6) {
        throw SheetMetalException('A bead has no room to turn');
      }
    }
    return out..add((ends.last.$2, -ends.last.$1));
  }

  /// Once round the groove: a point of the middle, and which way the edge is
  /// from there. Both sides have the same points of the middle.
  List<({double x, double y, double dx, double dy})> _round(double tolerance) {
    final line = centerLine, across = _across(line);
    final h = width / 2;
    final side = <({double x, double y, double dx, double dy})>[];
    for (var i = 0; i < line.length; i++) {
      final v = line[i];
      side.add((x: v.x, y: v.y, dx: across[i].$1, dy: across[i].$2));
      if (i == line.length - 1 || v.bulge == 0) continue;
      final arc = OutlineArc(v, line[i + 1]);
      final n = arcSteps(arc.radius + h, arc.sweep, tolerance);
      for (var k = 1; k < n; k++) {
        // Right is away from the center where it turns left.
        final d = arc.direction(k / n), o = d * arc.sweep.sign;
        side.add((
          x: arc.center.x + d.x * arc.radius,
          y: arc.center.y + d.y * arc.radius,
          dx: o.x,
          dy: o.y,
        ));
      }
    }
    final n = arcSteps(h, math.pi, tolerance);
    Iterable<({double x, double y, double dx, double dy})> end(
      ({double x, double y, double dx, double dy}) p,
      double way,
    ) sync* {
      for (var k = 1; k < n; k++) {
        final c = way * math.cos(math.pi * k / n);
        final s = way * math.sin(math.pi * k / n);
        yield (
          x: p.x,
          y: p.y,
          dx: p.dx * c - p.dy * s,
          dy: p.dy * c + p.dx * s,
        );
      }
    }

    return [
      ...side,
      ...end(side.last, 1),
      for (final p in side.reversed) (x: p.x, y: p.y, dx: -p.dx, dy: -p.dy),
      ...end(side.first, -1),
    ];
  }

  @override
  Loop rim({double tolerance = 0.05}) {
    // For what it says when the shape isn't possible.
    footprint;
    return [
      for (final p in _round(tolerance))
        CadPolylineVertex(p.x + p.dx * width / 2, p.y + p.dy * width / 2),
    ];
  }

  /// Half across the groove, in a sheet [thickness] thick with inside
  /// [radius] at its edges. Throws a [SheetMetalException] when [depth] and
  /// [width] don't allow it.
  FormSection across({required double thickness, required double radius}) {
    final h = width / 2, r = radius + thickness;
    if (!(depth > 0) || !depth.isFinite) {
      throw SheetMetalException('A bead needs a depth');
    }
    SheetMetalException narrow(String least) => SheetMetalException(
      'The bead is too narrow or too deep for its bends: $least',
    );
    switch (section) {
      case BeadSection.round:
        final a = 2 * math.atan(depth / h);
        final crown = h / math.sin(a) - r;
        if (depth > h + 1e-9 || crown < -1e-9) {
          throw narrow('make it wider, or the bend radius smaller');
        }
        return FormSection(
          angle: a,
          radius: radius,
          crown: math.max(crown, 0),
          wall: 0,
          thickness: thickness,
        );
      case BeadSection.v:
        // h sin a + (bends - depth) cos a = bends
        final bends = r + radius, k = bends - depth;
        final far = math.sqrt(h * h + k * k);
        if (far < bends) throw narrow('make it wider');
        final a = math.atan2(h, k) - math.acos(bends / far);
        final wall = (depth - bends * (1 - math.cos(a))) / math.sin(a);
        if (wall < -1e-9 || a > math.pi / 2 + 1e-9) {
          throw narrow('make it wider, or the bend radius smaller');
        }
        return FormSection(
          angle: a,
          radius: radius,
          crown: radius,
          wall: math.max(wall, 0),
          thickness: thickness,
        );
      case BeadSection.flat:
        final out = FormSection.of(this, thickness: thickness, radius: radius);
        if (out.run > h + 1e-9) {
          throw narrow('it takes ${(out.run * 2).toStringAsFixed(2)}');
        }
        return out;
    }
  }

  SheetBead copyWith({
    Loop? path,
    double? width,
    BeadSection? section,
    double? depth,
    double? angle,
    double? radius,
    double? cornerRadius,
    bool? down,
  }) => SheetBead(
    path: path ?? this.path,
    width: width ?? this.width,
    section: section ?? this.section,
    depth: depth ?? this.depth,
    angle: angle ?? this.angle,
    radius: radius ?? this.radius,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    down: down ?? this.down,
  );

  @override
  SheetBead get turnedOver => copyWith(down: !down);

  @override
  SheetBead moved(
    CadPolylineVertex Function(CadPolylineVertex) move,
    double turn,
  ) => copyWith(path: [for (final v in path) move(v)]);

  @override
  Map<String, Object?> toJson() => {
    'form': 'bead',
    ..._sizes,
    'path': loopToJson(path),
    'width': width,
    'section': section.name,
  };
}

double _far(CadPolylineVertex a, CadPolylineVertex b) =>
    math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));

/// Across the wall of a form, in from its rim and out of the sheet: a bend
/// up, a straight wall and a bend back, which an open one doesn't have.
class FormSection {
  const FormSection({
    required this.angle,
    required this.radius,
    required this.crown,
    required this.wall,
    required this.thickness,
    this.open = false,
  });

  factory FormSection.of(
    SheetForm form, {
    required double thickness,
    required double radius,
  }) {
    final open = form is SheetStamp && form.open;
    if (form.angle > math.pi / 2 + 1e-9) {
      throw SheetMetalException('A wall can\'t lean over: 90 degrees at most');
    }
    return FormSection(
      angle: form.angle,
      radius: radius,
      crown: radius,
      wall: OffsetBend(
        height: form.depth,
        angle: form.angle,
        radius: radius,
        thickness: thickness,
        single: open,
      ).wall,
      thickness: thickness,
      open: open,
    );
  }

  /// How steep the wall is, and the inside radii of the bends.
  final double angle, radius, crown;
  final double wall, thickness;
  final bool open;

  double get _x1 => (radius + thickness) * math.sin(angle);
  double get _y1 => (radius + thickness) * (1 - math.cos(angle));
  double get _x2 => _x1 + wall * math.cos(angle);
  double get _y2 => _y1 + wall * math.sin(angle);

  /// How far in it goes, and how high, on the hollow side.
  double get run => open ? _x2 : _x2 + crown * math.sin(angle);
  double get height => open ? _y2 : _y2 + crown * (1 - math.cos(angle));

  /// The outline: X in from the rim, Y out of the sheet. It goes on flat to
  /// [reach] when that is further than the bends.
  Loop outline({double? reach}) {
    final t = thickness, x1 = _x1, y1 = _y1, x2 = _x2, y2 = _y2;
    final sin = math.sin(angle), cos = math.cos(angle);
    final bend = math.tan(angle / 4), x3 = run, y3 = height;
    final end = reach == null || reach < x3 + 1e-9 ? x3 : reach;
    return cleanLoop([
      CadPolylineVertex(0, 0, bulge: bend),
      CadPolylineVertex(x1, y1),
      if (open) ...[
        CadPolylineVertex(x2, y2),
        CadPolylineVertex(x2 - t * sin, y2 + t * cos),
      ] else ...[
        CadPolylineVertex(x2, y2, bulge: -bend),
        CadPolylineVertex(x3, y3),
        CadPolylineVertex(end, y3),
        CadPolylineVertex(end, y3 + t),
        CadPolylineVertex(x3, y3 + t, bulge: bend),
        CadPolylineVertex(x2 - t * sin, y2 + t * cos),
      ],
      CadPolylineVertex(x1 - t * sin, y1 + t * cos, bulge: -bend),
      CadPolylineVertex(0, t),
    ]);
  }

  /// The skin on the hollow side in straight steps: in from the rim, out of
  /// the sheet, and how steep it is there.
  List<(double, double, double)> steps(double tolerance) {
    final x2 = _x2, y2 = _y2;
    final up = arcSteps(radius + thickness, angle, tolerance);
    final back = arcSteps(crown + thickness, angle, tolerance);
    return [
      // Seen from inside the hollow, the first bend has the larger radius.
      for (var i = 0; i <= up; i++)
        if (angle * i / up case final a)
          (
            (radius + thickness) * math.sin(a),
            (radius + thickness) * (1 - math.cos(a)),
            a,
          ),
      if (open)
        (x2, y2, angle)
      else
        for (var i = 0; i <= back; i++)
          if (angle * (1 - i / back) case final a)
            (
              x2 + crown * (math.sin(angle) - math.sin(a)),
              y2 + crown * (math.cos(a) - math.cos(angle)),
              a,
            ),
    ];
  }
}

/// [loop] with the sharp corners from number [from] on rounded, or those
/// between the ends when it isn't [closed].
Loop _rounded(Loop loop, double radius, {int from = 0, bool closed = true}) {
  if (!(radius >= 0) || !radius.isFinite) {
    throw SheetMetalException('A corner radius can\'t be negative');
  }
  if (radius == 0) return loop;
  final n = loop.length;
  // Used up of each side by the rounding at its ends.
  final used = List.filled(n, 0.0);
  final out = <CadPolylineVertex>[];
  for (var i = 0; i < n; i++) {
    final p = loop[(i + n - 1) % n], v = loop[i], q = loop[(i + 1) % n];
    final ax = v.x - p.x, ay = v.y - p.y, bx = q.x - v.x, by = q.y - v.y;
    final turn = math.atan2(ax * by - ay * bx, ax * bx + ay * by);
    if (i < from ||
        !closed && i == n - 1 ||
        p.bulge != 0 ||
        v.bulge != 0 ||
        turn.abs() < 1e-6) {
      out.add(v);
      continue;
    }
    final a = math.sqrt(ax * ax + ay * ay), b = math.sqrt(bx * bx + by * by);
    final cut = radius * math.tan(turn.abs() / 2);
    used[(i + n - 1) % n] += cut;
    used[i] += cut;
    out
      ..add(
        CadPolylineVertex(
          v.x - ax / a * cut,
          v.y - ay / a * cut,
          bulge: math.tan(turn / 4),
        ),
      )
      ..add(CadPolylineVertex(v.x + bx / b * cut, v.y + by / b * cut));
  }
  for (var i = 0; i < n; i++) {
    final v = loop[i], q = loop[(i + 1) % n];
    final length = math.sqrt(math.pow(q.x - v.x, 2) + math.pow(q.y - v.y, 2));
    if (used[i] > length + 1e-9) {
      throw SheetMetalException('The corner radius is too large');
    }
  }
  return closed ? cleanLoop(out) : out;
}

/// Two opposite bends of [angle] with a straight wall between them, which
/// leave the sheet [height] away and parallel to itself.
class OffsetBend {
  /// Throws a [SheetMetalException] when the bends alone go further.
  OffsetBend({
    required this.height,
    required this.angle,
    required this.radius,
    required this.thickness,
    this.single = false,
  }) {
    final least = _bends * (1 - math.cos(angle));
    if (!(angle > 0) || !(math.sin(angle) > 1e-6)) {
      throw SheetMetalException(
        'A wall slopes more than 0 and less than 180 degrees',
      );
    }
    if (!(height - least > 1e-6) || !height.isFinite) {
      throw SheetMetalException(
        'The height must be more than ${least.toStringAsFixed(2)} with '
        'these bends; a smaller angle or radius allows less',
      );
    }
  }

  final double height, angle, radius, thickness;

  /// Without the second bend: it ends with the wall.
  final bool single;

  double get _bends => (single ? radius : 2 * radius) + thickness;

  /// Length of the wall between the bends.
  double get wall =>
      (height - _bends * (1 - math.cos(angle))) / math.sin(angle);

  /// How far it goes along the sheet.
  double get run => _bends * math.sin(angle) + wall * math.cos(angle);
}

/// Adds [form] to [b], on the piece at [f] of a sheet [thickness] thick.
/// [rim] is its footprint in straight steps, as cut out of the piece.
void meshForm(
  MeshBuilder b,
  SheetForm form,
  Frame3 f, {
  required Loop rim,
  required double thickness,
  required double radius,
  required double tolerance,
}) {
  final t = thickness;
  if (form is SheetBead) {
    _meshBead(b, form, f, form.across(thickness: t, radius: radius), tolerance);
    return;
  }
  final section = FormSection.of(form, thickness: t, radius: radius);
  final open = section.open;
  // In from the rim and out of the sheet: the skin on the side the form
  // goes to, and which way the sheet faces there.
  final steps = section.steps(tolerance);

  // Each point of the rim moves in square to both of its sides. A louvre's
  // cut side has no wall, and its ends move along it.
  final louvre = form is SheetLouvre;
  final n = rim.length;
  final path = louvre ? [...rim.skip(1), rim.first] : rim;
  final inwards = <(double, double)>[];
  (double, double) side(int i) {
    final p = path[i % n], q = path[(i + 1) % n];
    final dx = q.x - p.x, dy = q.y - p.y;
    final l = math.sqrt(dx * dx + dy * dy);
    return (-dy / l, dx / l);
  }

  for (var i = 0; i < n; i++) {
    final (ax, ay) = side(louvre && i == 0 ? i : i + n - 1);
    final (bx, by) = side(louvre && i == n - 1 ? i - 1 : i);
    final k = 1 + ax * bx + ay * by;
    if (k < 1e-3) throw SheetMetalException('A corner of a stamp is too sharp');
    inwards.add(((ax + bx) / k, (ay + by) / k));
  }
  final deepest = steps.fold(0.0, (m, s) => math.max(m, s.$1));
  final ring = [
    for (final (i, p) in path.indexed)
      CadPolylineVertex(
        p.x + inwards[i].$1 * deepest,
        p.y + inwards[i].$2 * deepest,
      ),
  ];
  for (var i = 0; i < n; i++) {
    final p = path[i], q = path[(i + 1) % n];
    final a = ring[i], c = ring[(i + 1) % n];
    if ((c.x - a.x) * (q.x - p.x) + (c.y - a.y) * (q.y - p.y) <= 1e-12) {
      throw SheetMetalException(
        'There is no room for the walls: make the outline or its corner '
        'radius larger, or the height or the bend radius smaller',
      );
    }
  }
  // Walls from opposite sides of a narrow part would pass each other: then
  // the ring comes nearer to some side than the walls need.
  final walls = louvre ? n - 1 : n;
  for (var i = 0; i < walls; i++) {
    final p = path[i], q = path[(i + 1) % n];
    for (var j = 0; j < walls; j++) {
      final u = ring[j], v = ring[(j + 1) % n];
      if (math.min(
            math.min(_distance(u, p, q), _distance(v, p, q)),
            math.min(_distance(p, u, v), _distance(q, u, v)),
          ) <
          deepest - 1e-6) {
        throw SheetMetalException('The walls run into each other');
      }
    }
  }

  /// Point [i] of the path at [step], [through] the sheet: 0 is the face
  /// that is hollow, 1 the one that bulges.
  CadVec3 at(int i, int step, double through) {
    final (s, z, a) = steps[step];
    final p = path[i % n];
    final (dx, dy) = inwards[i % n];
    final along = s - t * through * math.sin(a);
    final out = z + t * through * math.cos(a);
    return f.at(p.x + dx * along, p.y + dy * along, form.down ? t - out : out);
  }

  void quad(CadVec3 p, CadVec3 q, CadVec3 r, CadVec3 s) =>
      form.down ? b.quad(s, r, q, p) : b.quad(p, q, r, s);
  void triangle(CadVec3 p, CadVec3 q, CadVec3 r) =>
      form.down ? b.triangle(r, q, p) : b.triangle(p, q, r);

  final last = steps.length - 1;
  b.nextFace();
  for (var k = 0; k < last; k++) {
    for (var i = 0; i < walls; i++) {
      quad(at(i, k, 1), at(i + 1, k, 1), at(i + 1, k + 1, 1), at(i, k + 1, 1));
    }
  }
  b.nextFace();
  for (var k = 0; k < last; k++) {
    for (var i = 0; i < walls; i++) {
      quad(at(i, k, 0), at(i, k + 1, 0), at(i + 1, k + 1, 0), at(i + 1, k, 0));
    }
  }
  if (open) {
    b.nextFace();
    for (var i = 0; i < n; i++) {
      quad(
        at(i, last, 1),
        at(i + 1, last, 1),
        at(i + 1, last, 0),
        at(i, last, 0),
      );
    }
    return;
  }
  final tris = triangulate(ring);
  for (final through in [1.0, 0.0]) {
    b.nextFace();
    for (var i = 0; i < tris.length; i += 3) {
      final (p, q, r) = (
        at(tris[i], last, through),
        at(tris[i + 1], last, through),
        at(tris[i + 2], last, through),
      );
      through == 1 ? triangle(p, q, r) : triangle(r, q, p);
    }
  }
  if (louvre) {
    // The opening: the cut face of the sheet left behind, and that of the
    // part pressed out.
    b.nextFace();
    quad(at(n - 1, 0, 1), at(0, 0, 1), at(0, 0, 0), at(n - 1, 0, 0));
    b.nextFace();
    for (var k = 0; k < last; k++) {
      quad(at(0, k, 0), at(0, k, 1), at(0, k + 1, 1), at(0, k + 1, 0));
      quad(
        at(n - 1, k, 1),
        at(n - 1, k, 0),
        at(n - 1, k + 1, 0),
        at(n - 1, k + 1, 1),
      );
    }
    quad(
      at(n - 1, last, 0),
      at(0, last, 0),
      at(0, last, 1),
      at(n - 1, last, 1),
    );
  }
}

void _meshBead(
  MeshBuilder b,
  SheetBead bead,
  Frame3 f,
  FormSection section,
  double tolerance,
) {
  final t = section.thickness, h = bead.width / 2;
  final steps = section.steps(tolerance), last = steps.length - 1;
  final round = bead._round(tolerance), n = round.length;
  final flat = section.run < h - 1e-9;

  /// As in [meshForm].
  CadVec3 at(int i, int step, double through) {
    final (s, z, a) = steps[step];
    final p = round[i % n];
    // Without a flat bottom, both sides end on the very same line.
    final to = step == last && !flat ? 0.0 : h - s + t * through * math.sin(a);
    final out = z + t * through * math.cos(a);
    return f.at(p.x + p.dx * to, p.y + p.dy * to, bead.down ? t - out : out);
  }

  for (final through in [1.0, 0.0]) {
    final flip = (through == 0) != bead.down;
    b.nextFace();
    for (var k = 0; k < last; k++) {
      for (var i = 0; i < n; i++) {
        final p = at(i, k, through), q = at(i + 1, k, through);
        final r = at(i + 1, k + 1, through), s = at(i, k + 1, through);
        flip ? b.quad(s, r, q, p) : b.quad(p, q, r, s);
      }
    }
    if (!flat) continue;
    final tris = triangulate([
      for (final p in round)
        CadPolylineVertex(
          p.x + p.dx * (h - section.run),
          p.y + p.dy * (h - section.run),
        ),
    ]);
    b.nextFace();
    for (var i = 0; i < tris.length; i += 3) {
      final [p, q, r] = [
        for (var j = 0; j < 3; j++) at(tris[i + j], last, through),
      ];
      flip ? b.triangle(r, q, p) : b.triangle(p, q, r);
    }
  }
}

/// From [p] to the segment from [a] to [b].
double _distance(
  CadPolylineVertex p,
  CadPolylineVertex a,
  CadPolylineVertex b,
) {
  final dx = b.x - a.x, dy = b.y - a.y;
  final t = (((p.x - a.x) * dx + (p.y - a.y) * dy) / (dx * dx + dy * dy)).clamp(
    0.0,
    1.0,
  );
  final x = a.x + dx * t - p.x, y = a.y + dy * t - p.y;
  return math.sqrt(x * x + y * y);
}
