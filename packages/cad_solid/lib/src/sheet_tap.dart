part of 'sheet_metal.dart';

/// The size of a thread, in the units of the part.
typedef ThreadCut = ({double diameter, double pitch});

/// A thread in a round hole of a sheet metal part. The hole itself is as
/// large as it is drilled or cut before that.
class SheetTap {
  const SheetTap(
    this.thread, {
    required this.x,
    required this.y,
    this.path = const [],
  });

  final ThreadCut thread;

  /// The middle of the hole, in the coordinates of its piece.
  final double x, y;

  /// The piece it is in.
  final List<int> path;

  Map<String, Object?> toJson() => {
    'thread': [thread.diameter, thread.pitch],
    'at': [x, y],
    if (path.isNotEmpty) 'path': path,
  };

  factory SheetTap.fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    final at = m['at'] as List;
    return SheetTap(
      threadFromJson(m['thread'])!,
      x: _number(at[0]),
      y: _number(at[1]),
      path: [for (final i in m['path'] as List? ?? const []) i as int],
    );
  }
}

/// Reads the two numbers of a thread, if there are any.
ThreadCut? threadFromJson(Object? json) => switch (json) {
  [final num diameter, final num pitch] => (
    diameter: diameter.toDouble(),
    pitch: pitch.toDouble(),
  ),
  null => null,
  _ => throw const FormatException('The thread is damaged'),
};

extension on SheetMetalPart {
  /// The [SheetMetalPart.taps] whose holes no cut took away, and where they
  /// are on the flat pattern.
  List<(SheetTap, FlatThread)> _tapped() {
    final out = <(SheetTap, FlatThread)>[];
    _unfold(
      _solved,
      _Flat.identity,
      const [],
      [],
      [],
      [],
      [],
      thickness,
      each: (piece, at, path) {
        final loop = flattenLoop(piece.region.loop);
        for (final t in taps) {
          if (t.path.join('.') != path.join('.')) continue;
          final p = piece.region.place(CadPolylineVertex(t.x, t.y));
          if (!loopContains(loop, p.x, p.y)) continue;
          final q = at.vertex(p);
          out.add((
            t,
            FlatThread(
              center: CadVec3(q.x, q.y),
              diameter: t.thread.diameter,
              pitch: t.thread.pitch,
            ),
          ));
        }
      },
    );
    final left = _cut?.holes;
    if (left == null) return out;
    return [
      for (final (tap, flat) in out)
        if (left.any(
          (h) =>
              h.length == 2 &&
              (CadVec3(h[0].x + h[1].x, h[0].y + h[1].y) * 0.5 - flat.center)
                      .length <
                  1e-6 * tap.thread.diameter,
        ))
          (tap, flat),
    ];
  }

  /// The threads in its holes when it is folded.
  List<PartThread> get _tapThreads => [
    for (final (t, _) in _taps)
      if (this.frameAt(t.path, near: CadPolylineVertex(t.x, t.y)) case final f)
        PartThread.on(
          ThreadSeat.hole(
            Frame3(f.at(t.x, t.y), f.x, f.y, f.z),
            radius: (t.thread.diameter - t.thread.pitch) / 2,
            length: thickness,
          ),
          diameter: t.thread.diameter,
          pitch: t.thread.pitch,
        ),
  ];
}
