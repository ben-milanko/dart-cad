import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';

/// Keeps the picture of a display list in pieces of about a thousand
/// primitives, so that after an edit only the pieces with something new in
/// them are recorded again. On a large drawing that is one of fifty.
class CadPicturePieces {
  /// By the first primitive of each.
  Map<CadPrimitive, _Piece> _pieces = Map.identity();
  Object? _look;

  /// How many pieces the last [record] had to record.
  int recorded = 0;

  /// The picture of [primitives], one after the other. [draw] records some
  /// of them. [look] is all else that the picture depends on: when it
  /// differs from the last time, nothing is used again.
  ui.Picture record(
    List<CadPrimitive> primitives, {
    required Object look,
    required ui.Picture Function(List<CadPrimitive> some) draw,
  }) {
    if (look != _look) dispose();
    _look = look;
    recorded = 0;
    final old = _pieces, now = Map<CadPrimitive, _Piece>.identity();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (var start = 0; start < primitives.length;) {
      final end = _endOf(primitives, start);
      final first = primitives[start];
      var piece = old[first];
      if (piece != null && piece.holds(primitives, start, end)) {
        old.remove(first);
      } else {
        final some = primitives.sublist(start, end);
        piece = _Piece(some, draw(some));
        recorded++;
      }
      canvas.drawPicture(piece.picture);
      // A primitive is in a list once. Were it the first of two pieces, the
      // one before would only be recorded again the next time.
      now[first]?.picture.dispose();
      now[first] = piece;
      start = end;
    }
    for (final p in old.values) {
      p.picture.dispose();
    }
    _pieces = now;
    return rec.endRecording();
  }

  static const _least = 256, _most = 4096;

  /// Where the piece from [start] ends. It goes by what the primitives are,
  /// not by their number, so that adding or removing one moves the ends of
  /// the piece it is in and not of all that follow.
  static int _endOf(List<CadPrimitive> list, int start) {
    final last = start + _most < list.length ? start + _most : list.length;
    for (var i = start + _least; i < last; i++) {
      if (identityHashCode(list[i]) & 1023 == 0) return i;
    }
    return last;
  }

  void dispose() {
    for (final p in _pieces.values) {
      p.picture.dispose();
    }
    _pieces = Map.identity();
    _look = null;
  }
}

class _Piece {
  _Piece(this.primitives, this.picture);
  final List<CadPrimitive> primitives;
  final ui.Picture picture;

  bool holds(List<CadPrimitive> list, int start, int end) {
    if (end - start != primitives.length) return false;
    for (var i = 0; i < primitives.length; i++) {
      if (!identical(primitives[i], list[start + i])) return false;
    }
    return true;
  }
}
