part of 'cad_commands.dart';

/// Cuts the 3D view open with a plane, to look inside: along a face, through
/// the middle of a hole, or level with two of the axes. It is a way of looking
/// and changes nothing in the drawing.
class CutViewCommand extends CadCommand {
  CutViewCommand(super.c, {CadLens? lens}) : _given = lens;

  /// The view to cut while it has no picture yet.
  final CadLens? _given;
  CadLens? get _lens => c.lens ?? _given;

  /// The view as it was, to go back to.
  CadSceneCut? _before;

  /// Where distances count from, and the direction they go.
  (CadVec3 from, CadVec3 way)? _held;

  @override
  String get name => '3DCLIP';

  @override
  String get prompt => _held == null ? s.promptCutFace : s.promptCutAt;

  @override
  void started() {
    _before = _lens?.cut;
    if (_lens?.modelBox == null) {
      c.note(s.noteCutNothing);
      finish();
    }
  }

  @override
  List<String> get keywords => _held != null
      ? const ['Flip']
      : [
          ...const ['XY', 'YZ', 'ZX', 'View'],
          if (_before != null) ...const ['Move', 'Flip', 'Off'],
        ];

  @override
  bool get picksSurface => _held == null && _lens != null;

  /// What the cut itself brings up under the pointer is no place to snap to.
  @override
  bool get snaps => false;

  @override
  bool get inSpace => _held != null;

  @override
  CadVec3? get baseInSpace => _held?.$1;

  @override
  Offset? get base => switch (_held) {
    (final from, _) => Offset(from.x, from.y),
    null => null,
  };

  @override
  CadHold? get hold => switch (_held) {
    (final from, final way) => CadLineHold(from, way),
    null => null,
  };

  void _hold(CadVec3 from, CadVec3 way, CadVec3 normal, [CadVec3? at]) {
    _held = (from, way);
    _lens!.cut = CadSceneCut(at ?? from, normal);
  }

  /// [axis] or the other way, whichever looks at the viewer more, so that
  /// what is in front is taken away.
  CadVec3 _towardsViewer(CadVec3 axis) =>
      axis.dot(_lens!.towardsViewer) < 0 ? axis * -1 : axis;

  @override
  void surface(CadSceneHit hit) {
    final lens = _lens!;
    if (lens.faceOf(hit) case CadSceneCylinder(:final center, :final axis)) {
      return alongFace(center, axis: axis);
    }
    alongFace(hit.point, normal: hit.normal);
  }

  /// Starts a cut on a face, or lengthwise through a cylinder's axis.
  void alongFace(CadVec3 point, {CadVec3? normal, CadVec3? axis}) {
    final lens = _lens!;
    if (axis != null) {
      // Lengthwise through the middle, seen as squarely as can be.
      var normal = lens.towardsViewer;
      normal = normal - axis * normal.dot(axis);
      if (normal.length < 0.05) {
        normal = axis.cross(axis.x.abs() < 0.9 ? _xAxis : CadVec3.unitZ);
      }
      normal = normal.normalized();
      return _hold(point, normal, normal);
    }
    // Lines face no way of their own.
    final way = normal ?? lens.towardsViewer;
    _hold(point, way, way);
  }

  static const _xAxis = CadVec3(1, 0);

  @override
  void point(Offset p) {
    final lens = _lens;
    if (lens == null) return;
    final at = CadVec3(p.dx, p.dy, c.height);
    if (_held case (final from, final way)?) {
      _put((at - from).dot(way));
      finish();
    } else {
      _hold(at, lens.towardsViewer, lens.towardsViewer);
    }
  }

  void _put(double by) {
    final (from, way) = _held!;
    final now = _lens?.cut;
    // It may have been flipped or turned off meanwhile.
    if (now != null) _lens!.cut = CadSceneCut(from + way * by, now.normal);
  }

  @override
  bool value(double v) {
    if (_held == null) return false;
    _put(v);
    finish();
    return true;
  }

  @override
  bool keyword(String k) {
    final lens = _lens;
    if (lens == null || !keywords.any((name) => keyFor(name) == k)) {
      return false;
    }
    final middle = lens.modelBox!.center, now = lens.cut;
    switch (k) {
      case 'F':
        lens.cut = now?.flipped;
        if (_held == null) finish();
      case 'O':
        lens.cut = null;
        finish();
      case 'M':
        _hold(_before!.at, _before!.normal, _before!.normal);
      case 'V':
        _hold(middle, lens.towardsViewer, lens.towardsViewer);
      case _:
        final way = switch (k) {
          'XY' => CadVec3.unitZ,
          'YZ' => _xAxis,
          _ => const CadVec3(0, 1),
        };
        // What is typed is a coordinate then.
        _hold(middle - way * middle.dot(way), way, _towardsViewer(way), middle);
    }
    return true;
  }

  @override
  void cancelled() => _lens?.cut = _before;

  @override
  String? readout(Offset cursor) => switch ((_held, _lens?.cut)) {
    ((final from, final way)?, final cut?) => c.formatLength(
      (cut.at - from).dot(way),
    ),
    _ => null,
  };

  /// Takes the cut to the pointer, and draws the edge of the plane round what
  /// there is.
  @override
  void moved(CadPointer p) {
    if (_held case (final from, final way)? when p.screen != null) {
      _put((p.inSpace - from).dot(way));
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final cut = _lens?.cut, box = _lens?.modelBox;
    if (_held == null || cut == null || box == null) return const [];
    return [
      for (final (a, b) in cutOutline(cut, box))
        CadLine(c.newProps, start: a, end: b),
    ];
  }
}

/// A rectangle in the plane of [cut] that what is in [box] fits in, as its
/// sides.
List<(CadVec3, CadVec3)> cutOutline(CadSceneCut cut, CadBox box) {
  final n = cut.normal;
  final u = n.cross(n.z.abs() < 0.9 ? CadVec3.unitZ : const CadVec3(1, 0));
  final x = u.normalized(), y = n.cross(x);
  final half = box.size * 0.5, middle = box.center;
  double reach(CadVec3 d) =>
      1.05 * (d.x.abs() * half.x + d.y.abs() * half.y + d.z.abs() * half.z);
  final at = middle + n * (cut.at - middle).dot(n);
  final a = x * reach(x), b = y * reach(y);
  final corners = [at - a - b, at + a - b, at + a + b, at - a + b];
  return [for (var i = 0; i < 4; i++) (corners[i], corners[(i + 1) % 4])];
}
