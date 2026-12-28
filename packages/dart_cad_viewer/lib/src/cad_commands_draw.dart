part of 'cad_commands.dart';

enum _XlineBy { points, horizontal, vertical, angle, bisect, offset }

/// XLINE (endless both ways) and RAY (one way): through two points, or for
/// XLINE level, upright, at an angle, halving an angle, or beside a line.
/// Draws one after the other from the same start.
class XlineCommand extends CadCommand {
  XlineCommand(super.c, {this.ray = false});

  final bool ray;
  var _by = _XlineBy.points;

  /// The start point, or the vertex and first side of an angle to halve.
  final _pts = <Offset>[];

  /// Direction of the lines, for [_XlineBy.angle].
  double? _angle;

  /// The angle is measured from a line, which is being picked or known.
  bool _pickReference = false;
  double _reference = 0;

  /// Distance to offset by; 0 goes through a point instead.
  double? _distance;

  /// A point on the line to go beside, and its direction.
  (Offset, double)? _beside;

  @override
  bool get atHeight => true;

  @override
  String get name => ray ? 'RAY' : 'XLINE';

  @override
  String get prompt => switch (_by) {
    _XlineBy.points => _pts.isEmpty ? s.promptStartPoint : s.promptThroughPoint,
    _XlineBy.horizontal || _XlineBy.vertical => s.promptThroughPoint,
    _XlineBy.angle =>
      _pickReference
          ? s.promptSelectLine
          : _angle == null
          ? s.promptXlineAngle
          : s.promptThroughPoint,
    _XlineBy.bisect => switch (_pts.length) {
      0 => s.promptAngleVertex,
      1 => s.promptAngleStart,
      _ => s.promptAngleEnd,
    },
    _XlineBy.offset =>
      _distance == null
          ? s.promptOffsetOrThrough
          : _beside == null
          ? s.promptSelectLine
          : _distance == 0
          ? s.promptThroughPoint
          : s.promptOffsetSide,
  };

  @override
  List<String> get keywords => switch (_by) {
    _XlineBy.points when !ray && _pts.isEmpty => const [
      'Horizontal',
      'Vertical',
      'Angle',
      'Bisect',
      'Offset',
    ],
    _XlineBy.angle when _angle == null && !_pickReference => const [
      'Reference',
    ],
    _XlineBy.offset when _distance == null => const ['Through'],
    _ => const [],
  };

  @override
  bool get picksObjects =>
      _pickReference ||
      _by == _XlineBy.offset && _distance != null && _beside == null;

  @override
  Offset? get base => switch (_by) {
    _XlineBy.points => _pts.firstOrNull,
    _XlineBy.bisect => _pts.firstOrNull,
    _ => null,
  };

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'H':
        _by = _XlineBy.horizontal;
      case 'V':
        _by = _XlineBy.vertical;
      case 'A':
        _by = _XlineBy.angle;
      case 'B':
        _by = _XlineBy.bisect;
      case 'O':
        _by = _XlineBy.offset;
      case 'R':
        _pickReference = true;
      case 'T':
        _distance = 0;
    }
    return true;
  }

  @override
  bool value(double v) {
    if (_by == _XlineBy.angle && _angle == null && !_pickReference) {
      _angle = _reference + v * math.pi / 180;
      return true;
    }
    if (_by == _XlineBy.offset && _distance == null) {
      if (v <= 0) return false;
      _distance = v;
      return true;
    }
    return super.value(v);
  }

  /// The straight line under [p]: the point of it there and its direction.
  (Offset, double)? _lineAt(Offset p) {
    final e = c.visibleEntityAt(p);
    if (e is CadRay) {
      return (
        Offset(e.start.x, e.start.y),
        math.atan2(e.direction.y, e.direction.x),
      );
    }
    CadSegment? nearest;
    var best = double.infinity;
    for (final q in e == null ? const <CadCurve>[] : curvesOf(e)) {
      if (q is! CadSegment) continue;
      final a = Offset(q.x0, q.y0), along = Offset(q.x1, q.y1) - a;
      if (along == Offset.zero) continue;
      final d = p - a;
      final t = ((d.dx * along.dx + d.dy * along.dy) / along.distanceSquared)
          .clamp(0.0, 1.0);
      final off = (d - along * t).distance;
      if (off < best) (best, nearest) = (off, q);
    }
    if (nearest == null) {
      if (e != null) c.note(s.noteNotALine);
      return null;
    }
    final CadSegment(:x0, :y0, :x1, :y1) = nearest;
    return (Offset(x0, y0), math.atan2(y1 - y0, x1 - x0));
  }

  /// The line a pick at [p] would draw, or null.
  CadRay? _to(Offset p) {
    CadRay? line(Offset from, double? direction) => direction == null
        ? null
        : CadRay(
            c.newProps,
            start: _v(from),
            direction: _v(Offset.fromDirection(direction)),
            bothWays: !ray,
          );
    switch (_by) {
      case _XlineBy.points:
        if (_pts.isEmpty || p == _pts.first) return null;
        return line(_pts.first, (p - _pts.first).direction);
      case _XlineBy.horizontal:
        return line(p, 0);
      case _XlineBy.vertical:
        return line(p, math.pi / 2);
      case _XlineBy.angle:
        return line(p, _angle);
      case _XlineBy.bisect:
        if (_pts.length < 2 || p == _pts.first) return null;
        final a = (_pts[1] - _pts[0]).direction;
        // Counter-clockwise from the first side to the second.
        final turn = ((p - _pts[0]).direction - a) % (2 * math.pi);
        return line(_pts[0], a + turn / 2);
      case _XlineBy.offset:
        final beside = _beside, distance = _distance;
        if (beside == null || distance == null) return null;
        final (at, direction) = beside;
        if (distance == 0) return line(p, direction);
        final left = Offset.fromDirection(direction + math.pi / 2);
        final d = p - at;
        final side = d.dx * left.dx + d.dy * left.dy;
        return line(at + left * (side < 0 ? -distance : distance), direction);
    }
  }

  @override
  void point(Offset p) {
    if (_pickReference) {
      final found = _lineAt(p);
      if (found == null) return;
      _reference = found.$2;
      _pickReference = false;
      return;
    }
    if (picksObjects) {
      _beside = _lineAt(p);
      return;
    }
    final made = _to(p);
    if (made != null) {
      c.addEntities([
        made,
      ], label: ray ? s.entityRay : s.entityConstructionLine);
      _beside = null;
    } else if (_by == _XlineBy.points && _pts.isEmpty ||
        _by == _XlineBy.bisect && _pts.length < 2 && !_pts.contains(p)) {
      _pts.add(p);
    }
  }

  /// Enter takes the angle 0 and going through a point.
  @override
  void enter() {
    if (_by == _XlineBy.angle && _angle == null && !_pickReference) {
      _angle = _reference;
    } else if (_by == _XlineBy.offset && _distance == null) {
      _distance = 0;
    } else {
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) => [
    ?_to(cursor),
    if (_by == _XlineBy.bisect && _pts.isNotEmpty) ...[
      CadLine(c.newProps, start: _v(_pts.first), end: _v(cursor)),
      if (_pts.length > 1)
        CadLine(c.newProps, start: _v(_pts.first), end: _v(_pts[1])),
    ],
  ];
}

enum _SplineAsk { points, method, startTangent, endTangent }

/// SPLINE through points, or drawn towards control points. Enter ends the
/// points, then asks for the directions at the ends, which Enter leaves
/// to the curve.
class SplineCommand extends CadCommand {
  SplineCommand(super.c);

  final _pts = <Offset>[];
  bool _closed = false;
  var _ask = _SplineAsk.points;
  Offset? _start;

  @override
  bool get atHeight => true;

  @override
  String get name => 'SPLINE';

  bool get _fit => !c.splineByControls;

  @override
  String get prompt => switch (_ask) {
    _SplineAsk.method => s.promptSplineMethod,
    _SplineAsk.startTangent => s.promptStartTangent,
    _SplineAsk.endTangent => s.promptEndTangent,
    _SplineAsk.points =>
      _pts.isEmpty
          ? (_fit ? s.promptFirstPoint : s.promptFirstControlPoint)
          : (_fit ? s.promptNextPoint : s.promptNextControlPoint),
  };

  @override
  List<String> get keywords => switch (_ask) {
    _SplineAsk.method => const ['FitPoints', 'Control'],
    _SplineAsk.points when _pts.isEmpty => const ['Method'],
    _SplineAsk.points => [
      if (_pts.length > 2) 'Close',
      if (_pts.length > 1) 'Undo',
    ],
    _ => const [],
  };

  @override
  Offset? get base => switch (_ask) {
    _SplineAsk.method => null,
    _SplineAsk.startTangent => _pts.first,
    _SplineAsk.endTangent || _SplineAsk.points => _pts.lastOrNull,
  };

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'M':
        _ask = _SplineAsk.method;
      case 'F':
        c.splineByControls = false;
        _ask = _SplineAsk.points;
      case 'C' when _ask == _SplineAsk.method:
        c.splineByControls = true;
        _ask = _SplineAsk.points;
      case 'C':
        _closed = true;
        _fit ? _ask = _SplineAsk.startTangent : _add(null);
      case 'U':
        _pts.removeLast();
    }
    return true;
  }

  CadSpline? _make(List<Offset> pts, {Offset? start, Offset? end}) {
    final points = [for (final p in pts) _v(p)];
    if (!_fit) {
      return splineByControlPoints(c.newProps, points, closed: _closed);
    }
    return points.length < 2
        ? null
        : CadSpline(
            c.newProps,
            degree: 3,
            fitPoints: points,
            startTangent: start == null ? null : _v(start),
            endTangent: end == null ? null : _v(end),
            closed: _closed,
          );
  }

  void _add(Offset? end) {
    final made = _make(_pts, start: _start, end: end);
    if (made != null) c.addEntities([made], label: s.entitySpline);
    finish();
  }

  @override
  void point(Offset p) {
    switch (_ask) {
      case _SplineAsk.points:
        if (p != _pts.lastOrNull) _pts.add(p);
      case _SplineAsk.startTangent:
        if (p == _pts.first) return;
        _setStart(p - _pts.first);
      case _SplineAsk.endTangent:
        if (p != _pts.last) _add(p - _pts.last);
      case _SplineAsk.method:
    }
  }

  void _setStart(Offset? direction) {
    _start = direction;
    // A closed curve goes on the way it began.
    _closed ? _add(direction) : _ask = _SplineAsk.endTangent;
  }

  /// A typed number is an angle where a direction is wanted.
  @override
  bool value(double v) {
    final direction = Offset.fromDirection(v * math.pi / 180);
    switch (_ask) {
      case _SplineAsk.startTangent:
        _setStart(direction);
      case _SplineAsk.endTangent:
        _add(direction);
      case _SplineAsk.points || _SplineAsk.method:
        return super.value(v);
    }
    return true;
  }

  @override
  void enter() {
    switch (_ask) {
      case _SplineAsk.method:
        _ask = _SplineAsk.points;
      case _SplineAsk.startTangent:
        _setStart(null);
      case _SplineAsk.endTangent:
        _add(null);
      case _SplineAsk.points when _pts.length < 2:
        finish();
      case _SplineAsk.points:
        _fit ? _ask = _SplineAsk.startTangent : _add(null);
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final from = base;
    if (from == null) return const [];
    final curve = switch (_ask) {
      _SplineAsk.startTangent when cursor != from => _make(
        _pts,
        start: cursor - from,
        end: _closed ? cursor - from : null,
      ),
      _SplineAsk.endTangent when cursor != from => _make(
        _pts,
        start: _start,
        end: cursor - from,
      ),
      _SplineAsk.points when cursor != from => _make([..._pts, cursor]),
      _ => _make(_pts, start: _start),
    };
    return [
      ?curve,
      if (_ask != _SplineAsk.points || !_fit)
        CadLine(c.newProps, start: _v(from), end: _v(cursor)),
    ];
  }
}

/// DONUT: filled rings of the same size, one at each click.
class DonutCommand extends CadCommand {
  DonutCommand(super.c);

  double? _inner, _outer;

  @override
  bool get atHeight => true;

  @override
  String get name => 'DONUT';

  @override
  String get prompt => _inner == null
      ? s.promptDonutInner(c.formatLength(c.donutDiameters.$1))
      : _outer == null
      ? s.promptDonutOuter(c.formatLength(c.donutDiameters.$2))
      : s.promptDonutCenter;

  @override
  bool value(double v) {
    if (v < 0) return false;
    if (_inner == null) {
      _inner = v;
      return true;
    }
    // Which one is given first doesn't matter.
    if (_outer != null || v == _inner) return false;
    final inner = _inner!;
    _inner = math.min(inner, v);
    _outer = math.max(inner, v);
    c.donutDiameters = (_inner!, _outer!);
    return true;
  }

  @override
  void enter() {
    if (_inner == null) {
      value(c.donutDiameters.$1);
    } else if (_outer == null) {
      value(c.donutDiameters.$2);
    } else {
      finish();
    }
  }

  CadPolyline? _at(Offset p) =>
      _outer == null ? null : donut(c.newProps, _v(p), _inner!, _outer!);

  @override
  void point(Offset p) {
    final made = _at(p);
    if (made != null) c.addEntities([made], label: s.commandDonut);
  }

  @override
  List<CadEntity> preview(Offset cursor) => [?_at(cursor)];
}

/// ID: the coordinates of a point.
class IdCommand extends CadCommand {
  IdCommand(super.c);

  @override
  String get name => 'ID';

  @override
  String get prompt => s.promptPoint;

  @override
  void point(Offset p) {
    c.note('X = ${p.dx.toStringAsFixed(4)}   Y = ${p.dy.toStringAsFixed(4)}');
    finish();
  }
}

/// CAL: works out a sum and tells what it comes to. During another command
/// the controller asks for the sum itself, and that command gets the result.
class CalculateCommand extends CadCommand {
  CalculateCommand(super.c);

  @override
  String get name => 'CAL';

  @override
  String get prompt => s.promptExpression;

  @override
  bool get acceptsText => true;

  @override
  void text(String t) {
    final sum = t.trim();
    if (sum.isEmpty) return finish();
    final v = calculate(sum);
    if (v == null) return c.note(s.historyInvalidInput(sum));
    c.note('$sum = ${sumLabel(v)}');
    finish();
  }
}

/// LIST: a line in the history on each object, with its layer, where it is
/// and its size.
class ListCommand extends _SelectionCommand {
  ListCommand(super.c);

  @override
  String get name => 'LIST';

  @override
  String get selectedPrompt => '';

  String _at(CadVec3 p) =>
      '${c.formatCoordinate(p.x)}, ${c.formatCoordinate(p.y)}';

  String _describe(CadEntity e) {
    final where = switch (e) {
      CadLine(:final start, :final end) => '${_at(start)} → ${_at(end)}',
      CadPoint(:final position) ||
      CadText(:final position) ||
      CadMText(:final position) ||
      CadInsert(:final position) => _at(position),
      CadCircle(:final center) ||
      CadArc(:final center) ||
      CadEllipse(:final center) => _at(center),
      CadRay(:final start, :final direction) =>
        '${_at(start)} → ${_at(start + direction)}',
      _ => null,
    };
    final what = switch (e) {
      CadInsert(:final block) when !block.startsWith('*') => block,
      CadText(:final text) || CadMText(:final text) =>
        text.length > 40 ? '${text.substring(0, 40)}…' : text,
      CadCircle(:final radius) ||
      CadArc(:final radius) => 'R ${c.formatMeasurement(radius)}',
      _ => null,
    };
    final area = areaOf(e), length = pathOf(e)?.length;
    final size = area != null
        ? s.noteArea(
            c.formatArea(area.area),
            c.formatMeasurement(area.perimeter),
          )
        : length != null
        ? s.noteLength(c.formatMeasurement(length))
        : null;
    return [
      entityTypeLabel(e, s),
      e.props.layer,
      ?what,
      ?where,
      ?size,
    ].join(' · ');
  }

  /// The history doesn't hold more.
  static const maxObjects = 100;

  @override
  void begin() {
    for (final e in c.selection.take(maxObjects)) {
      c.note(_describe(e));
    }
    if (c.selection.length > 1) {
      final lengths = [for (final e in c.selection) pathOf(e)?.length ?? 0.0];
      c.note(
        s.noteListTotal(
          c.selection.length,
          c.formatMeasurement(lengths.fold(0, (a, b) => a + b)),
        ),
      );
    }
    finish();
  }
}

enum _CloudBy { rectangle, polygon, object }

/// REVCLOUD: a cloud round a rectangle, round picked corners, or in the
/// place of an object.
class CloudCommand extends CadCommand {
  CloudCommand(super.c);

  var _by = _CloudBy.rectangle;
  final _pts = <Offset>[];
  bool _askingArc = false;

  /// Until one is given: some forty arcs from the top of the view to the
  /// bottom.
  double get _arc {
    if (c.cloudArcLength case final set?) return set;
    final view =
        c.toWorld(Offset.zero) - c.toWorld(Offset(0, c.viewportSize.height));
    final about = view.distance / 40;
    if (about <= 0) return 1;
    final unit = math.pow(10, (math.log(about) / math.ln10).floor());
    return (about / unit).round() * unit.toDouble();
  }

  @override
  bool get atHeight => true;

  @override
  String get name => 'REVCLOUD';

  @override
  String get prompt => _askingArc
      ? s.promptCloudArc(c.formatLength(_arc))
      : switch (_by) {
          _CloudBy.rectangle =>
            _pts.isEmpty ? s.promptFirstCorner : s.promptOtherCorner,
          _CloudBy.polygon =>
            _pts.isEmpty ? s.promptFirstPoint : s.promptNextPoint,
          _CloudBy.object => s.promptCloudObject,
        };

  @override
  List<String> get keywords => _askingArc
      ? const []
      : _pts.isEmpty
      ? [
          'ArcLength',
          if (_by != _CloudBy.object) 'Object',
          if (_by != _CloudBy.rectangle) 'Rectangular',
          if (_by != _CloudBy.polygon) 'Polygonal',
        ]
      : [if (_by == _CloudBy.polygon) 'Undo'];

  @override
  bool get picksObjects => _by == _CloudBy.object && !_askingArc;

  @override
  Offset? get base => _askingArc ? null : _pts.lastOrNull;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'A':
        _askingArc = true;
      case 'O':
        _by = _CloudBy.object;
      case 'R':
        _by = _CloudBy.rectangle;
      case 'P':
        _by = _CloudBy.polygon;
      case 'U':
        _pts.removeLast();
    }
    return true;
  }

  @override
  bool value(double v) {
    if (!_askingArc) {
      return _by == _CloudBy.polygon && super.value(v);
    }
    if (v <= 0) return false;
    c.cloudArcLength = v;
    _askingArc = false;
    return true;
  }

  CadPolyline? _round(List<Offset> corners) => corners.length < 3
      ? null
      : revisionCloud(
          c.newProps,
          CadPolyline(
            c.newProps,
            vertices: [for (final p in corners) CadPolylineVertex(p.dx, p.dy)],
            closed: true,
          ),
          _arc,
        );

  CadPolyline? _box(Offset a, Offset b) => a.dx == b.dx || a.dy == b.dy
      ? null
      : _round([a, Offset(b.dx, a.dy), b, Offset(a.dx, b.dy)]);

  void _add(CadPolyline? cloud) {
    if (cloud == null) return;
    c.addEntities([cloud], label: s.commandCloud);
    finish();
  }

  @override
  void point(Offset p) {
    if (_askingArc) return;
    switch (_by) {
      case _CloudBy.rectangle:
        _pts.isEmpty ? _pts.add(p) : _add(_box(_pts.first, p));
      case _CloudBy.polygon:
        if (p != _pts.lastOrNull) _pts.add(p);
      case _CloudBy.object:
        final e = c.entityAt(p);
        if (e == null) return;
        final cloud = revisionCloud(e.props, e, _arc);
        if (cloud == null) {
          c.note(s.noteCloudUnsupported);
        } else {
          c.replaceEntity(e, cloud, label: s.commandCloud);
          finish();
        }
    }
  }

  @override
  void enter() {
    if (_askingArc) {
      _askingArc = false;
      return;
    }
    if (_by == _CloudBy.polygon) _add(_round(_pts));
    finish();
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    if (_askingArc) return const [];
    switch (_by) {
      case _CloudBy.rectangle:
        return [if (_pts.isNotEmpty) ?_box(_pts.first, cursor)];
      case _CloudBy.polygon:
        final corners = [..._pts, if (cursor != _pts.lastOrNull) cursor];
        return [
          ?_round(corners),
          if (corners.length == 2)
            CadLine(c.newProps, start: _v(corners[0]), end: _v(corners[1])),
        ];
      case _CloudBy.object:
        final e = c.entityAt(cursor);
        return [if (e != null) ?revisionCloud(e.props, e, _arc)];
    }
  }
}
