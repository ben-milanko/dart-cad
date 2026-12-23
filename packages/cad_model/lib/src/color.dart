/// An entity or layer colour as stored in the drawing.
///
/// DWG and DGN both use an indexed palette plus optional true colour. The
/// logical colours [byLayer] and [byBlock] are resolved during display-list
/// building, not here.
sealed class CadColor {
  const CadColor();

  static const byLayer = CadByLayer._();
  static const byBlock = CadByBlock._();

  /// The colour of the paper, whatever that is: what has it hides what lies
  /// under it.
  static const background = CadBackgroundColor._();

  /// The colour's RGB as 0xRRGGBB, or null for a logical colour.
  int? get rgb;
}

class CadByLayer extends CadColor {
  const CadByLayer._();
  @override
  int? get rgb => null;
  @override
  String toString() => 'ByLayer';
}

class CadByBlock extends CadColor {
  const CadByBlock._();
  @override
  int? get rgb => null;
  @override
  String toString() => 'ByBlock';
}

/// An AutoCAD Color Index entry (1-255).
class CadIndexColor extends CadColor {
  const CadIndexColor(this.index);

  final int index;

  @override
  int get rgb => aciToRgb(index);

  @override
  bool operator ==(Object other) =>
      other is CadIndexColor && other.index == index;
  @override
  int get hashCode => index;
  @override
  String toString() => 'ACI($index)';
}

/// A 24-bit true colour.
class CadTrueColor extends CadColor {
  const CadTrueColor(this.rgb);

  @override
  final int rgb;

  @override
  bool operator ==(Object other) =>
      other is CadTrueColor &&
      other.rgb == rgb &&
      other is CadBackgroundColor == this is CadBackgroundColor;
  @override
  int get hashCode => rgb;
  @override
  String toString() => 'RGB(0x${rgb.toRadixString(16).padLeft(6, '0')})';
}

/// See [CadColor.background]. White for all that knows only real colours.
class CadBackgroundColor extends CadTrueColor {
  const CadBackgroundColor._() : super(0xFFFFFF);

  @override
  String toString() => 'Background';
}

/// Maps an AutoCAD Color Index to 0xRRGGBB.
///
/// Index 7 is white here; viewers on a light background swap it to black.
int aciToRgb(int index) => _aci[index.clamp(0, 255)];

final List<int> _aci = _buildAci();

List<int> _buildAci() {
  final t = List<int>.filled(256, 0);
  const base = [
    0x000000, 0xFF0000, 0xFFFF00, 0x00FF00, 0x00FFFF, //
    0x0000FF, 0xFF00FF, 0xFFFFFF, 0x808080, 0xC0C0C0,
  ];
  for (var i = 0; i < base.length; i++) {
    t[i] = base[i];
  }
  // 10-249: 24 hues in 15 degree steps, each with five brightness levels
  // at full and half saturation.
  const values = [1.0, 0.8, 0.6, 0.5, 0.3];
  for (var i = 10; i < 250; i++) {
    final hue = ((i ~/ 10) - 1) * 15.0;
    final row = i % 10;
    t[i] = _hsv(hue, row.isEven ? 1.0 : 0.5, values[row ~/ 2]);
  }
  const greys = [0x33, 0x5B, 0x84, 0xAD, 0xD6, 0xFF];
  for (var i = 0; i < greys.length; i++) {
    final g = greys[i];
    t[250 + i] = (g << 16) | (g << 8) | g;
  }
  return t;
}

int _hsv(double h, double s, double v) {
  final c = v * s;
  final hp = h / 60;
  final x = c * (1 - ((hp % 2) - 1).abs());
  double r = 0, g = 0, b = 0;
  if (hp < 1) {
    r = c;
    g = x;
  } else if (hp < 2) {
    r = x;
    g = c;
  } else if (hp < 3) {
    g = c;
    b = x;
  } else if (hp < 4) {
    g = x;
    b = c;
  } else if (hp < 5) {
    r = x;
    b = c;
  } else {
    r = c;
    b = x;
  }
  final m = v - c;
  int ch(double f) => ((f + m) * 255).floor().clamp(0, 255);
  return (ch(r) << 16) | (ch(g) << 8) | ch(b);
}
