// 2D views of 3D parts: VIEWBASE, VIEWPROJ, VIEWSECTION, VIEWDETAIL, VIEWEDIT
// and FLATSHOT.
part of 'cad_commands.dart';

/// Which way a view placed beside another one looks.
enum _Beside { right, left, above, below, corner }

/// VIEWBASE draws parts from one side, then the sides next to that as the
/// pointer moves round it, each in line with the first. VIEWPROJ does the
/// second half for a view that is there already. FLATSHOT leaves lines that
/// no longer know the parts, seen as they are on the screen.
class ModelViewCommand extends _SelectionCommand {
  ModelViewCommand.base(super.c) : name = 'VIEWBASE' {
    // The parts are in the model, out of reach from a sheet.
    if (c.layout != null && c.activeViewport == null) _selecting = false;
  }

  ModelViewCommand.flat(super.c) : name = 'FLATSHOT' {
    if (c.layout != null && c.activeViewport == null) _selecting = false;
  }

  ModelViewCommand.beside(super.c) : name = 'VIEWPROJ' {
    _selecting = false;
  }

  ModelViewCommand._of(super.c, this.name) {
    _selecting = false;
  }

  @override
  final String name;

  bool get _flat => name == 'FLATSHOT';

  /// The parts to draw, and what a view remembers of them; none of those
  /// for the whole model.
  List<ModelPiece> _pieces = const [];
  List<ViewedPart> _shows = const [];
  Set<String> _uses = const {};
  CadVec3 _center = CadVec3.zero;

  Frame3 _look = ViewDirection.front.frame;
  bool _tangent = true, _centers = false;

  /// Null for only where the view looks straight at the sides: from a corner
  /// they are in the way.
  bool? _hidden;

  /// Of the drawing it is on, to one of the model.
  double _scale = 1;

  /// The view the others are placed round, once it is there, and what it is
  /// when it was before.
  Offset? _at;
  ModelView? _from;
  int _placed = 0;

  bool _askSide = false, _askScale = false;

  bool get _onSheet => c.layout != null && c.activeViewport == null;

  double get _fullSize => _onSheet ? fullSizeScale(c.drawing, c.layout!) : 1;

  static const _sides = {
    'Current': null,
    'Front': ViewDirection.front,
    'BAck': ViewDirection.back,
    'Left': ViewDirection.left,
    'Right': ViewDirection.right,
    'Top': ViewDirection.top,
    'BOttom': ViewDirection.bottom,
    'SWiso': ViewDirection.isoSouthWest,
    'SEiso': ViewDirection.isoSouthEast,
    'NEiso': ViewDirection.isoNorthEast,
    'NWiso': ViewDirection.isoNorthWest,
  };

  bool get _picking => (name != 'VIEWBASE' && !_flat) && _at == null;

  @override
  bool get picksObjects => _picking;

  @override
  bool canPick(CadEntity e) => !_picking || _viewOf(e) != null;

  @override
  bool get acceptsText => _askScale;

  @override
  Offset? get base => _at;

  @override
  String get prompt => _selecting
      ? c.selectionPrompt ?? s.promptSelectParts
      : _askSide
      ? s.promptViewSide
      : _askScale
      ? s.promptViewScale(formatPlotScale(_scale / _fullSize))
      : _picking
      ? s.promptSelectView
      : _at == null
      ? s.promptViewPosition
      : s.promptProjectedView;

  @override
  String get selectedPrompt => prompt;

  @override
  List<String> get keywords => _askSide
      ? [..._sides.keys]
      : _selecting || _askScale || _picking
      ? const []
      : [
          if (_at == null) ...['Orientation', 'Scale'],
          'Hidden',
          'Tangent',
          'CenterLines',
          if (_at != null) c.thirdAngle ? 'FirstAngle' : 'Third',
          if (_placed > 0) 'Undo',
        ];

  @override
  void started() {
    if (_picking) {
      final views = [...c.selection.where((e) => _viewOf(e) != null)];
      if (views.length == 1) _beside(views.single);
    } else {
      super.started();
    }
  }

  @override
  void enter() {
    if (_askSide || _askScale) {
      _askSide = _askScale = false;
    } else if (_selecting && c.selection.isEmpty) {
      _selecting = false;
      begin();
    } else {
      super.enter();
    }
  }

  @override
  void begin() {
    final d = c.drawing;
    var shown = shownModel(d);
    if (!_onSheet && c.selection.isNotEmpty) {
      shown = [
        for (final e in c.selection)
          if (e is CadInsert && modelPieces([e], d.block).isNotEmpty) e,
      ];
      _shows = [for (final e in shown) ViewedPart.of(e as CadInsert)];
    }
    _pieces = modelPieces(shown, d.block);
    if (_pieces.isEmpty) {
      c.note(s.noteNoParts);
      if (_onSheet || c.selection.isEmpty) {
        finish();
      } else {
        c.clearSelection();
        _selecting = true;
      }
      return;
    }
    c.clearSelection();
    _uses = designsIn(shown, d.block);
    final (lo, hi) = piecesBox(_pieces, Frame3.world);
    _center = (lo + hi) * 0.5;
    if (_flat) _look = _current;
    _scale = _onSheet ? _fitting() * _fullSize : 1;
  }

  /// The largest usual scale at which a view takes up less than about a third
  /// of the paper.
  double _fitting() {
    final sheet = c.paper?.sheet;
    if (sheet == null) return 1;
    final (lo, hi) = piecesBox(_pieces, _look);
    final size = hi - lo;
    return plotScales.firstWhere(
      (v) =>
          v <= 1 &&
          size.x * v * _fullSize <= sheet.width * 0.35 &&
          size.y * v * _fullSize <= sheet.height * 0.35,
      orElse: () => plotScales.last,
    );
  }

  /// As the drawing is seen now; from above in the plan.
  Frame3 get _current {
    final lens = c.lens;
    if (lens == null) return ViewDirection.top.frame;
    final middle = c.viewportSize.center(Offset.zero);
    final z = lens.towardsViewer;
    final x = lens.facing(middle + const Offset(100, 0)) - lens.facing(middle);
    return frameAt(CadVec3.zero, z, x);
  }

  /// The view [e] shows, or null when it is something else, or turned.
  ModelView? _viewOf(CadEntity e) =>
      e is CadInsert &&
          e.scale.x > 0 &&
          e.normal.z > 0 &&
          math.cos(e.rotation) > 1 - 1e-12
      ? ModelView.decode(c.drawing.block(e.block)?.source)
      : null;

  void _beside(CadEntity e) {
    final view = _viewOf(e);
    final shown = view?.of(shownModel(c.drawing));
    if (view == null || shown == null) {
      c.note(s.noteNoParts);
      return;
    }
    _pieces = modelPieces(shown, c.drawing.block);
    _shows = view.shows;
    _uses = designsIn(shown, c.drawing.block);
    _from = view;
    _look = view.look;
    _center = view.look.origin;
    _hidden = view.hidden ? null : false;
    _tangent = view.tangent;
    _centers = view.centers;
    _scale = (e as CadInsert).scale.x;
    _at = Offset(e.position.x, e.position.y);
    c.clearSelection();
  }

  @override
  bool keyword(String k) {
    if (_askSide) {
      final side = _sides.keys.where((n) => keyFor(n) == k).firstOrNull;
      if (side == null) return false;
      _look = _sides[side]?.frame ?? _current;
      _askSide = false;
      return true;
    }
    if (!keywords.any((n) => keyFor(n) == k)) return false;
    switch (k) {
      case 'O':
        _askSide = true;
      case 'S':
        _askScale = true;
      case 'H':
        final on = _hidden = !_hides(_look);
        c.note(on ? s.noteHiddenLinesOn : s.noteHiddenLinesOff);
      case 'T':
        _tangent = !_tangent;
        c.note(_tangent ? s.noteTangentLinesOn : s.noteTangentLinesOff);
      case 'C':
        _centers = !_centers;
        c.note(_centers ? s.noteCenterLinesOn : s.noteCenterLinesOff);
      case 'F' || 'TH':
        c.thirdAngle = !c.thirdAngle;
      case 'U':
        c.session.undo();
        if (--_placed == 0 && name == 'VIEWBASE') _at = null;
    }
    return true;
  }

  @override
  String keyFor(String name) => name == 'Third' ? 'TH' : super.keyFor(name);

  @override
  void text(String t) {
    _askScale = false;
    if (t.trim().isEmpty) return;
    final v = parsePlotScale(t);
    if (v == null) {
      c.note(s.noteNotAScale(t.trim()));
      return;
    }
    _scale = v * _fullSize;
    // Hatching and centre lines go by the size on paper.
    _drawn.clear();
    _ghosts.clear();
  }

  /// A bare number is no distance here: views go where they are put.
  @override
  bool value(double v) => false;

  // What of a view it is, and where, with the pointer at [p].

  static _Beside _besideAt(Offset d) {
    // Straight across or up, within an eighth of a turn.
    const slope = 0.4142;
    if (d.dy.abs() < slope * d.dx.abs()) {
      return d.dx > 0 ? .right : .left;
    }
    if (d.dx.abs() < slope * d.dy.abs()) {
      return d.dy > 0 ? .above : .below;
    }
    return .corner;
  }

  /// The view at [p], and where it goes to be in line with the first.
  (Frame3, Offset) _viewAt(Offset p) {
    final from = _at;
    if (from == null) return (_look, p);
    final d = p - from;
    final f = _look, side = _besideAt(d);
    // In the third angle a view shows the side it is on, in the first the
    // one across.
    final sign = c.thirdAngle ? 1.0 : -1.0;
    return switch (side) {
      .right || .left => () {
        final z = f.x * (sign * d.dx.sign);
        return (
          Frame3(CadVec3.zero, f.y.cross(z), f.y, z),
          Offset(p.dx, from.dy),
        );
      }(),
      .above || .below => () {
        final z = f.y * (sign * d.dy.sign);
        return (
          Frame3(CadVec3.zero, f.x, z.cross(f.x), z),
          Offset(from.dx, p.dy),
        );
      }(),
      .corner => () {
        final z = (f.x * (sign * d.dx.sign) + f.y * (sign * d.dy.sign) + f.z)
            .normalized();
        final x = f.y.cross(z).normalized();
        return (Frame3(CadVec3.zero, x, z.cross(x), z), p);
      }(),
    };
  }

  /// Drawing units of the view to a millimetre on paper.
  double get _paperMm =>
      _onSheet ? _perMm / _scale : _dashes * unitsPerMm(c.drawing.units);

  bool _hides(Frame3 look) =>
      _hidden ?? [look.z.x, look.z.y, look.z.z].any((n) => n.abs() > 1 - 1e-9);

  ModelView _view(Frame3 look) => ModelView(
    look: Frame3(_center, look.x, look.y, look.z),
    shows: _shows,
    hidden: _hides(look),
    tangent: _tangent,
    centers: _centers,
    hatch: 3 * _paperMm,
    dashes: _onSheet ? 1 : _dashes,
  );

  /// In the model nothing says how small a view will be on paper, so dashes
  /// are as long as they have to be for a sheet it about fills.
  late final double _dashes = () {
    final (lo, hi) = piecesBox(_pieces, Frame3.world);
    final size = (hi - lo).length / unitsPerMm(c.drawing.units);
    return 1 /
        plotScales.firstWhere(
          (v) => v <= 1 && size * v <= 250,
          orElse: () => plotScales.last,
        );
  }();

  final _drawn = <(Object, bool?, bool, bool), List<CadEntity>>{};

  static Object _keyOf(Frame3 f) => [
    for (final v in [f.x, f.y]) ...[v.x, v.y, v.z],
  ].map((n) => (n * 1e6).round()).join(' ');

  List<CadEntity> _draw(Frame3 look) =>
      _drawn[(_keyOf(look), _hidden, _tangent, _centers)] ??= _view(look)
          .draw(_pieces);

  // The preview.

  final _ghosts = <(Object, bool?, bool, bool), CadGhost>{};

  /// More triangles than can be drawn while the pointer moves.
  static const _many = 40000;

  /// The view, or only the long edges when there is a lot of it.
  CadGhost _ghostOf(Frame3 look) =>
      _ghosts[(_keyOf(look), _hidden, _tangent, _centers)] ??= () {
        final all = _pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
        final known = _drawn[(_keyOf(look), _hidden, _tangent, _centers)];
        return CadGhost(
          _withStyles(c.drawing),
          known ?? (all > _many ? _sketch(look) : _draw(look)),
        );
      }();

  List<CadEntity> _sketch(Frame3 look) {
    final f = Frame3(_center, look.x, look.y, look.z);
    final (lo, hi) = piecesBox(_pieces, f);
    final least = 0.04 * (hi - lo).length;
    return [
      for (final p in _pieces)
        for (final e in p.edges)
          if (e is StraightEdge && !e.tangent)
            if ((f.local(e.start), f.local(e.end)) case (final a, final b)
                when Offset(a.x - b.x, a.y - b.y).distance > least)
              CadLine(
                const CadEntityProps(layer: DrawingView.visibleLayer),
                start: CadVec3(a.x, a.y),
                end: CadVec3(b.x, b.y),
              ),
    ];
  }

  @override
  CadGhost? get ghost {
    final p = c.pointer.value?.point;
    if (_selecting || _picking || _pieces.isEmpty || p == null) return null;
    return _ghostOf(_viewAt(p).$1);
  }

  @override
  CadMatrix ghostMatrix(Offset cursor, double height) {
    final at = _viewAt(cursor).$2;
    return CadMatrix.translation(at.dx, at.dy) *
        CadMatrix.scale(_scale, _scale, _scale);
  }

  static CadDefinitions _styles(
    CadDrawing d,
    double perMm, {
    bool cut = false,
    bool centers = false,
  }) {
    bool lacks(Iterable<String> names, String name) =>
        !names.any((n) => n.toUpperCase() == name.toUpperCase());
    final dashes = DrawingView.dashes(perMm);
    return CadDefinitions(
      layers: [
        for (final l in [
          ...DrawingView.layers,
          if (cut) ...ModelView.cutLayers,
          if (centers) ...ModelView.centerLayers,
        ])
          if (lacks(d.layers.keys, l.name)) l,
      ],
      linetypes: [
        for (final t in [dashes, if (cut || centers) ModelView.chain(perMm)])
          if (lacks(d.linetypes.keys, t.name)) t,
      ],
    );
  }

  double get _perMm =>
      (_onSheet ? c.layout!.unitsPerMm : null) ?? unitsPerMm(c.drawing.units);

  CadDrawing _withStyles(CadDrawing d) {
    final more = _styles(d, _perMm, centers: _centers);
    return CadDrawing(
      format: d.format,
      units: d.units,
      modelUnitsPerMm: d.modelUnitsPerMm,
      linetypeScale: d.linetypeScale,
      layers: {...d.layers, for (final l in more.layers) l.name: l},
      linetypes: {...d.linetypes, for (final l in more.linetypes) l.name: l},
    );
  }

  @override
  void point(Offset p) {
    if (_askSide) return;
    if (_picking) {
      final e = c.entityAt(p);
      if (e != null) _beside(e);
      return;
    }
    final (look, at) = _viewAt(p);
    if (_at != null && (p - _at!).distance == 0) return;
    if (_flat) {
      final m =
          CadMatrix.translation(at.dx, at.dy) *
          CadMatrix.scale(_scale, _scale, _scale);
      c.session.change(
        c.entities,
        add: [for (final e in _draw(look)) transformEntity(e, m)],
        define: _styles(c.drawing, _perMm, centers: _centers),
        label: commandLabel(name, s),
      );
      finish();
      return;
    }
    _put(look, at);
    _placed++;
    _at ??= at;
  }

  /// Where [p] of the drawing is on the view it is placed round, which has
  /// the scale [on], as if that had no breaks.
  CadVec3 _whole(Offset p, double on) {
    final q = (p - _at!) / on;
    return _from!.broken.whole(CadVec3(q.dx, q.dy));
  }

  /// The first letter no section or detail has yet, without those that look
  /// like numbers.
  String _freeLetter() {
    final used = {
      for (final b in c.drawing.blocks.values)
        if (b.name.startsWith('VIEW')) ?ModelView.decode(b.source)?.label,
    };
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    for (var i = 0; ; i++) {
      final n = i ~/ letters.length;
      final name = '${letters[i % letters.length]}${n == 0 ? '' : n}';
      if (!used.contains(name)) return name;
    }
  }

  /// Puts the view that looks as [look] in the drawing at [at], with
  /// [beside], in the coordinates of the view it is placed round, on that,
  /// which has the scale [on].
  void _put(
    Frame3 look,
    Offset at, {
    List<CadEntity> beside = const [],
    double? on,
  }) {
    final d = c.drawing;
    CadInsert insert(String block, Offset at, double scale) => CadInsert(
      c.newProps,
      block: block,
      position: CadVec3(at.dx, at.dy),
      scale: CadVec3(scale, scale, scale),
    );
    var i = 1;
    while (d.block('VIEW$i') != null) {
      i++;
    }
    c.session.change(
      c.entities,
      add: [
        insert('VIEW$i', at, _scale),
        if (beside.isNotEmpty) insert('VIEW$i CUT', _at!, on ?? _scale),
      ],
      blocks: [
        CadBlock(
          'VIEW$i',
          entities: _draw(look),
          source: _view(look).source(d.units, uses: [..._uses]).encode(),
        ),
        if (beside.isNotEmpty) CadBlock('VIEW$i CUT', entities: beside),
      ],
      define: _styles(d, _perMm, cut: beside.isNotEmpty, centers: _centers),
      label: commandLabel(name, s),
    );
  }

  @override
  String? readout(Offset cursor) =>
      _at == null ? null : formatPlotScale(_scale / _fullSize);
}

/// How VIEWSECTION cuts: right through, as far as the middle, or along a line
/// with steps in it.
enum _Cut { full, half, offset }

/// VIEWSECTION: a line on a view says where the parts are cut, and a click
/// beside it from which side the cut is seen.
class SectionViewCommand extends ModelViewCommand {
  SectionViewCommand(CadViewController c) : super._of(c, 'VIEWSECTION');

  _Cut _kind = _Cut.full;

  /// The corners of the line, on the drawing.
  final _line = <Offset>[];
  bool _drawnLine = false;

  @override
  Offset? get base => _drawnLine ? null : _line.lastOrNull;

  @override
  String get prompt => _picking
      ? super.prompt
      : _drawnLine
      ? s.promptSectionPosition
      : _line.isEmpty
      ? s.promptSectionStart
      : _kind == _Cut.half
      ? s.promptSectionMiddle
      : s.promptSectionNext;

  @override
  List<String> get keywords => _picking
      ? const []
      : _drawnLine
      ? [
          'Hidden',
          'Tangent',
          'CenterLines',
          c.thirdAngle ? 'FirstAngle' : 'Third',
        ]
      : _line.isEmpty
      ? [
          if (_kind != _Cut.full) 'Full',
          if (_kind != _Cut.half) 'Half',
          if (_kind != _Cut.offset) 'Stepped',
        ]
      : const ['Undo'];

  @override
  bool keyword(String k) {
    if (_drawnLine) return super.keyword(k);
    if (!keywords.any((n) => keyFor(n) == k)) return false;
    switch (k) {
      case 'F':
        _kind = _Cut.full;
      case 'H':
        _kind = _Cut.half;
      case 'S':
        _kind = _Cut.offset;
      case 'U':
        _line.removeLast();
    }
    return true;
  }

  @override
  void enter() {
    if (_kind == _Cut.offset && !_drawnLine && _line.length >= 2) {
      // What ends in a step stops before it.
      if (_line.length.isOdd) _line.removeLast();
      _drawnLine = true;
    } else {
      finish();
    }
  }

  static Offset _unit(Offset v) => v / v.distance;

  static double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

  /// The next corner for the pointer at [p]: a line that is nearly level or
  /// upright is, and steps go straight out from it.
  Offset _corner(Offset p) {
    if (_line.isEmpty) return p;
    final from = _line.last, d = p - from;
    if (_line.length == 1) {
      if (d.dy.abs() < 0.035 * d.dx.abs()) return Offset(p.dx, from.dy);
      if (d.dx.abs() < 0.035 * d.dy.abs()) return Offset(from.dx, p.dy);
      return p;
    }
    final along = _unit(_line[1] - _line[0]);
    final way = _line.length.isEven ? Offset(-along.dy, along.dx) : along;
    final far = _dot(d, way);
    // A section can't go back over itself.
    return from + way * (_line.length.isOdd ? math.max(0, far) : far);
  }

  @override
  void point(Offset p) {
    if (_picking) return super.point(p);
    if (_drawnLine) {
      final (look, at) = _viewAt(p);
      final view = _view(look);
      _put(look, at, beside: view.mark(_from!));
      finish();
      return;
    }
    final next = _corner(p);
    if (_line.isNotEmpty && (next - _line.last).distance == 0) return;
    _line.add(next);
    if (_kind != _Cut.offset && _line.length == 2) _drawnLine = true;
  }

  /// The way the view that is cut looks, from the middle of the parts.
  Frame3 get _frame => Frame3(_center, _look.x, _look.y, _look.z);

  @override
  (Frame3, Offset) _viewAt(Offset p) {
    if (!_drawnLine) return (_look, _at ?? p);
    final f = _look, from = _at!;
    final along = _unit(_line[1] - _line[0]);
    var out = Offset(-along.dy, along.dx);
    if (_dot(p - _line[0], out) < 0) out = -out;
    final sign = c.thirdAngle ? 1.0 : -1.0;
    final z = f.x * (sign * out.dx) + f.y * (sign * out.dy);
    if (along.dy.abs() < 1e-9) {
      return (
        Frame3(CadVec3.zero, f.x, z.cross(f.x), z),
        Offset(from.dx, p.dy),
      );
    }
    if (along.dx.abs() < 1e-9) {
      return (
        Frame3(CadVec3.zero, f.y.cross(z), f.y, z),
        Offset(p.dx, from.dy),
      );
    }
    return (Frame3(CadVec3.zero, f.z.cross(z), f.z, z), p);
  }

  /// Hidden lines are what a section is there to do without.
  @override
  bool _hides(Frame3 look) => _hidden ?? false;

  late final String _letter = _freeLetter();

  @override
  ModelView _view(Frame3 look) {
    final view = super._view(look);
    final f = _frame;
    return ModelView(
      look: view.look,
      shows: view.shows,
      hidden: view.hidden,
      tangent: view.tangent,
      centers: view.centers,
      hatch: view.hatch,
      dashes: view.dashes,
      cut: [
        for (final p in _line)
          if (_whole(p, _scale) case final q) f.at(q.x, q.y),
      ],
      half: _kind == _Cut.half,
      label: _letter,
      textHeight: 3.5 * _paperMm,
    );
  }

  @override
  CadGhost? get ghost => _drawnLine ? super.ghost : null;

  @override
  List<CadEntity> preview(Offset cursor) => _picking || _line.isEmpty
      ? const []
      : [
          CadPolyline(
            c.newProps,
            vertices: [
              for (final p in [..._line, if (!_drawnLine) _corner(cursor)])
                CadPolylineVertex(p.dx, p.dy),
            ],
          ),
        ];

  @override
  String? readout(Offset cursor) => null;
}

/// VIEWDETAIL: a circle on a view, and what is in it again at a larger scale.
class DetailViewCommand extends ModelViewCommand {
  DetailViewCommand(CadViewController c) : super._of(c, 'VIEWDETAIL');

  Offset? _middle;
  double? _radius;

  /// The scale of the view it is of.
  double _on = 1;

  bool get _placing => _radius != null;

  @override
  Offset? get base => _placing ? null : _middle;

  @override
  String get prompt => _picking || _askScale
      ? super.prompt
      : _placing
      ? s.promptDetailPosition
      : _middle == null
      ? s.promptDetailCenter
      : s.promptDetailRadius;

  @override
  List<String> get keywords => _placing && !_askScale
      ? const ['Scale', 'Hidden', 'Tangent', 'CenterLines']
      : const [];

  @override
  void enter() => _askScale ? super.enter() : finish();

  @override
  void _beside(CadEntity e) {
    super._beside(e);
    if (_from case final view?) {
      _on = _scale;
      _hidden = view.hidden;
    }
  }

  void _circle(double radius) {
    if (radius <= 0) return;
    _radius = radius;
    // The next usual scale from twice as large on.
    final least = 2 * _on / _fullSize;
    _scale =
        _fullSize *
        plotScales.lastWhere((v) => v >= least - 1e-9, orElse: () => least);
  }

  @override
  bool value(double v) {
    if (_middle == null || _placing || v <= 0) return false;
    _circle(v);
    return true;
  }

  @override
  void point(Offset p) {
    if (_picking) return super.point(p);
    final middle = _middle;
    if (middle == null) {
      _middle = p;
    } else if (!_placing) {
      _circle((p - middle).distance);
    } else {
      final view = _view(_look);
      _put(
        _look,
        p,
        beside: view
            .copyWith(textHeight: view.textHeight * _scale / _on)
            .mark(_from!),
        on: _on,
      );
      finish();
    }
  }

  @override
  (Frame3, Offset) _viewAt(Offset p) => (_look, p);

  @override
  double get _paperMm =>
      _onSheet ? super._paperMm : super._paperMm * _on / _scale;

  late final String _letter = _freeLetter();

  @override
  ModelView _view(Frame3 look) {
    final view = super._view(look);
    final from = _from!, m = _whole(_middle!, _on);
    return ModelView(
      look: Frame3(from.look.at(m.x, m.y), look.x, look.y, look.z),
      shows: view.shows,
      hidden: view.hidden,
      tangent: view.tangent,
      centers: view.centers,
      hatch: view.hatch,
      dashes: view.dashes,
      cut: from.cut,
      half: from.half,
      label: _letter,
      detail: _radius! / _on,
      scaleNote: formatPlotScale(_scale / _fullSize),
      textHeight: 3.5 * _paperMm,
    );
  }

  /// Quick enough to be drawn as it is, because it is only a part.
  @override
  CadGhost? get ghost => _placing ? super.ghost : null;

  @override
  List<CadEntity> preview(Offset cursor) => _picking || _middle == null
      ? const []
      : [
          CadCircle(
            c.newProps,
            center: CadVec3(_middle!.dx, _middle!.dy),
            radius: _radius ?? (cursor - _middle!).distance,
          ),
        ];

  @override
  String? readout(Offset cursor) => _placing ? super.readout(cursor) : null;
}

/// VIEWEDIT changes which lines 2D views have, and their scale. Each option
/// does so at once.
class ViewEditCommand extends _SelectionCommand {
  ViewEditCommand(super.c);

  bool _askScale = false;

  /// How many views the last change left as they were, for want of parts.
  int _kept = 0;

  @override
  String get name => 'VIEWEDIT';

  bool get _onSheet => c.layout != null && c.activeViewport == null;

  double get _fullSize => _onSheet ? fullSizeScale(c.drawing, c.layout!) : 1;

  /// The selected views, as they are now.
  List<(CadInsert, ModelView)> get _views => [
    for (final e in c.selection)
      if (e is CadInsert)
        if (ModelView.decode(c.drawing.block(e.block)?.source) case final v?)
          (e, v),
  ];

  @override
  bool get acceptsText => _askScale;

  @override
  String get prompt =>
      _selecting ? c.selectionPrompt ?? s.promptSelectViews : selectedPrompt;

  @override
  String get selectedPrompt => _askScale
      ? s.promptViewScale(
          formatPlotScale(
            (_views.firstOrNull?.$1.scale.x.abs() ?? _fullSize) / _fullSize,
          ),
        )
      : s.promptEditView;

  @override
  List<String> get keywords => _selecting || _askScale
      ? const []
      : const ['Hidden', 'Tangent', 'CenterLines', 'Scale'];

  @override
  void begin() {
    final views = _views;
    if (views.isEmpty) {
      c.note(s.noteNoViews);
      c.clearSelection();
      _selecting = true;
    } else {
      c.select([for (final (e, _) in views) e]);
    }
  }

  @override
  void enter() => _askScale ? _askScale = false : super.enter();

  @override
  void point(Offset p) {}

  @override
  bool keyword(String k) {
    if (!keywords.any((n) => keyFor(n) == k)) return false;
    final views = _views;
    // Undone from outside, there can be none left.
    if (views.isEmpty) {
      finish();
      return true;
    }
    switch (k) {
      case 'H':
        final on = !views.first.$2.hidden;
        if (_change((_, v) => v.copyWith(hidden: on))) {
          c.note(on ? s.noteHiddenLinesOn : s.noteHiddenLinesOff);
        }
      case 'T':
        final on = !views.first.$2.tangent;
        if (_change((_, v) => v.copyWith(tangent: on))) {
          c.note(on ? s.noteTangentLinesOn : s.noteTangentLinesOff);
        }
      case 'C':
        final on = !views.first.$2.centers;
        if (_change((_, v) => v.copyWith(centers: on))) {
          c.note(on ? s.noteCenterLinesOn : s.noteCenterLinesOff);
        }
      case 'S':
        _askScale = true;
    }
    return true;
  }

  @override
  void text(String t) {
    _askScale = false;
    if (t.trim().isEmpty) return;
    final v = parsePlotScale(t);
    if (v == null) {
      c.note(s.noteNotAScale(t.trim()));
      return;
    }
    final to = v * _fullSize;
    // On a sheet, hatching and letters keep the size they have on paper.
    _change((e, view) {
      final k = _onSheet ? e.scale.x.abs() / to : 1.0;
      return view.copyWith(
        hatch: view.hatch * k,
        textHeight: view.textHeight * k,
        scaleNote: formatPlotScale(v),
      );
    }, scale: to);
  }

  /// Draws every view as [now] makes it, [scale] times its size when given.
  /// [marks] of sections and details on them are drawn again too. False when
  /// the parts are gone.
  bool _change(
    ModelView Function(CadInsert e, ModelView was) now, {
    double? scale,
    bool marks = false,
  }) {
    final d = c.drawing;
    final model = shownModel(d);
    final blocks = <String, CadBlock>{};
    var centers = false;
    _kept = 0;
    final replace = Map<CadEntity, CadEntity>.identity();
    final views = _views;
    for (final (e, was) in views) {
      final block = d.block(e.block)!;
      if (!blocks.containsKey(block.name)) {
        final shown = was.of(model);
        final view = now(e, was);
        final pieces = shown == null
            ? const <ModelPiece>[]
            : modelPieces(shown, d.block);
        if (pieces.isEmpty) {
          _kept++;
          continue;
        }
        centers |= view.centers;
        blocks[block.name] = CadBlock(
          block.name,
          basePoint: block.basePoint,
          entities: view.draw(pieces),
          source: PartSource.decode(block.source)!
              .copyWith(data: view.toJson())
              .encode(),
        );
      }
      // A step has to change what is in the drawing, not only its blocks.
      replace[e] = _scaled(e, scale ?? e.scale.x.abs());
      if (scale == null && !marks) continue;
      for (final (line, view, on) in _cutsOn(e)) {
        final to = scale ?? line.scale.x.abs();
        replace[line] = _scaled(line, to);
        if (!_onSheet && !marks) continue;
        // In the model letters are as large as they were made.
        final paper = _onSheet || view.detail != null ? on / to : 1.0;
        blocks[line.block] = CadBlock(
          line.block,
          entities: view
              .copyWith(textHeight: view.textHeight * paper)
              .mark(now(e, was)),
        );
      }
    }
    if (blocks.isEmpty) {
      c.note(s.noteNoParts);
      return false;
    }
    final elsewhere = dimensionsOnViews(d, replace, blocks);
    replace.addAll(elsewhere.remove(c.entities) ?? const {});
    c.session.change(
      c.entities,
      replace: replace,
      elsewhere: elsewhere,
      blocks: [...blocks.values],
      define: ModelViewCommand._styles(
        d,
        (_onSheet ? c.layout!.unitsPerMm : null) ?? unitsPerMm(d.units),
        centers: centers,
      ),
      label: commandLabel(name, s),
    );
    c.select([for (final (e, _) in views) replace[e] ?? e]);
    return true;
  }

  static CadInsert _scaled(CadInsert e, double to) {
    final by = to / e.scale.x.abs();
    return transformEntity(
      e,
      CadMatrix.translation(e.position.x, e.position.y) *
          CadMatrix.scale(by, by, by) *
          CadMatrix.translation(-e.position.x, -e.position.y),
    ) as CadInsert;
  }

  /// The cutting lines on the view [e], each with the section it is of and the
  /// scale that has.
  Iterable<(CadInsert, ModelView, double)> _cutsOn(CadInsert e) sync* {
    final inserts = [...c.entities.whereType<CadInsert>()];
    for (final i in inserts) {
      if (!i.block.endsWith(' CUT') ||
          (i.position - e.position).length > 1e-9 * (1 + e.position.length)) {
        continue;
      }
      final of = i.block.substring(0, i.block.length - 4);
      final view = ModelView.decode(c.drawing.block(of)?.source);
      if (view == null) continue;
      final at = inserts.where((o) => o.block == of).firstOrNull;
      yield (i, view, at?.scale.x.abs() ?? i.scale.x.abs());
    }
  }
}

/// VIEWUPDATE draws views again after the parts were moved or changed: those
/// selected, or all there are where the drawing is open.
class ViewUpdateCommand extends ViewEditCommand {
  ViewUpdateCommand(super.c);

  @override
  String get name => 'VIEWUPDATE';

  @override
  String get prompt => c.selectionPrompt ?? s.promptUpdateViews;

  @override
  List<String> get keywords => const [];

  @override
  void enter() {
    if (_selecting && c.selection.isEmpty) {
      c.select([
        for (final e in c.entities)
          if (e is CadInsert &&
              ModelView.decode(c.drawing.block(e.block)?.source) != null)
            e,
      ]);
      if (c.selection.isEmpty) {
        c.note(s.noteNoViews);
        finish();
        return;
      }
    }
    super.enter();
  }

  @override
  void begin() {
    super.begin();
    if (_selecting) return;
    final model = shownModel(c.drawing);
    final done = _change(
      (_, v) => v.copyWith(
        // Where they are now, to be known again when they move once more.
        shows: v.shows.isEmpty
            ? null
            : [
                for (final e in v.of(model) ?? const <CadEntity>[])
                  ViewedPart.of(e as CadInsert),
              ],
      ),
      marks: true,
    );
    if (done) c.note(_kept == 0 ? s.noteViewsUpdated : s.noteViewsKept);
    finish();
  }
}

/// VIEWBREAK leaves out the middle of a view of something long, between two
/// points on it.
class ViewBreakCommand extends ViewEditCommand {
  ViewBreakCommand(super.c) {
    _selecting = false;
  }

  Offset? _start;

  @override
  String get name => 'VIEWBREAK';

  (CadInsert, ModelView)? _view;

  @override
  bool get picksObjects => _view == null;

  @override
  bool canPick(CadEntity e) => _view != null || _breakable(e) != null;

  /// The view [e] is, unless it is turned or a detail.
  (CadInsert, ModelView)? _breakable(CadEntity e) {
    if (e is! CadInsert || math.cos(e.rotation) < 1 - 1e-12) return null;
    final v = ModelView.decode(c.drawing.block(e.block)?.source);
    return v == null || v.detail != null ? null : (e, v);
  }

  @override
  Offset? get base => null;

  @override
  String get prompt => _view == null
      ? s.promptSelectView
      : _start == null
      ? s.promptBreakStart
      : s.promptBreakEnd;

  @override
  List<String> get keywords =>
      _start == null && (_view?.$2.breaks.isNotEmpty ?? false)
      ? const ['Restore']
      : const [];

  @override
  void started() {
    final views = [for (final e in c.selection) ?_breakable(e)];
    if (views.length == 1) _take(views.single);
  }

  void _take((CadInsert, ModelView) v) {
    _view = v;
    c.select([v.$1]);
  }

  @override
  void enter() => finish();

  @override
  bool keyword(String k) {
    if (k != 'R' || keywords.isEmpty) return false;
    _change((_, v) => v.copyWith(breaks: const []), marks: true);
    finish();
    return true;
  }

  @override
  void point(Offset p) {
    final view = _view;
    if (view == null) {
      final e = c.entityAt(p);
      if (e != null) {
        if (_breakable(e) case final v?) _take(v);
      }
      return;
    }
    final start = _start;
    if (start == null) {
      _start = p;
      return;
    }
    final (e, was) = view;
    CadVec3 whole(Offset p) => was.broken.whole(
      CadVec3(
        (p.dx - e.position.x) / e.scale.x,
        (p.dy - e.position.y) / e.scale.y,
      ),
    );
    final level = _isLevel(start, p);
    final a = whole(start), b = whole(p);
    final (from, to) = level ? (a.y, b.y) : (a.x, b.x);
    // Less than the gap leaves nothing out.
    if ((to - from).abs() <= was.hatch) {
      c.note(s.noteBreakTooShort);
      return;
    }
    _change(
      (_, v) => v.copyWith(
        breaks: [
          ...v.breaks,
          ViewBreak(math.min(from, to), math.max(from, to), level: level),
        ],
      ),
      marks: true,
    );
    finish();
  }

  /// Whether the break from [a] to [b] takes away from the height.
  static bool _isLevel(Offset a, Offset b) =>
      (b.dy - a.dy).abs() > (b.dx - a.dx).abs();

  /// Where the view will be broken: two lines right across it.
  @override
  List<CadEntity> preview(Offset cursor) {
    final start = _start;
    if (start == null) return const [];
    final (e, view) = _view!;
    final size = CadBounds();
    for (final l in c.drawing.block(e.block)!.entities.whereType<CadLine>()) {
      size
        ..add(l.start.x, l.start.y)
        ..add(l.end.x, l.end.y);
    }
    final level = _isLevel(start, cursor);
    final k = e.scale.x, o = view.hatch;
    CadVec3 at(double x, double y) =>
        CadVec3(e.position.x + k * x, e.position.y + k * y);
    return [
      if (!size.isEmpty)
        for (final p in [start, cursor])
          level
              ? CadLine(
                  c.newProps,
                  start: CadVec3(at(size.minX - o, 0).x, p.dy),
                  end: CadVec3(at(size.maxX + o, 0).x, p.dy),
                )
              : CadLine(
                  c.newProps,
                  start: CadVec3(p.dx, at(0, size.minY - o).y),
                  end: CadVec3(p.dx, at(0, size.maxY + o).y),
                ),
    ];
  }
}
