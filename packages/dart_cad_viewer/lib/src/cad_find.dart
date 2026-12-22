import 'dart:ui' show Offset;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'cad_painter.dart';

/// Text on screen that matches a search.
class CadTextMatch {
  CadTextMatch(this.run, [this.source]);

  final CadTextRun run;

  /// The object the text belongs to: the block reference for text inside a
  /// block, the viewport for text seen through one.
  final CadEntity? source;

  /// Corners of the text's box, in drawing coordinates.
  late final List<Offset> corners = CadPictureRecorder.textCorners(run);

  CadBounds get bounds {
    final b = CadBounds();
    for (final p in corners) {
      b.add(p.dx, p.dy);
    }
    return b;
  }
}

final _spaces = RegExp(r'\s+');

/// Text as searches compare it: any case, and a line break is a space.
String _folded(String s) => s.replaceAll(_spaces, ' ').toLowerCase();

bool _overlap(CadBounds a, CadBounds b) =>
    a.minX <= b.maxX &&
    b.minX <= a.maxX &&
    a.minY <= b.maxY &&
    b.minY <= a.maxY;

/// The text of [list] that contains [query], in reading order: top to
/// bottom, then left to right. [include] says which layers show; text on
/// the others is left out, as is text outside its layout viewport.
List<CadTextMatch> findText(
  CadDisplayList list,
  String query, {
  bool Function(String layer)? include,
}) {
  final q = _folded(query.trim());
  if (q.isEmpty) return const [];
  final out = <CadTextMatch>[];
  void search(List<CadPrimitive> prims, CadEntity? source, CadBounds? clip) {
    for (final p in prims) {
      if (include != null && !p.isShown(include)) continue;
      switch (p) {
        case CadTextRun() when _folded(p.text).contains(q):
          if (clip != null && !_overlap(clip, p.bounds)) continue;
          out.add(CadTextMatch(p, p.source ?? source));
        case CadClipGroup():
          search(p.children, p.source ?? source, p.bounds);
        default:
      }
    }
  }

  search(list.primitives, null, null);
  return out..sort((a, b) {
    final y = b.run.y.compareTo(a.run.y);
    return y != 0 ? y : a.run.x.compareTo(b.run.x);
  });
}
