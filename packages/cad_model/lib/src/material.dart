import 'dart:math' as math;

/// How a surface throws light back.
enum CadFinish {
  /// The slight shine of what nothing is known about.
  plain(shine: 110 / 255, from: 0.72),

  /// Rubber, wood, bare castings.
  matte(shine: 0.04, from: 0.6),

  /// Paint and plastic: a small white shine.
  glossy(shine: 0.7, from: 0.88),

  /// Metal as rolled or brushed: a wide shine in its own colour.
  brushed(shine: 0.5, from: 0.5, depth: 0.3, tint: 0.4),

  /// Metal like a mirror: dark away from the light, and a small bright shine.
  polished(shine: 1, from: 0.78, depth: 0.7, tint: 0.4);

  const CadFinish({
    required this.shine,
    required this.from,
    this.depth = 0,
    this.tint = 0,
  });

  /// How bright the shine is, and at which light it starts. It grows with
  /// the square from there.
  final double shine, from;

  /// How much darker it is where little light falls.
  final double depth;

  /// How much of its own colour the shine has. That of anything but metal is
  /// white.
  final double tint;

  /// What [own], a part of a colour up to 1, shows as where [light] of up to
  /// 1 falls on it. The shader face.frag does the same.
  double lit(double own, double light) {
    final near = light < from ? 0.0 : (light - from) / (1 - from);
    return own * math.max(0, light - depth * (1 - light)) +
        shine * near * near * (1 - tint + tint * own);
  }

  /// The one called [name], if there is one.
  static CadFinish? named(String? name) =>
      values.where((f) => f.name == name).firstOrNull;
}

/// How what something is made of looks, in views that show materials.
class CadMaterial {
  const CadMaterial({this.color, this.finish = CadFinish.plain});

  /// 0xRRGGBB, or null for the colour it is drawn in.
  final int? color;
  final CadFinish finish;

  @override
  bool operator ==(Object other) =>
      other is CadMaterial && other.color == color && other.finish == finish;

  @override
  int get hashCode => Object.hash(color, finish);
}
