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
    CadLine(:final start) => start.z,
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
        (e) => loopFromEntity(e) != null,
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
}

class ExtrudeCommand extends _OutlineCommand {
  ExtrudeCommand(super.c);

  double _taper = 0;
  bool _askTaper = false;

  @override
  String get name => 'EXTRUDE';

  double get _height => c.extrudeHeight ?? 10 * _mm;

  @override
  String get selectedPrompt => _askTaper
      ? s.promptTaperAngle(c.formatAngle(_taper * 180 / math.pi))
      : s.promptExtrudeHeight(c.formatLength(_height));

  @override
  List<String> get keywords =>
      selecting || _askTaper ? const [] : const ['Taper'];

  @override
  bool keyword(String k) {
    if (k != 'T' || keywords.isEmpty) return false;
    _askTaper = true;
    return true;
  }

  @override
  bool value(double v) {
    if (selecting) return false;
    if (_askTaper) {
      if (v.abs() >= 90) return false;
      _taper = v * math.pi / 180;
      _askTaper = false;
      return true;
    }
    if (v == 0) return false;
    c.extrudeHeight = v;
    _each(
      (o, _) => SolidFeature(
        kind: SolidKind.extrusion,
        sizes: {SolidSize.height: v, SolidSize.taper: _taper},
        outline: o.outline,
        holes: o.holes,
      ),
    );
    return true;
  }

  @override
  void enter() {
    if (selecting) {
      super.enter();
    } else if (_askTaper) {
      _askTaper = false;
    } else {
      value(_height);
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
    final round = e is CadCircle ? loopFromEntity(e) : null;
    final line = asPolyline(e);
    if (round == null && (line == null || line.is3d)) {
      c.note(s.notePathUnsupported);
      return;
    }
    final base = _base ?? _middle();
    final closed = round != null || line!.closed;
    var path = round ?? line!.vertices;
    if (!closed) {
      // From the end that is nearer to the outline.
      double far(CadPolylineVertex v) => (CadVec3(v.x, v.y) - base).length;
      if (far(path.last) < far(path.first)) {
        path = polylineReversed(line).vertices;
      }
    }
    final start = CadVec3(path.first.x, path.first.y);
    final made = [
      for (final o in _outlines)
        (
          SolidFeature(
            kind: SolidKind.sweep,
            sizes: const {},
            outline: movedLoop(o.outline, base),
            holes: [for (final h in o.holes) movedLoop(h, base)],
            path: movedLoop(path, start),
            pathClosed: closed,
          ),
          CadVec3(start.x, start.y, _MakesSolids._heightOf(e)),
        ),
    ];
    if (_addSolids(made)) finish();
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

class LoftCommand extends CadCommand with _MakesSolids {
  LoftCommand(super.c);

  /// The outlines from the lowest up, and what each was picked from. A tip
  /// is a single point.
  final _sections = <(Loop, CadEntity?)>[];
  final _heights = <double>[];
  bool _tip = false, _asking = false;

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
      : ['Point', if (_sections.isNotEmpty) 'Undo'];

  /// A tip above the others is the last.
  bool get _ended => _sections.length > 1 && _sections.last.$2 == null;

  @override
  bool get picksObjects => !_asking && !_tip;

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    if (k == 'P') {
      _tip = true;
    } else {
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
    final loop = loopFromEntity(e);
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
  /// Sheet metal can only be cut from.
  List<PlacedDesign> _picked() {
    final sheets = kind == SolidKind.subtraction && _from == null;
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
        var i = 1;
        while (d.block('PART$i') != null) {
          i++;
        }
        final made = source.block(
          'PART$i',
          props: old.entities.firstOrNull?.props ?? const CadEntityProps(),
          basePoint: old.basePoint,
        )!;
        now = CadInsert(
          first.props,
          block: made.name,
          position: first.position,
          scale: first.scale,
          rotation: first.rotation,
          normal: first.normal,
          attributes: first.attributes,
        );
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
