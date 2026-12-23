import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mesh.dart';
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

/// [loop] with the sharp corners from number [from] on rounded.
Loop _rounded(Loop loop, double radius, {int from = 0}) {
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
    if (i < from || p.bulge != 0 || v.bulge != 0 || turn.abs() < 1e-6) {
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
  return cleanLoop(out);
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
  final open = form is SheetStamp && form.open;
  final angle = form.angle;
  // In from the rim and out of the sheet: the skin on the side the form
  // goes to, and which way the sheet faces there.
  final steps = <(double, double, double)>[];
  final turns = arcSteps(radius + t, angle, tolerance);
  if (angle > math.pi / 2 + 1e-9) {
    throw SheetMetalException('A wall can\'t lean over: 90 degrees at most');
  }
  // An open one ends with its wall, so it only has the first bend.
  final wall = OffsetBend(
    height: form.depth,
    angle: angle,
    radius: radius,
    thickness: t,
    single: open,
  ).wall;
  // Seen from inside the hollow, the first bend has the larger radius.
  for (var i = 0; i <= turns; i++) {
    final a = angle * i / turns;
    steps.add((
      (radius + t) * math.sin(a),
      (radius + t) * (1 - math.cos(a)),
      a,
    ));
  }
  final (s1, z1, _) = steps.last;
  final s2 = s1 + wall * math.cos(angle), z2 = z1 + wall * math.sin(angle);
  if (open) {
    steps.add((s2, z2, angle));
  } else {
    for (var i = 0; i <= turns; i++) {
      final a = angle * (1 - i / turns);
      steps.add((
        s2 + radius * (math.sin(angle) - math.sin(a)),
        z2 + radius * (math.cos(a) - math.cos(angle)),
        a,
      ));
    }
  }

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
