import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../l10n/dart_cad_viewer_localizations.dart';
import 'cad_diagnostics.dart';
import 'cad_ghost.dart';
import 'cad_commands.dart' show GripCommand;
import 'cad_highlight.dart';
import 'cad_l10n.dart';
import 'cad_lens.dart';
import 'cad_measure.dart';
import 'cad_painter.dart';
import 'cad_picture_pieces.dart';
import 'cad_scene_view.dart';
import 'cad_view_controller.dart';

/// Turns the drawing aid of a function key on or off, with AutoCAD's keys:
/// F3 object snap, F7 grid, F8 ortho, F9 grid snap, F10 polar and F11
/// tracking. False for any other key.
bool toggleAidByKey(CadViewController c, LogicalKeyboardKey key) {
  final toggle = switch (key) {
    LogicalKeyboardKey.f3 => c.toggleOsnap,
    LogicalKeyboardKey.f7 => c.toggleGrid,
    LogicalKeyboardKey.f8 => c.toggleOrtho,
    LogicalKeyboardKey.f9 => c.toggleGridSnap,
    LogicalKeyboardKey.f10 => c.togglePolar,
    LogicalKeyboardKey.f11 => c.toggleTrack,
    _ => null,
  };
  toggle?.call();
  return toggle != null;
}

/// Pan/zoom/edit canvas for a drawing.
///
/// Mouse wheel and pinch zoom about the pointer; middle or right drag
/// pans, as does a one-finger drag on touch; double-clicking the middle
/// button zooms to extents.
///
/// With [CadTool.select] (the default when the controller is editable)
/// clicks select, a mouse drag or a click on two empty spots selects with a
/// window (left to right) or crossing (right to left), Shift+click
/// deselects, and the grips of the selection can be dragged, or clicked and
/// then placed. While a command runs, clicks give it points
/// (with object snaps and ortho) and right-click is Enter.
///
/// Keys (when focused): Home zooms to extents, + and - zoom, arrows pan,
/// Escape cancels, Enter/Space repeats or finishes a command, Delete
/// erases the selection, F3 toggles object snap, F7 the grid and F8 ortho. Other
/// printable keys go to [onType] (a command line); without one, F, M and
/// Z are shortcuts for extents, measure and zoom window.
///
/// Drawn from a cached [ui.Picture], so panning and zooming don't re-walk
/// the display list.
class CadView extends StatefulWidget {
  /// Font family for drawing text and the canvas labels (snap names,
  /// measurements) when nothing more specific is set; null is the platform
  /// default. Screenshot tests set it because the test engine always draws
  /// the platform default with its placeholder font.
  static String? defaultFontFamily;

  const CadView({
    super.key,
    required this.controller,
    this.accentColor = const Color(0xFFFF9800),
    this.autofocus = true,
    this.onType,
    this.keyInterceptor,
    this.onContextMenu,
    this.onCommandMenu,
    this.onSnapMenu,
    this.onEntityDoubleTap,
    this.focusNode,
    this.turnable = false,
    this.onTurned,
  });

  /// Whether a [CadOrbitArea] around this turns the drawing in space, so
  /// that the drags for that don't pan.
  final bool turnable;

  /// A finger has finished turning the drawing, when that is seen through
  /// a [CadViewController.lens].
  final VoidCallback? onTurned;

  /// Focus of the canvas (to hand focus back after a command line).
  final FocusNode? focusNode;

  final CadViewController controller;

  /// Colour of the measure line, snap marker, zoom box and previews.
  final Color accentColor;

  final bool autofocus;

  /// A printable character typed while the view has focus (for a command
  /// line).
  final ValueChanged<String>? onType;

  /// Sees every key first while the view has focus; return true to
  /// consume it (a command line editing its text in place).
  final bool Function(KeyEvent event)? keyInterceptor;

  /// Right-click with no command running, at a global position. What is
  /// there has been selected by then.
  final ValueChanged<Offset>? onContextMenu;

  /// Right-click with the button held a moment while a command runs, or any
  /// right-click while a grip is being moved: the place to offer what can be
  /// done then. A quick right-click is Enter.
  final ValueChanged<Offset>? onCommandMenu;

  /// Shift and right-click while a command waits for a point: the place to
  /// offer a snap for it (see [CadViewController.snapOnce]).
  final ValueChanged<Offset>? onSnapMenu;

  /// Double-click on an entity with the select tool (edit its text...).
  final ValueChanged<CadEntity>? onEntityDoubleTap;

  @override
  State<CadView> createState() => _CadViewState();
}

/// Highlight colours, after AutoCAD's. On white those that glow on a dark
/// screen would hardly show.
Color _selectionOn(bool dark) =>
    dark ? const Color(0xFF4FA3FF) : const Color(0xFF1A73E8);
Color _snapOn(bool dark) =>
    dark ? const Color(0xFF2EE65C) : const Color(0xFF0B8A34);

/// Text that matches a search.
const _foundColor = Color(0xFFFFA000);
const _gripColor = Color(0xFF2F6FDE);
const _gripHover = Color(0xFFFF6E9C);
const _gripHot = Color(0xFFE53935);
const _windowColor = Color(0xFF3D7CF5);
const _crossingColor = Color(0xFF2EB82E);

enum _Drag { none, pan, zoomBox, selectBox, grip, point }

/// A display list as a picture, and what it was recorded for.
class _Recording {
  ui.Picture? picture;
  Object? _key;
  final _pieces = CadPicturePieces();

  /// The point of the drawing at the picture's origin.
  Offset origin = Offset.zero;

  void dispose() {
    picture?.dispose();
    picture = null;
    _pieces.dispose();
    _key = null;
  }
}

class _CadViewState extends State<CadView> {
  /// What is being edited, and the sheet round the viewport it is seen in.
  _Recording _content = _Recording();
  CadSpace? _contentSpace;
  final _savedSpaces = <CadSpace, _Recording>{};
  final _sheet = _Recording();
  Offset get _origin => _content.origin;

  ui.Picture? _selPicture;
  (int, int, bool, int)? _selKey;

  Offset _lastFocal = Offset.zero;
  double _lastScale = 1;

  /// Zoom-window or selection box being dragged, in screen space.
  final _box = ValueNotifier<(Offset, Offset)?>(null);
  _Drag _drag = _Drag.none;
  Offset? _downAt;
  PointerDeviceKind _downKind = PointerDeviceKind.mouse;
  int _downButtons = 0;
  Duration _downTime = Duration.zero, _upTime = Duration.zero;

  /// How long the right button is held for a menu instead of Enter, as in
  /// AutoCAD.
  static const _menuHold = Duration(milliseconds: 250);

  // Synthesised events (tests) carry no timestamp.
  static Duration _timeOf(PointerEvent e) => e.timeStamp != Duration.zero
      ? e.timeStamp
      : SchedulerBinding.instance.currentSystemFrameTimeStamp;
  bool _mouseInside = false;

  /// Where the cursor sits relative to a dragging finger: above it, so
  /// the point being placed isn't hidden under the fingertip.
  Offset _fingerOffset = Offset.zero;
  static const _touchLift = Offset(0, -64);

  /// For double-click detection without delaying single clicks.
  Duration? _lastTapTime;
  Offset? _lastTapAt;
  Duration? _lastMiddleTime;

  CadViewController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
    if (_c.isViewportTilted) _followSoon();
    _lifecycle = AppLifecycleListener(onStateChange: _appStateChanged);
    PaintingBinding.instance.systemFonts.addListener(_fontsChanged);
  }

  /// A font was added that text may have been waiting for.
  void _fontsChanged() {
    CadPictureRecorder.clearLayoutCache();
    if (mounted) _c.redraw();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Prompts, notes and Undo labels follow the ambient locale. Set
    // without notifying: they are read when widgets next build.
    _c.strings = cadL10n(context);
  }

  @override
  void didUpdateWidget(CadView old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      if (_turned case final scene?) _forget(old.controller, scene);
      if (_c.isViewportTilted) _followSoon();
      widget.controller.strings = cadL10n(context);
      _selKey = null;
      _clearSavedSpaces();
      _contentSpace = null;
    }
  }

  void _clearSavedSpaces() {
    for (final r in _savedSpaces.values) {
      r.dispose();
    }
    _savedSpaces.clear();
  }

  void _selectContentSpace(CadSpace space) {
    if (_contentSpace == space) return;
    if (_contentSpace case final prev?) {
      _savedSpaces.remove(prev)?.dispose();
      _savedSpaces[prev] = _content;
      while (_savedSpaces.length > 2) {
        final oldest = _savedSpaces.keys.first;
        _savedSpaces.remove(oldest)?.dispose();
      }
      _content = _savedSpaces.remove(space) ?? _Recording();
    }
    _contentSpace = space;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    PaintingBinding.instance.systemFonts.removeListener(_fontsChanged);
    _c.removeListener(_changed);
    if (_turned case final scene?) _forget(_c, scene);
    _content.dispose();
    _clearSavedSpaces();
    _sheet.dispose();
    _selPicture?.dispose();
    _ghost.dispose();
    _matched.dispose();
    _box.dispose();
    super.dispose();
  }

  void _changed() {
    _followViewport();
    if (mounted) setState(() {});
  }

  /// Shows what the viewport being worked in does, when that isn't seen from
  /// straight above.
  CadSceneController? _turned;

  void _followViewport() {
    final scene = _turned;
    if (_c.isViewportTilted) {
      if (scene == null) {
        _c.lens = _turned = CadSceneController.inViewport(_c);
      }
    } else if (scene != null) {
      _forget(_c, scene);
    }
  }

  void _forget(CadViewController c, CadSceneController scene) {
    _turned = null;
    c.dropViewportLens(scene);
    // What shows it is there until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => scene.dispose());
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Not in the middle of building, as others listen too.
  void _followSoon() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _followViewport();
  });

  late final AppLifecycleListener _lifecycle;

  /// Whether the app was left with the system's pointer hidden.
  bool _leftHidden = false;

  /// Switching to another app can come without the mouse leaving, and
  /// coming back without it entering. The crosshair waits for the mouse to
  /// move, with the system's pointer showing until then.
  void _appStateChanged(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      if (_mouseInside) _mouseLeft(window: true);
    } else if (_leftHidden) {
      _leftHidden = false;
      // A pointer set while another app is in front may not have taken.
      _showSystemPointer();
    }
  }

  void _mouseAt(Offset position) {
    _leftHidden = false;
    if (!_mouseInside) setState(() => _mouseInside = true);
    _c.hover(position);
  }

  /// The mouse has left the canvas, and the whole window (or the app) with
  /// [window].
  void _mouseLeft({required bool window}) {
    if (window && _cursor == SystemMouseCursors.none) {
      _leftHidden = true;
      _showSystemPointer();
    }
    if (_mouseInside) setState(() => _mouseInside = false);
    _c.hover(null);
  }

  /// Flutter forgets a mouse that leaves the window without putting its
  /// pointer back, and macOS then brings back the last one set: the hidden
  /// one, with no crosshair in its place.
  static void _showSystemPointer() {
    SystemChannels.mouseCursor.invokeMethod<void>('activateSystemCursor', {
      'device': 0,
      'kind': SystemMouseCursors.basic.kind,
    });
  }

  Color get _background => Color(0xFF000000 | _c.background);

  /// What the paper of a layout lies on.
  Color get _desk =>
      _c.darkBackground ? const Color(0xFF131519) : const Color(0xFFC3C7CD);

  /// The accent, deep enough for thin lines to show on white.
  Color get _accent => _c.darkBackground
      ? widget.accentColor
      : Color.lerp(widget.accentColor, const Color(0xFF000000), 0.3)!;

  final _ghost = _Recording();

  /// What [CadHighlight.matching] accepts.
  final _matched = _Recording();

  /// Records what the command has following the pointer.
  void _ensureGhost() {
    final ghost = _c.command?.ghost;
    if (ghost == null || _c.lens != null) return _ghost.dispose();
    _record(_ghost, ghost.flat, _c.scale, all: true);
  }

  /// The picture of [list] in [into], for showing at [scale], and at
  /// [viewScale] on top when it is seen through a viewport of the sheet.
  /// With [all], layers that are off show too. True when it was recorded
  /// anew.
  bool _record(
    _Recording into,
    CadDisplayList list,
    double scale, {
    double viewScale = 1,
    bool all = false,
  }) {
    // Recorded per power-of-two zoom step: weighted lines never drop below
    // a pixel, and text too small or too large to draw is left out.
    final zoom = scale > 0 ? (math.log(scale) / math.ln2).floor() : null;
    final key = (_c, _c.visualVersion, list, zoom, viewScale, _c.background);
    if (into._key == key) return false;
    into.picture?.dispose();
    final b = list.robustBounds();
    // An edit can move the middle a little, which is no reason to record
    // everything again.
    final near =
        !b.isEmpty &&
        into._key != null &&
        (into.origin.dx - (b.minX + b.maxX) / 2).abs() <= b.width / 2 &&
        (into.origin.dy - (b.minY + b.maxY) / 2).abs() <= b.height / 2;
    if (!near) {
      into.origin = b.isEmpty
          ? Offset.zero
          : Offset((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
    }
    into._key = key;
    final foreground = _c.darkBackground
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF000000);
    // Lineweights are millimetres of paper.
    final unitsPerMm =
        switch (_c.sheetList.unitsPerMm) {
          final perMm? when viewScale != 1 => perMm / viewScale,
          _ => null,
        } ??
        list.unitsPerMm;
    final pixelsPerUnit = zoom == null ? null : math.pow(2, zoom) * viewScale;
    final ratio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    Set<String>? hiddenLayers;
    if (!all) {
      hiddenLayers = <String>{};
      for (final l in list.layers) {
        if (!_c.isLayerVisible(l)) hiddenLayers.add(l.toUpperCase());
      }
      for (final l in _c.drawing.layers.keys) {
        if (!_c.isLayerVisible(l)) hiddenLayers.add(l.toUpperCase());
      }
    }
    into.picture = CadDiagnostics.time(
      '2D picture',
      () => into._pieces.record(
        list.primitives,
        look: (
          _c,
          into.origin,
          foreground,
          _background,
          _c.showLineweights,
          unitsPerMm,
          ratio,
          CadPictureRecorder.fontsVersion,
          Object.hashAll(_c.images.values),
        ),
        zoom: pixelsPerUnit,
        hiddenLayers: hiddenLayers,
        showLineweights: _c.showLineweights,
        draw: (some) => CadPictureRecorder(
          displayList: CadDisplayList(some, layers: const []),
          origin: into.origin,
          isLayerVisible: all ? (_) => true : _c.isLayerVisible,
          foreground: foreground,
          background: _background,
          showLineweights: _c.showLineweights,
          unitsPerMm: unitsPerMm,
          pixelsPerUnit: pixelsPerUnit,
          images: _c.images,
          devicePixelRatio: ratio,
        ).record(),
      ),
    );
    return true;
  }

  void _ensurePictures() {
    final v = _c.activeViewport;
    if (v == null) _selectContentSpace(_c.space);
    var viewScale = 1.0;
    if (v != null) {
      _record(_sheet, _c.sheetList, _c.sheetScale);
      // In steps, so that zooming in the viewport doesn't record the model
      // again on every tick.
      final step = (math.log(v.scale) / math.ln2 * 4).round() / 4;
      viewScale = math.pow(2, step).toDouble();
      if (_c.isViewportTilted) return;
    }
    if (_record(
      _content,
      _c.displayList,
      _c.sheetScale,
      viewScale: viewScale,
    )) {
      _selKey = null;
    }
  }

  /// The selection drawn in the highlight colour, in the picture's frame.
  ui.Picture? _ensureSelectionPicture() {
    final sel = _c.selection;
    if (sel.isEmpty) return null;
    // Re-recorded per zoom step so the highlight stays ~2px wide.
    final zoom = _c.scale > 0 ? (math.log(_c.scale) / math.ln2 * 2).round() : 0;
    final key = (
      _c.selectionVersion,
      _c.contentVersion,
      _c.darkBackground,
      zoom,
    );
    if (_selPicture != null && _selKey == key) return _selPicture;
    _selPicture?.dispose();
    final pick = _c.pickIndex;
    final prims = [for (final e in sel) ...pick.primitivesOf(e)];
    final ratio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final ppu = _c.scale > 0 ? math.pow(2, zoom / 2).toDouble() : null;
    _selPicture = CadPictureRecorder(
      displayList: CadDisplayList(prims, layers: const []),
      origin: _origin,
      isLayerVisible: _c.isLayerVisible,
      foreground: _selectionOn(_c.darkBackground),
      colorOverride: _selectionOn(_c.darkBackground),
      showLineweights: false,
      hairlineWidth: _c.scale > 0 ? 2 / _c.scale : 0,
      pixelsPerUnit: ppu,
      devicePixelRatio: ratio,
    ).record();
    _selKey = key;
    return _selPicture;
  }

  /// Whether what is going on turns the drawing in space, which is for the
  /// [CadOrbitArea] around this.
  bool _turning = false;

  bool get _shift => HardwareKeyboard.instance.isShiftPressed;

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final keys = HardwareKeyboard.instance;
    if (keys.isMetaPressed || keys.isControlPressed || keys.isAltPressed) {
      return KeyEventResult.ignored;
    }
    if (widget.keyInterceptor?.call(e) ?? false) {
      return KeyEventResult.handled;
    }
    final step = _c.viewportSize.shortestSide / 8;
    final k = e.logicalKey;
    final down = e is KeyDownEvent;
    if (k == LogicalKeyboardKey.home) {
      _c.zoomExtents();
    } else if (k == LogicalKeyboardKey.equal ||
        k == LogicalKeyboardKey.add ||
        k == LogicalKeyboardKey.numpadAdd) {
      _c.zoomBy(1.25);
    } else if (k == LogicalKeyboardKey.minus ||
        k == LogicalKeyboardKey.numpadSubtract) {
      _c.zoomBy(0.8);
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      _c.panBy(Offset(step, 0));
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _c.panBy(Offset(-step, 0));
    } else if (k == LogicalKeyboardKey.arrowUp) {
      _c.panBy(Offset(0, step));
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _c.panBy(Offset(0, -step));
    } else if (k == LogicalKeyboardKey.escape) {
      _box.value = null;
      _drag = _Drag.none;
      _c.cancel();
    } else if (down && toggleAidByKey(_c, k)) {
      // Done.
    } else if ((k == LogicalKeyboardKey.enter ||
            k == LogicalKeyboardKey.numpadEnter ||
            k == LogicalKeyboardKey.space) &&
        down &&
        _c.editable) {
      _c.enter();
    } else if ((k == LogicalKeyboardKey.delete ||
            k == LogicalKeyboardKey.backspace) &&
        down &&
        _c.editable &&
        _c.command == null) {
      _c.eraseSelection();
    } else if (widget.onType != null &&
        e.character != null &&
        e.character!.trim().isNotEmpty &&
        down) {
      widget.onType!(e.character!);
    } else if (k == LogicalKeyboardKey.keyF && widget.onType == null) {
      _c.zoomExtents();
    } else if (k == LogicalKeyboardKey.keyM && down && widget.onType == null) {
      _c.tool = _c.tool == CadTool.measure ? _c.defaultTool : CadTool.measure;
    } else if (k == LogicalKeyboardKey.keyZ && down && widget.onType == null) {
      _c.tool = _c.tool == CadTool.zoomWindow
          ? _c.defaultTool
          : CadTool.zoomWindow;
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Whether a click should go to a running command, or to a selection
  /// window or fence, as a point.
  bool get _wantsPoint =>
      _c.placingSelection || _c.command != null && !_c.command!.selecting;

  void _onTapUp(TapUpDetails d) {
    final tool = _c.tool;
    final p = d.localPosition;
    final now = _downTime;
    final double =
        _lastTapTime != null &&
        now - _lastTapTime! < const Duration(milliseconds: 350) &&
        (_lastTapAt! - p).distance < 6;
    _lastTapTime = double ? null : now;
    _lastTapAt = p;
    _c.hover(p);
    switch (tool) {
      case CadTool.measure:
        _c.measureTap(p);
      case CadTool.pan:
        if (double) _c.zoomExtents();
      case CadTool.zoomWindow:
        break;
      case CadTool.select:
        if (double && _c.undoFirstClick()) {
          final w = _c.lens == null ? _c.toWorld(p) : _c.pointer.value!.world;
          // Going to what a reference shows doesn't change the reference, so
          // its layer may be locked.
          final shown = _c.visibleEntityAt(w);
          if (shown != null && _c.openReference(shown, p)) return;
          final e = _c.entityAt(w);
          if (e != null) {
            widget.onEntityDoubleTap?.call(e);
            return;
          }
          if (_c.openViewport(p)) return;
          if (_c.activeViewport != null && !_c.isInActiveViewport(p)) {
            _c.leaveViewport();
            return;
          }
          if (_downKind == PointerDeviceKind.touch) _c.zoomExtents();
          return;
        }
        _c.tapAt(p, shift: _shift, touch: _downKind == PointerDeviceKind.touch);
    }
  }

  void _onSecondaryTap(TapUpDetails d) {
    if (!_c.editable) return;
    if (_shift && _c.takesPoint && widget.onSnapMenu != null) {
      widget.onSnapMenu!(d.globalPosition);
    } else if (_c.command case final cmd?) {
      if (widget.onCommandMenu != null &&
          (cmd is GripCommand || _upTime - _downTime >= _menuHold)) {
        widget.onCommandMenu!(d.globalPosition);
      } else {
        _c.enter();
      }
    } else if (widget.onContextMenu != null) {
      _c.undoFirstClick();
      if (_c.tool == CadTool.select || _c.tool == CadTool.pan) {
        _c.selectForMenu(_c.entityOnScreen(d.localPosition));
      }
      widget.onContextMenu!(d.globalPosition);
    } else {
      _c.enter();
    }
  }

  void _onScaleStart(ScaleStartDetails d) {
    _lastFocal = d.localFocalPoint;
    _lastScale = 1;
    final start = _downAt ?? d.localFocalPoint;
    _drag = _turning ? _Drag.none : _Drag.pan;
    _fingerOffset = Offset.zero;
    if (_turning || d.pointerCount != 1) return;
    final mousePrimary =
        _downKind == PointerDeviceKind.mouse &&
        _downButtons & kPrimaryMouseButton != 0;
    final otherButton = _downKind == PointerDeviceKind.mouse && !mousePrimary;
    if (otherButton) {
      _drag = _Drag.none; // the Listener pans
      return;
    }
    switch (_c.tool) {
      case CadTool.zoomWindow:
        // The gesture starts after the drag slop; the box starts where
        // the pointer went down.
        _drag = _Drag.zoomBox;
        _box.value = (start, d.localFocalPoint);
      case CadTool.select:
        final touch = _downKind != PointerDeviceKind.mouse;
        // With Shift a drag selects while turned, also from a grip.
        final boxed = _shift && mousePrimary && _c.lens != null;
        if (!boxed && _c.beginHandle(start)) {
          _drag = _Drag.point;
        } else if (!boxed &&
            _c.command == null &&
            !_c.placingSelection &&
            _c.beginGripDrag(start)) {
          _drag = _Drag.grip;
          if (touch) _fingerOffset = _touchLift;
        } else if (_wantsPoint) {
          // Drag to the point: released where the finger/mouse lifts.
          _drag = _Drag.point;
          if (touch) _fingerOffset = _touchLift;
        } else if (mousePrimary) {
          _drag = _Drag.selectBox;
          _box.value = (start, d.localFocalPoint);
        }
      case CadTool.pan || CadTool.measure:
        break;
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (_turning) return;
    if (d.pointerCount > 1 && _drag != _Drag.pan) {
      // A second finger turns any drag into pan/zoom.
      _c.cancel();
      _box.value = null;
      _drag = _Drag.pan;
    }
    switch (_drag) {
      case _Drag.zoomBox || _Drag.selectBox:
        _box.value = (_box.value!.$1, d.localFocalPoint);
        _c.hover(d.localFocalPoint);
      case _Drag.grip || _Drag.point:
        _c.hover(d.localFocalPoint + _fingerOffset);
      case _Drag.pan:
        final by = d.localFocalPoint - _lastFocal;
        // One finger turns, two move.
        if (_c.lens case final lens?
            when d.pointerCount == 1 &&
                _downKind == PointerDeviceKind.touch &&
                _c.tool == CadTool.select &&
                !_c.activeViewportLocked) {
          lens.turnBy(by, _turnedFrom ??= _downAt ?? _lastFocal);
        } else {
          _c.panBy(by, at: _downAt);
        }
        if (d.scale != _lastScale) {
          _c.zoomAt(d.localFocalPoint, d.scale / _lastScale);
        }
      case _Drag.none:
        break;
    }
    _lastFocal = d.localFocalPoint;
    _lastScale = d.scale;
  }

  /// Where a finger that turns the drawing went down.
  Offset? _turnedFrom;

  void _onScaleEnd(ScaleEndDetails d) {
    if (_turnedFrom != null) {
      _turnedFrom = null;
      _c.lens?.stopTurning();
      _c.straightenViewport();
      widget.onTurned?.call();
    }
    final box = _box.value;
    _box.value = null;
    final drag = _drag;
    _drag = _Drag.none;
    switch (drag) {
      case _Drag.zoomBox:
        if (box != null) {
          _c.zoomToRect(Rect.fromPoints(box.$1, box.$2));
          _c.tool = _c.defaultTool;
        }
      case _Drag.selectBox:
        if (box != null) _c.selectBox(box.$1, box.$2, remove: _shift);
      case _Drag.grip:
        _c.endGripDrag(_lastFocal + _fingerOffset);
      case _Drag.point:
        _c.tapAt(_lastFocal + _fingerOffset, shift: _shift);
      case _Drag.pan || _Drag.none:
        break;
    }
    _fingerOffset = Offset.zero;
  }

  MouseCursor get _cursor {
    if (_c.tool == CadTool.pan) return SystemMouseCursors.basic;
    // The overlay draws AutoCAD's crosshair and pick box instead. Hidden
    // only while it does, so that there is always one or the other.
    if (_c.tool == CadTool.select) {
      return _mouseInside ? SystemMouseCursors.none : SystemMouseCursors.basic;
    }
    return SystemMouseCursors.precise;
  }

  @override
  Widget build(BuildContext context) {
    final tool = _c.tool;
    return Focus(
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onKeyEvent: _onKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          _c.attachViewport(size);
          // Turned in space, what is under this shows the drawing.
          final inViewport = _c.isViewportTilted;
          final turned = _c.lens != null && !inViewport;
          if (!turned) _ensurePictures();
          _ensureGhost();
          return MouseRegion(
            cursor: _cursor,
            // Entering isn't enough for the crosshair: that also happens when
            // something over a still mouse goes away, in the middle of a frame.
            onHover: (e) => _mouseAt(e.localPosition),
            onExit: (_) => _mouseLeft(
              window: !RendererBinding.instance.mouseTracker.mouseIsConnected,
            ),
            child: Listener(
              onPointerDown: (e) {
                Focus.of(context).requestFocus();
                _downAt = e.localPosition;
                _downKind = e.kind;
                _downButtons = e.buttons;
                _turning = widget.turnable && CadOrbitArea.isOrbit(e);
                _downTime = _timeOf(e);
                _c.snapRadius = e.kind == PointerDeviceKind.touch ? 24 : 10;
                _c.pickRadius = e.kind == PointerDeviceKind.touch ? 14 : 5;
                _c.gripRadius = e.kind == PointerDeviceKind.touch ? 9 : 5;
                if (!_turning &&
                    e.kind == PointerDeviceKind.mouse &&
                    e.buttons & kMiddleMouseButton != 0) {
                  final now = e.timeStamp;
                  final last = _lastMiddleTime;
                  if (last != null &&
                      now - last < const Duration(milliseconds: 400)) {
                    _c.zoomExtents();
                    _lastMiddleTime = null;
                  } else {
                    _lastMiddleTime = now;
                  }
                }
              },
              onPointerUp: (e) => _upTime = _timeOf(e),
              onPointerPanZoomStart: (_) =>
                  _turning = widget.turnable && _shift,
              onPointerSignal: (e) {
                if (e is PointerScrollEvent) {
                  _c.zoomAt(e.localPosition, math.exp(-e.scrollDelta.dy / 400));
                  // Where a snap is on the screen, and what is in reach.
                  if (_c.lens != null) _c.hover(e.localPosition);
                }
              },
              onPointerMove: (e) {
                // Middle/right drag pans whatever the tool (CAD habit).
                if (e.kind == PointerDeviceKind.mouse &&
                    e.buttons & (kMiddleMouseButton | kSecondaryMouseButton) !=
                        0) {
                  if (_turning) return;
                  _c.panBy(e.delta, at: _downAt);
                  _c.hover(e.localPosition);
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: tool == CadTool.zoomWindow ? null : _onTapUp,
                onSecondaryTapUp: _onSecondaryTap,
                onScaleStart: _onScaleStart,
                onScaleUpdate: _onScaleUpdate,
                onScaleEnd: _onScaleEnd,
                // Separate layers: pointer moves repaint only the overlay,
                // not the (possibly huge) drawing picture.
                // Nothing in it goes over the panels beside it.
                child: ClipRect(
                  child: Stack(
                    children: [
                      if (!turned)
                        RepaintBoundary(
                          child: CustomPaint(
                            size: size,
                            painter: _Painter(
                              picture: inViewport ? null : _content.picture,
                              selection: inViewport
                                  ? null
                                  : _ensureSelectionPicture(),
                              grid: _c.gridOn && !inViewport
                                  ? _c.gridSpacing
                                  : null,
                              gridColor: _c.darkBackground
                                  ? const Color(0xFFFFFFFF)
                                  : const Color(0xFF000000),
                              origin: _origin,
                              center: _c.center,
                              scale: _c.scale,
                              rotation: _c.rotation,
                              window: _c.activeViewportRect,
                              windowShape: _c.activeViewportShape,
                              sheet: _c.activeViewport == null
                                  ? null
                                  : _sheet.picture,
                              sheetOrigin: _sheet.origin,
                              sheetCenter: _c.sheetCenter,
                              sheetScale: _c.sheetScale,
                              background: _background,
                              paper: _c.paper,
                              desk: _desk,
                            ),
                          ),
                        ),
                      if (_turned case final scene? when inViewport)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: ExcludeFocus(
                              child: CustomPaint(
                                // Half of the edge is under the picture.
                                foregroundPainter: _WindowEdge(
                                  _c.activeViewportShape ??
                                      _corners(_c.activeViewportRect!),
                                  _c.darkBackground
                                      ? const Color(0xFFFFFFFF)
                                      : const Color(0xFF000000),
                                ),
                                child: ClipPath(
                                  clipper: _WindowClipper(
                                    _c.activeViewportShape ??
                                        _corners(_c.activeViewportRect!),
                                  ),
                                  child: CadSceneView(
                                    key: ObjectKey(scene),
                                    controller: scene,
                                    autofocus: false,
                                    onReady: () {
                                      if (_turned == scene) {
                                        _c.viewportPictured = true;
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      RepaintBoundary(
                        child: CustomPaint(
                          size: size,
                          painter: _MatchPainter(
                            controller: _c,
                            into: _matched,
                            origin: _origin,
                          ),
                        ),
                      ),
                      RepaintBoundary(
                        child: CustomPaint(
                          size: size,
                          painter: _OverlayPainter(
                            controller: _c,
                            box: _box,
                            boxIsSelection: () => _drag == _Drag.selectBox,
                            accent: _accent,
                            dark: _c.darkBackground,
                            selection: _selPicture,
                            ghost: _ghost,
                            origin: _origin,
                            crosshair: () =>
                                (_mouseInside ||
                                    _fingerOffset != Offset.zero) &&
                                _c.tool == CadTool.select,
                            textDirection:
                                Directionality.maybeOf(context) ??
                                TextDirection.ltr,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

List<Offset> _corners(Rect r) => [
  r.topLeft,
  r.topRight,
  r.bottomRight,
  r.bottomLeft,
];

class _WindowClipper extends CustomClipper<Path> {
  const _WindowClipper(this.shape);

  final List<Offset> shape;

  @override
  Path getClip(Size size) => Path()..addPolygon(shape, true);

  @override
  bool shouldReclip(_WindowClipper old) => !listEquals(old.shape, shape);
}

class _WindowEdge extends CustomPainter {
  const _WindowEdge(this.shape, this.color);

  final List<Offset> shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..clipRect(Offset.zero & size)
    ..drawPath(
      Path()..addPolygon(shape, true),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color,
    );

  @override
  bool shouldRepaint(_WindowEdge old) =>
      old.color != color || !listEquals(old.shape, shape);
}

/// Applies the view transform for pictures recorded in the local frame
/// around [origin], then an optional world transform [m].
void _viewTransform(
  Canvas canvas,
  Size size,
  CadViewController c,
  Offset origin, [
  CadMatrix? m,
]) {
  canvas.translate(size.width / 2, size.height / 2);
  canvas.rotate(-c.rotation);
  canvas.scale(c.scale);
  canvas.translate(origin.dx - c.center.dx, c.center.dy - origin.dy);
  if (m != null) {
    // World affine in the local Y-down frame (see CadPictureRecorder).
    final ox = origin.dx, oy = origin.dy;
    final tu = m.a * ox + m.b * oy + m.tx - ox;
    final tv = oy - (m.d * ox + m.e * oy + m.ty);
    canvas.transform(
      Float64List.fromList([
        m.a, -m.d, 0, 0, //
        -m.b, m.e, 0, 0,
        0, 0, 1, 0,
        tu, tv, 0, 1,
      ]),
    );
  }
}

/// What is pointed at in a list.
const _highlightColor = Color(0xFFFF9800);

/// All that a list points at when that can be much of the drawing. In a layer
/// and a picture of its own, so that nothing else is drawn again for it, nor
/// it again when the pointer moves.
class _MatchPainter extends CustomPainter {
  _MatchPainter({
    required this.controller,
    required this.into,
    required this.origin,
  }) : super(
         repaint: Listenable.merge([controller.highlight, controller.lens]),
       );

  final CadViewController controller;
  final _Recording into;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    final c = controller;
    final what = c.highlight.value;
    canvas.clipRect(Offset.zero & size);
    if (c.activeViewport != null && what != null) {
      // The other viewports aren't part of what is worked on in this one.
      for (final v in what.objects.whereType<CadViewport>()) {
        canvas.drawPath(
          ui.Path()..addPolygon(c.viewportOnScreen(v), true),
          Paint()
            ..color = _highlightColor
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
      }
    }
    final match = what?.matching;
    if (match == null) return into.dispose();
    if (c.lens case final lens?) {
      canvas.drawRawPoints(
        ui.PointMode.lines,
        lens.edgesMatching(match),
        Paint()
          ..color = _highlightColor
          ..strokeWidth = 2,
      );
      return;
    }
    if (c.activeViewportShape case final shape?) {
      canvas.clipPath(ui.Path()..addPolygon(shape, true));
    } else if (c.activeViewportRect case final window?) {
      canvas.clipRect(window);
    }
    _viewTransform(canvas, size, c, origin);
    canvas.drawPicture(_record(match));
  }

  ui.Picture _record(CadMatch match) {
    final c = controller;
    // As for the selection.
    final zoom = c.scale > 0 ? (math.log(c.scale) / math.ln2 * 2).round() : 0;
    final key = (match, c.displayList, c.contentVersion, zoom, origin);
    if (into.picture case final picture? when into._key == key) return picture;
    into.dispose();
    into._key = key;
    return into.picture = CadPictureRecorder(
      displayList: CadDisplayList(
        primitivesMatching(c.displayList.primitives, match),
        layers: const [],
      ),
      origin: origin,
      // What is on a hidden layer lights up too: where that is, is what the
      // list is asked.
      isLayerVisible: (_) => true,
      foreground: _highlightColor,
      colorOverride: _highlightColor,
      showLineweights: false,
      hairlineWidth: c.scale > 0 ? 3 / c.scale : 0,
    ).record();
  }

  @override
  bool shouldRepaint(_MatchPainter old) => true;
}

/// Measure line, snap marker, boxes, grips, previews and the crosshair,
/// repainted on pointer moves without re-recording the drawing.
class _OverlayPainter extends CustomPainter {
  _OverlayPainter({
    required this.controller,
    required this.box,
    required this.boxIsSelection,
    required this.accent,
    required this.dark,
    required this.selection,
    required this.ghost,
    required this.origin,
    required this.crosshair,
    this.textDirection = TextDirection.ltr,
  }) : super(
         repaint: Listenable.merge([
           controller,
           controller.pointer,
           controller.highlight,
           box,
           controller.command?.ghost,
           // What is marked turns with the view.
           controller.lens,
         ]),
       );

  /// Direction of the labels' text. Only the text is shaped by it: the
  /// labels stay where the cursor geometry puts them in every language.
  final TextDirection textDirection;

  final CadViewController controller;
  final ValueNotifier<(Offset, Offset)?> box;
  final bool Function() boxIsSelection;
  final Color accent;
  final bool dark;
  final ui.Picture? selection;

  Color get _selectionColor => _selectionOn(dark);
  Color get _snapColor => _snapOn(dark);

  /// What follows the pointer, for the plan.
  final _Recording ghost;
  final Offset origin;
  final bool Function() crosshair;

  @override
  void paint(Canvas canvas, Size size) {
    final c = controller;
    final line = Paint()
      ..color = accent
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final pointer = c.pointer.value;
    // Not over the panels beside it.
    canvas.clipRect(Offset.zero & size);

    if (c.editedBlock case final block?) {
      // Where the block's insertion point is.
      final p = c.toScreen(Offset(block.basePoint.x, block.basePoint.y));
      canvas
        ..drawCircle(p, 5, line)
        ..drawLine(p - const Offset(12, 0), p + const Offset(12, 0), line)
        ..drawLine(p - const Offset(0, 12), p + const Offset(0, 12), line);
    }
    // The drawing stops at the viewport it is seen in.
    canvas.save();
    if (c.activeViewportShape case final shape?) {
      canvas.clipPath(ui.Path()..addPolygon(shape, true));
    } else if (c.activeViewportRect case final window?) {
      canvas.clipRect(window);
    }
    if (c.finding) _found(canvas, size);
    _outlines(canvas);
    _highlight(canvas, size);
    // Under a window it would look selected.
    if (box.value == null) _hover(canvas, pointer);
    _commandPreview(canvas, size, pointer);
    _grips(canvas, pointer);
    c.handles?.paint(canvas, over: pointer?.handle, dark: dark);
    canvas.restore();

    final b = box.value;
    if (b != null) _box(canvas, b, line);
    if (pointer != null) _selectionPath(canvas, pointer);

    if (pointer != null) _snapMarker(canvas, pointer);
    if (pointer != null) _polar(canvas, size, pointer);
    _tracks(canvas, size, pointer);

    if (c.tool == CadTool.measure) _measure(canvas, size, pointer, line);

    if (pointer != null && crosshair()) _crosshair(canvas, size, pointer);
    if (pointer != null) _tooltip(canvas, size, pointer);
  }

  Paint _stroke(Color color, [double width = 1]) => Paint()
    ..color = color
    ..strokeWidth = width
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _outlines(Canvas canvas) {
    final c = controller;
    if (c.outlines.isEmpty) return;
    final path = Path();
    for (final line in c.outlines) {
      path.addPolygon([
        for (final p in line)
          c.lens?.project(p) ?? c.toScreen(Offset(p.x, p.y)),
      ], false);
    }
    canvas.drawPath(path, _stroke(accent, 2.5));
  }

  void _highlight(Canvas canvas, Size size) {
    final c = controller;
    final what = c.highlight.value;
    if (what == null) return;
    // Another colour than what is selected, which it can be part of.
    const color = _highlightColor;
    if (what.objects.isNotEmpty) {
      _objects(canvas, what.objects, _stroke(color, 3));
    }
    // The model isn't what a sheet is drawn in.
    if (c.layout != null && c.activeViewport == null) return;
    if (what.triangles.isEmpty && what.areas.isEmpty && what.lines.isEmpty) {
      return;
    }
    Offset at(CadVec3 p) => c.lens?.project(p) ?? c.toScreen(Offset(p.x, p.y));
    // As one, or it would be darker where faces are behind each other.
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = const Color(0x80000000),
    );
    if (what.triangles.isNotEmpty) {
      final corners = Float32List(what.triangles.length * 2);
      for (final (i, p) in what.triangles.indexed) {
        final s = at(p);
        corners[2 * i] = s.dx;
        corners[2 * i + 1] = s.dy;
      }
      canvas.drawVertices(
        ui.Vertices.raw(VertexMode.triangles, corners),
        BlendMode.srcOver,
        Paint()..color = color,
      );
    }
    for (final area in what.areas) {
      canvas.drawPath(
        Path()..addPolygon([for (final p in area) at(p)], true),
        Paint()..color = color,
      );
    }
    canvas.restore();
    final lines = Path();
    for (final line in what.lines) {
      lines.addPolygon([for (final p in line) at(p)], false);
    }
    canvas.drawPath(lines, _stroke(color, 2));
  }

  /// Draws primitives in screen space (small sets: hover, grip previews).
  void _objects(Canvas canvas, Iterable<CadEntity> es, Paint paint) {
    final c = controller;
    if (c.lens case final lens?) {
      canvas.drawRawPoints(ui.PointMode.lines, lens.edgesOf(es), paint);
      return;
    }
    _primitives(canvas, [
      for (final e in es) ...c.pickIndex.primitivesOf(e),
    ], paint);
  }

  void _primitives(Canvas canvas, List<CadPrimitive> prims, Paint paint) {
    final c = controller;
    // Placed upright round the middle of the view, then turned with it.
    final mid = c.viewportSize.center(Offset.zero);
    final at = c.center, k = c.scale;
    canvas.save();
    canvas.translate(mid.dx, mid.dy);
    canvas.rotate(-c.rotation);
    _upright(
      canvas,
      prims,
      paint,
      (p) => Offset((p.dx - at.dx) * k, (at.dy - p.dy) * k),
    );
    canvas.restore();
  }

  void _upright(
    Canvas canvas,
    List<CadPrimitive> prims,
    Paint paint,
    Offset Function(Offset) flat,
  ) {
    final c = controller;
    final path = Path();
    var budget = 20000;
    void poly(Float64List xy, bool closed, List<CadArcSpan>? arcs) {
      if (xy.length < 2) return;
      final p0 = flat(Offset(xy[0], xy[1]));
      if (xy.length == 2) {
        path.addOval(Rect.fromCircle(center: p0, radius: 1.5));
      }
      final first = Offset(xy[0], xy[1]);
      addCadPath(path, xy, closed, arcs, first, scale: c.scale, shift: p0);
      budget -= xy.length ~/ 2;
    }

    for (final p in prims) {
      if (budget <= 0) break;
      // A block can hold lines on hidden layers.
      if (p is! CadClipGroup && !p.isShown(c.isLayerVisible)) continue;
      switch (p) {
        case CadStroke(:final points, :final closed, :final arcs):
          poly(points, closed, arcs);
        case CadSegments(:final points):
          for (var i = 0; i + 3 < points.length && budget > 0; i += 4) {
            final a = flat(Offset(points[i], points[i + 1]));
            final z = flat(Offset(points[i + 2], points[i + 3]));
            path
              ..moveTo(a.dx, a.dy)
              ..lineTo(z.dx, z.dy);
            budget--;
          }
        case CadFill(:final rings, :final arcs):
          for (var i = 0; i < rings.length; i++) {
            poly(rings[i], true, arcs?[i]);
          }
        case CadTextRun():
          final b = p.bounds;
          final r = Rect.fromPoints(
            flat(Offset(b.minX, b.minY)),
            flat(Offset(b.maxX, b.maxY)),
          );
          path.addRect(r);
        case CadClipGroup(:final clip, :final children):
          final window = Path()
            ..addPolygon([
              for (var i = 0; i + 1 < clip.length; i += 2)
                flat(Offset(clip[i], clip[i + 1])),
            ], true);
          canvas.save();
          canvas.clipPath(window);
          _upright(canvas, children, paint, flat);
          canvas.restore();
        case CadRaster():
          break;
      }
    }
    canvas.drawPath(path, paint);
  }

  /// Boxes the text that matches the search, the current match boldest.
  void _found(Canvas canvas, Size size) {
    final c = controller;
    final view = CadBounds();
    final screen = Offset.zero & size;
    for (final p in [
      screen.topLeft,
      screen.topRight,
      screen.bottomRight,
      screen.bottomLeft,
    ]) {
      final w = c.toWorld(p);
      view.add(w.dx, w.dy);
    }
    final matches = c.findMatches, at = c.findIndex;
    // Working out a box lays its text out: a common word in a big drawing
    // marks what can be told apart.
    var budget = 500;
    for (var i = 0; i < matches.length; i++) {
      final m = matches[i], current = i == at;
      if (!current) {
        final b = m.run.bounds;
        if (budget <= 0 ||
            m.run.height * c.scale < 2 ||
            b.maxX < view.minX ||
            b.minX > view.maxX ||
            b.maxY < view.minY ||
            b.minY > view.maxY) {
          continue;
        }
        budget--;
      }
      final corners = [for (final p in m.corners) c.toScreen(p)];
      if (corners.isEmpty) continue;
      final path = Path()..addPolygon(corners, true);
      canvas.drawPath(
        path,
        Paint()..color = _foundColor.withValues(alpha: current ? 0.35 : 0.18),
      );
      canvas.drawPath(
        path,
        _stroke(
          current ? _foundColor : _foundColor.withValues(alpha: 0.6),
          current ? 2.5 : 1,
        ),
      );
    }
  }

  void _hover(Canvas canvas, CadPointer? pointer) {
    final e = pointer?.hover;
    final cmd = controller.command;
    if (e == null || cmd != null && !cmd.selecting && !cmd.picksObjects) {
      return;
    }
    _objects(canvas, [e], _stroke(_selectionColor.withValues(alpha: 0.55), 3));
  }

  void _commandPreview(Canvas canvas, Size size, CadPointer? pointer) {
    final c = controller;
    if (pointer == null) return;
    final at = pointer.point;
    final drag = c.gripDrag;
    if (drag != null) {
      final preview = c.gripPreview(at);
      if (preview != null) _previewEntities(canvas, size, [preview]);
      final from = c.gripOnScreen(drag);
      canvas.drawLine(from, c.toScreen(at), _stroke(accent, 1.5));
      return;
    }
    final cmd = c.command;
    if (cmd == null || cmd.selecting) return;
    if (cmd.ghost case final g?) {
      final by = cmd.ghostMatrix(at, pointer.height);
      if (c.lens case final lens?) {
        lens.paintGhost(canvas, g, by);
      } else if (ghost.picture case final picture?) {
        canvas.saveLayer(Offset.zero & size, Paint()..color = ghostTint);
        _viewTransform(canvas, size, c, ghost.origin, by);
        canvas.drawPicture(picture);
        canvas.restore();
      }
    }
    final m = cmd.previewMatrix(at);
    final sel = selection;
    final moves = m == null
        ? const <(List<CadEntity>, CadMatrix)>[]
        : cmd.carries
        ? c.movesWith(m)
        : [(c.selection, m)];
    if (c.lens case final lens?) {
      for (final (es, by) in moves) {
        canvas.drawRawPoints(
          ui.PointMode.lines,
          lens.edgesOf(es, by),
          _stroke(_selectionColor, 1.5),
        );
      }
    } else if (moves.length > 1) {
      _previewEntities(canvas, size, [
        for (final (es, by) in moves) ...transformEntities(es, by),
      ]);
    } else if (moves.isNotEmpty && m != null && sel != null) {
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      _viewTransform(canvas, size, c, origin, m);
      canvas.drawPicture(sel);
      canvas.restore();
    }
    final prev = cmd.preview(at);
    if (prev.isNotEmpty) _previewEntities(canvas, size, prev);
  }

  void _previewEntities(Canvas canvas, Size size, List<CadEntity> es) {
    final c = controller;
    if (c.lens case final lens?) {
      final up = c.pointer.value?.height ?? 0;
      final all = c.command?.atHeight ?? false;
      final own = c.command?.inSpace ?? false;
      bool rubber(CadEntity e) =>
          !own && e is CadLine && e.start.z == 0 && e.end.z == 0;
      canvas.drawRawPoints(
        ui.PointMode.lines,
        lens.edgesOfNew([
          for (final e in es)
            up != 0 && (all || rubber(e))
                ? transformEntity(e, CadMatrix.translation(0, 0, up))
                : e,
        ]),
        _stroke(accent, 1.5),
      );
      return;
    }
    final list = CadDisplayListBuilder(c.drawing)
        .buildEntities(es, around: c.displayList.bounds);
    final pic = CadPictureRecorder(
      displayList: list,
      origin: origin,
      isLayerVisible: (_) => true,
      foreground: accent,
      colorOverride: accent,
      showLineweights: false,
      hairlineWidth: c.scale > 0 ? 1.5 / c.scale : 0,
    ).record();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _viewTransform(canvas, size, c, origin);
    canvas.drawPicture(pic);
    canvas.restore();
    pic.dispose();
  }

  void _grips(Canvas canvas, CadPointer? pointer) {
    final c = controller;
    final grips = c.grips;
    if (grips.isEmpty) return;
    final hot = c.hotGrip;
    final over = pointer?.grip;
    final r = c.gripRadius;
    final fill = Paint();
    final edge = _stroke(const Color(0xFFFFFFFF), 1);
    for (final (e, g) in grips) {
      final p = c.gripOnScreen((e, g));
      final isHot =
          hot != null && identical(hot.$1, e) && hot.$2.index == g.index;
      final isOver =
          over != null && identical(over.$1, e) && over.$2.index == g.index;
      fill.color = isHot ? _gripHot : (isOver ? _gripHover : _gripColor);
      final rect = Rect.fromCenter(center: p, width: r * 2, height: r * 2);
      if (g.kind == CadGripKind.radius) {
        // AutoCAD shows quadrant/arc grips like the others; a diamond
        // marks the ones that change size.
        final path = Path()
          ..moveTo(p.dx, p.dy - r - 1)
          ..lineTo(p.dx + r + 1, p.dy)
          ..lineTo(p.dx, p.dy + r + 1)
          ..lineTo(p.dx - r - 1, p.dy)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, edge);
      } else {
        canvas.drawRect(rect, fill);
        canvas.drawRect(rect, edge);
      }
    }
  }

  void _box(Canvas canvas, (Offset, Offset) b, Paint line) {
    final rect = Rect.fromPoints(b.$1, b.$2);
    if (!boxIsSelection()) {
      canvas.drawRect(rect, Paint()..color = accent.withValues(alpha: 0.12));
      canvas.drawRect(rect, line);
      return;
    }
    // Selection preview: what releasing now would select.
    _selectionShape(canvas, controller.selectionTo(b.$2, from: b.$1));
  }

  /// The window, fence or polygon being placed click by click, with its next
  /// point at the pointer, and what that would select.
  void _selectionPath(Canvas canvas, CadPointer pointer) {
    final c = controller;
    if (c.selectionPath.isEmpty) return;
    _selectionShape(
      canvas,
      c.selectionTo(pointer.screen ?? c.toScreen(pointer.world)),
    );
  }

  void _selectionShape(
    Canvas canvas,
    ({List<Offset> corners, List<CadEntity> hits, bool crossing, bool closed})
    window,
  ) {
    final (:corners, :hits, :crossing, :closed) = window;
    if (hits.isNotEmpty) {
      _objects(
        canvas,
        hits.take(500),
        _stroke(_selectionColor.withValues(alpha: 0.6), 2),
      );
    }
    final color = crossing ? _crossingColor : _windowColor;
    final edge = _stroke(color, 1.2);
    final shape = Path()..addPolygon(corners, closed);
    if (closed) {
      canvas.drawPath(shape, Paint()..color = color.withValues(alpha: 0.18));
    }
    if (!crossing) {
      canvas.drawPath(shape, edge);
      return;
    }
    // Dashed border for crossing, as AutoCAD.
    final path = Path();
    void dash(Offset a, Offset z) {
      final len = (z - a).distance;
      if (len == 0) return;
      final dir = (z - a) / len;
      for (var t = 0.0; t < len; t += 8) {
        final s = a + dir * t, e = a + dir * math.min(t + 4, len);
        path
          ..moveTo(s.dx, s.dy)
          ..lineTo(e.dx, e.dy);
      }
    }

    for (var i = 1; i < corners.length; i++) {
      dash(corners[i - 1], corners[i]);
    }
    if (closed) dash(corners.last, corners.first);
    canvas.drawPath(path, edge);
  }

  void _snapMarker(Canvas canvas, CadPointer pointer) {
    final snap = pointer.snap;
    if (snap == null) return;
    final c = controller;
    final p = pointer.mark ?? c.toScreen(snap);
    final paint = _stroke(_snapColor, 2);
    const r = 6.0;
    switch (pointer.snapMode) {
      case CadOsnapMode.endpoint || null:
        canvas.drawRect(Rect.fromCircle(center: p, radius: r), paint);
      case CadOsnapMode.midpoint:
        canvas.drawPath(
          Path()
            ..moveTo(p.dx, p.dy - r)
            ..lineTo(p.dx + r, p.dy + r * 0.8)
            ..lineTo(p.dx - r, p.dy + r * 0.8)
            ..close(),
          paint,
        );
      case CadOsnapMode.center:
        canvas.drawCircle(p, r, paint);
      case CadOsnapMode.quadrant:
        canvas.drawPath(
          Path()
            ..moveTo(p.dx, p.dy - r)
            ..lineTo(p.dx + r, p.dy)
            ..lineTo(p.dx, p.dy + r)
            ..lineTo(p.dx - r, p.dy)
            ..close(),
          paint,
        );
      case CadOsnapMode.node:
        canvas.drawCircle(p, r, paint);
        canvas.drawLine(
          p + const Offset(-r, -r) * 0.7,
          p + const Offset(r, r) * 0.7,
          paint,
        );
        canvas.drawLine(
          p + const Offset(-r, r) * 0.7,
          p + const Offset(r, -r) * 0.7,
          paint,
        );
      case CadOsnapMode.insertion:
        canvas.drawRect(Rect.fromLTWH(p.dx - r, p.dy - r, r, r), paint);
        canvas.drawRect(Rect.fromLTWH(p.dx, p.dy, r, r), paint);
      case CadOsnapMode.intersection:
        canvas.drawLine(
          p + const Offset(-r, -r),
          p + const Offset(r, r),
          paint,
        );
        canvas.drawLine(
          p + const Offset(-r, r),
          p + const Offset(r, -r),
          paint,
        );
      case CadOsnapMode.perpendicular:
        canvas.drawLine(p + const Offset(-r, r), p + const Offset(r, r), paint);
        canvas.drawLine(
          p + const Offset(-r, r),
          p + const Offset(-r, -r),
          paint,
        );
        canvas.drawLine(p + const Offset(-r, 0), p + const Offset(0, 0), paint);
        canvas.drawLine(p + const Offset(0, 0), p + const Offset(0, r), paint);
      case CadOsnapMode.tangent:
        canvas.drawCircle(p, r * 0.8, paint);
        canvas.drawLine(
          p + const Offset(-r, -r * 0.8),
          p + const Offset(r, -r * 0.8),
          paint,
        );
      case CadOsnapMode.nearest:
        canvas.drawPath(
          Path()
            ..moveTo(p.dx - r, p.dy - r)
            ..lineTo(p.dx + r, p.dy - r)
            ..lineTo(p.dx - r, p.dy + r)
            ..lineTo(p.dx + r, p.dy + r)
            ..close(),
          paint,
        );
    }
    final mode = pointer.snapMode;
    if (mode != null) {
      _pill(
        canvas,
        null,
        p + const Offset(12, -16),
        osnapLabel(mode, controller.strings),
        _snapColor,
        left: true,
      );
    }
  }

  /// Polar tracking: a dotted ray from the base point and its angle.
  void _polar(Canvas canvas, Size size, CadPointer pointer) {
    final a = pointer.polarAngle;
    final at = pointer.ortho;
    if (a == null || at == null) return;
    final c = controller;
    final p = c.toScreen(at);
    _dotted(canvas, size, at, a);
    final deg = (a * 180 / math.pi + 360) % 360;
    _pill(
      canvas,
      size,
      p + const Offset(12, -16),
      c.strings.polarReadout(
        formatDecimal(
          deg,
          deg == deg.roundToDouble() ? 0 : 1,
          c.strings.localeName,
        ),
      ),
      _snapColor,
      left: true,
    );
  }

  /// A dotted line across the view through [at], at [angle], both in the
  /// drawing.
  void _dotted(Canvas canvas, Size size, Offset at, double angle) {
    final p = controller.toScreen(at);
    final dir = controller.directionOnScreen(at, angle);
    final far = size.longestSide * 2;
    final path = Path();
    for (var t = -far; t < far; t += 6) {
      final s0 = p + dir * t, s1 = p + dir * (t + 2);
      path
        ..moveTo(s0.dx, s0.dy)
        ..lineTo(s1.dx, s1.dy);
    }
    canvas.drawPath(path, _stroke(_snapColor));
  }

  /// Object snap tracking: a cross on every point tracked from, and the
  /// lines the pointer is on.
  void _tracks(Canvas canvas, Size size, CadPointer? pointer) {
    final c = controller;
    final paint = _stroke(_snapColor, 1.5);
    for (final t in c.trackPoints) {
      final p = c.toScreen(t);
      canvas
        ..drawLine(p - const Offset(4, 0), p + const Offset(4, 0), paint)
        ..drawLine(p - const Offset(0, 4), p + const Offset(0, 4), paint);
    }
    if (pointer == null || pointer.tracks.isEmpty) return;
    final at = c.toScreen(pointer.point);
    for (final (:from, :direction) in pointer.tracks) {
      _dotted(canvas, size, from, direction.direction);
    }
    if (pointer.tracks.length > 1 || pointer.polarAngle != null) {
      canvas
        ..drawLine(at - const Offset(5, 5), at + const Offset(5, 5), paint)
        ..drawLine(at - const Offset(-5, 5), at + const Offset(-5, 5), paint);
      return;
    }
    final (:from, :direction) = pointer.tracks.single;
    final angle = switch (direction) {
      Offset(:final dx) when dx != 0 => dx > 0 ? 0 : 180,
      Offset(:final dy) => dy > 0 ? 90 : 270,
    };
    _pill(
      canvas,
      size,
      at + const Offset(12, -16),
      '${c.formatLength((pointer.point - from).distance)} < $angle°',
      _snapColor,
      left: true,
    );
  }

  void _measure(Canvas canvas, Size size, CadPointer? pointer, Paint line) {
    final c = controller;
    final from = c.measureFrom;
    final done = c.measurement;
    CadMeasurement? m;
    final spot = pointer?.spot;
    if (c.lens case final lens?) {
      for (final s in [c.measuredFrom, spot]) {
        if (s != null) _spot(canvas, size, lens, s);
      }
      if (spot != null && c.spotText(spot) != null) {
        _pill(
          canvas,
          size,
          pointer!.screen! + const Offset(18, 22),
          c.spotText(spot)!,
          dark ? const Color(0xFF3A3F48) : const Color(0xFFEDEFF3),
          textColor: dark ? const Color(0xFFFFFFFF) : const Color(0xFF1E2127),
          left: true,
        );
      }
    }
    if (from != null && pointer != null) {
      m = switch ((c.measuredFrom, spot)) {
        (final a?, final b?) => CadMeasurement.between(a, b),
        _ => CadMeasurement(from, pointer.point),
      };
    } else if (done != null) {
      m = done;
    }
    if (m == null) {
      if (from != null) _dot(canvas, c.toScreen(from, height: c.height));
      return;
    }
    final a = c.toScreen(m.from, height: m.fromHeight);
    final z = c.toScreen(m.to, height: m.toHeight);
    if (m.isApart) canvas.drawLine(a, z, line);
    _dot(canvas, a);
    _dot(canvas, z);
    _pill(
      canvas,
      size,
      Offset.lerp(a, z, 0.5)! - const Offset(0, 18),
      c.measurementText(m),
      accent,
    );
  }

  /// Marks the edge or face [s] stands for.
  void _spot(Canvas canvas, Size size, CadLens lens, CadMeasureSpot s) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (s.edge case (final a, final b)) {
      canvas.drawLine(lens.project(a), lens.project(b), _stroke(accent, 3));
    }
    if (s.face case final face?) {
      canvas.drawVertices(
        ui.Vertices(ui.VertexMode.triangles, [
          for (final (a, b, c) in face.triangles)
            for (final p in [a, b, c]) lens.project(p),
        ]),
        BlendMode.dst,
        Paint()..color = accent.withValues(alpha: 0.3),
      );
    }
    canvas.restore();
  }

  void _crosshair(Canvas canvas, Size size, CadPointer pointer) {
    final c = controller;
    final p = pointer.screen ?? c.toScreen(pointer.world);
    final color = dark ? const Color(0xFFE6E6E6) : const Color(0xFF202020);
    final paint = _stroke(color, 1);
    final picking =
        c.command == null || c.command!.selecting || c.command!.picksObjects;
    const arm = 28.0;
    final gap = picking ? c.pickRadius + 1 : 0.0;
    canvas.drawLine(Offset(p.dx - arm, p.dy), Offset(p.dx - gap, p.dy), paint);
    canvas.drawLine(Offset(p.dx + gap, p.dy), Offset(p.dx + arm, p.dy), paint);
    canvas.drawLine(Offset(p.dx, p.dy - arm), Offset(p.dx, p.dy - gap), paint);
    canvas.drawLine(Offset(p.dx, p.dy + gap), Offset(p.dx, p.dy + arm), paint);
    if (picking) {
      canvas.drawRect(Rect.fromCircle(center: p, radius: c.pickRadius), paint);
    }
  }

  /// AutoCAD's dynamic input: the prompt and a live readout by the cursor.
  void _tooltip(Canvas canvas, Size size, CadPointer pointer) {
    final c = controller;
    // Measuring shows what it finds there.
    if (c.tool == CadTool.measure) return;
    final cmd = c.tool == CadTool.zoomWindow ? null : c.command;
    final prompt = c.commandPrompt ?? c.selectionPrompt;
    if (prompt == null) return;
    final at =
        (pointer.screen ?? c.toScreen(pointer.world)) + const Offset(18, 22);
    final read = cmd == null || cmd.selecting
        ? null
        : cmd.readout(pointer.point);
    final result = cmd?.result;
    final text = [
      ?result,
      read == null ? prompt : '$prompt   $read',
    ].join('\n');
    _pill(
      canvas,
      size,
      at,
      text,
      dark ? const Color(0xFF3A3F48) : const Color(0xFFEDEFF3),
      textColor: dark ? const Color(0xFFFFFFFF) : const Color(0xFF1E2127),
      left: true,
    );
  }

  void _dot(Canvas canvas, Offset p) =>
      canvas.drawCircle(p, 3.5, Paint()..color = accent);

  void _pill(
    Canvas canvas,
    Size? size,
    Offset at,
    String text,
    Color color, {
    Color? textColor,
    bool left = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color:
              textColor ??
              (dark ? const Color(0xFF1E2127) : const Color(0xFFFFFFFF)),
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: CadView.defaultFontFamily,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    const pad = EdgeInsets.symmetric(horizontal: 8, vertical: 4);
    final w = tp.width + pad.horizontal, h = tp.height + pad.vertical;
    var r = left
        ? Rect.fromLTWH(at.dx, at.dy - h / 2, w, h)
        : Rect.fromCenter(center: at, width: w, height: h);
    if (size != null) {
      // Keep it on screen.
      final dx = r.left < 4
          ? 4 - r.left
          : (r.right > size.width - 4 ? size.width - 4 - r.right : 0.0);
      final dy = r.top < 4
          ? 4 - r.top
          : (r.bottom > size.height - 4 ? size.height - 4 - r.bottom : 0.0);
      r = r.shift(Offset(dx, dy));
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()..color = color,
    );
    tp.paint(canvas, r.topLeft + Offset(pad.left, pad.top));
    tp.dispose();
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.controller != controller ||
      old.accent != accent ||
      old.dark != dark ||
      old.box != box ||
      old.selection != selection ||
      old.origin != origin ||
      old.textDirection != textDirection;
}

class _Painter extends CustomPainter {
  _Painter({
    required this.picture,
    required this.selection,
    this.grid,
    this.gridColor = const Color(0xFFFFFFFF),
    required this.origin,
    required this.center,
    required this.scale,
    this.rotation = 0,
    this.window,
    this.windowShape,
    this.sheet,
    required this.sheetOrigin,
    required this.sheetCenter,
    required this.sheetScale,
    required this.background,
    this.paper,
    required this.desk,
  });

  /// The sheet of a layout and the part that prints, drawn on [desk].
  final ({CadBounds sheet, CadBounds printable})? paper;
  final Color desk;

  /// Null where a 3D view shows the drawing instead.
  final ui.Picture? picture;
  final ui.Picture? selection;

  /// Grid spacing in drawing units, or null for no grid.
  final double? grid;
  final Color gridColor;
  final Offset origin;
  final Offset center;
  final double scale;
  final double rotation;

  /// The viewport the drawing is seen in, on the screen, and the [sheet]
  /// round it.
  final Rect? window;

  /// The edge of [window], when it isn't a rectangle.
  final List<Offset>? windowShape;
  final ui.Picture? sheet;
  final Offset sheetOrigin;
  final Offset sheetCenter;
  final double sheetScale;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = paper == null ? background : desk,
    );
    if (paper case final paper?) _paper(canvas, size, paper);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final window = this.window;
    if (sheet case final sheet?) {
      canvas.save();
      _place(canvas, size, sheetOrigin, sheetCenter, sheetScale);
      canvas.drawPicture(sheet);
      canvas.restore();
    }
    final shape = windowShape == null
        ? null
        : (ui.Path()..addPolygon(windowShape!, true));
    if (window != null) {
      canvas.save();
      shape == null ? canvas.clipRect(window) : canvas.clipPath(shape);
    }
    final g = grid;
    if (g != null) _grid(canvas, size, g);
    canvas.save();
    _place(canvas, size, origin, center, scale, rotation);
    if (picture != null) canvas.drawPicture(picture!);
    if (selection != null) canvas.drawPicture(selection!);
    canvas.restore();
    if (window != null) {
      canvas.restore();
      // AutoCAD marks the viewport being worked in with a heavy border.
      final edge = Paint()
        ..color = gridColor
        ..strokeWidth = 3;
      if (shape == null) {
        _outline(canvas, (Offset.zero & size).inflate(2), window, edge);
      } else {
        canvas.drawPath(shape, edge..style = PaintingStyle.stroke);
      }
    }
    canvas.restore();
  }

  /// Puts a picture recorded round [origin] where it shows.
  static void _place(
    Canvas canvas,
    Size size,
    Offset origin,
    Offset center,
    double scale, [
    double rotation = 0,
  ]) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-rotation);
    canvas.scale(scale);
    canvas.translate(origin.dx - center.dx, center.dy - origin.dy);
  }

  void _paper(
    Canvas canvas,
    Size size,
    ({CadBounds sheet, CadBounds printable}) paper,
  ) {
    Rect rect(CadBounds b) => Rect.fromLTRB(
      (b.minX - sheetCenter.dx) * sheetScale + size.width / 2,
      -(b.maxY - sheetCenter.dy) * sheetScale + size.height / 2,
      (b.maxX - sheetCenter.dx) * sheetScale + size.width / 2,
      -(b.minY - sheetCenter.dy) * sheetScale + size.height / 2,
    );
    final sheet = rect(paper.sheet);
    final view = Offset.zero & size;
    if (!sheet.overlaps(view.inflate(4))) return;
    canvas.drawRect(
      sheet.shift(const Offset(3, 3)).intersect(view.inflate(4)),
      Paint()..color = const Color(0x40000000),
    );
    // Zoomed in, the sheet is far bigger than the view.
    canvas.drawRect(
      sheet.intersect(view.inflate(1)),
      Paint()..color = background,
    );
    final edge = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    _outline(canvas, view, sheet, edge);
    if (paper.printable.isEmpty) return;
    final inner = rect(paper.printable);
    if (inner == sheet) return;
    edge.color = gridColor.withValues(alpha: 0.3);
    _outline(canvas, view, inner, edge, dash: 6);
  }

  /// The sides of [r] that cross [view], [dash] pixels on and off.
  static void _outline(
    Canvas canvas,
    Rect view,
    Rect r,
    Paint paint, {
    double? dash,
  }) {
    void side(Offset a, Offset b) {
      final across = a.dy == b.dy;
      final from = across ? a.dx : a.dy, to = across ? b.dx : b.dy;
      final lo = across ? view.left : view.top;
      final hi = across ? view.right : view.bottom;
      final at = across ? a.dy : a.dx;
      final step = dash == null ? to - from : dash * 2;
      if (!(step > 0)) return;
      final first = math.max(0, ((lo - from) / step).floor());
      final end = math.min(to, hi);
      for (var t = from + first * step; t < end; t += step) {
        final u = math.min(to, t + (dash ?? step));
        canvas.drawLine(
          across ? Offset(math.max(t, lo), at) : Offset(at, math.max(t, lo)),
          across ? Offset(math.min(u, hi), at) : Offset(at, math.min(u, hi)),
          paint,
        );
      }
    }

    side(r.topLeft, r.topRight);
    side(r.bottomLeft, r.bottomRight);
    side(r.topLeft, r.bottomLeft);
    side(r.topRight, r.bottomRight);
  }

  /// Grid lines, every fifth stronger (AutoCAD's major lines).
  void _grid(Canvas canvas, Size size, double g) {
    final mid = size.center(Offset.zero);
    // Turned, the lines have to reach the corners.
    final reach = rotation == 0 ? mid : Offset(mid.distance, mid.distance);
    final minor = <Offset>[], major = <Offset>[];
    // Whole pixels, or some lines come out blurred and fainter than others.
    double sharp(double v) => rotation == 0 ? v.floorToDouble() + 0.5 : v;
    final x0 = center.dx - reach.dx / scale, x1 = center.dx + reach.dx / scale;
    for (var i = (x0 / g).floor(); i * g <= x1; i++) {
      final x = sharp((i * g - center.dx) * scale + mid.dx) - mid.dx;
      (i % 5 == 0 ? major : minor)
        ..add(Offset(x, -reach.dy))
        ..add(Offset(x, reach.dy));
    }
    final y0 = center.dy - reach.dy / scale, y1 = center.dy + reach.dy / scale;
    for (var j = (y0 / g).floor(); j * g <= y1; j++) {
      final y = sharp(-(j * g - center.dy) * scale + mid.dy) - mid.dy;
      (j % 5 == 0 ? major : minor)
        ..add(Offset(-reach.dx, y))
        ..add(Offset(reach.dx, y));
    }
    canvas
      ..save()
      ..translate(mid.dx, mid.dy)
      ..rotate(-rotation);
    for (final (lines, alpha) in [(minor, 0.07), (major, 0.16)]) {
      canvas.drawPoints(
        ui.PointMode.lines,
        lines,
        Paint()
          ..color = gridColor.withValues(alpha: alpha)
          ..strokeWidth = 1,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.grid != grid ||
      old.gridColor != gridColor ||
      old.picture != picture ||
      old.selection != selection ||
      old.center != center ||
      old.scale != scale ||
      old.rotation != rotation ||
      old.window != window ||
      !listEquals(old.windowShape, windowShape) ||
      old.sheet != sheet ||
      old.sheetCenter != sheetCenter ||
      old.sheetScale != sheetScale ||
      old.paper != paper ||
      old.desk != desk ||
      old.background != background;
}

/// Human-readable summary of a drawing, for status bars ([strings] names
/// an unknown format; English by default).
String describeDrawing(CadDrawing d, [DartCadViewerLocalizations? strings]) {
  final format = switch (d.format) {
    CadFormat.dwg => 'DWG',
    CadFormat.dgnV7 => 'DGN V7',
    CadFormat.dgnV8 => 'DGN V8',
    CadFormat.dxf => 'DXF',
    CadFormat.unknown => (strings ?? cadEnglish).formatUnknown,
  };
  final version =
      (d.format == CadFormat.dwg || d.format == CadFormat.dxf) &&
          d.version.isNotEmpty
      ? ' ${dwgReleaseName(d.version)}'
      : '';
  return '$format$version';
}

/// AutoCAD release for a DWG version string (`AC1032` → `2018`).
String dwgReleaseName(String version) => switch (version) {
  'AC1009' => 'R12',
  'AC1012' => 'R13',
  'AC1014' => 'R14',
  'AC1015' => '2000',
  'AC1018' => '2004',
  'AC1021' => '2007',
  'AC1024' => '2010',
  'AC1027' => '2013',
  'AC1032' => '2018',
  _ => version,
};
