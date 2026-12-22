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
    _viewport = e is CadViewport ? e : c.viewportAt(c.toScreen(p));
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
