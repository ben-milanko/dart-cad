import 'package:cad_model/cad_model.dart';

/// A leader from an arrowhead at the first of [points] to the last, and its
/// [note] beside the end, when that isn't empty. Null when the points don't
/// make a line.
///
/// Sizes are those of [style]. Unless the last segment is about level, a short level one leads to the note.
({CadLeader leader, CadMText? note})? newLeader(
  CadEntityProps props, {
  required List<CadVec3> points,
  required CadDimStyle style,
  String note = '',
  bool splined = false,
}) {
  final p = [
    for (final (i, v) in points.indexed)
      if (i == 0 || v != points[i - 1]) v,
  ];
  if (p.length < 2) return null;
  final last = p.last - p[p.length - 2];
  final side = CadVec3(last.x < 0 ? -1 : 1, 0);
  final arrow = style.arrowSize * style.scale;
  // A curve goes straight to its note: a landing would bend it.
  if (!splined && last.y.abs() > last.x.abs() * _level) {
    p.add(p.last + side * arrow);
  }
  return (
    leader: CadLeader(
      props,
      vertices: p,
      splined: splined,
      style: style.name,
      arrowSize: arrow,
      arrowBlock: style.string(CadDimVar.leaderBlock),
    ),
    note: note.trim().isEmpty
        ? null
        : CadMText(
            props,
            text: note,
            position: p.last + side * (style.gap * style.scale),
            height: style.textHeight * style.scale,
            attachment: side.x < 0 ? 6 : 4,
            style: style.textStyle,
          ),
  );
}

/// The slope of a segment that still counts as level: 15 degrees.
const _level = 0.2679;
