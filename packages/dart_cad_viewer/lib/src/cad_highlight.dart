import 'dart:async';

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/widgets.dart';

import 'cad_view_controller.dart';

/// Something to light up in the view: see [CadViewController.highlight].
class CadHighlight {
  const CadHighlight({
    this.triangles = const [],
    this.areas = const [],
    this.lines = const [],
    this.objects = const [],
    this.matching,
  });

  /// Filled, three corners each. Like the [areas] and [lines] in coordinates
  /// of the model, and not shown on a sheet.
  final List<CadVec3> triangles;

  /// Filled too: closed outlines, each flat.
  final List<List<CadVec3>> areas;

  final List<List<CadVec3>> lines;

  /// Objects of the space that is shown, a sheet too: their lines.
  final Iterable<CadEntity> objects;

  /// All that is drawn in the space shown and that this accepts, for what can
  /// be a large part of the drawing: a layer, or every copy of a block.
  final CadMatch? matching;

  bool get isEmpty =>
      triangles.isEmpty &&
      areas.isEmpty &&
      lines.isEmpty &&
      objects.isEmpty &&
      matching == null;
}

/// Says yes to something drawn on [layer] as part of the object [source]. A
/// clipped reference or a viewport is asked about as a whole first, with no
/// layer, and then for each thing in it.
typedef CadMatch = bool Function(String? layer, CadEntity? source);

/// What is on the layer [name], also in blocks and seen through viewports.
CadMatch matchLayer(String name) {
  final upper = name.toUpperCase();
  final same = <String, bool>{};
  return (layer, _) =>
      layer != null && (same[layer] ??= layer.toUpperCase() == upper);
}

/// What [objects] draw.
CadMatch matchObjects(Iterable<CadEntity> objects) {
  final all = Set<CadEntity>.identity()..addAll(objects);
  return (_, source) => all.contains(source);
}

/// Every reference in [drawing] that shows the block [name], itself or
/// somewhere inside, also seen through viewports.
CadMatch matchBlock(CadDrawing drawing, String name) {
  final showing = blocksShowing(drawing, name);
  final known = <String, bool>{};
  return (_, source) =>
      source is CadInsert &&
      (known[source.block] ??= showing.contains(source.block.toUpperCase()));
}

/// The parts of [primitives] that [match] accepts.
List<CadPrimitive> primitivesMatching(
  List<CadPrimitive> primitives,
  CadMatch match,
) => [
  for (final p in primitives)
    if (p is CadClipGroup)
      if (match(null, p.source))
        p
      else
        ...switch (primitivesMatching(p.children, match)) {
          [] => const <CadPrimitive>[],
          final inside => [CadClipGroup(p.layer, p.clip, inside)],
        }
    else if (match(p.layer, p.source))
      p,
];

/// A row of a list that lights up in the drawing what it stands for, while
/// the mouse is on it.
class CadHighlightRegion extends StatefulWidget {
  const CadHighlightRegion({
    super.key,
    required this.controller,
    required this.highlight,
    required this.child,
  });

  final CadViewController controller;

  /// What to light up. Asked for when the mouse has stopped on the row, and
  /// again when the drawing has changed.
  final CadHighlight? Function() highlight;

  final Widget child;

  /// How long the mouse is on a row before it lights up, so that going
  /// through a long list doesn't draw every one on the way.
  static const delay = Duration(milliseconds: 40);

  @override
  State<CadHighlightRegion> createState() => _CadHighlightRegionState();
}

class _CadHighlightRegionState extends State<CadHighlightRegion> {
  Timer? _timer;
  CadHighlight? _shown;
  int? _version;

  void _show() {
    _version = widget.controller.contentVersion;
    widget.controller.highlight.value = _shown = widget.highlight();
  }

  void _hide([CadViewController? on]) {
    _timer?.cancel();
    final at = (on ?? widget.controller).highlight;
    // Another row may have taken its place.
    if (_shown != null && identical(at.value, _shown)) at.value = null;
    _shown = null;
    _version = null;
  }

  @override
  void didUpdateWidget(CadHighlightRegion old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      _hide(old.controller);
    } else if (_version != null &&
        _version != widget.controller.contentVersion) {
      _show();
    }
  }

  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => _timer = Timer(CadHighlightRegion.delay, _show),
    onExit: (_) => _hide(),
    child: widget.child,
  );
}

/// Tells a second click on the same thing from a first. A gesture detector
/// for both would hold back every single click until it is sure that there
/// is no second.
class SecondClick {
  Object? _on;
  // Follows a widget test's own time, so a slow computer changes nothing.
  final _since = clock.stopwatch();

  /// Whether a click on [what] now is the second of two.
  bool call(Object what) {
    final second = _on == what && _since.elapsed < kDoubleTapTimeout;
    _on = second ? null : what;
    _since
      ..reset()
      ..start();
    return second;
  }
}
