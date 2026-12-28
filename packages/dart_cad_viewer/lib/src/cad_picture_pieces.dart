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
  /// of them. [look] is what every piece depends on: when it differs from the
  /// last time, nothing is used again.
  ///
  /// [zoom] only invalidates pieces whose primitives depend on screen scale
  /// (text, wide bands, or weighted lines when [showLineweights] is true).
  /// [hiddenLayers] only invalidates pieces that contain a layer whose
  /// visibility changed.
  ui.Picture record(
    List<CadPrimitive> primitives, {
    required Object look,
    Object? zoom,
    Set<String>? hiddenLayers,
    bool showLineweights = false,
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
      if (piece != null &&
          piece.holds(primitives, start, end) &&
          (!piece.zoomDependent || piece.zoom == zoom) &&
          piece.sameHidden(hiddenLayers)) {
        old.remove(first);
      } else {
        final some = primitives.sublist(start, end);
        piece = _Piece.build(
          some,
          draw(some),
          zoom: zoom,
          hiddenLayers: hiddenLayers,
          showLineweights: showLineweights,
        );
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
  _Piece(
    this.primitives,
    this.picture, {
    required this.zoomDependent,
    required this.zoom,
    required this.layers,
    required this.hiddenInPiece,
  });

  factory _Piece.build(
    List<CadPrimitive> primitives,
    ui.Picture picture, {
    required Object? zoom,
    required Set<String>? hiddenLayers,
    required bool showLineweights,
  }) {
    var zoomDep = false;
    final layers = hiddenLayers == null ? null : <String>{};
    final upper = hiddenLayers == null ? null : <String, String>{};
    void addLayer(String l) {
      layers!.add(upper![l] ??= l.toUpperCase());
    }

    void scan(List<CadPrimitive> list) {
      for (var i = 0; i < list.length; i++) {
        final p = list[i];
        if (layers != null && p is! CadClipGroup) {
          addLayer(p.layer);
          for (final f in p.frozenBy) {
            addLayer(f);
          }
        }
        switch (p) {
          case CadClipGroup(:final children):
            scan(children);
          case CadTextRun():
            zoomDep = true;
          case CadRaster(:final name):
            if (name != null) zoomDep = true;
          case CadFill(:final isBand):
            if (isBand) zoomDep = true;
          case CadStroke(:final lineweight):
            if (showLineweights && lineweight > 0) zoomDep = true;
          case CadSegments(:final lineweight):
            if (showLineweights && lineweight > 0) zoomDep = true;
        }
      }
    }

    scan(primitives);
    Set<String>? hiddenInPiece;
    if (layers != null && hiddenLayers!.isNotEmpty) {
      for (final l in layers) {
        if (hiddenLayers.contains(l)) (hiddenInPiece ??= {}).add(l);
      }
    }
    return _Piece(
      primitives,
      picture,
      zoomDependent: zoomDep,
      zoom: zoom,
      layers: layers,
      hiddenInPiece: hiddenInPiece,
    );
  }

  final List<CadPrimitive> primitives;
  final ui.Picture picture;
  final bool zoomDependent;
  final Object? zoom;
  final Set<String>? layers;
  final Set<String>? hiddenInPiece;

  bool holds(List<CadPrimitive> list, int start, int end) {
    if (end - start != primitives.length) return false;
    for (var i = 0; i < primitives.length; i++) {
      if (!identical(primitives[i], list[start + i])) return false;
    }
    return true;
  }

  bool sameHidden(Set<String>? hiddenLayers) {
    final own = layers;
    if (own == null) return hiddenLayers == null;
    if (hiddenLayers == null) return false;
    final prev = hiddenInPiece;
    if (hiddenLayers.isEmpty) return prev == null || prev.isEmpty;
    if (prev == null || prev.isEmpty) {
      if (hiddenLayers.length <= own.length) {
        for (final l in hiddenLayers) {
          if (own.contains(l)) return false;
        }
      } else {
        for (final l in own) {
          if (hiddenLayers.contains(l)) return false;
        }
      }
      return true;
    }
    var matched = 0;
    if (hiddenLayers.length <= own.length) {
      for (final l in hiddenLayers) {
        if (!own.contains(l)) continue;
        if (!prev.contains(l)) return false;
        matched++;
      }
    } else {
      for (final l in own) {
        if (!hiddenLayers.contains(l)) continue;
        if (!prev.contains(l)) return false;
        matched++;
      }
    }
    return matched == prev.length;
  }
}
