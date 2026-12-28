import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'entity_ops.dart';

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
  final text = note.trim().isEmpty
      ? null
      : CadMText(
          props,
          text: note,
          position: p.last + side * (style.gap * style.scale),
          height: style.textHeight * style.scale,
          attachment: side.x < 0 ? 6 : 4,
          style: style.textStyle,
        );
  return (
    leader: CadLeader(
      props,
      vertices: p,
      splined: splined,
      style: style.name,
      arrowSize: arrow,
      arrowBlock: style.string(CadDimVar.leaderBlock),
      note: text,
    ),
    note: text,
  );
}

/// The slope of a segment that still counts as level: 15 degrees.
const _level = 0.2679;

/// Where [note] is put, which its leader's end keeps its distance to.
CadVec3? _anchor(CadEntity? note) => switch (note) {
  CadMText(:final position) || CadTolerance(:final position) => position,
  CadInsert(:final normal, :final position) => ocsToWcs(normal, position),
  _ => null,
};

/// What an edit does to the leaders of [list] and their notes, by the entity
/// that each result takes the place of. [replace] and [remove] are the
/// edit's; [moved] is the transform it applies, if it is one.
///
/// A leader stays with its note: its arrow keeps pointing at the same place
/// and its end follows. A note stays at the end of its leader. Several leaders
/// can share one note.
Map<CadEntity, CadEntity> followNotes(
  List<CadEntity> list, {
  required Map<CadEntity, CadEntity> replace,
  required Set<CadEntity> remove,
  CadMatrix? moved,
}) {
  final out = Map<CadEntity, CadEntity>.identity();
  final leaders = [
    for (final e in list)
      if (e is CadLeader && e.note != null && !remove.contains(e)) e,
  ];
  // Moved without its note it has none, and no line under it; it gets both
  // back here.
  CadEntity? after(CadLeader was) =>
      moved != null &&
          replace.containsKey(was) &&
          !replace.containsKey(was.note)
      ? transformEntity(was, moved)
      : replace[was];
  for (final was in leaders) {
    final note = was.note!, l = after(was);
    if (l is! CadLeader ||
        replace.containsKey(note) ||
        remove.contains(note) ||
        out.containsKey(note)) {
      continue;
    }
    final by = l.end - was.end;
    if (by.length > 0) {
      out[note] = transformEntity(
        note,
        CadMatrix.translation(by.x, by.y, by.z),
      );
    }
  }
  for (final was in leaders) {
    final note = was.note!, l = after(was) ?? was;
    if (l is! CadLeader) continue;
    if (remove.contains(note)) {
      out[was] = l.withNote(null);
      continue;
    }
    final next = out[note] ?? replace[note] ?? note;
    if (identical(next, note) && identical(l.note, note)) continue;
    final from = _anchor(note), to = _anchor(next);
    if (from == null || to == null) {
      out[was] = l.withNote(null); // exploded into something else
    } else if (moved != null &&
        replace.containsKey(was) &&
        replace.containsKey(note)) {
      out[was] = l.withNote(next);
    } else {
      final reached = _reach(l, (to - from) - (l.end - was.end));
      final turned =
          identical(l, was) &&
              next is CadMText &&
              leaders.where((e) => identical(e.note, note)).length == 1
          ? _turned(was, reached, next)
          : null;
      if (turned case (final leader, final text)) {
        out[note] = text;
        out[was] = leader.withNote(text);
      } else {
        out[was] = reached.withNote(next);
      }
    }
  }
  return out;
}

/// The first of the vertices of [l] that go with its note: the end, or the
/// start of a level landing before it.
int _landing(CadLeader l) {
  final v = l.vertices;
  final end = v.length - (l.underlined ? 2 : 1);
  if (end < 2 || l.splined) return end;
  final last = (v[end] - v[end - 1]).normalized();
  return last.dot(l.horizontal.normalized()).abs() > 1 - 1e-6 ? end - 1 : end;
}

/// [l] with its end moved by [by]. A landing before the note, and a line
/// under it, move along.
CadLeader _reach(CadLeader l, CadVec3 by) {
  if (by.length == 0) return l;
  final first = _landing(l);
  return l.copyWith(
    vertices: [
      for (final (i, p) in l.vertices.indexed) i < first || i == 0 ? p : p + by,
    ],
  );
}

/// [l] and its text [note] with the text running the other way, when the end
/// of the leader has moved from one side of where it comes from, in [was], to
/// the other. The line would cross the text otherwise.
(CadLeader, CadMText)? _turned(CadLeader was, CadLeader l, CadMText note) {
  final first = _landing(l);
  if (first < 1 || first != _landing(was)) return null;
  final h = l.horizontal.normalized();
  double side(CadLeader e) => (e.end - e.vertices[first - 1]).dot(h);
  final column = (note.attachment - 1) % 3;
  final away =
      column == 0 && note.xAxis.dot(h) > 0 ||
          column == 2 && note.xAxis.dot(h) < 0
      ? 1
      : -1;
  if (column == 1 || side(was) * away <= 0 || side(l) * away >= 0) return null;
  final end = l.end + h * (2 * (note.position - l.end).dot(h));
  return (
    l.copyWith(
      vertices: [
        for (final (i, p) in l.vertices.indexed)
          i < first ? p : end - (p - l.end),
      ],
    ),
    CadMText(
      note.props,
      text: note.text,
      position: note.position,
      height: note.height,
      xAxis: note.xAxis,
      width: note.width,
      attachment: note.attachment + (column == 0 ? 2 : -2),
      style: note.style,
      normal: note.normal,
    ),
  );
}
