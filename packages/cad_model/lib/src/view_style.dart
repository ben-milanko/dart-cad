import 'material.dart';

/// How a 3D view or a viewport shows parts, after the visual styles nanoCAD
/// and AutoCAD come with.
enum CadViewStyle {
  /// Every edge, with nothing covering another.
  wireframe,

  /// Just the edges that nothing covers.
  hidden,

  /// Faces lit from over the viewer's shoulder.
  shaded,
  shadedWithEdges,

  /// Shaded with a shine, and parts as what they are made of.
  realistic,

  /// From a cold tone to a warm one rather than from dark to light, which
  /// shows more of the form.
  conceptual,

  /// Shaded in one grey, whatever the colours, with edges.
  shadesOfGray,

  /// See-through faces, with every edge.
  xRay,

  /// [hidden], as if drawn by hand.
  sketchy;

  /// By the number files give the type of a visual style (DXF group 70 of a
  /// VISUALSTYLE). Those not named here are wireframes, or custom ones.
  static CadViewStyle ofVisualStyle(int type) => switch (type) {
    0 || 2 || 7 || 27 => shaded,
    1 || 3 || 26 => shadedWithEdges,
    6 => hidden,
    8 => realistic,
    9 => conceptual,
    23 => shadesOfGray,
    24 => sketchy,
    25 => xRay,
    _ => wireframe,
  };

  /// By the render mode of a view (DXF group 281), which is older and can't
  /// tell them all.
  static CadViewStyle ofRenderMode(int mode) => switch (mode) {
    2 => hidden,
    3 || 4 => shaded,
    5 || 6 => shadedWithEdges,
    _ => wireframe,
  };

  /// The nearest render mode.
  int get renderMode => switch (this) {
    wireframe => 0,
    hidden || sketchy => 2,
    shaded || realistic => 4,
    shadedWithEdges || conceptual || shadesOfGray || xRay => 6,
  };

  /// Whether nothing covers anything.
  bool get isWireframe => this == wireframe;

  /// Whether faces only cover what is behind them, in the colour of the
  /// background.
  bool get isBlank => this == hidden || this == sketchy;

  /// Whether faces are coloured in.
  bool get isLit => !isWireframe && !isBlank;

  /// Whether parts look like what they are made of.
  bool get hasMaterials => this == realistic;

  bool get hasEdges => this != shaded && this != realistic;

  /// How solid faces are, up to 1.
  double get faceOpacity => this == xRay ? 0.4 : 1;

  /// What a face of [color] shows as (both 0xRRGGBB) where [light] of up to
  /// 1 falls on it. A [finish] counts where materials show.
  int lit(int color, double light, {CadFinish finish = CadFinish.plain}) {
    final s = light < 0
        ? 0.0
        : light > 1
        ? 1.0
        : light;
    final r = color >> 16 & 0xFF, g = color >> 8 & 0xFF, b = color & 0xFF;
    switch (this) {
      case shadesOfGray:
        return _rgb(208 * s, 208 * s, 208 * s);
      case conceptual:
        // Gooch shading: a cold colour, a warm one, and some of its own.
        final t = s < 0.25 ? 0.0 : (s - 0.25) / 0.75;
        double mix(int own, double cold, double warm) =>
            (cold + 0.35 * own) * (1 - t) + (warm + 0.6 * own) * t;
        return _rgb(mix(r, 10, 95), mix(g, 25, 85), mix(b, 110, 30));
      case realistic:
        double part(int own) => 255 * finish.lit(own / 255, s);
        return _rgb(part(r), part(g), part(b));
      default:
        return _rgb(r * s, g * s, b * s);
    }
  }

  static int _rgb(double r, double g, double b) {
    int part(double v) => v >= 255 ? 255 : v.round();
    return part(r) << 16 | part(g) << 8 | part(b);
  }
}
