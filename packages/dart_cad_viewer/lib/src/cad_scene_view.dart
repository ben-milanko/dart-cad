import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera, lookOf;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'cad_diagnostics.dart';
import 'cad_ghost.dart';
import 'cad_highlight.dart';
import 'cad_lens.dart';
import 'cad_scan_compare.dart';
import 'cad_painter.dart';
import 'cad_view_controller.dart';
import 'gpu/scene_drawer.dart';
import 'gpu/scene_gpu.dart';
import 'orbit_marks.dart';

/// Model space of a drawing in 3D: from where and how it is seen. The
/// drawing, its layers and the selection are those of [drawing], so that a
/// change made in either view shows in both.
class CadSceneController extends ChangeNotifier implements CadLens {
  CadSceneController(this.drawing) : inViewport = false {
    drawing.addListener(_drawingChanged);
  }

  /// Shows the viewport [drawing] is being worked on in, right where that is
  /// on the screen. It has no view of its own: moving and turning it changes
  /// the viewport.
  CadSceneController.inViewport(this.drawing) : inViewport = true {
    drawing.addListener(_drawingChanged);
    _followViewport();
  }

  final bool inViewport;

  void _followViewport() {
    final v = drawing.activeViewport, camera = drawing.viewportCamera;
    if (v == null || camera == null) return;
    _fitted = true;
    if (_size.isEmpty) _size = drawing.viewportSize;
    _camera = camera;
    _style = v.style;
    // It may hide or recolour other layers now.
    if (_through case final was?
        when !identical(was.frozenLayers, v.frozenLayers) ||
            !identical(was.layerLooks, v.layerLooks)) {
      _dropScene();
    }
    _through = v;
  }

  CadViewport? _through;

  final CadViewController drawing;

  /// Tells when something changes that menus and buttons show: the style,
  /// perspective, [tool], or which of the usual views this is. Unlike this
  /// controller it keeps quiet while the view turns, moves and zooms, which
  /// is for every frame.
  Listenable get settings => _settings;
  final _settings = ValueNotifier<Object?>(null);

  @override
  void notifyListeners() {
    _settings.value = (
      _style,
      _perspective,
      _tool,
      _cutting.value != null,
      _usualViews.indexWhere(looksFrom),
    );
    super.notifyListeners();
  }

  /// The plane this is cut open with, for what shows it while it moves.
  ValueListenable<CadSceneCut?> get cutting => _cutting;
  final _cutting = ValueNotifier<CadSceneCut?>(null);

  @override
  CadSceneCut? get cut => _cutting.value;
  @override
  set cut(CadSceneCut? c) {
    if (c == cut) return;
    _cutting.value = c;
    notifyListeners();
  }

  @override
  CadLight get light => _light;
  CadLight _light = CadLight.usual;
  @override
  set light(CadLight l) {
    if (l == _light) return;
    _light = l;
    notifyListeners();
  }

  @override
  CadBox? get modelBox {
    bool isPart(CadSceneItem i) =>
        (i.primitive is CadSkin || i.primitive is CadScanSkin) && _shows(i);
    final box = scene.box(isPart) ?? scene.box(_shows), o = scene.origin;
    return box == null ? null : CadBox(box.$1 + o, box.$2 + o);
  }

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
  static final _usualViews = [
    ...[top, bottom, front, back, right, left],
    ...[southWest, southEast, northEast, northWest],
  ];

  CadViewStyle _style = CadViewStyle.shadedWithEdges;
  CadViewStyle get style => _style;
  set style(CadViewStyle s) {
    if (s == _style) return;
    _style = s;
    notifyListeners();
  }

  /// Whether what is further away looks smaller.
  bool get perspective => _perspective;
  bool _perspective = false;
  set perspective(bool on) {
    if (on == _perspective) return;
    _perspective = on;
    notifyListeners();
  }

  /// How far in front of the target the eye is, in pixels of the view; null
  /// for a parallel view. Zooming brings it nearer in the drawing.
  double? get _eye => _perspective
      ? math.max(1, 1.4 * math.max(_size.width, _size.height))
      : null;

  OrbitCamera _camera = southWest;
  @override
  OrbitCamera get camera => _camera;
  @override
  set camera(OrbitCamera c) {
    _endGlide(false);
    if (inViewport) return drawing.aimViewport(c);
    _camera = c;
    notifyListeners();
  }

  _Glide? _glide;

  /// Whether this gets to where [turnTo] sends it; null when it isn't on
  /// its way.
  Future<bool>? get turning => _glide?.done.future;

  /// Turns smoothly to look from the direction of [from], at everything.
  /// Whatever else moves the view meanwhile stops that.
  void turnTo(OrbitCamera from) {
    final to = _fit(
      from.copyWith(scale: _camera.scale, target: _camera.target),
    );
    if (inViewport || looksFrom(from) && _glide == null) {
      camera = to;
      return;
    }
    _endGlide(false);
    _glide = _Glide(_camera, to);
    notifyListeners();
  }

  void _glideAt(double t) {
    final glide = _glide!;
    _camera = t >= 1 ? glide.to : glide.at(t);
    if (t >= 1) _endGlide(true);
    notifyListeners();
  }

  void _endGlide(bool arrived) {
    final glide = _glide;
    _glide = null;
    glide?.done.complete(arrived);
  }

  CadScene? _scene;
  CadDisplayList? _list;

  final _keeper = CadSceneKeeper();

  /// Everything in model space. Made when first asked for, and again after
  /// the drawing has changed.
  CadScene get scene {
    if (_scene case final s?) return s;
    _list = drawing.displayList;
    return _scene = CadDiagnostics.time<CadScene>(
      '3D scene',
      () => _keeper.of(
        drawing.drawing,
        hidden: drawing.hiddenObjects,
        through: _through,
      ),
    );
  }

  /// What of [scene] shows: all of it, unless it is [cut].
  CadScene get shown => _cutOpen(scene, _cutScene, (made) => _cutScene = made);
  _CutScene? _cutScene, _cutStandIn;

  /// [whole] cut by [cut], as in [was] if that is still right.
  CadScene _cutOpen(
    CadScene whole,
    _CutScene? was,
    void Function(_CutScene) keep,
  ) {
    final by = cut;
    if (by == null) return whole;
    if (was != null &&
        identical(was.whole, whole) &&
        was.moves == whole.moves &&
        was.by == by) {
      return was.scene;
    }
    final made = CadDiagnostics.time('3D cut', () => whole.cutBy(by));
    keep((whole: whole, moves: whole.moves, by: by, scene: made));
    return made;
  }

  /// What of the [standIn] shows.
  CadScene? get _shownStandIn => switch (_standIn) {
    null => null,
    final s => _cutOpen(s.scene, _cutStandIn, (made) => _cutStandIn = made),
  };

  /// Shown in place of what [scene] has in a block reference, while that is
  /// changed in a way the drawing doesn't keep, such as unfolding it. Made
  /// with [CadScene.standIn], and gone when [scene] is another. Changing it is
  /// quick, whatever else is in the drawing.
  ({CadPlace place, CadScene scene})? get standIn => _standIn;
  ({CadPlace place, CadScene scene})? _standIn;
  set standIn(({CadPlace place, CadScene scene})? s) {
    if (s == _standIn) return;
    _standIn = s;
    notifyListeners();
  }

  /// [shown] with the [standIn] in it too. What that hides is still there: see
  /// [_shows].
  CadScene get _whole {
    final own = _shownStandIn, scene = shown;
    if (own == null) return scene;
    if (_wholeOf case (final of, final from, final whole)
        when identical(of, own) && identical(from, scene)) {
      return whole;
    }
    final whole = scene.joined(own);
    _wholeOf = (own, scene, whole);
    return whole;
  }

  (CadScene, CadScene, CadScene)? _wholeOf;

  /// What the colours of the scans say.
  CadScanComparison? _compared;

  void _dropScene() {
    _scene = null;
    // They are of places in the old one.
    _tints = const {};
    _standIn = null;
    _wholeOf = null;
    _cutScene = null;
    _cutStandIn = null;
  }

  void _drawingChanged() {
    if (!identical(_ghost, drawing.command?.ghost)) _dropGhost();
    // Editing and hiding objects make another display list.
    if (_scene != null && !identical(_list, drawing.displayList)) {
      _dropScene();
    }
    if (!identical(_compared, drawing.comparison)) {
      _compared = drawing.comparison;
      _shown++;
    }
    if (inViewport) _followViewport();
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

  /// Goes up with the marks, the tints and the colours of scans.
  int _shown = 0;

  CadSceneHit? Function(Offset at, double reach, bool lines)? _picker;

  /// What the view shows at [at], from its top left corner, at most [reach]
  /// pixels away: the triangle or line, its point in the drawing and the
  /// block reference it is part of. With [lines], a line within reach goes
  /// before the face it is on. Null for text, and when nothing is there.
  @override
  CadSceneHit? pick(Offset at, {double reach = 5, bool lines = false}) =>
      _isShown(at) ? _picker?.call(at, reach, lines) : null;

  /// Nothing shows beside the viewport.
  bool _isShown(Offset at) => !inViewport || drawing.isInActiveViewport(at);

  Size _size = Size.zero;
  bool _fitted = false;

  // --- as a lens for the drawing ---

  CadEntity? Function(Offset at, double reach)? _entityPicker;

  @override
  CadEntity? entityAt(Offset screen, double reach) =>
      _isShown(screen) ? _entityPicker?.call(screen, reach) : null;

  @override
  double get scale => _camera.scale;

  @override
  CadVec3 get towardsViewer => _camera.backAxis;

  @override
  Offset project(CadVec3 p) {
    final d = p - _camera.target;
    final s = _camera.scale, eye = _eye;
    var x = d.dot(_camera.rightAxis) * s, y = -d.dot(_camera.upAxis) * s;
    if (eye != null) {
      // Not from behind the eye, where everything is upside down.
      final k = eye / math.max(eye - d.dot(_camera.backAxis) * s, eye * 0.02);
      x *= k;
      y *= k;
    }
    return Offset(_size.width / 2 + x, _size.height / 2 + y);
  }

  @override
  CadVec3 facing(Offset screen) {
    final d = screen - _size.center(Offset.zero);
    return _camera.target +
        _camera.rightAxis * (d.dx / _camera.scale) -
        _camera.upAxis * (d.dy / _camera.scale);
  }

  @override
  (CadVec3, CadVec3) ray(Offset screen) {
    final at = facing(screen), back = _camera.backAxis;
    final eye = _eye;
    return (
      at,
      eye == null
          ? back
          : (_camera.target + back * (eye / _camera.scale) - at).normalized(),
    );
  }

  @override
  Offset? onPlane(Offset screen, double height) {
    final at = facing(screen), back = _camera.backAxis;
    final eye = _eye;
    final ray = eye == null
        ? back
        : _camera.target + back * (eye / _camera.scale) - at;
    // Within two degrees of its edge.
    if (ray.z.abs() < 0.035 * ray.length) return null;
    final t = (height - at.z) / ray.z;
    // Beyond the horizon, or behind the eye.
    if (eye != null && t >= 0.98) return null;
    final p = at + ray * t;
    return Offset(p.x, p.y);
  }

  final _allItems = _ItemsBySource(), _shownItems = _ItemsBySource();

  /// Everything drawn from [e], cut away or not.
  List<CadSceneItem> _itemsOf(CadEntity e) => _allItems.of(scene, e);

  /// Gives the lines [items] show on the screen to [line], outlines of
  /// filled areas and boxes round text included, as if moved by [by].
  void _edges(
    CadScene scene,
    Iterable<CadSceneItem> items,
    CadMatrix? by,
    void Function(double ax, double ay, double bx, double by) line, {
    bool boxes = false,
  }) {
    final o = scene.origin;
    final eye = _eye;
    final whole = _viewOf(_camera, 1, o);
    final cx = _size.width / 2, cy = _size.height / 2;
    for (final i in items) {
      var m = whole * (i.moved ?? CadMatrix.identity);
      if (by != null) {
        m =
            m *
            CadMatrix.translation(-o.x, -o.y, -o.z) *
            by *
            CadMatrix.translation(o.x, o.y, o.z);
      }
      void from(CadVec3 p, CadVec3 q) {
        var a = m.map(p), b = m.map(q);
        if (eye != null) {
          final most = eye * 0.98;
          if (a.z > most && b.z > most) return;
          if (a.z > most) a = b + (a - b) * ((most - b.z) / (a.z - b.z));
          if (b.z > most) b = a + (b - a) * ((most - a.z) / (b.z - a.z));
          final k = eye / (eye - a.z), l = eye / (eye - b.z);
          a = CadVec3(cx + (a.x - cx) * k, cy + (a.y - cy) * k);
          b = CadVec3(cx + (b.x - cx) * l, cy + (b.y - cy) * l);
        }
        line(a.x, a.y, b.x, b.y);
      }

      void ring(List<CadVec3> ps) {
        for (var k = 0; k < ps.length; k++) {
          from(ps[k], ps[(k + 1) % ps.length]);
        }
      }

      CadVec3 at(Float64List l, int k) =>
          CadVec3(l[k * 3], l[k * 3 + 1], l[k * 3 + 2]);
      if (!boxes) {
        final (l0, l1) = i.lines;
        for (var k = l0; k < l1; k++) {
          from(at(scene.lines, k * 2), at(scene.lines, k * 2 + 1));
        }
        final (r0, r1) = i.rings;
        for (var k = r0; k < r1; k++) {
          ring([
            for (var c = scene.rings[k * 2]; c < scene.rings[k * 2 + 1]; c++)
              at(scene.corners, c),
          ]);
        }
      }
      if (boxes || i.scanMatrix != null) {
        // The box around it.
        final a = i.low, b = i.high;
        CadVec3 corner(int k) => CadVec3(
          k & 1 == 0 ? a.x : b.x,
          k & 2 == 0 ? a.y : b.y,
          k & 4 == 0 ? a.z : b.z,
        );
        for (var k = 0; k < 8; k++) {
          for (final side in [1, 2, 4]) {
            if (k & side == 0) from(corner(k), corner(k | side));
          }
        }
      }
      if (i.primitive case CadTextRun(
        :final bounds,
        spatial: CadSpatial(:final plane?),
      )) {
        ring([
          for (final (x, y) in [
            (bounds.minX, bounds.minY),
            (bounds.maxX, bounds.minY),
            (bounds.maxX, bounds.maxY),
            (bounds.minX, bounds.maxY),
          ])
            plane.map(CadVec3(x, y)) - o,
        ]);
      }
    }
  }

  @override
  bool get taken => _tool != null;

  @override
  CadBox? boxOf(Iterable<CadEntity> es) {
    final o = scene.origin;
    CadBox? box;
    for (final i in es.expand(_itemsOf)) {
      if (i.isEmpty || !_shows(i)) continue;
      final (low, high) = i.box;
      final b = CadBox(low + o, high + o);
      box = box == null ? b : box | b;
    }
    return box;
  }

  @override
  Float32List edgesOf(Iterable<CadEntity> es, [CadMatrix? by]) {
    final out = <double>[];
    _edges(
      shown,
      es.expand((e) => _shownItems.of(shown, e)).where(_shows),
      by,
      (ax, ay, bx, by) => out
        ..add(ax)
        ..add(ay)
        ..add(bx)
        ..add(by),
    );
    return Float32List.fromList(out);
  }

  /// How many lines a highlight can have before it is boxes.
  @visibleForTesting
  int mostEdges = 60000;

  @override
  Float32List edgesMatching(CadMatch match) {
    final scene = shown;
    final items = [
      for (final i in scene.items)
        if (!i.isEmpty && match(i.primitive.layer, i.source)) i,
    ];
    final out = <double>[];
    void line(double ax, double ay, double bx, double by) => out
      ..add(ax)
      ..add(ay)
      ..add(bx)
      ..add(by);
    var lines = 0;
    for (final i in items) {
      lines += i.lines.$2 - i.lines.$1 + i.corners.$2 - i.corners.$1;
    }
    _edges(scene, items, null, line, boxes: lines > mostEdges);
    return Float32List.fromList(out);
  }

  @override
  Float32List edgesOfNew(List<CadEntity> es) {
    final out = <double>[];
    final made = CadScene.from(
      CadDisplayListBuilder(
        drawing.drawing,
        spatial: true,
      ).buildEntities(es, around: drawing.displayList.bounds),
    );
    _edges(
      made,
      made.items,
      null,
      (ax, ay, bx, by) => out
        ..add(ax)
        ..add(ay)
        ..add(bx)
        ..add(by),
    );
    return Float32List.fromList(out);
  }

  @override
  List<CadEntity> within(
    List<Offset> shape, {
    bool crossing = false,
    bool open = false,
  }) {
    if (shape.length < 2) return const [];
    bool inside(double x, double y) {
      var into = false;
      for (var i = 0, j = shape.length - 1; i < shape.length; j = i++) {
        final a = shape[i], b = shape[j];
        if ((a.dy > y) != (b.dy > y) &&
            x < (b.dx - a.dx) * (y - a.dy) / (b.dy - a.dy) + a.dx) {
          into = !into;
        }
      }
      return into;
    }

    bool crosses(double ax, double ay, double bx, double by) {
      final dx = bx - ax, dy = by - ay;
      for (var i = open ? 1 : 0; i < shape.length; i++) {
        final p = shape[(i - 1) % shape.length];
        final e = shape[i] - p;
        final det = dx * e.dy - dy * e.dx;
        if (det == 0) continue;
        final x = p.dx - ax, y = p.dy - ay;
        final t = (x * e.dy - y * e.dx) / det, s = (x * dy - y * dx) / det;
        if (t >= 0 && t <= 1 && s >= 0 && s <= 1) return true;
      }
      return false;
    }

    // Everything of an object has to be inside, or any of it.
    final scene = shown;
    final out = <CadEntity>[];
    for (final e in drawing.entities) {
      final items = _shownItems.of(scene, e).where(_shows);
      var any = false, all = true, hit = false;
      for (final i in items) {
        if (crossing ? hit : !all) break;
        _edges(scene, [i], null, (ax, ay, bx, by) {
          any = true;
          if (crossing) {
            hit = hit || !open && inside(ax, ay) || crosses(ax, ay, bx, by);
          } else {
            all = all && inside(ax, ay) && inside(bx, by);
          }
        });
      }
      if (any && (crossing ? hit : all)) out.add(e);
    }
    return out;
  }

  // --- what follows the pointer ---

  CadGhost? _ghost;
  CadSceneRenderer? _ghostRenderer;

  /// The picture of [_ghost], what it was drawn for, where it was on the
  /// screen then, and where its middle was.
  ({ui.Image image, Object key, Rect area, Offset middle})? _ghostShown;

  /// A picture of it is being made.
  bool _ghostBusy = false;

  /// Pixels of the screen for each of the view.
  double _ratio = 1;

  void _dropGhost() {
    _ghostShown?.image.dispose();
    _ghostShown = null;
    _ghostRenderer = null;
    _ghost = null;
  }

  @override
  void paintGhost(Canvas canvas, CadGhost ghost, CadMatrix by) {
    if (!identical(ghost, _ghost)) {
      _dropGhost();
      _ghost = ghost;
      _ghostRenderer = CadSceneRenderer(ghost.scene);
    }
    final box = ghost.scene.box((_) => true);
    if (box == null || _size.isEmpty) return;
    final (low, high) = box;
    final o = ghost.scene.origin;
    Offset at(CadVec3 p) => project(by.map(o + p));
    final middle = at((low + high) * 0.5);
    final corners = [
      for (final x in [low.x, high.x])
        for (final y in [low.y, high.y])
          for (final z in [low.z, high.z]) at(CadVec3(x, y, z)),
    ];
    var area = Rect.fromPoints(corners.first, corners.last);
    for (final p in corners) {
      area = area.expandToInclude(Rect.fromCircle(center: p, radius: 3));
    }
    final view = Offset.zero & _size;
    if (_perspective || area.overlaps(view)) {
      // In a parallel view moving it doesn't change how it looks, so one
      // picture does unless most of it is outside.
      final fits =
          !_perspective &&
          area.width <= _size.width * 2 &&
          area.height <= _size.height * 2;
      if (!fits) area = view;
      final c = _camera;
      final key = (
        (c.rightAxis, c.upAxis, c.scale, _style, drawing.background),
        (by.a, by.b, by.d, by.e),
        fits ? null : (by.tx, by.ty, by.tz, c.target, _eye, _size),
      );
      if (!_ghostBusy && key != _ghostShown?.key) {
        _drawGhost(ghost, by, key, area, middle, fits ? 4e6 : 1.5e6);
      }
    }
    if (_ghostShown case final shown?) {
      final im = shown.image;
      canvas.drawImageRect(
        im,
        Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
        shown.area.shift(middle - shown.middle),
        Paint()
          ..color = ghostTint
          ..filterQuality = FilterQuality.medium,
      );
    }
    // Its texts, which aren't in the picture, as boxes.
    if (ghost.scene.texts.isEmpty) return;
    final lines = <double>[];
    _edges(
      ghost.scene,
      [for (final i in ghost.scene.texts) ghost.scene.items[i]],
      by,
      (ax, ay, bx, by) => lines.addAll([ax, ay, bx, by]),
    );
    canvas.drawRawPoints(
      ui.PointMode.lines,
      Float32List.fromList(lines),
      Paint()..color = _foreground,
    );
  }

  /// Makes a picture of [area] of the screen with at most [most] pixels.
  void _drawGhost(
    CadGhost ghost,
    CadMatrix by,
    Object key,
    Rect area,
    Offset middle,
    double most,
  ) {
    final k = math.min(
      math.max(2.0, _ratio),
      math.sqrt(most / (area.width * area.height)),
    );
    final w = math.max(1, (area.width * k).ceil());
    final h = math.max(1, (area.height * k).ceil());
    final o = ghost.scene.origin;
    final eye = _eye;
    final picture = _ghostRenderer!.render(
      CadMatrix.translation(-area.left * k, -area.top * k) *
          _viewOf(_camera, k, o) *
          CadMatrix.translation(-o.x, -o.y, -o.z) *
          by *
          CadMatrix.translation(o.x, o.y, o.z),
      w,
      h,
      style: _style,
      light: _light,
      eye: eye == null ? null : eye * k,
      colors: CadSceneColors(
        foreground: _foreground.toARGB32() & 0xFFFFFF,
        background: _background.toARGB32() & 0xFFFFFF,
      ),
      lineWidth: math.max(1, k.round()),
    );
    _ghostBusy = true;
    ui.decodeImageFromPixels(picture.pixels, w, h, ui.PixelFormat.rgba8888, (
      image,
    ) {
      _ghostBusy = false;
      if (identical(ghost, _ghost)) {
        _ghostShown?.image.dispose();
        _ghostShown = (
          image: image,
          key: key,
          area: Rect.fromLTWH(area.left, area.top, w / k, h / k),
          middle: middle,
        );
      } else {
        image.dispose();
      }
      // The latest one may have been waiting for this.
      _ghost?.changed();
    });
  }

  Color get _background => Color(0xFF000000 | drawing.background);
  Color get _foreground => drawing.darkBackground
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF000000);

  @override
  double heightOf(CadEntity e, double x, double y) {
    if (e is CadInsert) return e.position.z;
    final scene = this.scene, o = scene.origin;
    final px = x - o.x, py = y - o.y;
    var near = double.infinity, z = 0.0;
    for (final i in _itemsOf(e)) {
      void look(Float64List from, int first, int last) {
        for (var k = first * 3; k < last * 3; k += 3) {
          final dx = from[k] - px, dy = from[k + 1] - py;
          final d = dx * dx + dy * dy;
          if (d < near) (near, z) = (d, from[k + 2] + o.z);
        }
      }

      look(scene.lines, i.lines.$1 * 2, i.lines.$2 * 2);
      look(scene.corners, i.corners.$1, i.corners.$2);
      if (i.primitive
          case CadTextRun(
            x: final tx,
            y: final ty,
            spatial: CadSpatial(:final plane?),
          )
          when near.isInfinite) {
        z = plane.map(CadVec3(tx, ty)).z;
      }
    }
    return z;
  }

  @override
  void panBy(Offset delta) => camera = _camera.pan(delta.dx, delta.dy);

  @override
  void zoomAt(Offset focus, double factor) {
    final at = focus - _size.center(Offset.zero);
    camera = _camera.zoom(factor, at.dx, at.dy);
  }

  @override
  void zoomToRect(Rect rect) => camera = _camera.copyWith(
    target: facing(rect.center),
    scale:
        _camera.scale *
        math.min(_size.width / rect.width, _size.height / rect.height),
  );

  @override
  void zoomExtents() => fit();

  @override
  void zoomTo(Iterable<CadEntity> es) => camera = _fit(
    _camera,
    of: es.expand(_itemsOf).where((i) => !i.isEmpty && _shows(i)).toList(),
  );

  @override
  void turnBy(Offset delta, Offset about) {
    if (about != _turnedAbout) {
      _turnedAbout = about;
      _turnPivot = pointAt(about);
    }
    turn(delta.dx, delta.dy, about: _turnPivot);
  }

  Offset? _turnedAbout;
  CadVec3? _turnPivot;

  @override
  CadSceneCircle? circleOf(CadSceneHit hit) {
    final line = hit.line;
    if (line == null) return null;
    final scene = _whole;
    final key = (scene, scene.moves, hit.item, line);
    if (key != _circleOf) {
      _circleOf = key;
      _circle = sceneCircleOf(scene, hit.item, line.$1, line.$2);
    }
    return _circle;
  }

  (CadScene, int, CadSceneItem, (CadVec3, CadVec3))? _circleOf;
  CadSceneCircle? _circle;

  @override
  CadSceneFace? faceOf(CadSceneHit hit) {
    final face = hit.face;
    if (face == null) return null;
    final scene = _whole;
    // Anywhere on a face it is the same one.
    final key = (scene, scene.moves, hit.item);
    final last = _face;
    if (key == _faceOf &&
        last != null &&
        last.triangles.contains(hit.triangle)) {
      return last;
    }
    _faceOf = key;
    return _face = sceneFaceOf(scene, hit.item, face);
  }

  (CadScene, int, CadSceneItem)? _faceOf;
  CadSceneFace? _face;

  /// The point in space of what is seen at [at], or null.
  CadVec3? pointAt(Offset at) => pick(at, reach: 0)?.point;

  bool _shows(CadSceneItem i) {
    if (!i.primitive.isShown(drawing.isLayerVisible)) return false;
    final s = _standIn;
    return s == null ||
        !(i.place?.isIn(s.place) ?? false) ||
        [s.scene, ?_shownStandIn].any(
          (own) => own.items.any((o) => identical(o.primitive, i.primitive)),
        );
  }

  /// Whether there are parts with faces, which styles show in different
  /// ways.
  @override
  bool get hasParts {
    if (_partsOf != scene) {
      _partsOf = scene;
      _hasParts = scene.items.any(
        (i) => i.primitive is CadSkin || i.primitive is CadScanSkin,
      );
    }
    return _hasParts;
  }

  /// Whether a 3D scan is showing, which the plan can't.
  bool get showsScan =>
      scene.items.any((i) => i.primitive is CadScanSkin && _shows(i));

  CadScene? _partsOf;
  bool _hasParts = false;

  /// Whether this looks from the direction of [c], or is turning to there.
  bool looksFrom(OrbitCamera c) {
    final now = _glide?.to ?? _camera;
    return (now.backAxis - c.backAxis).length < 1e-6 &&
        (now.rightAxis - c.rightAxis).length < 1e-6;
  }

  /// Whether this looks straight down with north up, as the plan does.
  bool get isPlan => !_perspective && _glide == null && _isNearTop(1e-6);

  bool _isNearTop(double by) =>
      (_camera.backAxis - OrbitCamera.top.backAxis).length <= by &&
      (_camera.rightAxis - OrbitCamera.top.rightAxis).length <= by;

  /// Looks straight down when it all but does.
  void snapToTop() {
    if (_glide != null || !_isNearTop(0.05)) return;
    camera = OrbitCamera.top.copyWith(
      scale: _camera.scale,
      target: _camera.target,
    );
  }

  /// Looks at what the plan of [drawing] shows, straight down.
  void lookAsPlan() {
    final box = scene.box(_shows);
    final at = drawing.center;
    _fitted = true;
    // This takes the place of the plan, but isn't laid out yet.
    if (_size.isEmpty) _size = drawing.viewportSize;
    camera = OrbitCamera.top.copyWith(
      scale: drawing.scale,
      target: CadVec3(
        at.dx,
        at.dy,
        scene.origin.z + (box == null ? 0 : (box.$1.z + box.$2.z) / 2),
      ),
    );
  }

  /// Looks the way [v] does, at everything there is.
  void lookLike(CadModelView v) {
    final (right, _, back) = v.axes;
    _style = v.style;
    _perspective = v.perspective;
    fit(OrbitCamera.facing(right: right, back: back), true);
  }

  /// What files keep of how this looks at the drawing.
  CadModelView get modelView => CadModelView.of(
    right: _camera.rightAxis,
    back: _camera.backAxis,
    target: _camera.target,
    height: math.max(_size.height, 1) / _camera.scale,
    aspect: _size.isEmpty ? 1.5 : _size.width / _size.height,
    style: _style,
    perspective: _perspective,
  );

  /// Has the plan of [drawing] show what is in the middle of this.
  void showInPlan() =>
      drawing.lookAt(Offset(_camera.target.x, _camera.target.y), _camera.scale);

  /// Turns as if dragging by [dx], [dy] pixels, about [about], which stays
  /// where it is on the screen, or the middle of the view.
  void turn(double dx, double dy, {CadVec3? about}) {
    _orbitCentre = about ?? _camera.target;
    camera = _turned(_camera, dx, dy, about);
  }

  /// What the drawing is being turned about, marked in the view until
  /// [stopTurning]. Null when it isn't being turned.
  CadVec3? get orbitCentre => _orbitCentre;
  CadVec3? _orbitCentre;

  @override
  void stopTurning() {
    if (_orbitCentre == null) return;
    _orbitCentre = null;
    notifyListeners();
  }

  static OrbitCamera _turned(OrbitCamera c, double dx, double dy, CadVec3? p) {
    final next = c.orbit(dx, dy);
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

  /// Moves and zooms to show everything, from the direction of [from] or
  /// the present one. With [parts], just those when there are any.
  void fit([OrbitCamera? from, bool parts = false]) {
    final c = from ?? _camera;
    camera = _fit(
      c.copyWith(scale: _camera.scale, target: _camera.target),
      parts: parts,
    );
  }

  /// Moves and zooms to show what is in [place], from the direction of
  /// [from] or the present one.
  void fitTo(CadPlace place, [OrbitCamera? from]) {
    final c = from ?? _camera;
    camera = _fit(
      c.copyWith(scale: _camera.scale, target: _camera.target),
      only: place,
    );
  }

  /// With [parts], just those when there are any: flat drawing around one
  /// would make it tiny. With [only], what is in that.
  OrbitCamera _fit(
    OrbitCamera c, {
    bool parts = false,
    CadPlace? only,
    List<CadSceneItem>? of,
  }) {
    bool isPart(CadSceneItem i) =>
        (i.primitive is CadSkin || i.primitive is CadScanSkin) && _shows(i);
    // A cut leaves the view where it is.
    final all = [...scene.items, ...?_standIn?.scene.items];
    final include = only != null
        ? (CadSceneItem i) => _shows(i) && (i.place?.isIn(only) ?? false)
        : parts && all.any(isPart)
        ? isPart
        : _shows;
    if (_size.isEmpty || (of?.isEmpty ?? false)) return c;
    // Of all there is, without the strays. What is asked for is all shown.
    final box = of == null
        ? switch ((scene.box(include), _standIn?.scene.box(include))) {
            (final a?, final b?) => _around(a, b),
            (final a, final b) => a ?? b,
          }
        : null;
    if (of == null && box == null) return c;
    _fitted = true;
    final axes = [c.rightAxis, c.upAxis, c.backAxis];
    final least = [for (final _ in axes) double.infinity];
    final most = [for (final _ in axes) double.negativeInfinity];
    for (final i in of ?? all) {
      if (of == null && (i.isEmpty || !include(i))) continue;
      final (a, b) = i.box;
      if (box case (final low, final high)?) {
        if (a.x < low.x || a.y < low.y || a.z < low.z) continue;
        if (b.x > high.x || b.y > high.y || b.z > high.z) continue;
      }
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
      scale: math.min(
        _scaleFor(w, most[2] - least[2], _size.width),
        _scaleFor(h, most[2] - least[2], _size.height),
      ),
    );
  }

  /// The scale at which something [across] and [deep] takes up most of
  /// [room] pixels, with its near side in perspective.
  double _scaleFor(double across, double deep, double room) {
    final eye = _eye;
    return 0.9 *
        room /
        (math.max(across, 1e-9) +
            (eye == null ? 0 : 0.9 * room * deep / 2 / eye));
  }

  /// The view's size, which it calls when laid out. The first one shows
  /// the parts, or everything when there are none.
  void _attach(Size size) {
    _size = size;
    if (!_fitted && !size.isEmpty) _camera = _fit(_camera, parts: true);
  }

  /// From the scene's coordinates to a picture [ratio] times the size of
  /// the view.
  CadMatrix _view(OrbitCamera c, double ratio) =>
      _viewOf(c, ratio, scene.origin);

  /// [_view] from coordinates relative to [origin].
  CadMatrix _viewOf(OrbitCamera c, double ratio, CadVec3 origin) {
    final r = c.rightAxis, u = c.upAxis, b = c.backAxis;
    final s = c.scale * ratio, at = origin - c.target;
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
    _dropGhost();
    _settings.dispose();
    _cutting.dispose();
    super.dispose();
  }
}

/// What a command does with the pointer in a [CadSceneView]. Positions are
/// from the view's top left corner; ask [CadSceneController.pick] what is
/// there.
abstract class CadSceneTool {
  const CadSceneTool();

  void tap(Offset at) {}

  /// The second of two quick taps in one place, after [tap] had both.
  void doubleTap(Offset at) {}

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
/// Dragging turns it about what is under the pointer, and so does dragging
/// with the middle button and Shift, as over the plan; dragging with the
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
    this.onReady,
    this.onTurned,
    this.onContextMenu,
  });

  /// Right-click, at a global position. What is there has been selected by
  /// then.
  final ValueChanged<Offset>? onContextMenu;

  /// The first picture is there; until then this is clear, for the plan to
  /// show through.
  final VoidCallback? onReady;

  /// Turning by dragging has ended.
  final VoidCallback? onTurned;

  final CadSceneController controller;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Sees keys before the view does; true when it has dealt with one.
  final bool Function(KeyEvent event)? keyInterceptor;

  @override
  State<CadSceneView> createState() => _CadSceneViewState();
}

/// Turns the plan inside it in space: dragging with the middle button and
/// Shift, or with Shift and two fingers on a trackpad. The [CadView] in here
/// needs [CadView.turnable].
class CadOrbitArea extends StatefulWidget {
  const CadOrbitArea({
    super.key,
    required this.turn,
    required this.onTurned,
    required this.child,
    this.drawing,
  });

  /// When it is being worked on in a viewport of a sheet, that is what
  /// turns, without asking [turn].
  final CadViewController? drawing;

  /// Shows the drawing in space, looking as the plan did, and gives that to
  /// be turned; null when it can't be, or already is.
  final CadSceneController? Function() turn;

  /// The drag has ended.
  final VoidCallback onTurned;
  final Widget child;

  static bool isOrbit(PointerDownEvent e) =>
      e.buttons & kMiddleMouseButton != 0 &&
      HardwareKeyboard.instance.isShiftPressed;

  @override
  State<CadOrbitArea> createState() => _CadOrbitAreaState();
}

class _CadOrbitAreaState extends State<CadOrbitArea> {
  /// Where a drag that turns began, until it moves.
  Offset? _from;
  CadSceneController? _turning;
  CadVec3? _pivot;

  /// The drawing whose viewport is being turned.
  CadViewController? _inViewport;

  void _move(Offset by) {
    if (_from case final from?) {
      if (by == Offset.zero) return;
      _from = null;
      if (widget.drawing case final d? when d.activeViewport != null) {
        if (d.activeViewportLocked) {
          return d.note(d.strings.noteViewportLocked);
        }
        final lens = d.lens;
        final at = d.toWorld(from);
        _pivot = lens is CadSceneController
            ? lens.pointAt(from)
            : CadVec3(at.dx, at.dy);
        _inViewport = d;
      }
      if (_inViewport != null) {
        _turnViewport(by);
        return;
      }
      final c = _turning = widget.turn();
      if (c == null) return;
      if (c.drawing.lens != null) {
        _pivot = c.pointAt(from);
      } else {
        final at = c.drawing.toWorld(from);
        _pivot = CadVec3(at.dx, at.dy, c.camera.target.z);
      }
    }
    if (_inViewport != null) return _turnViewport(by);
    _turning?.turn(by.dx, by.dy, about: _pivot);
  }

  void _turnViewport(Offset by) {
    final d = _inViewport!, camera = d.viewportCamera;
    if (camera == null) return;
    if (d.lens case final CadSceneController scene) {
      return scene.turn(by.dx, by.dy, about: _pivot);
    }
    d.aimViewport(CadSceneController._turned(camera, by.dx, by.dy, _pivot));
  }

  void _end() {
    final turned = _turning != null;
    if (_inViewport case final d?) {
      d.lens?.stopTurning();
      d.straightenViewport();
    }
    _inViewport = null;
    _turning?.stopTurning();
    _from = null;
    _turning = null;
    if (turned) widget.onTurned();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) {
      if (CadOrbitArea.isOrbit(e)) _from = e.localPosition;
    },
    onPointerMove: (e) => _move(e.localDelta),
    onPointerUp: (_) => _end(),
    onPointerCancel: (_) => _end(),
    onPointerPanZoomStart: (e) {
      if (HardwareKeyboard.instance.isShiftPressed) _from = e.localPosition;
    },
    onPointerPanZoomUpdate: (e) => _move(e.localPanDelta),
    onPointerPanZoomEnd: (_) => _end(),
    child: widget.child,
  );
}

/// The way from one view to another.
class _Glide {
  _Glide(this.from, this.to);

  final OrbitCamera from, to;
  final done = Completer<bool>();

  OrbitCamera at(double t) {
    double mix(double a, double b) => a + (b - a) * t;
    // The short way round.
    double turn(double a, double b) =>
        a + math.atan2(math.sin(b - a), math.cos(b - a)) * t;
    return OrbitCamera(
      yaw: turn(from.yaw, to.yaw),
      pitch: mix(from.pitch, to.pitch),
      roll: turn(from.roll, to.roll),
      target: from.target + (to.target - from.target) * t,
      scale: from.scale * math.pow(to.scale / from.scale, t),
    );
  }
}

/// The [scene] that [whole] is when cut [by] a plane.
typedef _CutScene = ({
  CadScene whole,
  int moves,
  CadSceneCut by,
  CadScene scene,
});

(CadVec3, CadVec3) _around((CadVec3, CadVec3) a, (CadVec3, CadVec3) b) {
  final both = CadBox(a.$1, a.$2) | CadBox(b.$1, b.$2);
  return (both.low, both.high);
}

/// What a scene has of each object, found once.
class _ItemsBySource {
  CadScene? _scene;
  Map<CadEntity, List<CadSceneItem>> _items = const {};

  List<CadSceneItem> of(CadScene scene, CadEntity e) {
    if (_scene != scene) {
      _scene = scene;
      _items = Map.identity();
      for (final i in scene.items) {
        if (i.source case final source?) (_items[source] ??= []).add(i);
      }
    }
    return _items[e] ?? const [];
  }
}

/// What a picture was drawn for.
typedef _Shot = ({
  CadScene scene,
  CadScene? standIn,
  OrbitCamera camera,
  Size size,
  CadViewStyle style,
  CadLight light,
  double? eye,
  double ratio,
  bool smooth,
  int look,
  int moves,
  int marks,
  CadVec3? centre,
});

/// A piece of picture beside the one of the view, for moving across. In
/// pixels of the view, from the corner of the picture it goes with.
class _Tile {
  _Tile(this.full, this.shown, this.image);

  /// What [image] is of, and how much of that to show.
  final Rect full;
  Rect shown;
  final ui.Image image;
}

class _CadSceneViewState extends State<CadSceneView>
    with SingleTickerProviderStateMixin {
  CadSceneController get _c => widget.controller;
  CadViewController get _d => _c.drawing;

  /// Draws the whole scene, with the stand-in there may be.
  CadSceneRenderer? _renderer;

  /// What the renderer last drew of the whole view; null when the graphics
  /// card does that.
  CadSceneImage? _picture;

  /// Draws on the graphics card; null when there is no way to, or not yet.
  SceneDrawer? _gpu;

  /// The last scene and whether the graphics card can draw it.
  (CadScene, bool)? _gpuDraws;
  ui.Image? _image;
  bool _ready = false;

  /// What [_image] was drawn for, and what is being drawn now.
  _Shot? _shown, _drawing;

  /// Draws in full once the view has stopped moving.
  Timer? _settle;
  bool _moving = false;

  /// How finely to draw while moving: less when this machine can't keep up.
  double _coarse = 1;

  /// How many points of a scan to draw while moving, in the same way.
  int _scanShare = 400000;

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
      .._picker = _pick
      .._entityPicker = _entityAt;
    PaintingBinding.instance.systemFonts.addListener(_fontsChanged);
    openSceneGpu().then((open) {
      if (mounted && open != null) setState(() => _gpu = open());
    });
  }

  @override
  void didUpdateWidget(CadSceneView old) {
    super.didUpdateWidget(old);
    if (old.controller != _c) {
      old.controller
        ..removeListener(_changed)
        .._picker = null
        .._entityPicker = null;
      _c
        ..addListener(_changed)
        .._picker = _pick
        .._entityPicker = _entityAt;
      _lookedAt = null;
    }
  }

  @override
  void dispose() {
    _c
      ..removeListener(_changed)
      .._picker = null
      .._entityPicker = null;
    PaintingBinding.instance.systemFonts.removeListener(_fontsChanged);
    _settle?.cancel();
    _ticker.dispose();
    _image?.dispose();
    _dropTiles();
    _gpu?.dispose();
    _dropTexts();
    super.dispose();
  }

  /// A font was added that text may have been waiting for.
  void _fontsChanged() {
    CadPictureRecorder.clearLayoutCache();
    if (mounted) setState(() {});
  }

  void _dropTexts() {
    for (final p in _texts.values) {
      p.dispose();
    }
    _texts.clear();
  }

  OrbitCamera? _last;
  int _lastMoves = 0;
  CadScene? _lastStandIn;
  CadSceneCut? _lastCut;

  static const _glideTime = Duration(milliseconds: 250);

  late final Ticker _ticker = createTicker((elapsed) {
    if (_c._glide == null) {
      _ticker.stop();
      return;
    }
    final t = elapsed.inMicroseconds / _glideTime.inMicroseconds;
    if (t >= 1) _ticker.stop();
    _c._glideAt(t >= 1 ? 1 : Curves.easeInOut.transform(t));
  });
  _Glide? _gliding;

  /// Sets off to where [CadSceneController.turnTo] sends the view, from the
  /// first picture on.
  void _glide() {
    final glide = _c._glide;
    if (glide == _gliding || !_ready) return;
    _gliding = glide;
    _ticker.stop();
    if (glide == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c._glideAt(1);
    } else {
      _ticker.start();
    }
  }

  void _changed() {
    _glide();
    final moves = _c._scene?.moves ?? 0;
    final standIn = _c._standIn?.scene;
    if (_c.cut != _lastCut) {
      _lastCut = _c.cut;
      _last = null;
    }
    if (_c.camera != _last ||
        moves != _lastMoves ||
        !identical(standIn, _lastStandIn)) {
      _last = _c.camera;
      _lastStandIn = standIn;
      _lastMoves = moves;
      _moving = true;
      _settle?.cancel();
      _settle = Timer(const Duration(milliseconds: 150), () {
        if (mounted) setState(() => _moving = false);
      });
    }
    setState(() {});
  }

  Color get _background => _c._background;
  Color get _foreground => _c._foreground;
  static const _accent = Color(0xFF4FA3FF);

  /// Finds out what is visible and selected, if that may have changed.
  void _lookAgain() {
    final scene = _c.shown;
    final selection = _d.selection;
    final layers = [for (final l in scene.layers) _d.isLayerVisible(l)];
    final now = [
      scene,
      _c._standIn?.place,
      _d.background,
      _d.selectionVersion,
      CadPictureRecorder.fontsVersion,
      ...layers,
    ];
    if (listEquals(now, _lookedAt)) return;
    _lookedAt = now;
    _look++;
    _dropTexts();
    final chosen = Set<CadEntity>.identity()..addAll(selection);
    final items = scene.items;
    _visible = Uint8List(items.length);
    _selected = Uint8List(items.length);
    for (var i = 0; i < items.length; i++) {
      if (_c._shows(items[i])) _visible[i] = 1;
      if (chosen.contains(items[i].source)) _selected[i] = 1;
    }
  }

  /// What to give the plain renderer: everything, with the stand-in.
  ({
    CadSceneRenderer renderer,
    Uint8List visible,
    Uint8List selected,
    Int32List? tints,
    List<CadMaterial?>? materials,
  })
  _plain() {
    final scene = _c._whole, standIn = _c._shownStandIn;
    var renderer = _renderer;
    if (renderer?.scene != scene) renderer = null;
    renderer ??= _renderer = CadSceneRenderer(scene);
    final tints = _tinted(), materials = _materialsOf(scene);
    if (standIn == null) {
      return (
        renderer: renderer,
        visible: _visible,
        selected: _selected,
        tints: tints,
        materials: materials,
      );
    }
    final n = _visible.length, all = scene.items.length;
    return (
      renderer: renderer,
      visible: Uint8List(all)
        ..setAll(0, _visible)
        ..setAll(n, _standInVisible(standIn)),
      selected: Uint8List(all)..setAll(0, _selected),
      tints: tints == null
          ? null
          : (Int32List(all)
              ..setAll(0, tints)
              ..setAll(n, _tintItems(standIn))),
      materials: materials,
    );
  }

  Uint8List _standInVisible(CadScene s) =>
      Uint8List.fromList([for (final i in s.items) _c._shows(i) ? 1 : 0]);

  /// The present view.
  _Shot _shotNow(
    double ratio,
    bool smooth, {
    bool marks = true,
    OrbitCamera? camera,
  }) => (
    scene: _c.shown,
    standIn: _c._shownStandIn,
    camera: camera ?? _c.camera,
    size: _size,
    style: _c.style,
    light: _c.light,
    eye: _c._eye,
    ratio: ratio,
    smooth: smooth,
    look: _look,
    moves: _c.shown.moves,
    marks: marks ? _c._shown : 0,
    centre: marks ? _c.orbitCentre : null,
  );

  List<CadSceneMark> _marksOf(_Shot shot) => [
    ..._c.marks,
    if (shot.centre case final at?)
      ...orbitMarks(at, shot.camera, eye: shot.eye),
  ];

  CadSceneColors get _colors => CadSceneColors(
    foreground: _foreground.toARGB32() & 0xFFFFFF,
    background: _background.toARGB32() & 0xFFFFFF,
    selected: _accent.toARGB32() & 0xFFFFFF,
  );

  /// Whether the graphics card draws the scene.
  bool get _onGpu {
    if (_gpu == null) return false;
    final scene = _c.shown;
    if (_gpuDraws?.$1 != scene) _gpuDraws = (scene, SceneShot.canDraw(scene));
    return _gpuDraws!.$2;
  }

  /// Draws the present view on the graphics card, unless it is on screen.
  void _drawOnGpu() {
    final shot = _shotNow(_ratio, false);
    if (shot != _shown) {
      final ui.Image image;
      final tints = _tinted();
      SceneShot of(
        CadScene scene, {
        required Uint8List visible,
        Uint8List? selected,
        Int32List? tints,
        List<CadSceneMark> marks = const [],
        SceneShot? standIn,
      }) => SceneShot(
        scene: scene,
        view: _c._view(shot.camera, _ratio),
        width: math.max(1, (_size.width * _ratio).round()),
        height: math.max(1, (_size.height * _ratio).round()),
        style: shot.style,
        eye: shot.eye == null ? null : shot.eye! * _ratio,
        colors: _colors,
        visible: visible,
        selected: selected,
        tints: tints,
        materials: _materialsOf(scene),
        light: shot.light,
        look: (_look, _tintsLook),
        marks: marks,
        lineWidth: math.max(1, _ratio.round()),
        standIn: standIn,
      );
      try {
        image = CadDiagnostics.time(
          '3D picture, graphics card',
          () => _gpu!.draw(
            of(
              shot.scene,
              visible: _visible,
              selected: _selected,
              tints: tints,
              marks: _marksOf(shot),
              standIn: switch (shot.standIn) {
                null => null,
                final s => of(
                  s,
                  visible: _standInVisible(s),
                  tints: tints == null ? null : _tintItems(s),
                ),
              },
            ),
          ),
        );
        CadDiagnostics.sceneOnGpu = true;
      } catch (e) {
        debugPrint('3D view: the graphics card gave up ($e)');
        CadDiagnostics.noGpu = 'it gave up: $e';
        _gpu = null;
        _draw();
        return;
      }
      _image?.dispose();
      _dropTiles();
      _image = image;
      _picture = null;
      _shown = shot;
      if (!_ready) {
        _ready = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          widget.onReady?.call();
          _glide();
        });
      }
    }
    if (!_moving) _findCovered(shot);
  }

  /// The texts behind something, and what for. Only the plain renderer can
  /// tell, so while the view moves it stays as it was.
  Set<int> _covered = const {};
  _Shot? _coveredFor;

  void _findCovered(_Shot shot) {
    final scene = shot.scene;
    if (scene.texts.isEmpty || !_c.hasParts) return;
    final last = _coveredFor;
    if (last != null &&
        last.scene == scene &&
        last.standIn == shot.standIn &&
        last.camera == shot.camera &&
        last.size == shot.size &&
        last.style == shot.style &&
        last.eye == shot.eye &&
        last.look == shot.look &&
        last.moves == shot.moves) {
      return;
    }
    _coveredFor = shot;
    _covered = {};
    if (shot.style == CadViewStyle.wireframe) return;
    // The renderer has one picture at a time.
    _patch = null;
    // Half the pixels each way are enough.
    const k = 0.5;
    final plain = _plain();
    final picture = plain.renderer.render(
      _c._view(shot.camera, k),
      math.max(1, (_size.width * k).round()),
      math.max(1, (_size.height * k).round()),
      style: CadViewStyle.hidden,
      eye: shot.eye == null ? null : shot.eye! * k,
      visible: plain.visible,
    );
    for (final i in scene.texts) {
      if (_visible[i] == 0) continue;
      final item = scene.items[i];
      final b = (item.primitive as CadTextRun).bounds;
      final at = _onScreen(
        shot.camera,
        shot.eye,
        item,
      ).at((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
      final z = picture.depthAt((at.x * k).floor(), (at.y * k).floor()) / k;
      if (z > at.z + 4) _covered.add(i);
    }
  }

  /// Starts drawing the present view unless it is on screen or under way.
  void _draw() {
    if (_size.isEmpty) return;
    _lookAgain();
    if (_onGpu) {
      _drawOnGpu();
      return;
    }
    if (_drawing != null || _slide()) return;
    final ratio = _moving ? math.min(_coarse, _ratio) : _ratio;
    // Without enough pixels for smooth edges, twice as many and an average.
    final smooth = !_moving && ratio < 2;
    final shot = _shotNow(ratio, smooth);
    if (shot == _shown) return;
    _drawing = shot;
    final fine = smooth ? ratio * 2 : ratio;
    final k = smooth ? 2 : 1;
    final w = math.max(1, (_size.width * ratio).round());
    final h = math.max(1, (_size.height * ratio).round());
    final clock = Stopwatch()..start();
    final plain = _plain();
    CadDiagnostics.sceneOnGpu = false;
    final picture = CadDiagnostics.time(
      '3D picture, processor',
      () => plain.renderer.render(
        _c._view(shot.camera, fine),
        w * k,
        h * k,
        style: shot.style,
        eye: shot.eye == null ? null : shot.eye! * fine,
        colors: _colors,
        visible: plain.visible,
        selected: plain.selected,
        tints: plain.tints,
        materials: plain.materials,
        light: shot.light,
        marks: _marksOf(shot),
        lineWidth: math.max(1, fine.round()),
        mostOfScans: _moving ? _scanShare : 4000000,
      ),
    );
    if (_moving) {
      final ms = clock.elapsedMicroseconds / 1000;
      if (ms > 22) {
        _coarse = math.max(0.4, _coarse * 0.8);
        _scanShare = math.max(100000, _scanShare * 3 ~/ 4);
      } else if (ms < 8) {
        _scanShare = math.min(1000000, _scanShare * 5 ~/ 4);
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
        // The graphics card may have taken over since.
        if (!mounted || _picture == null) {
          image.dispose();
          return;
        }
        setState(() {
          _image?.dispose();
          _dropTiles();
          _image = image;
          _shown = shot;
        });
        if (!_ready) {
          _ready = true;
          widget.onReady?.call();
          _glide();
        }
      },
    );
  }

  // --- moving across without the graphics card ---

  /// What has come into view beside [_image] since that was drawn.
  final _tiles = <_Tile>[];

  /// What [_image] and the [_tiles] show, or soon will; null for just the
  /// image.
  Rect? _covers;

  /// The part of [_image] that still shows.
  Rect? _imageShown;

  /// The texts on [_tiles] that are behind something.
  final _behind = <int>{};

  /// Draws what [_renderer] can't without losing the picture of the view.
  CadSceneRenderer? _side;
  Offset _slidTo = Offset.zero;

  void _dropTiles() {
    for (final t in _tiles) {
      t.image.dispose();
    }
    _tiles.clear();
    _behind.clear();
    _covers = _imageShown = null;
    _slidTo = Offset.zero;
  }

  /// How far a picture seen by [from] has moved in the present view; null
  /// when it looks different now.
  Offset? _movedSince(OrbitCamera from) {
    final now = _c.camera;
    if (now == from) return Offset.zero;
    if (_c._eye != null ||
        now.yaw != from.yaw ||
        now.pitch != from.pitch ||
        now.roll != from.roll ||
        now.scale != from.scale) {
      return null;
    }
    final a = _c._view(from, 1), b = _c._view(now, 1);
    return Offset(b.tx - a.tx, b.ty - a.ty);
  }

  /// Where the picture on screen goes, in whole pixels of the screen so that
  /// it stays sharp.
  Offset get _slid {
    final by = _shown == null || _onGpu ? null : _movedSince(_shown!.camera);
    if (by == null) return Offset.zero;
    double whole(double v) => (v * _ratio).roundToDouble() / _ratio;
    return Offset(whole(by.dx), whole(by.dy));
  }

  /// When the view has only moved across, the picture of it can move along,
  /// and only what comes into view needs drawing. False when that won't do.
  bool _slide() {
    final base = _shown;
    if (base == null || _picture == null) return false;
    if (_c.camera == base.camera) return false;
    final by = _movedSince(base.camera);
    if (by == null ||
        _shotNow(base.ratio, base.smooth, camera: base.camera) != base ||
        base.style == CadViewStyle.sketchy ||
        // Of a scan fewer points may be drawn each time.
        !SceneShot.canDraw(base.scene)) {
      return false;
    }
    if (!_moving) {
      // As good as a new picture, or not.
      final off = (by - _slid) * _ratio;
      if (base.ratio != _ratio ||
          base.smooth != _ratio < 2 ||
          off.distance > 0.05) {
        return false;
      }
    }
    final image = Offset.zero & _size;
    final view = image.shift(-by);
    final step = by - _slidTo;
    _slidTo = by;
    // Some way ahead, as a new piece takes a frame to get on screen.
    double ahead(double d) => d == 0 ? 0 : math.max(48, 3 * d.abs());
    final x = ahead(step.dx), y = ahead(step.dy);
    final need = Rect.fromLTRB(
      view.left - (step.dx > 0 ? x : 0),
      view.top - (step.dy > 0 ? y : 0),
      view.right + (step.dx < 0 ? x : 0),
      view.bottom + (step.dy < 0 ? y : 0),
    );
    var covers = _covers ?? image;
    if (covers.contains(need.topLeft) &&
        need.right <= covers.right &&
        need.bottom <= covers.bottom) {
      return true;
    }
    // Further than what is there: better a new picture.
    if (!covers.overlaps(view)) return false;
    // What is far away goes, so that this doesn't grow without end.
    final keep = view.inflate(_size.longestSide / 2);
    double grid(double v) => (v * base.ratio).roundToDouble() / base.ratio;
    covers = covers.intersect(
      Rect.fromLTRB(
        grid(keep.left),
        grid(keep.top),
        grid(keep.right),
        grid(keep.bottom),
      ),
    );
    _imageShown = (_imageShown ?? image).intersect(covers);
    _tiles.removeWhere((t) {
      t.shown = t.shown.intersect(covers);
      if (!t.shown.isEmpty) return false;
      t.image.dispose();
      return true;
    });
    // More than needed, so that this is for once in a while.
    const more = 160.0;
    final wide = Rect.fromLTRB(
      need.left < covers.left ? grid(need.left - more) : covers.left,
      need.top < covers.top ? grid(need.top - more) : covers.top,
      need.right > covers.right ? grid(need.right + more) : covers.right,
      need.bottom > covers.bottom ? grid(need.bottom + more) : covers.bottom,
    );
    _covers = wide;
    for (final piece in [
      Rect.fromLTRB(wide.left, wide.top, wide.right, covers.top),
      Rect.fromLTRB(wide.left, covers.bottom, wide.right, wide.bottom),
      Rect.fromLTRB(wide.left, covers.top, covers.left, covers.bottom),
      Rect.fromLTRB(covers.right, covers.top, wide.right, covers.bottom),
    ]) {
      if (piece.width > 0 && piece.height > 0) _addTile(base, piece);
    }
    return true;
  }

  /// Draws [area] of the picture that [base] is of.
  void _addTile(_Shot base, Rect area) {
    final w = (area.width * base.ratio).round();
    final h = (area.height * base.ratio).round();
    if (w == 0 || h == 0) return;
    final k = base.smooth ? 2 : 1;
    final picture = _drawPiece(
      base,
      area.topLeft,
      base.ratio * k,
      w * k,
      h * k,
      marks: _marksOf(base),
    );
    _patch = null;
    _findBehind(base, area, picture, base.ratio * k);
    ui.decodeImageFromPixels(
      base.smooth
          ? CadSceneRenderer.halved(picture.pixels, w, h)
          : picture.pixels,
      w,
      h,
      ui.PixelFormat.rgba8888,
      (image) {
        // What it goes with may be gone, or this part of it.
        final shown = area.intersect(_covers ?? Rect.zero);
        if (!mounted || _shown != base || shown.isEmpty) {
          image.dispose();
          return;
        }
        setState(() => _tiles.add(_Tile(area, shown, image)));
      },
    );
  }

  /// Notes the texts in [area] that are behind something in [picture].
  void _findBehind(_Shot shot, Rect area, CadSceneImage picture, double k) {
    if (shot.style == CadViewStyle.wireframe) return;
    for (final i in shot.scene.texts) {
      if (_visible[i] == 0) continue;
      final item = shot.scene.items[i];
      final b = (item.primitive as CadTextRun).bounds;
      final at = _onScreen(
        shot.camera,
        shot.eye,
        item,
      ).at((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
      if (!area.contains(Offset(at.x, at.y))) continue;
      final x = ((at.x - area.left) * k).floor();
      final y = ((at.y - area.top) * k).floor();
      if (picture.depthAt(x, y) / k > at.z + 2) {
        _behind.add(i);
      } else {
        _behind.remove(i);
      }
    }
  }

  /// A piece of the picture of [shot], [wide] by [high] of its pixels from
  /// [corner], [k] to one of the view.
  CadSceneImage _drawPiece(
    _Shot shot,
    Offset corner,
    double k,
    int wide,
    int high, {
    List<CadSceneMark> marks = const [],
  }) {
    final plain = _plain();
    var renderer = plain.renderer;
    if (!_onGpu) {
      if (_side?.scene != renderer.scene) {
        _side = CadSceneRenderer(renderer.scene);
      }
      renderer = _side!;
    }
    final left = corner.dx * k, top = corner.dy * k;
    return renderer.render(
      CadMatrix.translation(-left, -top) * _c._view(shot.camera, k),
      wide,
      high,
      style: shot.style,
      eye: shot.eye == null ? null : shot.eye! * k,
      middle: (_size.width * k / 2 - left, _size.height * k / 2 - top),
      colors: _colors,
      visible: plain.visible,
      selected: plain.selected,
      tints: plain.tints,
      materials: plain.materials,
      light: shot.light,
      marks: marks,
      lineWidth: math.max(1, k.round()),
    );
  }

  /// [CadSceneController.tints] by item, and what that was made from.
  Int32List? _tints;
  (CadScene, Map<CadPlace, int>)? _tintsOf;

  /// Goes up when [_tints] changes.
  int _tintsLook = 0;

  Int32List? _tinted() {
    final scene = _c.shown;
    if (_tintsOf case (final of, final tints)
        when of == scene && identical(tints, _c.tints)) {
      return _tints;
    }
    _tintsOf = (scene, _c.tints);
    _tintsLook++;
    return _tints = _c.tints.isEmpty ? null : _tintItems(scene);
  }

  final _materials = Expando<List<CadMaterial?>>();

  /// What each item of [scene] is made of. A part that changes makes another
  /// scene.
  List<CadMaterial?>? _materialsOf(CadScene scene) {
    if (!_c.style.hasMaterials) return null;
    return _materials[scene] ??= [
      for (final i in scene.items) _materialOf(i.place),
    ];
  }

  /// Of the innermost part that says so.
  CadMaterial? _materialOf(CadPlace? place) {
    for (var p = place; p != null; p = p.parent) {
      final block = _d.drawing.block(p.insert.block);
      if (block == null) continue;
      if (lookOf(block) case final look?) return look;
    }
    return null;
  }

  Int32List _tintItems(CadScene scene) {
    final items = scene.items;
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
    final seen = _seenAt(at, reach);
    if (seen == null) return null;
    final (:picture, :k, :x, :y) = seen;
    return picture.pick(x, y, reach: reach * k, lines: lines);
  }

  /// A picture that can tell what is within [reach] of [at], with that many
  /// pixels to one of the view, and where on it that is.
  ({CadSceneImage picture, double k, double x, double y})? _seenAt(
    Offset at,
    double reach,
  ) {
    if (!_onGpu) {
      final picture = _picture, of = _drawing ?? _shown;
      if (picture == null || of == null) return null;
      final k = _fine;
      final on = at - (_movedSince(of.camera) ?? Offset.zero);
      if ((Offset.zero & _size).contains(on)) {
        return (picture: picture, k: k, x: on.dx * k, y: on.dy * k);
      }
    }
    if (_size.isEmpty) return null;
    // The graphics card doesn't tell, so the renderer draws just this place,
    // and some way around it for where the pointer goes next.
    _lookAgain();
    final k = _ratio < 2 ? _ratio * 2 : _ratio;
    final shot = _shotNow(k, false, marks: false);
    final need = Rect.fromCircle(center: at, radius: reach + 1);
    var patch = _patch;
    if (patch == null ||
        patch.shot != shot ||
        !patch.area.contains(need.topLeft) ||
        !patch.area.contains(need.bottomRight)) {
      final half = ((reach + 24) * k).ceilToDouble();
      final left = (at.dx * k).floorToDouble() - half;
      final top = (at.dy * k).floorToDouble() - half;
      final wide = 2 * half.toInt() + 1;
      patch = _patch = (
        shot: shot,
        area: Rect.fromLTWH(left / k, top / k, wide / k, wide / k),
        picture: _drawPiece(shot, Offset(left / k, top / k), k, wide, wide),
      );
    }
    return (
      picture: patch.picture,
      k: k,
      x: (at.dx - patch.area.left) * k,
      y: (at.dy - patch.area.top) * k,
    );
  }

  ({_Shot shot, Rect area, CadSceneImage picture})? _patch;

  /// Pixels of [_picture] per pixel of the view.
  double get _fine {
    final s = _drawing ?? _shown;
    return s == null ? 1 : (s.smooth ? s.ratio * 2 : s.ratio);
  }

  /// The object seen at [at], within [reach] pixels.
  CadEntity? _entityAt(Offset at, double reach) {
    final seen = _seenAt(at, reach);
    if (seen == null) return null;
    final (:picture, :k, :x, :y) = seen;
    final hit = picture.itemAt(x, y, reach: reach * k);
    if (hit != null) return _c._whole.items[hit].source;
    // Text isn't in the picture.
    for (final i in _c.shown.texts.reversed) {
      if (_visible[i] == 0) continue;
      final item = _c.shown.items[i];
      final run = item.primitive as CadTextRun;
      final m = _onScreen(_c.camera, _c._eye, item).across;
      // Undoes X = x / w and Y = y / w for the text's own X and Y.
      final a = m.a - at.dx * m.g, b0 = m.b - at.dx * m.h;
      final d = m.d - at.dy * m.g, e = m.e - at.dy * m.h;
      final det = a * e - b0 * d;
      if (det.abs() < 1e-12) continue;
      final dx = at.dx * m.tz - m.tx, dy = at.dy * m.tz - m.ty;
      final x = (dx * e - dy * b0) / det;
      final y = (dy * a - dx * d) / det;
      if (m.g * x + m.h * y + m.tz <= 0) continue;
      final b = run.bounds;
      if (x >= b.minX && x <= b.maxX && y >= b.minY && y <= b.maxY) {
        return item.source;
      }
    }
    return null;
  }

  /// Where [c] shows the text [item], from its own coordinates: [across]
  /// gives X, Y and what to divide both by, [at] the place and its depth.
  ({CadMatrix across, CadVec3 Function(double x, double y) at}) _onScreen(
    OrbitCamera c,
    double? eye,
    CadSceneItem item,
  ) {
    final o = _c.scene.origin;
    final m =
        _c._view(c, 1) *
        (item.moved ?? CadMatrix.identity) *
        CadMatrix.translation(-o.x, -o.y, -o.z) *
        item.primitive.spatial!.plane!;
    final p = eye == null ? 0.0 : 1 / eye;
    final cx = _size.width / 2 * p, cy = _size.height / 2 * p;
    // Flattened: X and Y of the text to X, Y and the divisor.
    final h = CadMatrix(
      m.a - cx * m.g,
      m.b - cx * m.h,
      0,
      m.tx - cx * m.tz,
      m.d - cy * m.g,
      m.e - cy * m.h,
      0,
      m.ty - cy * m.tz,
      -p * m.g,
      -p * m.h,
      0,
      1 - p * m.tz,
    );
    return (
      across: h,
      at: (x, y) {
        final q = h.map(CadVec3(x, y));
        return CadVec3(q.x / q.z, q.y / q.z, m.map(CadVec3(x, y)).z / q.z);
      },
    );
  }

  Duration _downTime = Duration.zero;
  (Offset, Duration)? _lastTap;

  void _tap(TapUpDetails d) {
    if (_c.tool case final tool?) {
      final at = d.localPosition, down = _downTime;
      // By the time of the events: the first tap may have taken long.
      final again = switch (_lastTap) {
        (final from, final since) =>
          down - since < kDoubleTapTimeout &&
              (from - at).distance < kDoubleTapSlop,
        null => false,
      };
      _lastTap = again ? null : (at, down);
      tool.tap(at);
      if (again) tool.doubleTap(at);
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

  void _secondaryTap(TapUpDetails d) {
    if (_c.tool == null) _d.selectForMenu(_entityAt(d.localPosition, 5));
    widget.onContextMenu?.call(d.globalPosition);
  }

  Offset _lastFocal = Offset.zero;
  double _lastScale = 1;
  int _buttons = 0;
  bool _onTrackpad = false;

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
    final seen = _seenAt(at, 0);
    if (seen == null) return null;
    final (:picture, k: _, :x, :y) = seen;
    return picture.pointAt(x.floor(), y.floor()) ??
        // See-through faces have no depth.
        picture.pick(x, y)?.point;
  }

  void _scaleEnd(ScaleEndDetails d) {
    _c.stopTurning();
    if (_dragging == null) widget.onTurned?.call();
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
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final pan = _onTrackpad || _buttons & kMiddleMouseButton != 0
        ? !shift
        : d.pointerCount > 1 || _buttons & kSecondaryButton != 0 || shift;
    camera = pan
        ? camera.pan(delta.dx, delta.dy)
        : CadSceneController._turned(camera, delta.dx, delta.dy, _pivot);
    if (d.scale != _lastScale && d.scale > 0) {
      final at = d.localFocalPoint - _size.center(Offset.zero);
      camera = camera.zoom(d.scale / _lastScale, at.dx, at.dy);
      _lastScale = d.scale;
    }
    _c
      .._orbitCentre = pan ? null : _pivot ?? camera.target
      ..camera = camera;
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
    // Shortcuts are the page's.
    final keys = HardwareKeyboard.instance;
    if (keys.isMetaPressed || keys.isControlPressed || keys.isAltPressed) {
      return KeyEventResult.ignored;
    }
    if (widget.keyInterceptor?.call(e) ?? false) {
      return KeyEventResult.handled;
    }
    final k = e.logicalKey;
    _pivot = null;
    if (k == LogicalKeyboardKey.arrowLeft) {
      _c
        ..turn(-15, 0)
        ..stopTurning();
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _c
        ..turn(15, 0)
        ..stopTurning();
    } else if (k == LogicalKeyboardKey.arrowUp) {
      _c
        ..turn(0, -15)
        ..stopTurning();
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _c
        ..turn(0, 15)
        ..stopTurning();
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
    if (shot == null || shot.look != _look || shot.scene != _c.shown) return;
    // The picture may already be the next one, a frame ahead.
    final k = shot == (_drawing ?? shot) ? _fine : 0.0;
    final image = Offset.zero & _size, area = image.shift(-_slid);
    for (final i in shot.scene.texts) {
      if (_visible[i] == 0) continue;
      final run = shot.scene.items[i].primitive as CadTextRun;
      final (:across, at: place) = _onScreen(
        shot.camera,
        shot.eye,
        shot.scene.items[i],
      );
      final b = run.bounds;
      final x = (b.minX + b.maxX) / 2, y = (b.minY + b.maxY) / 2;
      final away = across.map(CadVec3(x, y)).z;
      // Behind the eye, or all but.
      if (away < 0.02) continue;
      final tall = run.height * shot.camera.scale / away;
      if (tall < _smallestText || tall > _biggestText) continue;
      final at = place(x, y);
      final reach = math.max(b.width, b.height) * shot.camera.scale / away;
      if (!area.inflate(reach).contains(Offset(at.x, at.y))) continue;
      if (picture != null && !image.contains(Offset(at.x, at.y))) {
        if (_behind.contains(i)) continue;
      } else if (k > 0 &&
          picture != null &&
          shot.style != CadViewStyle.wireframe) {
        final z = picture.depthAt((at.x * k).floor(), (at.y * k).floor()) / k;
        if (z > at.z + 2) continue;
      }
      if (picture == null && _covered.contains(i)) continue;
      final text = _texts[i] ??= CadPictureRecorder(
        displayList: CadDisplayList([run], layers: const []),
        origin: Offset(run.x, run.y),
        isLayerVisible: (_) => true,
        foreground: _foreground,
        colorOverride: _selected[i] != 0 ? _accent : null,
      ).record();
      final o = across.map(CadVec3(run.x, run.y));
      canvas
        ..save()
        ..transform(
          Float64List.fromList([
            across.a, across.d, 0, across.g, //
            -across.b, -across.e, 0, -across.h,
            0, 0, 1, 0,
            o.x, o.y, 0, o.z,
          ]),
        )
        ..drawPicture(text)
        ..restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    _ratio = _c._ratio = MediaQuery.devicePixelRatioOf(context);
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
                _onTrackpad = false;
                _down = e.localPosition;
                _downTime = e.timeStamp;
                _pivot = _pointAt(e.localPosition);
                Focus.of(context).requestFocus();
              },
              onPointerPanZoomStart: (e) {
                _buttons = 0;
                _onTrackpad = true;
                _pivot = _pointAt(e.localPosition);
              },
              onPointerSignal: _signal,
              onPointerHover: (e) => _c.tool?.hover(e.localPosition),
              child: MouseRegion(
                onExit: (_) => _c.tool?.hover(null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _tap,
                  onSecondaryTapUp: widget.onContextMenu == null
                      ? null
                      : _secondaryTap,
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
                          shown: _imageShown,
                          tiles: _tiles,
                          by: _slid,
                          background: _background,
                          foreground: _foreground,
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
    required this.shown,
    required this.tiles,
    required this.by,
    required this.background,
    required this.foreground,
    required this.texts,
  });

  final ui.Image? image;

  /// How much of [image] to show, when not all, with what beside it, and
  /// how far all of that has moved.
  final Rect? shown;
  final List<_Tile> tiles;
  final Offset by;
  final Color background, foreground;
  final void Function(Canvas canvas) texts;

  @override
  void paint(Canvas canvas, Size size) {
    final im = image;
    if (im == null) return;
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = false;
    void draw(ui.Image image, Rect full, Rect shown) {
      final x = image.width / full.width, y = image.height / full.height;
      canvas.drawImageRect(
        image,
        Rect.fromLTRB(
          (shown.left - full.left) * x,
          (shown.top - full.top) * y,
          (shown.right - full.left) * x,
          (shown.bottom - full.top) * y,
        ),
        shown,
        paint,
      );
    }

    final all = Offset.zero & size;
    canvas
      ..drawRect(all, Paint()..color = background)
      ..save()
      ..translate(by.dx, by.dy);
    final left = shown ?? all;
    if (!left.isEmpty) draw(im, all, left);
    for (final t in tiles) {
      draw(t.image, t.full, t.shown);
    }
    texts(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}
