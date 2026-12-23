import 'entities.dart';
import 'geometry.dart';

/// What a [CadFeature] does to the solid.
enum CadFeatureKind {
  /// The sheet that a sheet metal part starts from.
  sheet,
  bend,

  /// Material taken away: a cut-out or holes.
  cutout,

  /// How the walls at the corners of a sheet meet.
  corner,
  fillet,
  chamfer,

  /// Copies of earlier features.
  pattern,

  /// Shows the sheet unfolded.
  flatten,
  other,
}

/// A size of a [CadFeature], as it was typed in.
class CadFeatureSize {
  const CadFeatureSize(this.name, this.value, {this.expression = ''});

  /// What the program calls it, or empty when it doesn't say.
  final String name;

  /// Lengths in drawing units, angles in degrees.
  final double value;

  /// The formula that gives [value], or its digits.
  final String expression;

  @override
  String toString() => '$name=$value';
}

/// A step in the history of a solid that another program made, as far as its
/// file tells: a bend, a cut-out and so on. Read only; the solid isn't made
/// again from it.
class CadFeature {
  const CadFeature({
    required this.name,
    required this.kind,
    this.sizes = const [],
    this.edges = const [],
  });

  /// What the user sees it called, such as "Cutout (3)".
  final String name;
  final CadFeatureKind kind;
  final List<CadFeatureSize> sizes;

  /// The edges it gave the solid, where they are in the block.
  final List<CadEntity> edges;

  /// The value of the size called [name].
  double? size(String name) =>
      sizes.where((s) => s.name == name).firstOrNull?.value;

  @override
  String toString() => '$name $sizes';
}

/// How a 2D view of solids that another program drew looks at them, as far as
/// its file tells.
class CadSolidView {
  const CadSolidView({
    required this.origin,
    required this.x,
    required this.y,
    required this.solids,
    this.isSection = false,
    this.isWhole = true,
  });

  /// The point of the model that is at the base point of the block, and the
  /// directions there of the X and Y of the block. For a section it is on the
  /// plane that cuts.
  final CadVec3 origin, x, y;

  /// The names of the blocks of the solids it is of.
  final List<String> solids;

  /// Whether it shows what is behind a plane that cuts the solids.
  final bool isSection;

  /// False when it names more solids than [solids], which the drawing hides or
  /// doesn't have.
  final bool isWhole;
}
