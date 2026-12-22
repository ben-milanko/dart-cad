import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'cad_painter.dart';
import 'cad_view_controller.dart';

/// Model space of a drawing in 3D: from where and how it is seen. The
/// drawing, its layers and the selection are those of [drawing], so that a
/// change made in either view shows in both.
class CadSceneController extends ChangeNotifier {
  CadSceneController(this.drawing) {
    drawing.addListener(_drawingChanged);
  }

  final CadViewController drawing;

  static const _quarter = math.pi / 4;

  /// A third of the way up, so that all three sides look the same.
  static final _isometric = math.atan(math.sqrt1_2);

  /// The corner views, by the direction they look from.
  static final southWest = OrbitCamera(yaw: -3 * _quarter, pitch: _isometric);
  static final southEast = OrbitCamera(yaw: -_quarter, pitch: _isometric);
  static final northEast = OrbitCamera(yaw: _quarter, pitch: _isometric);
  static final northWest = OrbitCamera(yaw: 3 * _quarter, pitch: _isometric);

  static const top = OrbitCamera.top;
  static const bottom = OrbitCamera(yaw: -math.pi / 2, pitch: -math.pi / 2);
  static const front = OrbitCamera.front;
  static const back = OrbitCamera(yaw: math.pi / 2, pitch: 0);
  static const right = OrbitCamera.right;
  static const left = OrbitCamera(yaw: math.pi, pitch: 0);

  CadViewStyle _style = CadViewStyle.shadedWithEdges;
  CadViewStyle get style => _style;
  set style(CadViewStyle s) {
    if (s == _style) return;
    _style = s;
    notifyListeners();
  }

  OrbitCamera _camera = southWest;
  OrbitCamera get camera => _camera;
  set camera(OrbitCamera c) {
    _camera = c;
    notifyListeners();
  }

  CadScene? _scene;
  CadDisplayList? _list;

  /// Everything in model space. Made when first asked for, and again after
  /// the drawing has changed.
  CadScene get scene {
    if (_scene case final s?) return s;
    _list = drawing.displayList;
    return _scene = CadScene.of(drawing.drawing, hidden: drawing.hiddenObjects);
  }

  void _drawingChanged() {
    // Editing and hiding objects make another display list.
    if (_scene != null && !identical(_list, drawing.displayList)) {
      _scene = null;
      // They are of places in the old one.
      _tints = const {};
    }
    notifyListeners();
  }

  /// What a command does with the pointer, instead of selecting; null when
  /// there is none.
  CadSceneTool? get tool => _tool;
  CadSceneTool? _tool;
  set tool(CadSceneTool? t) {
    if (identical(t, _tool)) return;
    _tool = t;
    notifyListeners();
  }

  /// Pointed out on top of everything.
  List<CadSceneMark> get marks => _marks;
  List<CadSceneMark> _marks = const [];
  set marks(List<CadSceneMark> m) {
    if (m.isEmpty && _marks.isEmpty) return;
    _marks = m;
    _shown++;
    notifyListeners();
  }

  /// Gives everything in some block references another colour, 0xRRGGBB.
  Map<CadPlace, int> get tints => _tints;
  Map<CadPlace, int> _tints = const {};
  set tints(Map<CadPlace, int> t) {
    if (t.isEmpty && _tints.isEmpty) return;
    _tints = t;
    _shown++;
    notifyListeners();
  }

  /// Shows the block reference [place] moved or turned by [by], from where
  /// the drawing has it, until the drawing changes; back there when null.
  void movePlace(CadPlace place, CadMatrix? by) {
    scene.move(scene.itemsIn(place), by);
    notifyListeners();
  }

  /// Goes up with the marks and tints.
  int _shown = 0;

  CadSceneHit? Function(Offset at, double reach, bool lines)? _picker;

  /// What the view shows at [at], from its top left corner, at most [reach]
  /// pixels away: the triangle or line, its point in the drawing and the
  /// block reference it is part of. With [lines], a line within reach goes
  /// before the face it is on. Null for text, and when nothing is there.
  CadSceneHit? pick(Offset at, {double reach = 5, bool lines = false}) =>
      _picker?.call(at, reach, lines);

  Size _size = Size.zero;
  bool _fitted = false;

  bool _shows(CadSceneItem i) => i.primitive.isShown(drawing.isLayerVisible);

  /// Moves and zooms to show everything, from the direction of [from] or
  /// the present one.
  void fit([OrbitCamera? from]) {
    final c = from ?? _camera;
    camera = _fit(c.copyWith(scale: _camera.scale, target: _camera.target));
  }

  OrbitCamera _fit(OrbitCamera c) {
    final box = scene.box(_shows);
    if (box == null || _size.isEmpty) return c;
    _fitted = true;
    final (low, high) = box;
    final axes = [c.rightAxis, c.upAxis, c.backAxis];
    final least = [for (final _ in axes) double.infinity];
    final most = [for (final _ in axes) double.negativeInfinity];
    for (final i in scene.items) {
      if (i.isEmpty || !_shows(i)) continue;
      final (a, b) = i.box;
      // A stray that the box leaves out.
      if (a.x < low.x || a.y < low.y || a.z < low.z) continue;
      if (b.x > high.x || b.y > high.y || b.z > high.z) continue;
      final mid = (a + b) * 0.5, half = (b - a) * 0.5;
      for (final (k, d) in axes.indexed) {
        final at = mid.dot(d);
        final r = half.x * d.x.abs() + half.y * d.y.abs() + half.z * d.z.abs();
        least[k] = math.min(least[k], at - r);
        most[k] = math.max(most[k], at + r);
      }
    }
    var target = scene.origin;
    for (final (k, d) in axes.indexed) {
      target = target + d * ((least[k] + most[k]) / 2);
    }
    final w = most[0] - least[0], h = most[1] - least[1];
    if (w <= 0 && h <= 0) return c.copyWith(target: target);
    return c.copyWith(
      target: target,
      scale:
          0.9 *
          math.min(
            _size.width / math.max(w, 1e-9),
            _size.height / math.max(h, 1e-9),
          ),
    );
  }

  /// The view's size, which it calls when laid out. The first one shows
  /// everything.
  void _attach(Size size) {
    _size = size;
    if (!_fitted && !size.isEmpty) _camera = _fit(_camera);
  }

  /// From the scene's coordinates to a picture [ratio] times the size of
  /// the view.
  CadMatrix _view(OrbitCamera c, double ratio) {
    final r = c.rightAxis, u = c.upAxis, b = c.backAxis;
    final s = c.scale * ratio, at = scene.origin - c.target;
    return CadMatrix(
      r.x * s,
      r.y * s,
      r.z * s,
      _size.width * ratio / 2 + at.dot(r) * s,
      -u.x * s,
      -u.y * s,
      -u.z * s,
      _size.height * ratio / 2 - at.dot(u) * s,
      b.x * s,
      b.y * s,
      b.z * s,
      at.dot(b) * s,
    );
  }

  @override
  void dispose() {
    drawing.removeListener(_drawingChanged);
    super.dispose();
  }
}

/// What a command does with the pointer in a [CadSceneView]. Positions are
/// from the view's top left corner; ask [CadSceneController.pick] what is
/// there.
abstract class CadSceneTool {
  const CadSceneTool();

  void tap(Offset at) {}

  /// The pointer moved with no button down; null when it left the view.
  void hover(Offset? at) {}

  /// Whether dragging from [at] is for this rather than for turning the
  /// view.
  bool dragStart(Offset at) => false;
  void dragUpdate(Offset at) {}
  void dragEnd() {}
}

/// A 3D view of model space.
///
/// Dragging turns it about what is under the pointer; dragging with the
/// middle or right button, with Shift, or with two fingers moves it. The
/// wheel and pinching zoom about the pointer. A click selects an object,
/// with Shift one more.
///
/// Keys (when focused): the arrows turn, + and - zoom, Home shows
/// everything, Delete erases the selection and Escape clears it.
class CadSceneView extends StatefulWidget {
  const CadSceneView({
    super.key,
    required this.controller,
    this.focusNode,
    this.autofocus = true,
    this.keyInterceptor,
  });

  final CadSceneController controller;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Sees keys before the view does; true when it has dealt with one.
  final bool Function(KeyEvent event)? keyInterceptor;

  @override
  State<CadSceneView> createState() => _CadSceneViewState();
}

/// What a picture was drawn for.
typedef _Shot = ({
  CadScene scene,
  OrbitCamera camera,
  CadViewStyle style,
  double ratio,
  bool smooth,
  int look,
  int moves,
  int marks,
});

class _CadSceneViewState extends State<CadSceneView> {
  CadSceneController get _c => widget.controller;
  CadViewController get _d => _c.drawing;

  CadSceneRenderer? _renderer;
  CadSceneImage? _picture;
  ui.Image? _image;

  /// What [_image] was drawn for, and what is being drawn now.
  _Shot? _shown, _drawing;

  /// Draws in full once the view has stopped moving.
  Timer? _settle;
  bool _moving = false;

  /// How finely to draw while moving: less when this machine can't keep up.
  double _coarse = 1;

  Size _size = Size.zero;
  double _ratio = 1;

  /// Changes with the layers, colours and selection shown.
  int _look = 0;
  Uint8List _visible = Uint8List(0), _selected = Uint8List(0);
  List<Object?>? _lookedAt;

  final _texts = <int, ui.Picture>{};

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(_changed)
      .._picker = _pick;
  }

  @override
  void didUpdateWidget(CadSceneView old) {
    super.didUpdateWidget(old);
    if (old.controller != _c) {
      old.controller
        ..removeListener(_changed)
        .._picker = null;
      _c
        ..addListener(_changed)
        .._picker = _pick;
      _lookedAt = null;
    }
  }

  @override
  void dispose() {
    _c
      ..removeListener(_changed)
      .._picker = null;
    _settle?.cancel();
    _image?.dispose();
    _dropTexts();
    super.dispose();
  }

  void _dropTexts() {
    for (final p in _texts.values) {
      p.dispose();
    }
    _texts.clear();
  }

  OrbitCamera? _last;
  int _lastMoves = 0;

  void _changed() {
    final moves = _c._scene?.moves ?? 0;
    if (_c.camera != _last || moves != _lastMoves) {
      _last = _c.camera;
      _lastMoves = moves;
      _moving = true;
      _settle?.cancel();
      _settle = Timer(const Duration(milliseconds: 150), () {
        if (mounted) setState(() => _moving = false);
      });
    }
    setState(() {});
  }

  Color get _background =>
      _d.darkBackground ? const Color(0xFF1E2127) : const Color(0xFFFFFFFF);
  Color get _foreground =>
      _d.darkBackground ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
  static const _accent = Color(0xFF4FA3FF);

  /// Finds out what is visible and selected, if that may have changed.
  void _lookAgain() {
    final scene = _c.scene;
    final selection = _d.selection;
    final layers = [for (final l in scene.layers) _d.isLayerVisible(l)];
    final now = [scene, _d.darkBackground, _d.selectionVersion, ...layers];
    if (listEquals(now, _lookedAt)) return;
    _lookedAt = now;
    _look++;
    _dropTexts();
    if (_renderer?.scene != scene) _renderer = CadSceneRenderer(scene);
    final chosen = Set<CadEntity>.identity()..addAll(selection);
    final items = scene.items;
    _visible = Uint8List(items.length);
    _selected = Uint8List(items.length);
    for (var i = 0; i < items.length; i++) {
      if (_c._shows(items[i])) _visible[i] = 1;
      if (chosen.contains(items[i].source)) _selected[i] = 1;
    }
  }

  /// Starts drawing the present view unless it is on screen or under way.
  void _draw() {
    if (_drawing != null || _size.isEmpty) return;
    _lookAgain();
    final ratio = _moving ? math.min(_coarse, _ratio) : _ratio;
    // Without enough pixels for smooth edges, twice as many and an average.
    final smooth = !_moving && ratio < 2;
    final _Shot shot = (
      scene: _c.scene,
      camera: _c.camera,
      style: _c.style,
      ratio: ratio,
      smooth: smooth,
      look: _look,
      moves: _c.scene.moves,
      marks: _c._shown,
    );
    if (shot == _shown) return;
    _drawing = shot;
    final fine = smooth ? ratio * 2 : ratio;
    final k = smooth ? 2 : 1;
    final w = math.max(1, (_size.width * ratio).round());
    final h = math.max(1, (_size.height * ratio).round());
    final clock = Stopwatch()..start();
    final picture = _renderer!.render(
      _c._view(shot.camera, fine),
      w * k,
      h * k,
      style: shot.style,
      colors: CadSceneColors(
        foreground: _foreground.toARGB32() & 0xFFFFFF,
        background: _background.toARGB32() & 0xFFFFFF,
        selected: _accent.toARGB32() & 0xFFFFFF,
      ),
      visible: _visible,
      selected: _selected,
      tints: _tinted(),
      marks: _c.marks,
      lineWidth: math.max(1, fine.round()),
    );
    if (_moving) {
      final ms = clock.elapsedMicroseconds / 1000;
      if (ms > 22) {
        _coarse = math.max(0.4, _coarse * 0.8);
      } else if (ms < 8) {
        _coarse = math.min(math.max(1, _ratio), _coarse * 1.15);
      }
    }
    _picture = picture;
    ui.decodeImageFromPixels(
      smooth ? CadSceneRenderer.halved(picture.pixels, w, h) : picture.pixels,
      w,
      h,
      ui.PixelFormat.rgba8888,
      (image) {
        _drawing = null;
        if (!mounted) {
          image.dispose();
          return;
        }
        setState(() {
          _image?.dispose();
          _image = image;
          _shown = shot;
        });
      },
    );
  }

  /// [CadSceneController.tints] by item.
  Int32List? _tinted() {
    if (_c.tints.isEmpty) return null;
    final items = _c.scene.items;
    final out = Int32List(items.length);
    for (var i = 0; i < items.length; i++) {
      out[i] = -1;
      // The innermost reference that has one.
      for (var p = items[i].place; p != null; p = p.parent) {
        if (_c.tints[p] case final color?) {
          out[i] = color;
          break;
        }
      }
    }
    return out;
  }

  CadSceneHit? _pick(Offset at, double reach, bool lines) {
    final k = _fine;
    return _picture?.pick(at.dx * k, at.dy * k, reach: reach * k, lines: lines);
  }

  /// Pixels of [_picture] per pixel of the view.
  double get _fine {
    final s = _drawing ?? _shown;
    return s == null ? 1 : (s.smooth ? s.ratio * 2 : s.ratio);
  }

  /// The object seen at [at], within [reach] pixels.
  CadEntity? _entityAt(Offset at, double reach) {
    final picture = _picture;
    if (picture == null) return null;
    final k = _fine;
    final hit = picture.itemAt(at.dx * k, at.dy * k, reach: reach * k);
    if (hit != null) return _c.scene.items[hit].source;
    // Text isn't in the picture.
    final view = _c._view(_c.camera, 1);
    for (final i in _c.scene.texts.reversed) {
      if (_visible[i] == 0) continue;
      final item = _c.scene.items[i];
      final run = item.primitive as CadTextRun;
      final m = _onScreen(view, item);
      final det = m.a * m.e - m.b * m.d;
      if (det.abs() < 1e-12) continue;
      final dx = at.dx - m.tx, dy = at.dy - m.ty;
      final x = (dx * m.e - dy * m.b) / det;
      final y = (dy * m.a - dx * m.d) / det;
      final b = run.bounds;
      if (x >= b.minX && x <= b.maxX && y >= b.minY && y <= b.maxY) {
        return item.source;
      }
    }
    return null;
  }

  /// From the coordinates of the text [item] to where [view] shows them.
  CadMatrix _onScreen(CadMatrix view, CadSceneItem item) {
    final o = _c.scene.origin;
    return view *
        (item.moved ?? CadMatrix.identity) *
        CadMatrix.translation(-o.x, -o.y, -o.z) *
        item.primitive.spatial!.plane!;
  }

  void _tap(TapUpDetails d) {
    if (_c.tool case final tool?) {
      tool.tap(d.localPosition);
      return;
    }
    final touch = d.kind == PointerDeviceKind.touch;
    final hit = _entityAt(d.localPosition, touch ? 16 : 5);
    final more = HardwareKeyboard.instance.isShiftPressed;
    if (hit == null) {
      if (!more) _d.clearSelection();
    } else if (_d.isSelectable(hit)) {
      if (more && _d.selection.any((e) => identical(e, hit))) {
        _d.deselect([hit]);
      } else {
        _d.select([hit], add: more);
      }
    }
  }

  Offset _lastFocal = Offset.zero;
  double _lastScale = 1;
  int _buttons = 0;

  /// What turning goes about: what was under the pointer, or null for the
  /// middle of the view.
  CadVec3? _pivot;

  /// What is being dragged with, when that isn't turning the view.
  CadSceneTool? _dragging;

  /// Where the pointer went down, before it had gone far enough to drag.
  Offset _down = Offset.zero;

  void _scaleStart(ScaleStartDetails d) {
    final tool = _c.tool;
    _dragging =
        tool != null &&
            d.pointerCount == 1 &&
            _buttons & (kSecondaryButton | kMiddleMouseButton) == 0 &&
            !HardwareKeyboard.instance.isShiftPressed &&
            tool.dragStart(_down)
        ? tool
        : null;
    _lastFocal = d.localFocalPoint;
    _lastScale = 1;
  }

  /// The point in space of the face seen at [at], or null.
  CadVec3? _pointAt(Offset at) {
    final picture = _picture;
    if (picture == null) return null;
    final k = _fine;
    final z = picture.depthAt((at.dx * k).floor(), (at.dy * k).floor());
    if (!z.isFinite) return null;
    final c = _c.camera;
    final from = at - _size.center(Offset.zero);
    return c.target +
        c.rightAxis * (from.dx / c.scale) -
        c.upAxis * (from.dy / c.scale) +
        c.backAxis * (z / k / c.scale);
  }

  OrbitCamera _turn(OrbitCamera c, double dx, double dy) {
    final next = c.orbit(dx, dy);
    final p = _pivot;
    if (p == null) return next;
    // Keep it where it is on the screen, and at the same depth.
    final d = p - c.target;
    return next.copyWith(
      target:
          p -
          next.rightAxis * d.dot(c.rightAxis) -
          next.upAxis * d.dot(c.upAxis) -
          next.backAxis * d.dot(c.backAxis),
    );
  }

  void _scaleEnd(ScaleEndDetails d) {
    _dragging?.dragEnd();
    _dragging = null;
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    if (_dragging case final tool?) {
      tool.dragUpdate(d.localFocalPoint);
      return;
    }
    final delta = d.localFocalPoint - _lastFocal;
    _lastFocal = d.localFocalPoint;
    var camera = _c.camera;
    final pan =
        d.pointerCount > 1 ||
        _buttons & (kSecondaryButton | kMiddleMouseButton) != 0 ||
        HardwareKeyboard.instance.isShiftPressed;
    camera = pan
        ? camera.pan(delta.dx, delta.dy)
        : _turn(camera, delta.dx, delta.dy);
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
    if (widget.keyInterceptor?.call(e) ?? false) {
      return KeyEventResult.handled;
    }
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    _pivot = null;
    if (k == LogicalKeyboardKey.arrowLeft) {
      _c.camera = _turn(_c.camera, -15, 0);
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _c.camera = _turn(_c.camera, 15, 0);
    } else if (k == LogicalKeyboardKey.arrowUp) {
      _c.camera = _turn(_c.camera, 0, -15);
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _c.camera = _turn(_c.camera, 0, 15);
    } else if (k == LogicalKeyboardKey.equal ||
        k == LogicalKeyboardKey.add ||
        k == LogicalKeyboardKey.numpadAdd) {
      _c.camera = _c.camera.zoom(1.25);
    } else if (k == LogicalKeyboardKey.minus ||
        k == LogicalKeyboardKey.numpadSubtract) {
      _c.camera = _c.camera.zoom(0.8);
    } else if (k == LogicalKeyboardKey.home) {
      _c.fit();
    } else if (k == LogicalKeyboardKey.escape && _d.selection.isNotEmpty) {
      _d.clearSelection();
    } else if ((k == LogicalKeyboardKey.delete ||
            k == LogicalKeyboardKey.backspace) &&
        _d.editable &&
        _d.selection.isNotEmpty) {
      _d.eraseSelection();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Text smaller than this on screen is left out.
  static const _smallestText = 3.0;

  /// Text bigger than this overflows what a GPU can hold of one letter.
  static const _biggestText = 400.0;

  /// Writes the texts, except those behind something, over the picture.
  void _paintTexts(Canvas canvas) {
    final shot = _shown, picture = _picture;
    if (shot == null || shot.look != _look || shot.scene != _c.scene) return;
    final view = _c._view(shot.camera, 1);
    // The picture may already be the next one, a frame ahead.
    final k = shot == (_drawing ?? shot) ? _fine : 0.0;
    final area = Offset.zero & _size;
    for (final i in shot.scene.texts) {
      if (_visible[i] == 0) continue;
      final run = shot.scene.items[i].primitive as CadTextRun;
      final m = _onScreen(view, shot.scene.items[i]);
      final tall = run.height * shot.camera.scale;
      if (tall < _smallestText || tall > _biggestText) continue;
      final b = run.bounds;
      final x = (b.minX + b.maxX) / 2, y = (b.minY + b.maxY) / 2;
      final at = m.map(CadVec3(x, y));
      final reach = math.max(b.width, b.height) * shot.camera.scale;
      if (!area.inflate(reach).contains(Offset(at.x, at.y))) continue;
      if (k > 0 && picture != null && shot.style != CadViewStyle.wireframe) {
        final z = picture.depthAt((at.x * k).floor(), (at.y * k).floor()) / k;
        if (z > at.z + 2) continue;
      }
      final text = _texts[i] ??= CadPictureRecorder(
        displayList: CadDisplayList([run], layers: const []),
        origin: Offset(run.x, run.y),
        isLayerVisible: (_) => true,
        foreground: _foreground,
        colorOverride: _selected[i] != 0 ? _accent : null,
      ).record();
      final o = m.map(CadVec3(run.x, run.y));
      canvas
        ..save()
        ..transform(
          Float64List.fromList([
            m.a, m.d, 0, 0, //
            -m.b, -m.e, 0, 0,
            0, 0, 1, 0,
            o.x, o.y, 0, 1,
          ]),
        )
        ..drawPicture(text)
        ..restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    _ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        _size = box.biggest;
        _c._attach(_size);
        _draw();
        return Focus(
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          onKeyEvent: _key,
          child: Builder(
            builder: (context) => Listener(
              onPointerDown: (e) {
                _buttons = e.buttons;
                _down = e.localPosition;
                _pivot = _pointAt(e.localPosition);
                Focus.of(context).requestFocus();
              },
              onPointerSignal: _signal,
              onPointerHover: (e) => _c.tool?.hover(e.localPosition),
              child: MouseRegion(
                onExit: (_) => _c.tool?.hover(null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _tap,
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
                              ..onStart = _scaleStart
                              ..onUpdate = _scaleUpdate
                              ..onEnd = _scaleEnd,
                          ),
                    },
                    child: ClipRect(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _ScenePainter(
                          image: _image,
                          background: _background,
                          foreground: _foreground,
                          camera: (_shown?.camera ?? _c.camera),
                          texts: _paintTexts,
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
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.image,
    required this.background,
    required this.foreground,
    required this.camera,
    required this.texts,
  });

  final ui.Image? image;
  final Color background, foreground;
  final OrbitCamera camera;
  final void Function(Canvas canvas) texts;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    if (image case final im?) {
      canvas.drawImageRect(
        im,
        Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    texts(canvas);
    _axes(canvas, Offset(44, size.height - 44));
  }

  /// Which way the drawing's axes point, in a corner.
  void _axes(Canvas canvas, Offset at) {
    final axes = [
      ('X', const CadVec3(1, 0), const Color(0xFFE5534B)),
      ('Y', const CadVec3(0, 1), const Color(0xFF46A758)),
      ('Z', CadVec3.unitZ, const Color(0xFF3E8BFF)),
    ];
    final back = camera.backAxis;
    // The nearest last, on top.
    axes.sort((a, b) => a.$2.dot(back).compareTo(b.$2.dot(back)));
    for (final (name, axis, color) in axes) {
      final d = Offset(axis.dot(camera.rightAxis), -axis.dot(camera.upAxis));
      canvas.drawLine(
        at,
        at + d * 26,
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
      if (d.distance < 0.2) continue;
      final label = TextPainter(
        text: TextSpan(
          text: name,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label
        ..paint(canvas, at + d * 34 - label.size.center(Offset.zero))
        ..dispose();
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}
