part of 'cad_commands.dart';

enum _WindowBy { box, polygon, object }

/// What MVIEW and VPCLIP share: a window drawn corner by corner, or taken
/// from a closed object on the sheet.
abstract class _WindowCommand extends CadCommand {
  _WindowCommand(super.c, this._by);

  _WindowBy _by;
  final _pts = <Offset>[];

  /// Cuts a window to [shape], which is [picked] when it was on the sheet.
  void _cut(CadEntity shape, {CadEntity? picked});

  @override
  bool get picksObjects => _by == _WindowBy.object;

  @override
  Offset? get base => _pts.lastOrNull;

  @override
  void point(Offset p) {
    if (_by == _WindowBy.polygon) {
      if (p != _pts.lastOrNull) _pts.add(p);
      return;
    }
    final e = c.entityAt(p);
    if (e == null) return;
    canCutViewport(e) ? _cut(e, picked: e) : c.note(s.noteViewportShape);
  }

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'O':
        _by = _WindowBy.object;
      case 'P':
        _by = _WindowBy.polygon;
      case 'U':
        _pts.removeLast();
      case 'C':
        _close();
    }
    return true;
  }

  /// Options while the corners of a polygon are given.
  List<String> get _polygonOptions => [if (_pts.length >= 3) 'Close', 'Undo'];

  CadPolyline _polygon(List<Offset> corners, {bool closed = true}) =>
      CadPolyline(
        c.newProps,
        vertices: [for (final p in corners) CadPolylineVertex(p.dx, p.dy)],
        closed: closed,
      );

  void _close() {
    final shape = _polygon(_pts);
    // Corners in a line enclose nothing.
    if (canCutViewport(shape)) {
      _cut(shape);
    } else {
      finish();
    }
  }

  @override
  void enter() => _pts.length >= 3 ? _close() : finish();

  @override
  bool value(double v) => _by == _WindowBy.polygon && super.value(v);

  @override
  List<CadEntity> preview(Offset cursor) => _pts.isEmpty
      ? const []
      : [
          _polygon([
            ..._pts,
            if (cursor != _pts.last) cursor,
          ], closed: _pts.length > 1),
        ];
}

/// MVIEW: a viewport by two corners, as big as the paper lets it be, or of
/// another shape. It shows all of the model, at a round scale.
class ViewportCommand extends _WindowCommand {
  ViewportCommand(CadViewController c) : super(c, _WindowBy.box);

  @override
  String get name => 'MVIEW';

  @override
  String get prompt => switch (_by) {
    _WindowBy.box => _pts.isEmpty ? s.promptFirstCorner : s.promptOtherCorner,
    _WindowBy.polygon => _pts.isEmpty ? s.promptFirstPoint : s.promptNextPoint,
    _WindowBy.object => s.promptViewportShape,
  };

  @override
  List<String> get keywords => _pts.isNotEmpty
      ? (_by == _WindowBy.polygon ? _polygonOptions : const [])
      : [
          if (c.paper != null) 'Fit',
          if (_by != _WindowBy.object) 'Object',
          if (_by != _WindowBy.polygon) 'Polygonal',
        ];

  @override
  void started() {
    if (c.layout != null) return;
    c.note(s.noteViewportOnLayout);
    finish();
  }

  void _make(CadBounds window, {CadEntity? shape, CadEntity? picked}) {
    final layout = c.layout;
    if (layout == null || window.width <= 0 || window.height <= 0) return;
    final model = CadDisplayListBuilder(c.drawing)
        .buildModel()
        .robustBounds(include: c.isLayerVisible);
    final made = viewportShowing(
      picked?.props ?? c.newProps,
      window,
      model,
      fullSize: fullSizeScale(c.drawing, layout),
    );
    c.addEntities(
      [shape == null ? made : cutViewport(made, shape)],
      label: s.entityViewport,
      select: true,
      remove: [?picked],
    );
    finish();
  }

  @override
  void _cut(CadEntity shape, {CadEntity? picked}) =>
      _make(outlineBounds(shape), shape: shape, picked: picked);

  @override
  void point(Offset p) {
    if (_by != _WindowBy.box) return super.point(p);
    final a = _pts.firstOrNull;
    if (a == null) {
      _pts.add(p);
      return;
    }
    _make(
      CadBounds()
        ..add(a.dx, a.dy)
        ..add(p.dx, p.dy),
    );
  }

  @override
  bool keyword(String k) {
    final paper = c.paper;
    if (k == 'F' && _pts.isEmpty && paper != null) {
      _make(paper.printable);
      return true;
    }
    return super.keyword(k);
  }

  @override
  List<CadEntity> preview(Offset cursor) => _by != _WindowBy.box
      ? super.preview(cursor)
      : _pts.isEmpty
      ? const []
      : [_rectangle(c.newProps, _pts.first, cursor)];

  @override
  String? readout(Offset cursor) => _by == _WindowBy.box
      ? _boxReadout(c, _pts.firstOrNull, cursor)
      : super.readout(cursor);
}

/// VPORTS: the front, top and side of the model and all of it from a corner,
/// in four viewports that are in line and at one scale.
class FourViewportsCommand extends CadCommand {
  FourViewportsCommand(super.c);

  Offset? _first;

  /// Third angle is what Australia, Britain and America mostly draw in.
  static bool _firstAngle = false;

  @override
  String get name => 'VPORTS';

  @override
  String get prompt => _first == null
      ? s.promptFourViews(
          _firstAngle ? s.keywordFirstAngle : s.keywordThirdAngle,
        )
      : s.promptOtherCorner;

  @override
  List<String> get keywords => _first != null
      ? const []
      : [if (c.paper != null) 'Fit', _firstAngle ? 'Third' : 'FirstAngle'];

  /// F alone is Fit.
  @override
  String keyFor(String name) =>
      name == 'FirstAngle' ? 'FA' : super.keyFor(name);

  @override
  void started() {
    if (c.layout != null && c.activeViewport == null) return;
    c.note(s.noteViewportOnLayout);
    finish();
  }

  void _make(CadBounds window) {
    if (!c.addFourViewports(window, firstAngle: _firstAngle)) {
      c.note(s.noteNothingToShow);
    }
    finish();
  }

  @override
  void point(Offset p) {
    final a = _first;
    if (a == null) {
      _first = p;
      return;
    }
    _make(
      CadBounds()
        ..add(a.dx, a.dy)
        ..add(p.dx, p.dy),
    );
  }

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'F':
        _make(c.paper!.printable);
      case 'FA' || 'T':
        _firstAngle = k == 'FA';
    }
    return true;
  }

  @override
  List<CadEntity> preview(Offset cursor) => switch (_first) {
    final a? => [_rectangle(c.newProps, a, cursor)],
    null => const [],
  };

  @override
  String? readout(Offset cursor) => _boxReadout(c, _first, cursor);
}

/// VPALIGN: viewports whose model is put in line with that of another, at its
/// scale.
class AlignViewportCommand extends CadCommand {
  AlignViewportCommand(super.c);

  CadViewport? _to;

  @override
  String get name => 'VPALIGN';

  @override
  String get prompt =>
      _to == null ? s.promptAlignViewportTo : s.promptAlignViewport;

  @override
  void started() {
    if (c.layout != null && c.activeViewport == null) return;
    c.note(s.noteViewportOnLayout);
    finish();
  }

  @override
  void point(Offset p) {
    final e = c.entityAt(p);
    final v = e is CadViewport ? e : c.viewportOn(p);
    final to = _to;
    if (v == null || identical(v, to)) return;
    if (to == null) {
      _to = v;
      return;
    }
    if (v.locked) return c.note(s.noteViewportLocked);
    final next = alignViewport(v, to);
    if (next == null) return c.note(s.noteViewportsNotInLine);
    c.changeViewport(v, next, label: s.commandAlignViewport);
  }
}

/// VPCLIP: a viewport cut to a closed object or a polygon, or back to a
/// rectangle. What it shows stays where it was.
class ViewportClipCommand extends _WindowCommand {
  ViewportClipCommand(CadViewController c) : super(c, _WindowBy.object);

  CadViewport? _viewport;

  @override
  String get name => 'VPCLIP';

  @override
  String get prompt => _viewport == null
      ? s.promptViewport
      : _by == _WindowBy.object
      ? s.promptViewportShape
      : _pts.isEmpty
      ? s.promptFirstPoint
      : s.promptNextPoint;

  @override
  List<String> get keywords => switch (_viewport) {
    null => const [],
    _ when _pts.isNotEmpty => _polygonOptions,
    final v => [
      if (_by != _WindowBy.object) 'Object',
      if (_by != _WindowBy.polygon) 'Polygonal',
      if (v.boundary != null) 'Delete',
    ],
  };

  @override
  void started() {
    if (c.layout == null) {
      c.note(s.noteViewportOnLayout);
      finish();
      return;
    }
    _viewport = c.selection.whereType<CadViewport>().singleOrNull;
  }

  @override
  void point(Offset p) {
    if (_viewport != null) return super.point(p);
    // By its edge, or anywhere in it.
    final e = c.entityAt(p);
    _viewport = e is CadViewport ? e : c.viewportOn(p);
  }

  @override
  bool keyword(String k) {
    if (k == 'D' && _pts.isEmpty && _viewport?.boundary != null) {
      _replace(cutViewport(_viewport!, null));
      return true;
    }
    return super.keyword(k);
  }

  @override
  void _cut(CadEntity shape, {CadEntity? picked}) => _replace(
    cutViewport(
      _viewport!,
      // The viewport looks as it did, on its own layer.
      withProps(shape, _viewport!.props),
    ),
    picked: picked,
  );

  void _replace(CadViewport next, {CadEntity? picked}) {
    c.session.change(
      c.entities,
      replace: {_viewport!: next},
      remove: [?picked],
      label: s.commandClipViewport,
    );
    c.select([next]);
    finish();
  }
}

enum _ViewportSetting { any, name, scale, view }

/// VPSET: the name, scale, view, lock and visibility of a viewport.
class ViewportSetCommand extends CadCommand {
  ViewportSetCommand(super.c) : _only = false, _asks = _ViewportSetting.any;
  ViewportSetCommand.name(super.c)
    : _only = true,
      _asks = _ViewportSetting.name;
  ViewportSetCommand.scale(super.c)
    : _only = true,
      _asks = _ViewportSetting.scale;
  ViewportSetCommand.view(super.c)
    : _only = true,
      _asks = _ViewportSetting.view;

  /// Whether it is over after one setting.
  final bool _only;
  _ViewportSetting _asks;
  CadViewport? _viewport;

  static const _views = {
    'Top': CadStandardView.top,
    'Bottom': CadStandardView.bottom,
    'Front': CadStandardView.front,
    'bAck': CadStandardView.back,
    'Left': CadStandardView.left,
    'Right': CadStandardView.right,
    'SW': CadStandardView.southWest,
    'SE': CadStandardView.southEast,
    'NE': CadStandardView.northEast,
    'NW': CadStandardView.northWest,
    'Current': null,
  };

  @override
  String get name => 'VPSET';

  @override
  void started() {
    if (c.layout == null) {
      c.note(s.noteViewportOnLayout);
      finish();
      return;
    }
    final all = c.viewports;
    _viewport =
        c.activeViewport ??
        c.selection.whereType<CadViewport>().singleOrNull ??
        (all.length == 1 ? all.single : null);
  }

  @override
  String get prompt => _viewport == null
      ? s.promptViewport
      : switch (_asks) {
          _ViewportSetting.any => s.promptViewportSetting,
          _ViewportSetting.name => s.promptViewportName,
          _ViewportSetting.scale => s.promptViewportScale,
          _ViewportSetting.view => s.promptViewportView,
        };

  @override
  bool get picksInside => _viewport == null;

  @override
  void point(Offset p) {
    if (_viewport != null) return;
    // One that is off has only its edge.
    final e = c.entityAt(p);
    _viewport = e is CadViewport ? e : c.viewportOn(p);
  }

  @override
  bool get acceptsText =>
      _viewport != null &&
      (_asks == _ViewportSetting.name || _asks == _ViewportSetting.scale);

  @override
  List<String> get keywords => switch (_viewport) {
    null => const [],
    final v => switch (_asks) {
      _ViewportSetting.any => [
        'Name',
        'Scale',
        'View',
        v.locked ? 'Unlock' : 'Lock',
        v.on ? 'Off' : 'On',
      ],
      _ViewportSetting.view => _views.keys.toList(),
      _ => const [],
    },
  };

  @override
  bool keyword(String k) {
    final v = _viewport;
    if (v == null || !keywords.any((name) => keyFor(name) == k)) return false;
    if (_asks == _ViewportSetting.view) {
      if (_free) {
        final view = _views.entries.firstWhere((e) => keyFor(e.key) == k);
        _change(c.viewportFrom(v, view.value));
      }
      return true;
    }
    switch (k) {
      case 'N':
        _asks = _ViewportSetting.name;
      case 'S':
        _asks = _ViewportSetting.scale;
      case 'V':
        _asks = _ViewportSetting.view;
      case 'L' || 'U':
        _change(copyViewport(v, locked: k == 'L'));
      default:
        _change(copyViewport(v, on: k == 'ON'));
    }
    return true;
  }

  @override
  String keyFor(String name) => switch (name) {
    'On' => 'ON',
    'Off' => 'OFF',
    _ => super.keyFor(name),
  };

  /// Whether what it shows may change. Says so when not.
  bool get _free {
    if (!_viewport!.locked) return true;
    c.note(s.noteViewportLocked);
    _asks = _ViewportSetting.any;
    if (_only) finish();
    return false;
  }

  @override
  void text(String t) {
    final v = _viewport!;
    if (_asks == _ViewportSetting.name) {
      return _change(copyViewport(v, name: t.trim()));
    }
    if (t.trim().isEmpty) return finish();
    final scale = parsePlotScale(t);
    if (scale == null || !_free) return;
    _change(scaleViewport(v, scale * fullSizeScale(c.drawing, c.layout!)));
  }

  void _change(CadViewport next) {
    c.changeViewport(_viewport!, next, label: s.commandViewportSettings);
    _viewport = next;
    _asks = _ViewportSetting.any;
    if (_only) finish();
  }
}

/// VPLAYER: layers that one viewport alone hides, or shows in another colour.
class ViewportLayerCommand extends CadCommand {
  ViewportLayerCommand(super.c);

  CadViewport? _viewport;

  /// The layers to change; empty while asking for them.
  List<String> _layers = const [];
  bool _color = false;

  @override
  String get name => 'VPLAYER';

  @override
  void started() {
    if (c.layout == null) {
      c.note(s.noteViewportOnLayout);
      finish();
      return;
    }
    final all = c.viewports;
    _viewport = c.layersViewport ?? (all.length == 1 ? all.single : null);
  }

  @override
  String get prompt => _viewport == null
      ? s.promptViewport
      : _layers.isEmpty
      ? s.promptViewportLayers
      : _color
      ? s.promptLayerColor
      : s.promptViewportLayer(_layers.join(', '));

  @override
  bool get picksInside => _viewport == null;

  @override
  void point(Offset p) {
    final v = _viewport;
    if (v == null) {
      // One that is off has only its edge.
      final e = c.entityAt(p);
      _viewport = e is CadViewport ? e : c.viewportOn(p);
    } else if (_layers.isEmpty) {
      _layers = [?c.layerIn(v, p)];
    }
  }

  @override
  bool get acceptsText => _viewport != null && (_layers.isEmpty || _color);

  @override
  List<String> get keywords => _layers.isEmpty || _color
      ? const []
      : const ['Freeze', 'Thaw', 'Color', 'Reset'];

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'C':
        _color = true;
      case 'R':
        _change((v, l) => withLayerLook(freezeIn(v, l, false), l, null));
      default:
        _change((v, l) => freezeIn(v, l, k == 'F'));
    }
    return true;
  }

  @override
  void text(String t) {
    if (t.trim().isEmpty) return enter();
    if (_color) {
      final color = parseColor(t);
      if (color == null) return c.note(s.noteNoSuchColor(t.trim()));
      return _change(
        (v, l) => withLayerLook(
          v,
          l,
          (layerLookIn(v, l) ?? const CadLayerLook()).copyWith(color: color),
        ),
      );
    }
    _layers = _named(t);
    if (_layers.isEmpty) c.note(s.noteNoSuchLayer(t.trim()));
  }

  /// The layers [t] names: one or more with commas between, where * stands
  /// for anything.
  List<String> _named(String t) {
    final names = [
      for (final part in t.split(','))
        if (part.trim().isNotEmpty)
          RegExp(
            '^${part.trim().split('*').map(RegExp.escape).join('.*')}\$',
            caseSensitive: false,
          ),
    ];
    return [
      for (final l in c.listedLayers)
        if (names.any((n) => n.hasMatch(l))) l,
    ];
  }

  void _change(CadViewport Function(CadViewport v, String layer) change) {
    final v = _viewport!;
    final next = _layers.fold(v, change);
    c.changeViewport(v, next, label: s.commandViewportLayers);
    _viewport = next;
    _layers = const [];
    _color = false;
  }

  @override
  void enter() {
    if (_layers.isEmpty) return finish();
    _layers = const [];
    _color = false;
  }
}

const _colorNames = [
  'red',
  'yellow',
  'green',
  'cyan',
  'blue',
  'magenta',
  'white',
];

/// The colour [t] says: a number from 1 to 255, red, green and blue as
/// 255,128,0, or the English name of one of the first seven. Null for
/// anything else.
CadColor? parseColor(String t) {
  final text = t.trim().toLowerCase();
  final named = _colorNames.indexOf(text);
  if (named >= 0) return CadIndexColor(named + 1);
  final parts = [for (final p in text.split(',')) int.tryParse(p.trim())];
  if (parts case [final n?] when n >= 1 && n <= 255) return CadIndexColor(n);
  if (parts case [final r?, final g?, final b?]
      when [r, g, b].every((v) => v >= 0 && v <= 255)) {
    return CadTrueColor(r << 16 | g << 8 | b);
  }
  return null;
}
