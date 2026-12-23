part of 'cad_commands.dart';

const _axisWords = ['Xaxis', 'Yaxis', 'Zaxis'];

CadVec3? _axisOf(String key) => switch (key) {
  'X' => const CadVec3(1, 0),
  'Y' => const CadVec3(0, 1),
  'Z' => CadVec3.unitZ,
  _ => null,
};

/// A command whose points are in space: each is as high as what it was
/// clicked on, or as typed.
abstract class _SpaceCommand extends _SelectionCommand {
  _SpaceCommand(super.c);

  @override
  bool get inSpace => !selecting;

  /// Takes the next point.
  void place(CadVec3 p);

  @override
  void point(Offset p) => place(CadVec3(p.dx, p.dy, c.height));

  @override
  Offset? get base => switch (baseInSpace) {
    final p? => Offset(p.x, p.y),
    null => null,
  };

  @override
  Offset? get lastPoint => switch (lastInSpace) {
    final p? => Offset(p.x, p.y),
    null => null,
  };

  /// The pointer in space, which is at [cursor].
  CadVec3 _cursor(Offset cursor) =>
      CadVec3(cursor.dx, cursor.dy, c.pointer.value?.height ?? 0);

  /// Kept to a line, a number is how far along it to go; a negative one goes
  /// the other way.
  @override
  bool value(double v) {
    final from = baseInSpace;
    if (from == null) return false;
    if (hold case CadLineHold(:final direction)) {
      place(from + direction * v);
      return true;
    }
    final to = c.pointer.value;
    if (to == null) return false;
    // Along what is being tracked, which is level.
    if (to.tracks.length == 1 && to.polarAngle == null) return super.value(v);
    final d = to.inSpace - from;
    if (d.length == 0) return false;
    place(from + d.normalized() * v);
    return true;
  }

  @override
  String? readout(Offset cursor) =>
      baseInSpace == null ? null : _readoutTo(_cursor(cursor));

  String? _readoutTo(CadVec3 p) {
    final d = p - baseInSpace!;
    if (hold case CadLineHold(:final direction)) {
      return c.formatLength(d.dot(direction));
    }
    if (hold is CadPlaneHold) return c.formatLength(d.length);
    if (d.z == 0) return super.readout(Offset(p.x, p.y));
    return c.formatLength(d.length);
  }

  /// Which way the view looks at the drawing, from it to the viewer.
  CadVec3 get _toViewer =>
      c.lens?.ray(c.viewportSize.center(Offset.zero)).$2 ?? CadVec3.unitZ;

  /// A line through [at] both ways along [axis], long enough to see.
  CadLine _axisLine(CadVec3 at, CadVec3 axis) {
    final by = axis * (120 / math.max(c.scale, 1e-12));
    return CadLine(c.newProps, start: at - by, end: at + by);
  }
}

enum _SpinAsk { base, first, second, through, object, axis, angle }

/// 3DROTATE and ROTATE3D: turns objects about any line. The first asks for a
/// point and then which way the axis goes from there; the second for the
/// axis itself, as two points, an axis of the drawing through a point, the
/// view, or an object. The angle is typed, or picked as two points round the
/// axis.
class SpinCommand extends _SpaceCommand {
  SpinCommand(super.c, {this.axisFirst = false})
    : _ask = axisFirst ? _SpinAsk.first : _SpinAsk.base;

  final bool axisFirst;

  _SpinAsk _ask;
  CadVec3? _at, _axis, _start;
  bool _copy = false;

  /// Starts turning about the line through [at] along [axis], with the
  /// pointer at [from].
  void grab(CadVec3 at, CadVec3 axis, CadVec3 from) {
    _at = at;
    _axis = axis;
    _start = from;
    _ask = _SpinAsk.angle;
    byHandle = true;
  }

  @override
  bool byHandle = false;

  @override
  (CadVec3, Set<CadHandleKind>)? get handles =>
      selecting || _ask != _SpinAsk.axis
      ? null
      : (_at!, const {CadHandleKind.turn});

  @override
  void takeHandle(CadHandle h) {
    _axis = h.direction;
    _ask = _SpinAsk.angle;
  }

  @override
  String get name => axisFirst ? 'ROTATE3D' : '3DROTATE';

  @override
  String get selectedPrompt => switch (_ask) {
    _SpinAsk.base => s.promptBasePoint,
    _SpinAsk.first => s.promptAxisStart,
    _SpinAsk.second => s.promptAxisEnd,
    _SpinAsk.through => s.promptAxisThrough,
    _SpinAsk.object => s.promptAxisCurve,
    _SpinAsk.axis => s.promptAxisDirection,
    _SpinAsk.angle => _start == null ? s.promptAngleOrStart : s.promptAngleEnd,
  };

  @override
  List<String> get keywords => selecting
      ? const []
      : switch (_ask) {
          _SpinAsk.first => const ['Object', 'View', ..._axisWords],
          _SpinAsk.axis => const [..._axisWords, 'View'],
          _SpinAsk.angle when !_copy => const ['Copy'],
          _ => const [],
        };

  @override
  bool get picksObjects => !selecting && _ask == _SpinAsk.object;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    if (k == 'C') {
      _copy = true;
      return true;
    }
    if (k == 'O') {
      _ask = _SpinAsk.object;
      return true;
    }
    _axis = _axisOf(k) ?? _toViewer;
    _ask = _at == null ? _SpinAsk.through : _SpinAsk.angle;
    return true;
  }

  @override
  CadVec3? get baseInSpace => selecting ? null : _at;

  @override
  CadHold? get hold =>
      !selecting && _ask == _SpinAsk.angle ? CadPlaneHold(_at!, _axis!) : null;

  @override
  void place(CadVec3 p) {
    switch (_ask) {
      case _SpinAsk.base:
        _at = p;
        _ask = _SpinAsk.axis;
      case _SpinAsk.first:
        _at = p;
        _ask = _SpinAsk.second;
      case _SpinAsk.second || _SpinAsk.axis:
        if (p == _at) return;
        _axis = (p - _at!).normalized();
        _ask = _SpinAsk.angle;
      case _SpinAsk.through:
        _at = p;
        _ask = _SpinAsk.angle;
      case _SpinAsk.object:
        final e = c.entityAt(Offset(p.x, p.y));
        final axis = e == null ? null : _axisIn(e);
        if (axis == null) {
          c.note(s.noteNoAxis);
          return;
        }
        _at = axis.$1;
        _axis = axis.$2;
        _ask = _SpinAsk.angle;
      case _SpinAsk.angle:
        // A point on the axis is at no angle.
        if (_start == null) {
          if ((p - _at!).length > 0) _start = p;
          return;
        }
        final a = _angleTo(p);
        if (a == 0) {
          finish();
        } else if (a != null) {
          _turn(a);
        }
    }
  }

  static (CadVec3, CadVec3)? _axisIn(CadEntity e) => switch (e) {
    CadLine(:final start, :final end) when start != end => (
      start,
      (end - start).normalized(),
    ),
    CadRay(:final start, :final direction) => (start, direction.normalized()),
    CadCircle(:final center, :final normal) ||
    CadArc(
      :final center,
      :final normal,
    ) => (CadMatrix.ocs(normal).map(center), normal.normalized()),
    CadEllipse(:final center, :final normal) => (center, normal.normalized()),
    _ => null,
  };

  /// How far round it is from the first point to [p], kept to steps as the
  /// pointer is with ortho and polar tracking.
  double? _angleTo(CadVec3 p) {
    final u = _start! - _at!, v = p - _at!;
    if (v.length == 0) return null;
    final a = math.atan2(_axis!.dot(u.cross(v)), u.dot(v));
    if (c.pointer.value?.snap != null) return a;
    if (c.orthoOn) return (a / (math.pi / 2)).round() * math.pi / 2;
    if (c.polarOn) {
      final near = (a / c.polarIncrement).round() * c.polarIncrement;
      if ((a - near).abs() < 0.035) return near;
    }
    return a;
  }

  CadMatrix _matrix(double angle) => CadTransforms.turn(_at!, _axis!, angle);

  void _turn(double angle) {
    c.transformSelection(_matrix(angle), copy: _copy, label: s.commandRotate);
    finish();
  }

  @override
  bool value(double v) {
    if (selecting) return false;
    if (_ask == _SpinAsk.angle) {
      _turn(v * math.pi / 180);
      return true;
    }
    return super.value(v);
  }

  @override
  void enter() {
    if (selecting) return super.enter();
    switch (_ask) {
      case _SpinAsk.axis:
        _axis = CadVec3.unitZ;
        _ask = _SpinAsk.angle;
      case _SpinAsk.through:
        place(CadVec3.zero);
      case _:
        super.enter();
    }
  }

  @override
  bool get carries => !_copy;

  @override
  CadMatrix? previewMatrix(Offset cursor) {
    if (_ask != _SpinAsk.angle || _start == null) return null;
    final a = _angleTo(_cursor(cursor));
    return a == null ? null : _matrix(a);
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final at = _at;
    if (at == null) return const [];
    final p = _cursor(cursor);
    return [
      if (_axis case final axis?) _axisLine(at, axis),
      CadLine(c.newProps, start: at, end: p),
      if (_start case final from?) CadLine(c.newProps, start: at, end: from),
    ];
  }

  @override
  String? readout(Offset cursor) {
    if (_ask != _SpinAsk.angle) return super.readout(cursor);
    final a = _start == null ? null : _angleTo(_cursor(cursor));
    return a == null ? null : '${(a * 180 / math.pi).toStringAsFixed(1)}°';
  }
}

enum _PlaneAsk { points, object, on, facing, through, erase }

/// MIRROR3D: mirrors in a plane, given as three points, a plane of the
/// drawing or the view through a point, what it faces, or a flat object.
class MirrorPlaneCommand extends _SpaceCommand {
  MirrorPlaneCommand(super.c);

  _PlaneAsk _ask = _PlaneAsk.points;
  final _points = <CadVec3>[];
  CadVec3? _at, _normal;

  @override
  String get name => 'MIRROR3D';

  @override
  String get selectedPrompt => switch (_ask) {
    _PlaneAsk.points => switch (_points.length) {
      0 => s.promptPlaneFirst,
      1 => s.promptPlaneSecond,
      _ => s.promptPlaneThird,
    },
    _PlaneAsk.object => s.promptPlaneObject,
    _PlaneAsk.on || _PlaneAsk.through => s.promptPlaneThrough,
    _PlaneAsk.facing => s.promptPlaneFacing,
    _PlaneAsk.erase => s.promptEraseSource,
  };

  @override
  List<String> get keywords => selecting
      ? const []
      : switch (_ask) {
          _PlaneAsk.points when _points.isEmpty => const [
            'Object',
            'Zaxis',
            'View',
            'XY',
            'YZ',
            'ZX',
          ],
          _PlaneAsk.erase => const ['Yes', 'No'],
          _ => const [],
        };

  @override
  bool get picksObjects => !selecting && _ask == _PlaneAsk.object;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'Y' || 'N':
        _mirror(erase: k == 'Y');
      case 'O':
        _ask = _PlaneAsk.object;
      case 'Z':
        _ask = _PlaneAsk.on;
      case _:
        _normal = switch (k) {
          'XY' => CadVec3.unitZ,
          'YZ' => const CadVec3(1, 0),
          'ZX' => const CadVec3(0, 1),
          _ => _toViewer,
        };
        _ask = _PlaneAsk.through;
    }
    return true;
  }

  @override
  CadVec3? get baseInSpace => selecting
      ? null
      : switch (_ask) {
          _PlaneAsk.points => _points.lastOrNull,
          _PlaneAsk.facing => _at,
          _ => null,
        };

  void _plane(CadVec3 at, CadVec3 normal) {
    _at = at;
    _normal = normal;
    _ask = _PlaneAsk.erase;
  }

  @override
  void place(CadVec3 p) {
    switch (_ask) {
      case _PlaneAsk.points:
        if (_points.length < 2) {
          if (!_points.contains(p)) _points.add(p);
        } else if (_through(p) case final normal?) {
          _plane(_points.first, normal);
        }
      case _PlaneAsk.on:
        _at = p;
        _ask = _PlaneAsk.facing;
      case _PlaneAsk.facing:
        if (p != _at) _plane(_at!, (p - _at!).normalized());
      case _PlaneAsk.through:
        _plane(p, _normal!);
      case _PlaneAsk.object:
        final e = c.entityAt(Offset(p.x, p.y));
        final plane = e == null ? null : _planeIn(e);
        if (plane == null) {
          c.note(s.noteNoPlane);
        } else {
          _plane(plane.$1, plane.$2);
        }
      case _PlaneAsk.erase:
        break;
    }
  }

  /// What the plane through the first two points and [p] faces, or null
  /// when they are in line.
  CadVec3? _through(CadVec3 p) {
    final a = _points[1] - _points[0], b = p - _points[0];
    final n = a.cross(b);
    return n.length <= 1e-9 * a.length * b.length ? null : n.normalized();
  }

  static (CadVec3, CadVec3)? _planeIn(CadEntity e) {
    switch (e) {
      case CadCircle(:final center, :final normal) ||
          CadArc(:final center, :final normal):
        return (CadMatrix.ocs(normal).map(center), normal.normalized());
      case CadEllipse(:final center, :final normal):
        return (center, normal.normalized());
      case CadPolyline(is3d: false, :final elevation, :final normal):
        return (normal.normalized() * elevation, normal.normalized());
      case CadFace(:final corners):
        final n = (corners[1] - corners[0]).cross(corners[2] - corners[0]);
        return n.length == 0 ? null : (corners[0], n.normalized());
      case _:
        return null;
    }
  }

  @override
  void enter() {
    if (selecting) return super.enter();
    switch (_ask) {
      case _PlaneAsk.through:
        place(CadVec3.zero);
      case _PlaneAsk.erase:
        _mirror(erase: false);
      case _:
        super.enter();
    }
  }

  void _mirror({required bool erase}) {
    c.transformSelection(
      CadTransforms.reflect(_at!, _normal!),
      copy: !erase,
      label: s.commandMirror,
    );
    finish();
  }

  @override
  CadMatrix? previewMatrix(Offset cursor) {
    final p = _cursor(cursor);
    final (at, normal) = switch (_ask) {
      _PlaneAsk.points when _points.length == 2 => (_points.first, _through(p)),
      _PlaneAsk.facing => (_at, p == _at ? null : p - _at!),
      _PlaneAsk.through => (p, _normal),
      _PlaneAsk.erase => (_at, _normal),
      _ => (null, null),
    };
    return at == null || normal == null
        ? null
        : CadTransforms.reflect(at, normal);
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final p = _cursor(cursor);
    return [
      if (_ask == _PlaneAsk.points)
        for (final (i, q) in _points.indexed)
          CadLine(
            c.newProps,
            start: q,
            end: i + 1 < _points.length ? _points[i + 1] : p,
          ),
      if (_ask == _PlaneAsk.points && _points.length == 2)
        CadLine(c.newProps, start: p, end: _points.first),
      if (_ask == _PlaneAsk.facing) CadLine(c.newProps, start: _at!, end: p),
    ];
  }
}

enum _ArrayAsk {
  type,
  rows,
  columns,
  levels,
  rowGap,
  columnGap,
  levelGap,
  count,
  angle,
  turn,
  center,
  axis,
}

/// 3DARRAY: copies in rows (along Y), columns (along X) and levels (up), or
/// round an axis.
class SpaceArrayCommand extends _SpaceCommand {
  SpaceArrayCommand(super.c);

  _ArrayAsk _ask = _ArrayAsk.type;
  int _rows = 1, _columns = 1, _levels = 1, _count = 6;
  double _rowGap = 0, _columnGap = 0, _levelGap = 0;
  double _fill = 2 * math.pi;
  bool _turn = true;
  CadVec3? _center;

  @override
  String get name => '3DARRAY';

  @override
  String get selectedPrompt => switch (_ask) {
    _ArrayAsk.type => s.promptArrayType,
    _ArrayAsk.rows => s.promptArrayRows,
    _ArrayAsk.columns => s.promptArrayColumns,
    _ArrayAsk.levels => s.promptArrayLevels,
    _ArrayAsk.rowGap => s.promptArrayRowGap,
    _ArrayAsk.columnGap => s.promptArrayColumnGap,
    _ArrayAsk.levelGap => s.promptArrayLevelGap,
    _ArrayAsk.count => s.promptPolarCount,
    _ArrayAsk.angle => s.promptPolarAngle,
    _ArrayAsk.turn => s.promptArrayTurn,
    _ArrayAsk.center => s.promptAxisStart,
    _ArrayAsk.axis => s.promptAxisEnd,
  };

  @override
  List<String> get keywords => selecting
      ? const []
      : switch (_ask) {
          _ArrayAsk.type => const ['Rectangular', 'Polar'],
          _ArrayAsk.turn => const ['Yes', 'No'],
          _ArrayAsk.axis => _axisWords,
          _ => const [],
        };

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (_ask) {
      case _ArrayAsk.type:
        _ask = k == 'P' ? _ArrayAsk.count : _ArrayAsk.rows;
      case _ArrayAsk.turn:
        _turn = k == 'Y';
        _ask = _ArrayAsk.center;
      case _:
        _round(_axisOf(k)!);
    }
    return true;
  }

  @override
  CadVec3? get baseInSpace =>
      !selecting && _ask == _ArrayAsk.axis ? _center : null;

  @override
  void place(CadVec3 p) {
    if (_ask == _ArrayAsk.center) {
      _center = p;
      _ask = _ArrayAsk.axis;
    } else if (_ask == _ArrayAsk.axis && p != _center) {
      _round((p - _center!).normalized());
    }
  }

  /// Asks for the first gap from [from] on that there is, or makes the
  /// copies.
  void _gap(_ArrayAsk from) {
    if (from == _ArrayAsk.rowGap && _rows > 1) {
      _ask = from;
    } else if (from.index <= _ArrayAsk.columnGap.index && _columns > 1) {
      _ask = _ArrayAsk.columnGap;
    } else if (from.index <= _ArrayAsk.levelGap.index && _levels > 1) {
      _ask = _ArrayAsk.levelGap;
    } else {
      _add([
        for (var l = 0; l < _levels; l++)
          for (var r = 0; r < _rows; r++)
            for (var k = 0; k < _columns; k++)
              if (l + r + k > 0)
                CadMatrix.translation(
                  k * _columnGap,
                  r * _rowGap,
                  l * _levelGap,
                ),
      ]);
    }
  }

  void _round(CadVec3 axis) {
    final full = (_fill.abs() - 2 * math.pi).abs() < 1e-9;
    final step = _fill / (full ? _count : math.max(1, _count - 1));
    final mid = c.selectionBounds?.center ?? CadVec3.zero;
    _add([
      for (var i = 1; i < _count; i++)
        switch (CadTransforms.turn(_center!, axis, step * i)) {
          final m when _turn => m,
          final m => () {
            final by = m.map(mid) - mid;
            return CadMatrix.translation(by.x, by.y, by.z);
          }(),
        },
    ]);
  }

  void _add(List<CadMatrix> at) {
    final from = c.selection;
    c.addEntities([
      for (final m in at) ...transformEntities(from, m),
    ], label: s.commandArray);
    finish();
  }

  @override
  bool value(double v) {
    if (selecting) return false;
    int? count(int least) {
      final n = v.round();
      return n < least ? null : n;
    }

    switch (_ask) {
      case _ArrayAsk.rows:
        final n = count(1);
        if (n == null) return false;
        _rows = n;
        _ask = _ArrayAsk.columns;
      case _ArrayAsk.columns:
        final n = count(1);
        if (n == null) return false;
        _columns = n;
        _ask = _ArrayAsk.levels;
      case _ArrayAsk.levels:
        final n = count(1);
        if (n == null) return false;
        _levels = n;
        _gap(_ArrayAsk.rowGap);
      case _ArrayAsk.rowGap:
        _rowGap = v;
        _gap(_ArrayAsk.columnGap);
      case _ArrayAsk.columnGap:
        _columnGap = v;
        _gap(_ArrayAsk.levelGap);
      case _ArrayAsk.levelGap:
        _levelGap = v;
        _gap(_ArrayAsk.count);
      case _ArrayAsk.count:
        final n = count(2);
        if (n == null) return false;
        _count = n;
        _ask = _ArrayAsk.angle;
      case _ArrayAsk.angle:
        _fill = v * math.pi / 180;
        _ask = _ArrayAsk.turn;
      case _ArrayAsk.axis:
        return super.value(v);
      case _:
        return false;
    }
    return true;
  }

  @override
  void enter() {
    if (selecting) return super.enter();
    final size = c.selectionBounds?.size ?? CadVec3.zero;
    double apart(double v) => v > 0 ? v * 1.5 : 1;
    switch (_ask) {
      case _ArrayAsk.type:
        _ask = _ArrayAsk.rows;
      case _ArrayAsk.rows || _ArrayAsk.levels:
        value(1);
      case _ArrayAsk.columns:
        value(4);
      case _ArrayAsk.rowGap:
        value(apart(size.y));
      case _ArrayAsk.columnGap:
        value(apart(size.x));
      case _ArrayAsk.levelGap:
        value(apart(size.z));
      case _ArrayAsk.count:
        value(6);
      case _ArrayAsk.angle:
        value(360);
      case _ArrayAsk.turn:
        keyword('Y');
      case _ArrayAsk.axis:
        _round(CadVec3.unitZ);
      case _ArrayAsk.center:
        super.enter();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) => switch (_center) {
    final at? => [CadLine(c.newProps, start: at, end: _cursor(cursor))],
    null => const [],
  };
}
