import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What a [CadPartView] shows and from where.
class CadPartController extends ChangeNotifier {
  CadPartController(TriMesh mesh, {this._edges = const []})
    : _renderer = MeshRenderer(mesh);

  MeshRenderer _renderer;
  MeshRenderer get renderer => _renderer;
  TriMesh get mesh => _renderer.mesh;

  /// How the part is shown.
  CadViewStyle get style => _style;
  CadViewStyle _style = CadViewStyle.shadedWithEdges;
  set style(CadViewStyle s) {
    if (s == _style) return;
    _style = s;
    notifyListeners();
  }

  List<SheetEdge> _edges;

  /// Edges that can be picked.
  List<SheetEdge> get edges => _edges;

  /// Shows another mesh, or the same part changed, from the same place, or
  /// from further off where the part was all in view and no longer would be.
  /// The selected edge stays selected if [edges] still has it.
  void show(TriMesh mesh, {List<SheetEdge> edges = const []}) {
    final whole = _inView;
    _renderer = MeshRenderer(mesh);
    if (whole && !_inView) {
      _camera = _camera.fit(mesh, _size.width, _size.height);
    }
    _edges = edges;
    final s = _selected;
    _selected = s == null
        ? null
        : edges
              .where((e) => e.edge == s.edge && listEquals(e.path, s.path))
              .firstOrNull;
    notifyListeners();
  }

  /// Whether all of the part can be seen.
  bool get _inView {
    if (_size.isEmpty || mesh.points.isEmpty) return false;
    final (lo, hi) = mesh.bounds;
    final view = (Offset.zero & _size).inflate(1);
    return [
      for (final x in [lo.x, hi.x])
        for (final y in [lo.y, hi.y])
          for (final z in [lo.z, hi.z]) CadVec3(x, y, z),
    ].every((p) => view.contains(toScreen(p)));
  }

  List<List<CadVec3>> _lines = const [];
  final _picked = <int>{};

  /// Lines on the part, straight or as a row of points, of which several
  /// can be picked: each click adds one or takes it off again. Setting them
  /// clears [picked].
  List<List<CadVec3>> get lines => _lines;
  set lines(List<List<CadVec3>> lines) {
    _lines = lines;
    _picked.clear();
    notifyListeners();
  }

  /// Which of [lines] are picked.
  Set<int> get picked => Set.unmodifiable(_picked);

  void _toggle(int line) {
    if (!_picked.remove(line)) _picked.add(line);
    notifyListeners();
  }

  void clearPicked() {
    _picked.clear();
    notifyListeners();
  }

  List<List<CadVec3>> _highlight = const [];

  /// Lines drawn over the part to point something out, which can't be
  /// picked.
  List<List<CadVec3>> get highlight => _highlight;
  set highlight(List<List<CadVec3>> lines) {
    _highlight = lines;
    notifyListeners();
  }

  SheetEdge? _selected;
  SheetEdge? get selected => _selected;
  set selected(SheetEdge? e) {
    if (e == _selected) return;
    _selected = e;
    notifyListeners();
  }

  int? Function(int face)? _faceColor;

  /// The colour of each face as 0xRRGGBB, by its number in the mesh; null,
  /// or for a face, means the view's own colour.
  int? Function(int face)? get faceColor => _faceColor;
  set faceColor(int? Function(int face)? f) {
    _faceColor = f;
    notifyListeners();
  }

  OrbitCamera _camera = const OrbitCamera();
  OrbitCamera get camera => _camera;
  set camera(OrbitCamera c) {
    _camera = c;
    notifyListeners();
  }

  Size _size = Size.zero;
  bool _fitted = false;

  /// Moves and zooms to show the whole part, from the direction of [from]
  /// or the present one.
  void fit([OrbitCamera? from]) {
    _fitted = !_size.isEmpty && mesh.points.isNotEmpty;
    camera = (from ?? _camera).fit(mesh, _size.width, _size.height);
  }

  /// The view's size, which it calls when laid out. The first one fits the
  /// part to it.
  void _attach(Size size) {
    _size = size;
    if (!_fitted && !size.isEmpty && mesh.points.isNotEmpty) {
      _fitted = true;
      _camera = _camera.fit(mesh, size.width, size.height);
    }
  }

  Offset toScreen(CadVec3 p) {
    final v = _camera.project(p, _size.width, _size.height);
    return Offset(v.x, v.y);
  }

  /// The number of the face seen at [at], or null off the part.
  int? faceAt(Offset at) =>
      _renderer.faceAt(_camera, at.dx, at.dy, _size.width, _size.height);

  /// The edge drawn nearest [at], within [reach] pixels. Of edges about as
  /// near, the one closest to the viewer.
  SheetEdge? edgeAt(Offset at, {double reach = 12}) {
    final i = _nearest(
      [
        for (final e in _edges) [e.start, e.end],
      ],
      at,
      reach,
    );
    return i == null ? null : _edges[i];
  }

  /// The number of the one of [lines] drawn nearest [at], likewise, leaving
  /// out what is behind the part.
  int? lineAt(Offset at, {double reach = 12}) =>
      _nearest(_lines, at, reach, visible: true);

  int? _nearest(
    List<List<CadVec3>> lines,
    Offset at,
    double reach, {
    bool visible = false,
  }) {
    int? best;
    var bestScore = double.infinity;
    for (final (i, line) in lines.indexed) {
      for (var k = 1; k < line.length; k++) {
        final a = _camera.project(line[k - 1], _size.width, _size.height);
        final b = _camera.project(line[k], _size.width, _size.height);
        final dx = b.x - a.x, dy = b.y - a.y;
        final l = dx * dx + dy * dy;
        final t = l == 0
            ? 0.0
            : (((at.dx - a.x) * dx + (at.dy - a.y) * dy) / l).clamp(0.0, 1.0);
        final p = Offset(a.x + dx * t, a.y + dy * t);
        final d = (p - at).distance;
        if (d > reach) continue;
        final depth = a.z + (b.z - a.z) * t;
        // A pixel nearer the pointer is worth 50 nearer the viewer.
        final score = d - depth * _camera.scale / 50;
        if (score >= bestScore) continue;
        if (visible) {
          final hit = _renderer.hitAt(
            _camera,
            p.dx,
            p.dy,
            _size.width,
            _size.height,
          );
          if (hit != null && hit.z > depth + 2 / _camera.scale) continue;
        }
        bestScore = score;
        best = i;
      }
    }
    return best;
  }
}

/// A 3D view of a part.
///
/// Dragging turns the part; dragging with the middle or right button, with
/// Shift, or with two fingers moves it. The wheel and pinching zoom about
/// the pointer. A click selects the edge under it, and a double-click shows
/// the whole part.
///
/// Keys (when focused): the arrows turn, + and - zoom, Home shows the whole
/// part, Escape clears the selection.
class CadPartView extends StatefulWidget {
  const CadPartView({
    super.key,
    required this.controller,
    this.color = const Color(0xFF9FB4CC),
    this.edgeColor = const Color(0xFF1B2733),
    this.background = const Color(0xFFF3F5F8),
    this.accentColor = const Color(0xFFFF9800),
    this.focusNode,
    this.autofocus = true,
    this.onTap,
    this.onContextMenu,
  });

  final CadPartController controller;
  final Color color, edgeColor, background;

  /// The selected edge, and the one under the pointer.
  final Color accentColor;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Called with where a click was, after it has picked an edge or cleared
  /// the selection. Not called for one that picked a line.
  final ValueChanged<Offset>? onTap;

  /// Called with where a right-click was, in the view and on screen, after
  /// it has selected an edge it was on.
  final void Function(Offset local, Offset global)? onContextMenu;

  @override
  State<CadPartView> createState() => _CadPartViewState();
}

class _CadPartViewState extends State<CadPartView> {
  CadPartController get _c => widget.controller;

  ui.Image? _image;

  /// What [_image] was drawn for, and what is being drawn now.
  Object? _shown, _drawing;

  /// Draws smoothly once the part has stopped moving.
  Timer? _settle;
  bool _moving = false;

  SheetEdge? _hover;
  int? _hoverLine;
  Offset _lastFocal = Offset.zero;
  double _lastScale = 1;
  int _buttons = 0;
  Size _size = Size.zero;
  double _ratio = 1;

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
  }

  @override
  void didUpdateWidget(CadPartView old) {
    super.didUpdateWidget(old);
    if (old.controller != _c) {
      old.controller.removeListener(_changed);
      _c.addListener(_changed);
      _hover = null;
      _hoverLine = null;
    }
  }

  @override
  void dispose() {
    _c.removeListener(_changed);
    _settle?.cancel();
    _image?.dispose();
    super.dispose();
  }

  void _changed() {
    _moving = true;
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _moving = false);
    });
    setState(() {});
  }

  /// Starts drawing the present view unless it is on screen or under way.
  void _draw() {
    if (_drawing != null || _size.isEmpty) return;
    // While moving, one pixel per logical pixel is enough and keeps up.
    final ratio = _moving ? math.min(1.0, _ratio) : _ratio;
    final w = math.max(1, (_size.width * ratio).round());
    final h = math.max(1, (_size.height * ratio).round());
    final smooth = !_moving && ratio < 2;
    final key = (
      _c.renderer,
      _c.camera,
      w,
      h,
      smooth,
      _c.faceColor,
      _c.style,
      widget.color,
      widget.edgeColor,
    );
    if (key == _shown) return;
    _drawing = key;
    final picture = _c.renderer.render(
      _c.camera.copyWith(scale: _c.camera.scale * ratio),
      w,
      h,
      color: widget.color.toARGB32() & 0xFFFFFF,
      faceColor: _c.faceColor,
      style: _c.style,
      edgeColor: widget.edgeColor.toARGB32() & 0xFFFFFF,
      smooth: smooth,
    );
    ui.decodeImageFromPixels(picture.pixels, w, h, ui.PixelFormat.rgba8888, (
      image,
    ) {
      _drawing = null;
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = image;
        _shown = key;
      });
    });
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    final delta = d.localFocalPoint - _lastFocal;
    _lastFocal = d.localFocalPoint;
    var camera = _c.camera;
    final pan =
        d.pointerCount > 1 ||
        _buttons & (kSecondaryButton | kMiddleMouseButton) != 0 ||
        HardwareKeyboard.instance.isShiftPressed;
    camera = pan
        ? camera.pan(delta.dx, delta.dy)
        : camera.orbit(delta.dx, delta.dy);
    if (d.scale != _lastScale && d.scale > 0) {
      final at = d.localFocalPoint - _size.center(Offset.zero);
      camera = camera.zoom(d.scale / _lastScale, at.dx, at.dy);
      _lastScale = d.scale;
    }
    _c.camera = camera;
  }

  void _signal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      final at = e.localPosition - _size.center(Offset.zero);
      _c.camera = _c.camera.zoom(
        math.exp(-e.scrollDelta.dy / 400),
        at.dx,
        at.dy,
      );
    });
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowLeft) {
      _c.camera = _c.camera.orbit(-15, 0);
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _c.camera = _c.camera.orbit(15, 0);
    } else if (k == LogicalKeyboardKey.arrowUp) {
      _c.camera = _c.camera.orbit(0, -15);
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _c.camera = _c.camera.orbit(0, 15);
    } else if (k == LogicalKeyboardKey.equal ||
        k == LogicalKeyboardKey.add ||
        k == LogicalKeyboardKey.numpadAdd) {
      _c.camera = _c.camera.zoom(1.25);
    } else if (k == LogicalKeyboardKey.minus ||
        k == LogicalKeyboardKey.numpadSubtract) {
      _c.camera = _c.camera.zoom(0.8);
    } else if (k == LogicalKeyboardKey.home) {
      _c.fit();
    } else if (k == LogicalKeyboardKey.escape && _c.selected != null) {
      _c.selected = null;
    } else if (k == LogicalKeyboardKey.escape && _c.picked.isNotEmpty) {
      _c.clearPicked();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _setHover(SheetEdge? e, [int? line]) {
    if (e == _hover && line == _hoverLine) return;
    setState(() {
      _hover = e;
      _hoverLine = line;
    });
  }

  @override
  Widget build(BuildContext context) {
    _ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        _size = box.biggest;
        _c._attach(_size);
        _draw();
        // An edge of an earlier shape of the part is no guide any more.
        final hover = _c.edges.contains(_hover) ? _hover : null;
        return Focus(
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          onKeyEvent: _key,
          child: Builder(
            builder: (context) => MouseRegion(
              onHover: (e) => _setHover(
                _c.edgeAt(e.localPosition),
                _c.lineAt(e.localPosition),
              ),
              onExit: (_) => _setHover(null),
              child: Listener(
                onPointerDown: (e) {
                  _buttons = e.buttons;
                  Focus.of(context).requestFocus();
                },
                onPointerSignal: _signal,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) {
                    final reach = d.kind == PointerDeviceKind.touch
                        ? 24.0
                        : 12.0;
                    final line = _c.lineAt(d.localPosition, reach: reach);
                    if (line != null) {
                      _c._toggle(line);
                      return;
                    }
                    _c.selected = _c.edgeAt(d.localPosition, reach: reach);
                    widget.onTap?.call(d.localPosition);
                  },
                  onSecondaryTapUp: (d) {
                    final edge = _c.edgeAt(d.localPosition);
                    if (edge != null) _c.selected = edge;
                    widget.onContextMenu?.call(
                      d.localPosition,
                      d.globalPosition,
                    );
                  },
                  onDoubleTap: _c.fit,
                  child: RawGestureDetector(
                    gestures: {
                      // The plain detector only listens to the main button.
                      ScaleGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            ScaleGestureRecognizer
                          >(
                            () => ScaleGestureRecognizer(
                              allowedButtonsFilter: (_) => true,
                            ),
                            (r) => r
                              ..onStart = (d) {
                                _lastFocal = d.localFocalPoint;
                                _lastScale = 1;
                              }
                              ..onUpdate = _scaleUpdate,
                          ),
                    },
                    child: ClipRect(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _PartPainter(
                          image: _image,
                          background: widget.background,
                          accent: widget.accentColor,
                          hover: [
                            ?_line(hover),
                            if (_hoverLine case final i?
                                when i < _c.lines.length)
                              _points(_c.lines[i]),
                          ],
                          highlight: [for (final l in _c.highlight) _points(l)],
                          selected: [
                            ?_line(_c.selected),
                            for (final i in _c.picked) _points(_c.lines[i]),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Offset>? _line(SheetEdge? e) =>
      e == null ? null : _points([e.start, e.end]);

  List<Offset> _points(List<CadVec3> line) => [
    for (final p in line) _c.toScreen(p),
  ];
}

class _PartPainter extends CustomPainter {
  _PartPainter({
    required this.image,
    required this.background,
    required this.accent,
    required this.hover,
    required this.highlight,
    required this.selected,
  });

  final ui.Image? image;
  final Color background, accent;
  final List<List<Offset>> hover, highlight, selected;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final im = image;
    if (im != null) {
      canvas.drawImageRect(
        im,
        Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    void draw(List<List<Offset>> lines, double width, double alpha) {
      for (final l in lines) {
        canvas.drawPath(
          Path()..addPolygon(l, false),
          Paint()
            ..color = accent.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    draw(highlight, 2, 1);
    draw(hover, 4, 0.5);
    draw(selected, 5, 1);
  }

  @override
  bool shouldRepaint(_PartPainter old) =>
      old.image != image ||
      old.background != background ||
      old.accent != accent ||
      !_same(old.hover, hover) ||
      !_same(old.highlight, highlight) ||
      !_same(old.selected, selected);

  static bool _same(List<List<Offset>> a, List<List<Offset>> b) =>
      a.length == b.length && a.indexed.every((e) => listEquals(e.$2, b[e.$1]));
}
