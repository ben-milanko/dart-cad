part of 'cad_commands.dart';

enum _LengthenBy { delta, percent, total, dynamic }

/// LENGTHEN: how to change the length, then objects at the end to move,
/// one after the other. Before that is chosen, a click tells the length.
class LengthenCommand extends CadCommand {
  LengthenCommand(super.c);

  _LengthenBy? _by;

  /// The amount for [_by]; an angle in radians when [_angle].
  double? _amount;
  bool _angle = false;
  int _made = 0;

  /// The object whose end follows the cursor, and where it was picked.
  (CadEntity, Offset)? _dragged;

  @override
  String get name => 'LENGTHEN';

  bool get _asking =>
      _by != null && _by != _LengthenBy.dynamic && _amount == null;

  @override
  String get prompt {
    if (_dragged != null) return s.promptLengthenEnd;
    if (!_asking) {
      return _by == null ? s.promptLengthenFirst : s.promptLengthenSelect;
    }
    return switch (_by!) {
      _LengthenBy.delta =>
        _angle ? s.promptLengthenDeltaAngle : s.promptLengthenDelta,
      _LengthenBy.percent => s.promptLengthenPercent,
      _ => _angle ? s.promptLengthenTotalAngle : s.promptLengthenTotal,
    };
  }

  @override
  List<String> get keywords => _dragged != null
      ? const []
      : _by == null
      ? const ['Delta', 'Percent', 'Total', 'Dynamic']
      : !_asking
      ? [if (_made > 0) 'Undo']
      : _by == _LengthenBy.percent || _angle
      ? const []
      : const ['Angle'];

  @override
  String keyFor(String name) => switch (name) {
    'Delta' => 'DE',
    'Dynamic' => 'DY',
    _ => super.keyFor(name),
  };

  @override
  bool get picksObjects => !_asking && _dragged == null;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'DE':
        _by = _LengthenBy.delta;
      case 'P':
        _by = _LengthenBy.percent;
      case 'T':
        _by = _LengthenBy.total;
      case 'DY':
        _by = _LengthenBy.dynamic;
      case 'A':
        _angle = true;
      case 'U':
        c.session.undo();
        _made--;
    }
    return true;
  }

  @override
  bool value(double v) {
    if (!_asking || v == 0 || (v < 0 && _by != _LengthenBy.delta)) return false;
    _amount = _angle ? v * math.pi / 180 : v;
    return true;
  }

  /// [e] as a pick at [p] would leave it, or null when it can't.
  CadEntity? _changed(CadEntity e, Offset p) {
    final now = lengthToChange(e), amount = _amount;
    if (now == null || amount == null || (_angle && e is! CadArc)) return null;
    final by = _angle ? amount * (e as CadArc).radius : amount;
    return lengthenEntity(
      e,
      (p.dx, p.dy),
      switch (_by!) {
        _LengthenBy.delta => now + by,
        _LengthenBy.percent => now * by / 100,
        _ => by,
      },
    );
  }

  CadEntity? _draggedTo(Offset p) {
    final (e, at) = _dragged!;
    final pick = (at.dx, at.dy);
    final length = lengthReaching(e, pick, (p.dx, p.dy));
    return length == null ? null : lengthenEntity(e, pick, length);
  }

  void _apply(CadEntity old, CadEntity? next) {
    if (next == null) {
      c.note(s.noteLengthenFailed);
      return;
    }
    c.replaceEntity(old, next, label: s.commandLengthen);
    _made++;
  }

  @override
  void point(Offset p) {
    if (_asking) return;
    final dragged = _dragged;
    if (dragged != null) {
      _apply(dragged.$1, _draggedTo(p));
      _dragged = null;
      c.clearSelection();
      return;
    }
    final e = c.entityAt(p);
    if (e == null) return;
    final length = pathOf(e)?.length;
    if (_by == null && length != null) {
      final text = c.formatMeasurement(length);
      c.note(
        e is CadArc
            ? s.noteArcLength(
                text,
                c.formatAngle(length / e.radius * 180 / math.pi),
              )
            : s.noteLength(text),
      );
    } else if (lengthToChange(e) == null || (_angle && e is! CadArc)) {
      c.note(_angle ? s.noteLengthenArcsOnly : s.noteLengthenUnsupported);
    } else if (_by == _LengthenBy.dynamic) {
      _dragged = (e, p);
      c.select([e]);
    } else {
      _apply(e, _changed(e, p));
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    if (_dragged != null) return [?_draggedTo(cursor)];
    if (_amount == null) return const [];
    final e = c.entityAt(cursor);
    return e == null ? const [] : [?_changed(e, cursor)];
  }
}

/// DIVIDE puts points between equal parts of an object, MEASURE puts one
/// every so far along it.
class DivideCommand extends CadCommand {
  DivideCommand(super.c, {this.measure = false});

  /// A shorter step than this many fit in is taken for a slip.
  static const maxPoints = 32767;

  final bool measure;
  (CadEntity, Offset)? _source;

  @override
  String get name => measure ? 'MEASURE' : 'DIVIDE';

  @override
  String get prompt => _source == null
      ? (measure ? s.promptMeasureSelect : s.promptDivideSelect)
      : (measure ? s.promptMeasureStep : s.promptDivideCount);

  @override
  bool get picksObjects => _source == null;

  @override
  void point(Offset p) {
    if (_source != null) return;
    final e = c.entityAt(p);
    if (e == null) return;
    if (pathOf(e) == null) {
      c.note(s.noteDivideUnsupported);
      return;
    }
    _source = (e, p);
    c.select([e]);
  }

  @override
  bool value(double v) {
    final source = _source;
    if (source == null) return false;
    final (e, at) = source;
    final List<CadVec3>? points;
    if (measure) {
      if (v <= 0 || pathOf(e)!.length / v > maxPoints) return false;
      points = measureEntity(e, v, (at.dx, at.dy));
    } else {
      if (v < 2 || v > maxPoints) return false;
      points = divideEntity(e, v.round());
    }
    // Points are small, so they stay selected to show where they are.
    c.clearSelection();
    c.addEntities(
      [for (final p in points!) CadPoint(c.newProps, position: p)],
      label: commandLabel(name, s),
      select: true,
    );
    c.note(s.notePointsAdded(points.length));
    finish();
    return true;
  }
}

/// ALIGN: up to three pairs of points, each on the objects and where it is
/// to go. After two pairs the objects can also be scaled to fit.
class AlignCommand extends _SelectionCommand {
  AlignCommand(super.c);

  final _from = <Offset>[], _to = <Offset>[];
  bool _askScale = false;

  @override
  String get name => 'ALIGN';

  @override
  String get selectedPrompt => _askScale
      ? s.promptAlignScale
      : _from.length > _to.length
      ? switch (_to.length) {
          0 => s.promptAlignTo1,
          1 => s.promptAlignTo2,
          _ => s.promptAlignTo3,
        }
      : switch (_from.length) {
          0 => s.promptAlignFrom1,
          1 => s.promptAlignFrom2,
          _ => s.promptAlignFrom3,
        };

  @override
  List<String> get keywords => _askScale ? const ['Yes', 'No'] : const [];

  @override
  Offset? get base =>
      !selecting && _from.length > _to.length ? _from.last : null;

  static List<(double, double)> _pairs(Iterable<Offset> ps) => [
    for (final p in ps) (p.dx, p.dy),
  ];

  CadMatrix? _matrix({bool scale = false, Offset? last}) => alignment(
    _pairs(_from.take(_to.length + (last == null ? 0 : 1))),
    _pairs([..._to, ?last]),
    scale: scale,
  );

  void _apply({bool scale = false}) {
    final m = _matrix(scale: scale);
    if (m != null) c.transformSelection(m, label: s.commandAlign);
    finish();
  }

  @override
  void point(Offset p) {
    if (_askScale) return;
    if (_from.length == _to.length) {
      // The same point again gives no direction.
      if (!_from.contains(p)) _from.add(p);
      return;
    }
    if (_to.contains(p)) return;
    _to.add(p);
    if (_to.length == 3) _apply();
  }

  @override
  bool keyword(String k) {
    if (!_askScale || (k != 'Y' && k != 'N')) return false;
    _apply(scale: k == 'Y');
    return true;
  }

  @override
  void enter() {
    if (selecting || _to.isEmpty) return super.enter();
    if (_askScale || _to.length == 1) {
      _apply();
    } else {
      // A third point without its partner is left out.
      _from.length = 2;
      _askScale = true;
    }
  }

  @override
  CadMatrix? previewMatrix(Offset cursor) {
    if (_from.isEmpty) return null;
    if (_from.length > _to.length) return _matrix(last: cursor);
    return _matrix();
  }

  @override
  List<CadEntity> preview(Offset cursor) => [
    for (final (i, p) in _from.indexed)
      CadLine(
        c.newProps,
        start: _v(p),
        end: _v(i < _to.length ? _to[i] : cursor),
      ),
  ];
}
