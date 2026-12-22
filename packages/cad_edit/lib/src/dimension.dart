import 'package:cad_model/cad_model.dart';

/// A linear dimension measuring from [p1] to [p2] along [direction]
/// (radians; 0 for a horizontal dimension, π/2 vertical), or aligned with
/// the two points when that is null, with the dimension line through [at].
///
/// Sizes follow [textHeight] like AutoCAD's ISO-25 style, whatever the
/// drawing's own [style] says: arrows as long as the text is high,
/// extension lines a fifth of it off their origins and half of it past the
/// line, and up to two decimals. Null when there is nothing to measure.
CadDimension? newLinearDimension(
  CadEntityProps props, {
  required CadVec3 p1,
  required CadVec3 p2,
  required CadVec3 at,
  required double? direction,
  required double textHeight,
  CadDimStyle style = const CadDimStyle('Standard'),
}) => CadDimension(
  props,
  kind: direction == null ? CadDimensionKind.aligned : CadDimensionKind.linear,
  points: [p1, p2, at],
  angle: direction ?? 0,
  style: style.withValues({
    CadDimVar.scale: 1.0,
    CadDimVar.textHeight: textHeight,
    CadDimVar.arrowSize: textHeight,
    CadDimVar.extensionOffset: textHeight * 0.2,
    CadDimVar.extensionPast: textHeight * 0.5,
    CadDimVar.gap: textHeight * 0.25,
    CadDimVar.baselineSpacing: textHeight * 1.5,
    CadDimVar.textAbove: 1,
    CadDimVar.levelInside: 0,
    CadDimVar.levelOutside: 0,
    CadDimVar.lineInside: 1,
    CadDimVar.decimals: 2,
    CadDimVar.zeros: 8,
  }),
).redrawn();
