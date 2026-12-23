import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'boolean.dart';
import 'frame.dart';
import 'profile.dart';
import 'sheet_metal.dart';
import 'solid.dart';
import 'solid_build.dart';

/// A rib pressed into a bend from the outside, straight from one piece to the
/// other, that keeps the bend from opening. The sheet keeps its thickness.
class SheetStiffener {
  const SheetStiffener({
    required this.position,
    required this.width,
    required this.length,
  });

  /// Its middle, along the bend: X on the piece beyond it.
  final double position;

  /// Across the rib, whose top is half round.
  final double width;

  /// How far it reaches along both pieces, on the inside, from where they
  /// would meet if the bend were sharp.
  final double length;

  /// The [length] has to be more than this in a bend of [angle] and inside
  /// [radius].
  static double leastLength({
    required double angle,
    required double radius,
    required double thickness,
  }) => radius * math.tan(angle / 2) + thickness;

  SheetStiffener copyWith({double? position, double? width, double? length}) =>
      SheetStiffener(
        position: position ?? this.position,
        width: width ?? this.width,
        length: length ?? this.length,
      );

  Map<String, Object?> toJson() => {
    'position': position,
    'width': width,
    'length': length,
  };

  /// Reads what [toJson] wrote. Throws a [TypeError] for anything else.
  static SheetStiffener fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    double number(String key) => (m[key] as num).toDouble();
    return SheetStiffener(
      position: number('position'),
      width: number('width'),
      length: number('length'),
    );
  }
}

/// A [SheetStiffener] in a bend of [angle] and inside [radius], in a sheet
/// [thickness] thick.
///
/// Its section is drawn across the bend: U along the piece the bend starts
/// from and outwards, V away from the sheet on the inside of the bend. The
/// bend starts at 0, 0 there.
class BendRib {
  /// Throws a [SheetMetalException] when the rib can't be made.
  BendRib(
    this.stiffener, {
    required this.angle,
    required this.radius,
    required this.thickness,
  }) {
    if (!(stiffener.width / 2 > thickness + 1e-6)) {
      throw SheetMetalException(
        'A stiffener is wider than twice the thickness of the sheet',
      );
    }
    if (angle < math.pi / 18 - 1e-9 || angle > math.pi * 17 / 18 + 1e-9) {
      throw SheetMetalException(
        'A stiffener needs a bend of 10 to 170 degrees',
      );
    }
    final least = SheetStiffener.leastLength(
      angle: angle,
      radius: radius,
      thickness: thickness,
    );
    if (!(stiffener.length > least) || !stiffener.length.isFinite) {
      throw SheetMetalException(
        'The stiffener has to reach past the bend: more than '
        '${least.toStringAsFixed(2)} along each side',
      );
    }
  }

  final SheetStiffener stiffener;
  final double angle, radius, thickness;

  double get _ridge => stiffener.width / 2;

  /// From the start of the bend to where the inside faces would meet.
  double get _corner => radius * math.tan(angle / 2);

  /// How far the sheet must be flat and whole beyond the bend, on both
  /// sides.
  double get reach =>
      stiffener.length - _corner + thickness / math.tan(angle / 2) + thickness;

  /// How far its top is from where the inside faces would meet.
  double get height => stiffener.length * math.sin(angle / 2);

  /// How far from the bend its edge on the inside faces is, half its width
  /// each way: (across, along) from its middle, in straight steps.
  List<(double, double)> edge(double tolerance) {
    final n = math.max(4, arcSteps(_ridge, math.pi, tolerance));
    return [
      for (var i = 0; i <= n; i++)
        if (math.pi * i / n case final a)
          (
            -_ridge * math.cos(a),
            math.max(
              0,
              stiffener.length -
                  _corner -
                  _ridge * (1 - math.sin(a)) / math.sin(angle / 2),
            ),
          ),
    ];
  }

  /// Presses it into [sheet], where [from] is the frame that the bend starts
  /// in: X along it and Y outwards.
  Solid press(Solid sheet, {required Frame3 from, required bool down}) {
    final t = thickness, r = _ridge;
    final up = down ? from.z * -1 : from.z;
    final inside = from.at(stiffener.position, 0, down ? 0 : t);
    // Along the rib, and square to it away from the bend.
    final along = from.y * math.cos(angle / 2) + up * math.sin(angle / 2);
    final out = up * math.cos(angle / 2) - from.y * math.sin(angle / 2);
    final foot = inside + from.y * (_corner - stiffener.length);
    final crest = 2 * stiffener.length * math.cos(angle / 2);

    /// The rib's own shape, [less] inside it, as far as [skin] outside the
    /// inner face of the sheet.
    Solid shape(double less, double skin) {
      final over = (skin + r) / math.sin(angle / 2) + t;
      final w = r - less, deep = height + r + 4 * (radius + t);
      // Upwards from below the bend.
      final bar = extrude(
        [
          CadPolylineVertex(-w, -deep),
          CadPolylineVertex(w, -deep),
          CadPolylineVertex(w, -less - w, bulge: 1),
          CadPolylineVertex(-w, -less - w),
        ],
        crest + 2 * over,
        frame: _facing(foot - along * over, out.cross(along), out),
      );
      final far = stiffener.length + 2 * over;
      final s = math.sin(angle), c = math.cos(angle), round = radius + skin;
      final (u, v) = (round * s, radius - round * c);
      final side = extrude(
        [
          CadPolylineVertex(-far, -skin),
          CadPolylineVertex(0, -skin, bulge: math.tan(angle / 4)),
          CadPolylineVertex(u, v),
          CadPolylineVertex(u + far * c, v + far * s),
        ],
        4 * r,
        frame: () {
          final f = _facing(inside, from.y, up);
          return Frame3(f.at(0, 0, -2 * r), f.x, f.y, f.z);
        }(),
      );
      return intersectSolids(bar, side);
    }

    return subtractSolids(
      uniteSolids(sheet, shape(0, t / 2)),
      shape(t, 1.25 * t),
    );
  }

  static Frame3 _facing(CadVec3 origin, CadVec3 x, CadVec3 y) =>
      Frame3(origin, x, y, x.cross(y));
}
