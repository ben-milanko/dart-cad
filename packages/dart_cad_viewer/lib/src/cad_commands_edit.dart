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

  /// Inserts this block instead of points, turned along the object when
  /// [_along], once that is answered.
  CadBlock? _block;
  bool _naming = false;
  bool? _along;

  @override
  String get name => measure ? 'MEASURE' : 'DIVIDE';

  /// What can be inserted here: a block being edited can't have itself
  /// inside.
  late final List<CadBlock> _blocks = [
    for (final b in insertableBlocks(c.drawing))
      if (!c.wouldNest([
        CadInsert(c.newProps, block: b.name, position: CadVec3.zero),
      ]))
        b,
  ];

  bool get _askingAlong => _block != null && _along == null;

  @override
  String get prompt => _source == null
      ? (measure ? s.promptMeasureSelect : s.promptDivideSelect)
      : _naming
      ? s.promptInsertName
      : _askingAlong
      ? s.promptBlocksAlong
      : (measure ? s.promptMeasureStep : s.promptDivideCount);

  @override
  List<String> get keywords => _source == null || _naming
      ? const []
      : _askingAlong
      ? const ['Yes', 'No']
      : [if (_block == null) 'Block'];

  @override
  List<String> get options =>
      _naming ? [for (final b in _blocks.take(30)) b.name] : super.options;

  @override
  bool get acceptsText => _naming;

  @override
  bool get picksObjects => _source == null;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    if (k != 'B') {
      _along = k == 'Y';
    } else if (_blocks.isEmpty) {
      c.note(s.noteNoBlocks);
    } else {
      _naming = true;
    }
    return true;
  }

  @override
  void text(String t) {
    final n = t.trim();
    if (n.isNotEmpty) {
      _block = _blocks
          .where((b) => b.name.toUpperCase() == n.toUpperCase())
          .firstOrNull;
      if (_block == null) {
        c.note(s.noteNoSuchBlock(n));
        return;
      }
    }
    _naming = false;
  }

  @override
  void enter() => _askingAlong ? _along = true : finish();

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
    if (source == null || _naming || _askingAlong) return false;
    final (e, at) = source;
    final List<CadMark>? marks;
    if (measure) {
      if (v <= 0 || pathOf(e)!.length / v > maxPoints) return false;
      marks = measureEntity(e, v, (at.dx, at.dy));
    } else {
      if (v < 2 || v > maxPoints) return false;
      marks = divideEntity(e, v.round());
    }
    final block = _block;
    // Points are small, so they stay selected to show where they are.
    c.clearSelection();
    c.addEntities(
      [
        for (final m in marks!)
          block == null
              ? CadPoint(c.newProps, position: m.at)
              : insertOf(
                  block,
                  c.newProps,
                  position: m.at,
                  rotation: _along! ? m.angle : 0,
                ),
      ],
      label: commandLabel(name, s),
      select: true,
    );
    if (block != null) c.lastInserted = block.name;
    c.note(
      block == null
          ? s.notePointsAdded(marks.length)
          : s.noteBlocksAdded(marks.length),
    );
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

enum _PeditAsk { pick, several, option, join, width, add, place, remove }

/// PEDIT: changes polylines, and lines and arcs, which become polylines.
/// Options follow each other until Enter; with Multiple they change all
/// the selected ones.
class PeditCommand extends CadCommand {
  PeditCommand(super.c);

  var _ask = _PeditAsk.pick;

  /// The objects being edited, each with what Fit or Spline was made from,
  /// which Decurve goes back to.
  var _items = <(CadEntity, CadPolyline?)>[];

  /// [_items] before each change.
  final _before = <List<(CadEntity, CadPolyline?)>>[];

  /// The object getting a vertex, how it looks with it and which it is.
  (int, CadPolyline, int)? _adding;

  @override
  String get name => 'PEDIT';

  @override
  bool get selecting => _ask == _PeditAsk.several || _ask == _PeditAsk.join;

  @override
  bool get picksObjects =>
      _ask == _PeditAsk.pick ||
      _ask == _PeditAsk.add ||
      _ask == _PeditAsk.remove;

  @override
  String get prompt => switch (_ask) {
    _PeditAsk.pick => s.promptPedit,
    _PeditAsk.several ||
    _PeditAsk.join => c.selectionPrompt ?? s.promptSelectObjects,
    _PeditAsk.option => s.promptPeditOption,
    _PeditAsk.width => s.promptPeditWidth,
    _PeditAsk.add => s.promptAddVertex,
    _PeditAsk.place => s.promptPlaceVertex,
    _PeditAsk.remove => s.promptRemoveVertex,
  };

  @override
  List<String> get keywords => switch (_ask) {
    _PeditAsk.pick => const ['Multiple'],
    _PeditAsk.option => [
      if (_polylines.any((p) => !p.closed)) 'Close',
      if (_polylines.any((p) => p.closed)) 'Open',
      'Join',
      'Width',
      'AddVertex',
      'RemoveVertex',
      'FitPoints',
      'Spline',
      'Decurve',
      'Reverse',
      if (_before.isNotEmpty) 'Undo',
    ],
    _ => const [],
  };

  @override
  String keyFor(String name) =>
      name == 'RemoveVertex' ? 'REM' : super.keyFor(name);

  Iterable<CadPolyline> get _polylines => _items.map((i) => asPolyline(i.$1)!);

  /// Edits the polylines, lines and arcs of [es].
  void _edit(Iterable<CadEntity> es) {
    _items = [
      for (final e in es)
        if (asPolyline(e) != null) (e, null),
    ];
    if (_items.isEmpty) {
      c.note(s.notePeditUnsupported);
      return;
    }
    _ask = _PeditAsk.option;
    c.select(_items.map((i) => i.$1));
  }

  @override
  void started() {
    if (c.selection.any((e) => asPolyline(e) != null)) _edit(c.selection);
  }

  /// Makes [next] of [_items]; [removed] are objects joined to one.
  void _apply(
    List<(CadEntity, CadPolyline?)> next, {
    List<CadEntity> removed = const [],
  }) {
    final changed = Map<CadEntity, CadEntity>.identity();
    for (var i = 0; i < next.length; i++) {
      if (!identical(next[i].$1, _items[i].$1)) {
        changed[_items[i].$1] = next[i].$1;
      }
    }
    if (changed.isEmpty) return;
    c.clearSelection();
    c.session.change(
      c.entities,
      replace: changed,
      remove: removed,
      label: s.commandPedit,
    );
    _before.add(_items);
    _items = next;
    c.select(_items.map((i) => i.$1));
  }

  /// Changes every polyline, and with [keep] also what its curve was made
  /// from, which is forgotten otherwise.
  void _all(CadPolyline Function(CadPolyline p) change, {bool keep = false}) =>
      _apply([
        for (final (e, frame) in _items)
          (
            change(asPolyline(e)!),
            keep && frame != null ? change(frame) : null,
          ),
      ]);

  void _curve(CadPolyline? Function(CadPolyline p) curve) {
    final next = [
      for (final (e, frame) in _items)
        () {
          final from = frame ?? asPolyline(e)!;
          final made = curve(from);
          return made == null ? (e, frame) : (made, from);
        }(),
    ];
    if (!next.any((i) => i.$2 != null)) c.note(s.notePeditNoCurve);
    _apply(next);
  }

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'M':
        c.clearSelection();
        _ask = _PeditAsk.several;
      case 'C' || 'O':
        _all((p) => polylineClosed(p, k == 'C'), keep: true);
      case 'J' when _items.length > 1:
        _join(const []);
      case 'J':
        c.clearSelection();
        _ask = _PeditAsk.join;
      case 'W':
        _ask = _PeditAsk.width;
      case 'A':
        _ask = _PeditAsk.add;
      case 'REM':
        _ask = _PeditAsk.remove;
      case 'F':
        _curve(polylineFitted);
      case 'S':
        _curve(polylineSplined);
      case 'D':
        _apply([
          for (final (e, frame) in _items)
            (polylineStraightened(frame ?? asPolyline(e)!), null),
        ]);
      case 'R':
        _all(polylineReversed, keep: true);
      case 'U':
        c.session.undo();
        _items = _before.removeLast();
        c.select(_items.map((i) => i.$1));
    }
    return true;
  }

  @override
  bool value(double v) {
    if (_ask != _PeditAsk.width) return super.value(v);
    if (v < 0) return false;
    _all((p) => polylineWidened(p, v), keep: true);
    _ask = _PeditAsk.option;
    return true;
  }

  /// Joins what meets end to end among the edited objects and [others].
  void _join(List<CadEntity> others) {
    var left = [
      ..._items.map((i) => i.$1),
      for (final e in others)
        if (!_items.any((i) => identical(i.$1, e))) e,
    ];
    final next = <(CadEntity, CadPolyline?)>[];
    final kept = <(CadEntity, CadPolyline?)>[];
    final removed = <CadEntity>[];
    for (final item in _items) {
      if (!left.any((e) => identical(e, item.$1))) continue;
      final (made, used) =
          joinEntities([
            item.$1,
            ...left.where((e) => !identical(e, item.$1)),
          ]) ??
          (null, [item.$1]);
      left = [
        for (final e in left)
          if (!used.any((u) => identical(u, e))) e,
      ];
      removed.addAll(used.skip(1));
      kept.add(item);
      next.add(
        made == null
            ? item
            // The joined parts take the width of the first.
            : (
                switch (item.$1) {
                  CadPolyline(:final constantWidth) when constantWidth > 0 =>
                    polylineWidened(made, constantWidth),
                  _ => made,
                },
                null,
              ),
      );
    }
    if (removed.isEmpty) {
      c.note(s.noteNothingJoins);
      return;
    }
    final before = _items;
    _items = kept;
    _apply(next, removed: removed);
    _before.last = before;
    c.note(s.noteJoined(removed.length + 1));
  }

  /// Which of the edited objects is nearest to [p].
  int _nearest(Offset p) {
    final hit = c.entityAt(p);
    final i = _items.indexWhere((item) => identical(item.$1, hit));
    return i < 0 && _items.length == 1 ? 0 : i;
  }

  void _replace(int i, CadPolyline next) =>
      _apply([..._items]..[i] = (next, null));

  @override
  void point(Offset p) {
    switch (_ask) {
      case _PeditAsk.pick:
        final e = c.entityAt(p);
        if (e != null) _edit([e]);
      case _PeditAsk.add:
        final i = _nearest(p);
        if (i < 0) return;
        final made = polylineWithVertex(asPolyline(_items[i].$1)!, (
          p.dx,
          p.dy,
        ));
        if (made == null) return;
        _adding = (i, made.$1, made.$2);
        _ask = _PeditAsk.place;
      case _PeditAsk.place:
        final (i, e, at) = _adding!;
        _replace(i, polylineWithVertexAt(e, at, p.dx, p.dy));
        _ask = _PeditAsk.add;
      case _PeditAsk.remove:
        final i = _nearest(p);
        if (i < 0) return;
        final made = polylineWithoutVertex(asPolyline(_items[i].$1)!, (
          p.dx,
          p.dy,
        ));
        made == null ? c.note(s.noteVertexNeeded) : _replace(i, made);
      case _PeditAsk.several ||
          _PeditAsk.join ||
          _PeditAsk.option ||
          _PeditAsk.width:
    }
  }

  @override
  void enter() {
    switch (_ask) {
      case _PeditAsk.pick:
        finish();
      case _PeditAsk.option:
        // Or the next command would work on it unasked.
        c.clearSelection();
        finish();
      case _PeditAsk.several:
        c.selection.isEmpty ? finish() : _edit([...c.selection]);
      case _PeditAsk.join:
        final others = [...c.selection];
        _ask = _PeditAsk.option;
        if (others.isNotEmpty) _join(others);
        c.select(_items.map((i) => i.$1));
      case _PeditAsk.place:
        // Stays where it was clicked.
        final (i, e, _) = _adding!;
        _replace(i, e);
        _ask = _PeditAsk.add;
      case _PeditAsk.width || _PeditAsk.add || _PeditAsk.remove:
        _ask = _PeditAsk.option;
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    switch (_ask) {
      case _PeditAsk.place:
        final (_, e, at) = _adding!;
        return [polylineWithVertexAt(e, at, cursor.dx, cursor.dy)];
      case _PeditAsk.remove:
        final i = _nearest(cursor);
        return [
          if (i >= 0)
            ?polylineWithoutVertex(asPolyline(_items[i].$1)!, (
              cursor.dx,
              cursor.dy,
            )),
        ];
      default:
        return const [];
    }
  }
}

/// OVERKILL: takes away copies of objects in the same place, and makes one
/// of lines and arcs that lie on each other.
class OverkillCommand extends _SelectionCommand {
  OverkillCommand(super.c);

  @override
  String get name => 'OVERKILL';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    final selected = Set<CadEntity>.identity()..addAll(c.selection);
    final found = overkill(c.entities.where(selected.contains).toList());
    if (found.remove.isEmpty) {
      c.note(s.noteNoDuplicates);
    } else {
      c.clearSelection();
      c.session.change(
        c.entities,
        replace: found.replace,
        remove: found.remove,
        label: s.commandOverkill,
      );
      c.note(s.noteOverkill(found.duplicates, found.merged));
    }
    finish();
  }
}

/// PURGE: takes away definitions that nothing uses.
class PurgeCommand extends CadCommand {
  PurgeCommand(super.c);

  static const _kinds = {
    'Blocks': CadDefinitionKind.blocks,
    'LAyers': CadDefinitionKind.layers,
    'LInetypes': CadDefinitionKind.linetypes,
    'TextStyles': CadDefinitionKind.textStyles,
    'DimStyles': CadDefinitionKind.dimStyles,
  };

  /// How many of each kind can go when everything unused does.
  Map<String, int> _unused = const {};
  late CadDefinitions _all;

  @override
  String get name => 'PURGE';

  @override
  String get prompt => s.promptPurge;

  @override
  List<String> get keywords => ['All', ..._unused.keys];

  CadDefinitions _find(Set<CadDefinitionKind> kinds) => unusedDefinitions(
    c.drawing,
    currentLayer: c.currentLayer,
    currentDimStyle: c.dimStyle?.name,
    kinds: kinds,
  );

  static Map<String, int> _count(CadDefinitions d) {
    final counts = {
      'Blocks': d.blocks.length,
      'LAyers': d.layers.length,
      'LInetypes': d.linetypes.length,
      'TextStyles': d.textStyles.length,
      'DimStyles': d.dimStyles.length,
    };
    return counts..removeWhere((_, n) => n == 0);
  }

  String _tell(CadDefinitions d) => [
    for (final MapEntry(:key, :value) in _count(d).entries)
      '${keywordLabel(key, s)} $value',
  ].join(', ');

  /// Looks at what is left, and ends when that is nothing.
  void _look() {
    _all = _find({..._kinds.values});
    _unused = _count(_all);
    if (_unused.isEmpty) finish();
  }

  @override
  void started() {
    _look();
    c.note(_unused.isEmpty ? s.noteNothingUnused : s.noteUnused(_tell(_all)));
  }

  void _remove(CadDefinitions d) {
    if (_count(d).isEmpty) {
      // Something unused of another kind still uses them.
      c.note(s.noteNothingUnused);
      return;
    }
    c.session.removeDefinitions(d, label: s.commandPurge);
    c.note(s.notePurged(_tell(d)));
    _look();
  }

  @override
  bool keyword(String k) {
    if (k == 'A') {
      _remove(_all);
      return true;
    }
    for (final MapEntry(:key, :value) in _kinds.entries) {
      if (_unused.containsKey(key) && keyFor(key) == k) {
        _remove(_find({value}));
        return true;
      }
    }
    return false;
  }

  @override
  void point(Offset p) {}
}
