// Solids from the outlines of the drawing: EXTRUDE, REVOLVE, SWEEP, LOFT.
// And one solid from several: UNION, SUBTRACT, INTERSECT.
part of 'cad_commands.dart';

/// A solid made from outlines that are in the drawing. It is put there as a
/// part, a block that knows how it was made, and the outlines stay.
mixin _MakesSolids on CadCommand {
  double get _mm => unitsPerMm(c.drawing.units);

  /// How high above the drawing [e] lies.
  static double _heightOf(CadEntity e) => switch (e) {
    CadPolyline(:final elevation) => elevation,
    CadCircle(:final center) || CadArc(:final center) => center.z,
    CadEllipse(:final center) => center.z,
    CadLine(:final start) => start.z,
    CadSpline() => BSpline.fromEntity(e)?.start.z ?? 0,
    _ => 0,
  };

  /// Puts each of [solids] in the drawing where the second value says.
  /// False, with a note why, when one of them can't be made.
  bool _addSolids(List<(SolidFeature, CadVec3)> solids) {
    final blocks = <CadBlock>[];
    final inserts = <CadEntity>[];
    var number = 0;
    try {
      for (final (solid, at) in solids) {
        String name;
        do {
          name = 'PART${++number}';
        } while (c.drawing.block(name) != null);
        final part = PartSource.solids([solid], units: c.drawing.units);
        blocks.add(part.block(name)!);
        inserts.add(CadInsert(c.newProps, block: name, position: at));
      }
    } on SolidException catch (e) {
      c.note(s.noteSolidFailed(e.message));
      return false;
    }
    c.clearSelection();
    c.session.change(
      c.entities,
      add: inserts,
      blocks: blocks,
      label: commandLabel(name, s),
    );
    return true;
  }
}

/// A command that works on all the closed outlines in the selection.
abstract class _OutlineCommand extends _SelectionCommand with _MakesSolids {
  _OutlineCommand(super.c);

  List<Outline> _outlines = const [];

  /// How high above the drawing they lie.
  double _z = 0;

  @override
  void begin() {
    _outlines = findOutlines(c.selection).outlines;
    if (_outlines.isEmpty) {
      c.note(s.noteNeedsOutline);
      c.clearSelection();
      _selecting = true;
      return;
    }
    _z = _MakesSolids._heightOf(
      c.selection.firstWhere(
        (e) => outlinesOf([e]).loops.isNotEmpty,
        orElse: () => c.selection.first,
      ),
    );
  }

  /// Makes a solid of each outline by [make], which gets it moved so that
  /// [at] is at zero, and finishes when that works.
  void _each(SolidFeature Function(Outline o, CadVec3 at) make, {CadVec3? at}) {
    final made = [
      for (final o in _outlines)
        () {
          final from = at ?? lowerLeft([o.outline]);
          return (
            make((
              outline: movedLoop(o.outline, from),
              holes: [for (final h in o.holes) movedLoop(h, from)],
            ), from),
            CadVec3(from.x, from.y, _z),
          );
        }(),
    ];
    if (_addSolids(made)) finish();
  }

  /// Makes a solid of each outline along [e], with [base] on it, and finishes
  /// when that works.
  void _sweep(CadEntity e, CadVec3 base) {
    final way = _along(e, CadVec3(base.x, base.y, _z));
    if (way == null) {
      c.note(s.notePathUnsupported);
      return;
    }
    final made = [
      for (final o in _outlines)
        way(movedLoop(o.outline, base), [
          for (final h in o.holes) movedLoop(h, base),
        ]),
    ];
    if (_addSolids(made)) finish();
  }

  /// What takes an outline and its holes along [e], from the end nearer to
  /// [base], and where that starts. Null when [e] is no path. A helix is
  /// always followed from its own start, so that its sizes can be changed.
  static (SolidFeature, CadVec3) Function(Loop, List<Loop>)? _along(
    CadEntity e,
    CadVec3 base,
  ) {
    final curve = e is CadSpline ? BSpline.fromEntity(e) : null;
    if (curve == null ? null : Coil.of(curve) case (final coil, final at)?) {
      final turn = Frame3(CadVec3.zero, at.x, at.y, at.z);
      return (outline, holes) => (
        SolidFeature(
          kind: SolidKind.sweep,
          sizes: const {},
          outline: outline,
          holes: holes,
          coil: coil,
        ).moved(turn),
        at.origin,
      );
    }
    if (sweepPathOf(e, from: base) case (:final path, :final closed)?) {
      final start = CadVec3(path.first.x, path.first.y);
      return (outline, holes) => (
        SolidFeature(
          kind: SolidKind.sweep,
          sizes: const {},
          outline: outline,
          holes: holes,
          path: movedLoop(path, start),
          pathClosed: closed,
        ),
        CadVec3(start.x, start.y, _MakesSolids._heightOf(e)),
      );
    }
    if (curve == null) return null;
    final back = (curve.end - base).length < (curve.start - base).length;
    final rail = back ? curve.reversed : curve, start = rail.start;
    return (outline, holes) => (
      SolidFeature(
        kind: SolidKind.sweep,
        sizes: const {},
        outline: outline,
        holes: holes,
        rail: rail.map((p) => p - start),
      ),
      start,
    );
  }

  CadVec3 _middle() {
    final b = CadBounds();
    for (final o in _outlines) {
      for (final p in flattenLoop(o.outline)) {
        b.add(p.x, p.y);
      }
    }
    return CadVec3((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
  }
}

enum _ExtrudeAsk { height, taper, direction, path }

class ExtrudeCommand extends _OutlineCommand {
  ExtrudeCommand(super.c);

  double _taper = 0;
  var _ask = _ExtrudeAsk.height;

  /// Where the direction starts, and how far sideways the far end is.
  Offset? _from;
  Offset _shift = Offset.zero;

  @override
  String get name => 'EXTRUDE';

  double get _height => c.extrudeHeight ?? 10 * _mm;

  @override
  String get selectedPrompt => switch (_ask) {
    _ExtrudeAsk.taper => s.promptTaperAngle(
      c.formatAngle(_taper * 180 / math.pi),
    ),
    _ExtrudeAsk.direction =>
      _from == null ? s.promptExtrudeFrom : s.promptExtrudeTo,
    _ExtrudeAsk.path => s.promptExtrudePath,
    _ExtrudeAsk.height => s.promptExtrudeHeight(c.formatLength(_height)),
  };

  @override
  List<String> get keywords => selecting || _ask != _ExtrudeAsk.height
      ? const []
      : const ['Taper', 'Direction', 'Path'];

  @override
  bool get picksObjects => !selecting && _ask == _ExtrudeAsk.path;

  @override
  Offset? get base => _ask == _ExtrudeAsk.direction ? _from : null;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    _ask = switch (k) {
      'T' => _ExtrudeAsk.taper,
      'D' => _ExtrudeAsk.direction,
      _ => _ExtrudeAsk.path,
    };
    return true;
  }

  @override
  void point(Offset p) {
    switch (_ask) {
      case _ExtrudeAsk.direction:
        final from = _from;
        if (from == null) {
          _from = p;
          return;
        }
        _shift = p - from;
        _from = null;
        _ask = _ExtrudeAsk.height;
      case _ExtrudeAsk.path:
        final e = c.entityAt(p);
        if (e == null) return;
        if (e case CadLine(:final start, :final end) when start.z != end.z) {
          final m = _middle(), at = CadVec3(m.x, m.y, _z);
          final back = (end - at).length < (start - at).length;
          final way = back ? start - end : end - start;
          _raise(way.z, CadVec3(way.x / way.z, way.y / way.z));
        } else {
          _sweep(e, _middle());
        }
      default:
    }
  }

  @override
  bool value(double v) {
    if (selecting) return false;
    switch (_ask) {
      case _ExtrudeAsk.taper:
        if (v.abs() >= 90) return false;
        _taper = v * math.pi / 180;
        _ask = _ExtrudeAsk.height;
      case _ExtrudeAsk.height:
        if (v == 0) return false;
        c.extrudeHeight = v;
        _raise(v, CadVec3(_shift.dx / v, _shift.dy / v));
      default:
        return false;
    }
    return true;
  }

  void _raise(double height, CadVec3 lean) => _each(
    (o, _) => SolidFeature(
      kind: SolidKind.extrusion,
      sizes: {SolidSize.height: height, SolidSize.taper: _taper},
      lean: lean,
      outline: o.outline,
      holes: o.holes,
    ),
  );

  @override
  void enter() {
    if (selecting) {
      super.enter();
    } else if (_ask == _ExtrudeAsk.height) {
      value(_height);
    } else {
      _from = null;
      _ask = _ExtrudeAsk.height;
    }
  }
}

class RevolveCommand extends _OutlineCommand {
  RevolveCommand(super.c);

  Offset? _from, _to;
  bool _object = false;

  @override
  String get name => 'REVOLVE';

  @override
  String get selectedPrompt => _object
      ? s.promptAxisObject
      : _from == null
      ? s.promptAxisStart
      : _to == null
      ? s.promptAxisEnd
      : s.promptRevolveAngle(c.formatAngle(360));

  @override
  List<String> get keywords =>
      selecting || _object || _from != null ? const [] : const ['Object'];

  @override
  bool get picksObjects => _object;

  @override
  Offset? get base => selecting || _to != null ? null : _from;

  @override
  bool keyword(String k) {
    if (k != 'O' || keywords.isEmpty) return false;
    _object = true;
    return true;
  }

  @override
  void point(Offset p) {
    if (_object) {
      final e = c.entityAt(p);
      if (e == null) return;
      final line = curveAt(e, (p.dx, p.dy));
      if (line is! CadSegment) {
        c.note(s.promptAxisObject);
        return;
      }
      _from = Offset(line.x0, line.y0);
      _to = Offset(line.x1, line.y1);
      _object = false;
    } else if (_from == null) {
      _from = p;
    } else if (_to == null && p != _from) {
      _to = p;
    }
  }

  @override
  bool value(double v) {
    final from = _from, to = _to;
    if (to == null) return super.value(v);
    if (v == 0 || v.abs() > 360) return false;
    _each(
      (o, at) => SolidFeature(
        kind: SolidKind.revolution,
        sizes: {SolidSize.angle: v * math.pi / 180},
        outline: o.outline,
        holes: o.holes,
        axis: (
          CadVec3(from!.dx - at.x, from.dy - at.y),
          CadVec3(to.dx - at.x, to.dy - at.y),
        ),
      ),
    );
    return true;
  }

  @override
  void enter() => !selecting && _to != null ? value(360) : super.enter();
}

class SweepCommand extends _OutlineCommand {
  SweepCommand(super.c);

  /// The point of the outlines that goes along the path: their middle
  /// unless another is picked.
  CadVec3? _base;
  bool _askBase = false;

  @override
  String get name => 'SWEEP';

  @override
  String get selectedPrompt => _askBase ? s.promptBasePoint : s.promptSweepPath;

  @override
  List<String> get keywords =>
      selecting || _askBase ? const [] : const ['Base'];

  @override
  bool get picksObjects => !selecting && !_askBase;

  @override
  bool keyword(String k) {
    if (k != 'B' || keywords.isEmpty) return false;
    _askBase = true;
    return true;
  }

  @override
  void enter() {
    if (_askBase) {
      _askBase = false;
    } else {
      super.enter();
    }
  }

  @override
  void point(Offset p) {
    if (_askBase) {
      _base = _v(p);
      _askBase = false;
      return;
    }
    final e = c.entityAt(p);
    if (e == null) return;
    _sweep(e, _base ?? _middle());
  }
}

enum _HelixAsk { center, radius, topRadius, height, turns, pitch }

/// Draws a helix as a spline, which SWEEP takes for the helix it is.
class HelixCommand extends CadCommand with _MakesSolids {
  HelixCommand(super.c);

  static const _mostTurns = 500.0;

  var _ask = _HelixAsk.center;
  bool _diameter = false, _leftHand = false;
  Offset _center = Offset.zero;
  double _radius = 0, _topRadius = 0, _turns = 3;

  /// Where it starts, seen from the middle.
  double _angle = 0;

  /// How much each turn goes up, when that sets how many there are.
  double? _pitch;

  @override
  String get name => 'HELIX';

  @override
  bool get atHeight => true;

  double get _height => _pitch == null ? 2 * _radius : _pitch! * _turns;

  @override
  String get prompt => switch (_ask) {
    _HelixAsk.center => s.promptCenterPoint,
    _HelixAsk.radius => _diameter ? s.promptDiameter : s.promptRadius,
    _HelixAsk.topRadius =>
      _diameter
          ? s.promptHelixTopDiameter(c.formatLength(2 * _radius))
          : s.promptHelixTopRadius(c.formatLength(_radius)),
    _HelixAsk.height => s.promptHelixHeight(c.formatLength(_height)),
    _HelixAsk.turns => s.promptHelixTurns(_plain(_turns)),
    _HelixAsk.pitch => s.promptHelixPitch(
      c.formatLength(_pitch ?? _height / _turns),
    ),
  };

  static String _plain(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : '$v';

  @override
  List<String> get keywords => switch (_ask) {
    _HelixAsk.radius ||
    _HelixAsk.topRadius => [if (!_diameter) 'Diameter' else 'Radius'],
    _HelixAsk.height => [
      'Turns',
      'Pitch',
      _leftHand ? 'Right-hand' : 'Left-hand',
    ],
    _ => const [],
  };

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'D':
        _diameter = true;
      case 'R' when _ask != _HelixAsk.height:
        _diameter = false;
      case 'T':
        _ask = _HelixAsk.turns;
      case 'P':
        _ask = _HelixAsk.pitch;
      case 'L' || 'R':
        _leftHand = k == 'L';
    }
    return true;
  }

  @override
  Offset? get base =>
      _ask == _HelixAsk.radius || _ask == _HelixAsk.topRadius ? _center : null;

  @override
  void point(Offset p) {
    final from = p - _center;
    switch (_ask) {
      case _HelixAsk.center:
        _center = p;
        _ask = _HelixAsk.radius;
      case _HelixAsk.radius when from.distance > 0:
        _angle = from.direction;
        _setRadius(from.distance);
      case _HelixAsk.topRadius when from.distance > 0:
        _setRadius(from.distance);
      default:
    }
  }

  void _setRadius(double r) {
    if (_ask == _HelixAsk.radius) {
      _radius = r;
      _ask = _HelixAsk.topRadius;
    } else {
      _topRadius = r;
      _ask = _HelixAsk.height;
    }
  }

  @override
  bool value(double v) {
    switch (_ask) {
      case _HelixAsk.center:
        return false;
      case _HelixAsk.radius || _HelixAsk.topRadius:
        if (!(v > 0)) return false;
        _setRadius(_diameter ? v / 2 : v);
      case _HelixAsk.turns:
        if (!(v > 0) || v > _mostTurns) return false;
        _turns = v;
        _pitch = null;
        _ask = _HelixAsk.height;
      case _HelixAsk.pitch:
        if (!(v > 0)) return false;
        _pitch = v;
        _ask = _HelixAsk.height;
      case _HelixAsk.height:
        final turns = _pitch == null ? _turns : v / _pitch!;
        // Without a height it is a flat spiral, which needs two radii.
        if (v < 0 || v == 0 && (_topRadius == _radius || _pitch != null)) {
          return false;
        }
        if (turns > _mostTurns) {
          c.note(s.noteHelixTurns);
          return false;
        }
        c.addEntities([
          _make(_topRadius, v, turns),
        ], label: commandLabel(name, s));
        finish();
    }
    return true;
  }

  @override
  void enter() {
    switch (_ask) {
      case _HelixAsk.center || _HelixAsk.radius:
        super.enter();
      case _HelixAsk.topRadius:
        _setRadius(_radius);
      case _HelixAsk.height:
        value(_height);
      case _HelixAsk.turns || _HelixAsk.pitch:
        _ask = _HelixAsk.height;
    }
  }

  CadSpline _make(double topRadius, double height, double turns) {
    final x = CadVec3(math.cos(_angle), math.sin(_angle));
    final up = Frame3.world.z;
    final curve = Coil(
      radius: _radius,
      topRadius: topRadius,
      height: height,
      turns: turns,
      leftHand: _leftHand,
    ).curve(Frame3(_v(_center), x, up.cross(x), up)).spline;
    return CadSpline(
      c.newProps,
      degree: curve.degree,
      knots: curve.knots,
      controlPoints: curve.poles,
    );
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    CadEntity ring(double r) =>
        CadCircle(c.newProps, center: _v(_center), radius: r);
    final far = (cursor - _center).distance;
    return switch (_ask) {
      _HelixAsk.center => const [],
      _HelixAsk.radius => [if (far > 0) ring(far)],
      _HelixAsk.topRadius => [ring(_radius), if (far > 0) ring(far)],
      // Many turns look the same in plan and take long to draw.
      _ => [_make(_topRadius, _height, math.min(_turns, 10))],
    };
  }
}

class LoftCommand extends CadCommand with _MakesSolids {
  LoftCommand(super.c);

  /// The outlines from the lowest up, and what each was picked from. A tip
  /// is a single point.
  final _sections = <(Loop, CadEntity?)>[];
  final _heights = <double>[];
  bool _tip = false, _asking = false;

  /// Whether the sides are curved, and whether they start and end square to
  /// the outlines then.
  bool _smooth = false, _square = false;

  @override
  String get name => 'LOFT';

  double get _step => _heights.length > 1
      ? _heights.last - _heights[_heights.length - 2]
      : c.extrudeHeight ?? 10 * _mm;

  @override
  String get prompt => _asking
      ? s.promptLoftHeight('${_heights.length + 1}', c.formatLength(_step))
      : _tip
      ? s.promptLoftTip
      : s.promptLoftSection;

  @override
  List<String> get keywords => _asking || _tip || _ended
      ? const []
      : [
          'Point',
          _smooth ? 'Straight' : 'Smooth',
          if (_smooth) _square ? 'Free' : 'Normal',
          if (_sections.isNotEmpty) 'Undo',
        ];

  /// A tip above the others is the last.
  bool get _ended => _sections.length > 1 && _sections.last.$2 == null;

  @override
  bool get picksObjects => !_asking && !_tip;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'P':
        _tip = true;
      case 'S':
        _smooth = !_smooth;
      case 'N' || 'F':
        _square = k == 'N';
      default:
        _sections.removeLast();
        _show();
    }
    return true;
  }

  void _show() => c.select([for (final (_, e) in _sections) ?e]);

  @override
  void point(Offset p) {
    if (_asking) return;
    if (_tip) {
      _sections.add(([CadPolylineVertex(p.dx, p.dy)], null));
      _tip = false;
      if (_sections.length > 1) _settleHeights();
      return;
    }
    final e = c.entityAt(p);
    if (e == null || _sections.any((s) => identical(s.$2, e))) return;
    final loop = outlinesOf([e]).loops.firstOrNull;
    if (loop == null) {
      c.note(s.noteNeedsOutline);
      return;
    }
    _sections.add((loop, e));
    _show();
  }

  /// Outlines drawn at different heights stay there. Those of a flat
  /// drawing are asked how far apart they go.
  void _settleHeights() {
    final drawn = [
      for (final (_, e) in _sections)
        if (e != null) _MakesSolids._heightOf(e),
    ];
    final climbs = [
      for (var i = 1; i < drawn.length; i++) drawn[i] > drawn[i - 1],
    ].every((up) => up);
    if (drawn.length == _sections.length && climbs) {
      _heights.addAll([for (final z in drawn) z - drawn.first]);
      _make();
    } else {
      _heights.add(0);
      _asking = true;
    }
  }

  @override
  bool value(double v) {
    if (!_asking || v <= 0) return false;
    _heights.add(_heights.last + v);
    if (_heights.length == _sections.length) _make();
    return true;
  }

  void _make() {
    final at = lowerLeft([for (final (loop, _) in _sections) loop]);
    final first = _sections.first.$2;
    final made = _addSolids([
      (
        SolidFeature(
          kind: SolidKind.loft,
          sizes: const {},
          sections: [
            for (final (i, (loop, _)) in _sections.indexed)
              (outline: movedLoop(loop, at), height: _heights[i]),
          ],
          smooth: _smooth,
          upright: (_smooth && _square, _smooth && _square),
        ),
        CadVec3(at.x, at.y, first == null ? 0 : _MakesSolids._heightOf(first)),
      ),
    ]);
    if (!made) c.clearSelection();
    finish();
  }

  @override
  void enter() {
    if (_asking) {
      value(_step);
    } else if (_tip) {
      _tip = false;
    } else if (_sections.length > 1) {
      _settleHeights();
    } else {
      c.clearSelection();
      finish();
    }
  }
}

enum _RuledAsk { outlines, height, thickness, radius }

/// SMRULED: a sheet bent between two outlines, put into the drawing as a
/// sheet metal part that stands on the lower one.
class RuledShellCommand extends CadCommand with _MakesSolids {
  RuledShellCommand(super.c);

  final _outlines = <({Loop path, bool closed, CadEntity from})>[];
  _RuledAsk _ask = _RuledAsk.outlines;

  late double _thickness = 2 * _mm;

  /// Inside the bends; as thick as the sheet when null.
  double? _radius;

  /// Whether the outlines are the outer side of the sheet.
  bool _outside = false;

  @override
  String get name => 'SMRULED';

  double get _height => c.extrudeHeight ?? 100 * _mm;

  @override
  String get prompt => switch (_ask) {
    _RuledAsk.outlines =>
      _outlines.isEmpty ? s.promptRuledLower : s.promptRuledUpper,
    _RuledAsk.height => s.promptRuledHeight(c.formatLength(_height)),
    _RuledAsk.thickness => s.promptRuledThickness(c.formatLength(_thickness)),
    _RuledAsk.radius => s.promptRuledRadius(
      c.formatLength(_radius ?? _thickness),
    ),
  };

  @override
  List<String> get keywords => _ask != _RuledAsk.outlines
      ? const []
      : [
          'Thickness',
          'Radius',
          _outside ? 'Inside' : 'Outside',
          if (_outlines.isNotEmpty) 'Undo',
        ];

  @override
  bool get picksObjects => _ask == _RuledAsk.outlines;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'T':
        _ask = _RuledAsk.thickness;
      case 'R':
        _ask = _RuledAsk.radius;
      case 'I' || 'O':
        _outside = k == 'O';
      default:
        _outlines.removeLast();
        _show();
    }
    return true;
  }

  void _show() => c.select([for (final o in _outlines) o.from]);

  @override
  void point(Offset p) {
    if (_ask != _RuledAsk.outlines) return;
    final e = c.entityAt(p);
    if (e == null || _outlines.any((o) => identical(o.from, e))) return;
    final found = sweepPathOf(e);
    if (found == null || hasSplines(found.path)) {
      c.note(s.noteRuledOutline);
      return;
    }
    if (_outlines.any((o) => o.closed != found.closed)) {
      c.note(s.noteRuledMixed);
      return;
    }
    _outlines.add((path: found.path, closed: found.closed, from: e));
    _show();
    if (_outlines.length < 2) return;
    // Drawn at different heights they stay there. Those of a flat drawing are
    // asked how far apart they go.
    final [a, b] = [for (final o in _outlines) _MakesSolids._heightOf(o.from)];
    if (a == b) {
      _ask = _RuledAsk.height;
      return;
    }
    if (b < a) _outlines.add(_outlines.removeAt(0));
    _make((b - a).abs());
  }

  @override
  bool value(double v) {
    switch (_ask) {
      case _RuledAsk.outlines:
        return false;
      case _RuledAsk.height:
        if (v <= 0) return false;
        _make(v);
      case _RuledAsk.thickness:
        if (v <= 0) return false;
        _thickness = v;
        _ask = _RuledAsk.outlines;
      case _RuledAsk.radius:
        if (v < 0) return false;
        _radius = v;
        _ask = _RuledAsk.outlines;
    }
    return true;
  }

  @override
  void enter() {
    switch (_ask) {
      case _RuledAsk.outlines:
        c.clearSelection();
        finish();
      case _RuledAsk.height:
        value(_height);
      case _RuledAsk.thickness || _RuledAsk.radius:
        _ask = _RuledAsk.outlines;
    }
  }

  void _make(double height) {
    final [low, high] = _outlines;
    final at = lowerLeft([low.path, high.path]);
    try {
      final shell = RuledShell(
        bottom: movedLoop(low.path, at),
        top: movedLoop(high.path, at),
        height: height,
        closed: low.closed,
        outside: _outside,
        gap: _mm,
      );
      final history = SheetHistory.of(
        SheetMetalPart(
          outline: shell.bottom,
          thickness: _thickness,
          radius: _radius,
          // As new parts have.
          rule: const KFactorRule(0.4),
          shell: shell,
        ),
      );
      final source = PartSource.sheetHistory(history, units: c.drawing.units);
      var name = '';
      for (var i = 1; name.isEmpty || c.drawing.block(name) != null; i++) {
        name = 'PART$i';
      }
      final block = source.block(name)!;
      final insert = CadInsert(
        c.newProps,
        block: name,
        position: CadVec3(at.x, at.y, _MakesSolids._heightOf(low.from)),
      );
      c.session.change(
        c.entities,
        add: [insert],
        blocks: [block],
        label: commandLabel(this.name, s),
      );
      c.select([insert]);
    } on SheetMetalException catch (e) {
      c.note(s.noteSolidFailed(e.message));
      c.clearSelection();
    }
    finish();
  }
}

/// UNION, SUBTRACT and INTERSECT: one solid from those of several parts. It
/// takes the place of the first, and the others go.
class CombineSolidsCommand extends _SelectionCommand {
  CombineSolidsCommand(super.c, this.kind);

  final SolidKind kind;

  /// What to cut from, once that is picked.
  List<PlacedDesign>? _from;

  @override
  String get name => switch (kind) {
    SolidKind.subtraction => 'SUBTRACT',
    SolidKind.intersection => 'INTERSECT',
    _ => 'UNION',
  };

  @override
  String get prompt =>
      c.selectionPrompt ??
      switch (kind) {
        SolidKind.subtraction when _from != null => s.promptSolidsToCutAway,
        SolidKind.subtraction => s.promptPartsToCutFrom,
        _ => s.promptSolidsToCombine,
      };

  @override
  String get selectedPrompt => '';

  /// Only parts, as the outlines they were made from lie on their edges.
  @override
  bool canPick(CadEntity e) =>
      e is CadInsert && c.drawing.block(e.block)?.source != null;

  /// The parts picked, with a note when something was that can't be used.
  /// Solids can be joined to sheet metal and cut out of it.
  List<PlacedDesign> _picked() {
    final sheets = kind != SolidKind.intersection && _from == null;
    final before = {for (final p in _from ?? const []) p.insert};
    final found = [
      for (final e in c.selection)
        if (!before.contains(e))
          switch (e is CadInsert ? PlacedDesign.of(c.drawing, e) : null) {
            PlacedSheet() when !sheets => null,
            final p => p,
          },
    ];
    final parts = [...found.nonNulls];
    final others = found.length - parts.length;
    if (others > 0) c.note(s.noteNotSolids(others));
    final sheet = parts.whereType<PlacedSheet>().firstOrNull;
    if (sheet == null || parts.length == 1) return parts;
    if (kind == SolidKind.union) {
      final solids = parts.whereType<PlacedSolids>();
      if (solids.length < parts.length - 1) c.note(s.noteSheetJoinAlone);
      return [sheet, ...solids];
    }
    c.note(s.noteSheetAlone);
    return [sheet];
  }

  void _again() {
    c.clearSelection();
    _selecting = true;
  }

  @override
  void begin() {
    final picked = _picked();
    final from = _from;
    if (kind == SolidKind.subtraction && from == null) {
      if (picked.isNotEmpty) _from = picked;
      return _again();
    }
    final solids = [...picked.whereType<PlacedSolids>()];
    final sheet = [if (from == null) ...picked.whereType<PlacedSheet>()];
    if (sheet.isNotEmpty && solids.isNotEmpty) {
      if (_combine([...sheet, ...solids], const [])) {
        c.clearSelection();
        finish();
      } else {
        _again();
      }
      return;
    }
    if (from == null
        ? solids.fold(0, (n, p) => n + p.solids.length) < 2
        : picked.isEmpty) {
      c.note(s.noteNeedsSolids);
      return _again();
    }
    if (_combine(from ?? solids, from == null ? const [] : solids)) {
      c.clearSelection();
      finish();
    } else {
      _from = null;
      _again();
    }
  }

  bool _combine(List<PlacedDesign> parts, List<PlacedSolids> tools) {
    final d = c.drawing;
    final first = parts.first.insert;
    final old = d.block(first.block)!;
    // Where the part is shown again it stays as it is.
    final alone = timesShown(d, old.name) == 1;
    try {
      final source = switch (parts.first) {
        final PlacedSheet sheet when kind == SolidKind.union => joinToSheetPart(
          sheet,
          [...parts.whereType<PlacedSolids>()],
          separate: !alone,
        ),
        final PlacedSheet sheet => cutSheetPart(sheet, tools, separate: !alone),
        PlacedSolids() => combineParts(
          kind,
          [...parts.whereType<PlacedSolids>()],
          tools: tools,
          separate: !alone,
        ),
      };
      final CadInsert? now;
      final List<CadBlock> blocks;
      var elsewhere = const <List<CadEntity>, Map<CadEntity, CadEntity>>{};
      if (alone) {
        final change = changePart(d, source, builders: workshopBuilders(d));
        now = null;
        blocks = change.blocks;
        elsewhere = change.replace;
      } else {
        final (copy, made) = _ownCopy(d, first, source);
        now = copy;
        blocks = [made];
      }
      final gone = [
        for (final p in [...parts.skip(1), ...tools]) p.insert,
      ];
      final label = commandLabel(name, s);
      if (gone.isEmpty && now == null) {
        c.session.redefine(blocks, replace: elsewhere, label: label);
      } else {
        c.session.change(
          c.entities,
          replace: {first: ?now},
          remove: gone,
          blocks: blocks,
          elsewhere: elsewhere,
          label: label,
        );
      }
    } on SolidException catch (e) {
      c.note(s.noteSolidFailed(e.message));
      return false;
    } on SheetMetalException catch (e) {
      c.note(s.noteSolidFailed(e.message));
      return false;
    }
    return true;
  }
}

/// PRESSPULL: takes hold of a flat face of a solid and pulls it out or pushes
/// it in, which is a step of the solid's history from then on. The face is
/// clicked, or given by a point of it; without a height it is the top one
/// there. How far is clicked or typed, below zero to push.
class PressPullCommand extends CadCommand with _PicksFaces {
  PressPullCommand(super.c, {PartFace? face, this.then}) {
    if (face != null) {
      final corner = face.lines.first;
      _take(face, (corner.first + corner[corner.length ~/ 2]) * 0.5);
    }
  }

  /// Told what shows the part once a face has been pulled.
  final void Function(CadInsert)? then;

  (PartFace, CadVec3 at, CadVec3 normal)? _held;

  @override
  String get name => 'PRESSPULL';

  @override
  String get prompt => _held == null ? s.promptPullFace : s.promptPullDistance;

  @override
  bool get picksSurface => _held == null && c.lens != null;

  @override
  bool get picksInside => _held == null;

  @override
  bool get inSpace => _held != null;

  /// Tells a height that was typed from none.
  @override
  double? get restHeight => _held == null ? double.nan : null;

  @override
  CadVec3? get baseInSpace => _held?.$2;

  @override
  Offset? get base => switch (_held) {
    (_, final at, _) => Offset(at.x, at.y),
    null => null,
  };

  @override
  CadHold? get hold => switch (_held) {
    (_, final at, final normal) => CadLineHold(at, normal),
    null => null,
  };

  void _take(PartFace face, CadVec3 at) {
    final normal = face.normal;
    if (normal == null) {
      c.note(s.notePullFlat);
    } else {
      _held = (face, at, normal);
    }
  }

  @override
  void surface(CadSceneHit hit) {
    final found = _faceHit(hit, none: s.notePullFlat, sheet: s.notePullSheet);
    if (found != null) _take(found.$1, found.$2);
  }

  @override
  void point(Offset p) {
    if (_held case (final face, final at, final normal)?) {
      _pull(face, (CadVec3(p.dx, p.dy, c.height) - at).dot(normal));
    } else if (_faceAt(p) case (final face, final at)?) {
      _take(face, at);
    }
  }

  @override
  bool value(double v) {
    final held = _held;
    if (held == null) return false;
    _pull(held.$1, v);
    return true;
  }

  void _pull(PartFace face, double by) {
    if (by == 0) return;
    final insert = _remake(
      face,
      ({required separate}) => face.pulled(by, separate: separate),
    );
    if (insert == null) return;
    finish();
    then?.call(insert);
  }

  @override
  String? readout(Offset cursor) => switch ((_held, c.pointer.value)) {
    ((_, final at, final normal)?, final p?) => c.formatLength(
      (p.inSpace - at).dot(normal),
    ),
    _ => null,
  };

  /// The face at the pointer, or where the held one goes.
  @override
  List<CadEntity> preview(Offset cursor) {
    final p = c.pointer.value;
    if (_held case (final face, final at, final normal)?) {
      final by = normal * ((p?.inSpace ?? at) - at).dot(normal);
      return [
        for (final l in face.lines) ..._drawn(l, by),
        for (final v in face.corners)
          CadLine(c.newProps, start: v, end: v + by),
      ];
    }
    final face = _pointed;
    if (face == null || face.normal == null) return const [];
    return [for (final l in face.lines) ..._drawn(l, CadVec3.zero)];
  }
}

/// SHELL: hollows a solid out, which is a step of its history from then on.
/// Click the faces to leave open, each again to close it, or give a point of
/// each; without a height it is the top one there. Then type how thick the
/// walls are, below zero for walls round the outside.
class ShellCommand extends CadCommand with _PicksFaces {
  ShellCommand(
    super.c, {
    PartFace? face,
    Iterable<PartFace> openings = const [],
    this.then,
  }) {
    if (face != null) _take(face);
    openings.forEach(_take);
  }

  /// Told what shows the part once it is hollowed out.
  final void Function(CadInsert)? then;

  /// A face of the solid, which says which one it is.
  PartFace? _on;

  /// The faces to leave open.
  final _open = <PartFace>[];

  @override
  String get name => 'SHELL';

  @override
  String get prompt => _on == null
      ? s.promptShellFaces
      : s.promptShellWall(c.formatLength(_wall));

  @override
  List<String> get keywords => _open.isEmpty ? const [] : const ['Closed'];

  double get _wall => c.shellThickness ?? 2 * unitsPerMm(c.drawing.units);

  @override
  bool get picksSurface => c.lens != null;

  @override
  bool get picksInside => true;

  /// Tells a height that was typed from none.
  @override
  double? get restHeight => double.nan;

  void _take(PartFace face) {
    final on = _on ??= face;
    if (!identical(on.part.insert, face.part.insert) ||
        on.solid != face.solid) {
      return c.note(s.noteShellOther);
    }
    final had = _open.length;
    _open.removeWhere((f) => f.whole.contains(face.face));
    if (_open.length == had) _open.add(face);
  }

  @override
  void surface(CadSceneHit hit) {
    final found = _faceHit(hit, none: s.notePullNone, sheet: s.noteShellSheet);
    if (found != null) _take(found.$1);
  }

  @override
  void point(Offset p) {
    if (_faceAt(p) case (final face, _)?) _take(face);
  }

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    _open.clear();
    return true;
  }

  @override
  void enter() => _on == null ? finish() : _hollow(_wall);

  @override
  bool value(double v) {
    if (_on == null) return false;
    _hollow(v);
    return true;
  }

  void _hollow(double wall) {
    final on = _on!;
    final insert = _remake(
      on,
      ({required separate}) => on.hollowed(
        [for (final f in _open) ...f.whole],
        wall,
        separate: separate,
      ),
    );
    if (insert == null) return;
    c.shellThickness = wall;
    finish();
    then?.call(insert);
  }

  /// The open faces, and the one at the pointer.
  @override
  List<CadEntity> preview(Offset cursor) => [
    for (final f in [..._open, ?_pointed])
      for (final l in f.lines) ..._drawn(l, CadVec3.zero),
  ];
}

/// Picks faces of the solids in the drawing, and changes the parts they are
/// on.
mixin _PicksFaces on CadCommand {
  /// The solids that show. With [insert], only those of that one.
  Iterable<PlacedSolids> _solids([CadInsert? insert]) => [
    for (final e in insert == null ? c.entities : [insert])
      if (e is CadInsert && (insert != null || c.isLayerVisible(e.props.layer)))
        if (_designs[e] ??= PlacedDesign.of(c.drawing, e)
            case final PlacedSolids p)
          p,
  ];

  /// Worked out once, as the pointer passes over them many times.
  final _designs = Map<CadInsert, PlacedDesign?>.identity();

  /// The face of a solid that was clicked, and where on it that is. Says so
  /// when there is [none], when that is a [sheet] metal part, and when the
  /// part belongs to another file.
  (PartFace, CadVec3)? _faceHit(
    CadSceneHit hit, {
    required String none,
    required String sheet,
  }) {
    final insert = hit.place?.path.first ?? hit.item.source;
    var why = none;
    if (insert is CadInsert) {
      if (_isLinked(insert)) {
        why = s.notePullLinked;
      } else if (PartFace.near(_solids(insert), hit.point) case final found?) {
        return found;
      } else if (PlacedDesign.of(c.drawing, insert) is PlacedSheet) {
        why = sheet;
      }
    }
    c.note(why);
    return null;
  }

  /// The face at [p], the top one where no height is given. Says why there is
  /// none.
  (PartFace, CadVec3)? _faceAt(Offset p) {
    final z = c.height;
    final own = _solids().where((s) => !_isLinked(s.insert));
    final found = z.isNaN
        ? PartFace.above(own, p.dx, p.dy)
        : PartFace.near(own, CadVec3(p.dx, p.dy, z));
    if (found == null ||
        !z.isNaN &&
            (found.$2 - CadVec3(p.dx, p.dy, z)).length >
                unitsPerMm(c.drawing.units)) {
      c.note(s.notePullNone);
      return null;
    }
    return found;
  }

  bool _isLinked(CadInsert e) => c.drawing.block(e.block)?.fromXref ?? false;

  /// The face at the pointer in the 3D view.
  PartFace? get _pointed {
    final screen = c.pointer.value?.screen, lens = c.lens;
    if (screen == null || lens == null) return null;
    final hit = lens.pick(screen, reach: c.pickRadius);
    final insert = hit?.place?.path.first ?? hit?.item.source;
    if (hit == null || insert is! CadInsert) return null;
    return PartFace.near(_solids(insert), hit.point)?.$1;
  }

  /// Puts what [make] makes in place of the part that [face] is on, and gives
  /// what shows it now. Null when it can't be made, which it says.
  CadInsert? _remake(
    PartFace face,
    PartSource Function({required bool separate}) make,
  ) {
    final d = c.drawing;
    final insert = face.part.insert;
    final label = commandLabel(name, s);
    try {
      // Where the part is shown again it stays as it is.
      if (timesShown(d, d.block(insert.block)!.name) == 1) {
        final change = changePart(
          d,
          make(separate: false),
          builders: workshopBuilders(d),
        );
        c.session.redefine(
          change.blocks,
          replace: change.replace,
          label: label,
        );
        return insert;
      }
      final (now, block) = _ownCopy(d, insert, make(separate: true));
      c.session.change(
        c.entities,
        replace: {insert: now},
        blocks: [block],
        label: label,
      );
      return now;
    } on SolidException catch (e) {
      c.note(s.noteSolidFailed(e.message));
      return null;
    }
  }

  Iterable<CadEntity> _drawn(List<CadVec3> line, CadVec3 by) => [
    for (var i = 1; i < line.length; i++)
      CadLine(c.newProps, start: line[i - 1] + by, end: line[i] + by),
  ];
}

/// [insert] showing [source] in a block of its own in [d], and that block.
(CadInsert, CadBlock) _ownCopy(
  CadDrawing d,
  CadInsert insert,
  PartSource source,
) {
  var i = 1;
  while (d.block('PART$i') != null) {
    i++;
  }
  final old = d.block(insert.block)!;
  final made = source.block(
    'PART$i',
    props: old.entities.firstOrNull?.props ?? const CadEntityProps(),
    basePoint: old.basePoint,
  )!;
  return (
    CadInsert(
      insert.props,
      block: made.name,
      position: insert.position,
      scale: insert.scale,
      rotation: insert.rotation,
      normal: insert.normal,
      attributes: insert.attributes,
    ),
    made,
  );
}
