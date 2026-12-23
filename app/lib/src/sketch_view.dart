import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'sketch_model.dart';

/// How a constraint is marked beside what it holds. The same in every
/// language, as on drawings.
String sketchGlyph(SketchRule rule) => switch (rule) {
  SketchRule.horizontal => 'H',
  SketchRule.vertical => 'V',
  SketchRule.parallel => '∥',
  SketchRule.perpendicular => '⊥',
  SketchRule.collinear => '―',
  SketchRule.tangent => '○',
  SketchRule.equal => '=',
  SketchRule.symmetric => '↔',
  SketchRule.concentric => '◎',
  SketchRule.midpoint => '△',
  SketchRule.fixed => '×',
  _ => '•',
};

/// The drawing of a sketch.
///
/// Clicks go to the model's tool. Dragging a point, a curve or a
/// dimension's text moves it when selecting; dragging anywhere else, or
/// with the middle or right button or two fingers, moves the view. The
/// wheel and pinching zoom about the pointer, and a double-click with the
/// middle button or Home shows everything.
class SketchView extends StatefulWidget {
  const SketchView({
    super.key,
    required this.model,
    required this.format,
    this.ground = const [],
    this.focusNode,
    this.onContextMenu,
    this.onLook,
  });

  final SketchModel model;

  /// The text of a dimension's size.
  final String Function(SketchConstraint) format;

  /// Lines drawn behind the sketch.
  final List<List<(double, double)>> ground;
  final FocusNode? focusNode;

  /// Right-click, with where it was on screen. When selecting, what it is
  /// on has been selected by then.
  final ValueChanged<Offset>? onContextMenu;

  /// Lets something else show behind the sketch, by being told what is seen:
  /// the pixels a unit takes, and what is in the middle.
  final void Function(double scale, double x, double y)? onLook;

  @override
  State<SketchView> createState() => SketchViewState();
}

class SketchViewState extends State<SketchView> {
  SketchModel get _m => widget.model;

  double _scale = 0;
  Offset _origin = Offset.zero;
  Size _size = Size.zero;
  Offset? _hover;
  int _buttons = 0;
  Offset _down = Offset.zero;
  bool _dragging = false;
  Offset _lastFocal = Offset.zero;
  double _lastScale = 1;

  /// Where [x], [y] is on screen, and back.
  Offset toScreen(double x, double y) =>
      Offset(_origin.dx + x * _scale, _origin.dy - y * _scale);
  (double, double) toSketch(Offset p) =>
      ((p.dx - _origin.dx) / _scale, (_origin.dy - p.dy) / _scale);

  /// The sketch shown, and whether all of it was in view.
  late Sketch _shown = _m.sketch;
  bool _whole = false;

  @override
  void initState() {
    super.initState();
    _m.addListener(_changed);
  }

  @override
  void dispose() {
    _m.removeListener(_changed);
    super.dispose();
  }

  bool get _inView {
    final b = _m.bounds;
    if (b.isEmpty || _scale == 0) return false;
    final view = (Offset.zero & _size).inflate(1);
    return view.contains(toScreen(b.minX, b.minY)) &&
        view.contains(toScreen(b.maxX, b.maxY));
  }

  /// Keeps in view what a new size makes larger.
  void _changed() {
    if (identical(_shown, _m.sketch)) {
      _whole = _inView;
      return;
    }
    _shown = _m.sketch;
    if (_whole && !_dragging && !_inView) fit();
    _whole = _inView;
  }

  double _reach(PointerDeviceKind? kind) =>
      (kind == PointerDeviceKind.touch ? 22 : 10) / _scale;

  /// Shows everything, or 100 mm where there is nothing yet.
  void fit() {
    setState(_fit);
    _look();
  }

  /// Zooms about the middle.
  void zoom(double by) {
    setState(() => _zoom(by, _size.center(Offset.zero)));
    _look();
  }

  void _look() {
    final (x, y) = toSketch(_size.center(Offset.zero));
    widget.onLook?.call(_scale, x, y);
  }

  void _fit() {
    final b = _m.bounds;
    final least = 100 * _m.unitsPerMm;
    for (final (x, y) in widget.ground.expand((l) => l)) {
      b.add(x, y);
    }
    final empty = _m.sketch.curves.isEmpty && widget.ground.isEmpty;
    final w = empty ? 2 * least : math.max(b.width, least / 1000);
    final h = empty ? 2 * least : math.max(b.height, least / 1000);
    _scale = math.max(
      math.min((_size.width - 160) / w, (_size.height - 160) / h),
      40 / math.max(w, h),
    );
    final cx = empty ? 0.0 : (b.minX + b.maxX) / 2;
    final cy = empty ? 0.0 : (b.minY + b.maxY) / 2;
    _origin = _size.center(Offset(-cx * _scale, cy * _scale));
    _whole = _inView;
  }

  void _zoom(double by, Offset at) {
    final next = (_scale * by).clamp(1e-6, 1e9);
    _origin = at + (_origin - at) * (next / _scale);
    _scale = next;
    _whole = _inView;
  }

  /// The dimension whose text is at [at].
  int? _textAt(Offset at) {
    for (final c in _m.sketch.constraints) {
      if (!c.rule.isDimension) continue;
      final p = _shape(_m.sketch, c).text;
      if ((p - at).distance < 16 || _textBox(c, p).contains(at)) return c.id;
    }
    return null;
  }

  /// The signs of constraints that aren't dimensions, and where each is.
  Iterable<(SketchConstraint, Offset)> _marks() sync* {
    final s = _m.sketch;
    final row = <int, int>{};
    for (final c in s.constraints) {
      if (c.rule.isDimension) continue;
      for (final i in c.of) {
        // A point on a curve is marked at the point alone.
        if (s.hasCurve(i) && c.of.any(s.hasPoint)) continue;
        final Offset at;
        if (s.hasPoint(i)) {
          at = toScreen(s.point(i).x, s.point(i).y);
        } else {
          final (x, y) = switch (s.curve(i)) {
            SketchLine(:final start, :final end) => (
              (s.point(start).x + s.point(end).x) / 2,
              (s.point(start).y + s.point(end).y) / 2,
            ),
            final SketchRound r => () {
              final o = s.point(r.center);
              var a = math.pi / 4;
              if (r is SketchArc) {
                final p = s.point(r.start);
                a = math.atan2(p.y - o.y, p.x - o.x) + s.sweepOf(r.id) / 2;
              }
              final d = s.radiusOf(r.id);
              return (o.x + d * math.cos(a), o.y + d * math.sin(a));
            }(),
          };
          at = toScreen(x, y);
        }
        final n = row.update(i, (n) => n + 1, ifAbsent: () => 0);
        yield (c, at + Offset(12 + 16.0 * n, -12));
      }
    }
  }

  /// The constraint whose sign is at [at].
  int? _markAt(Offset at) => _marks()
      .where((m) => (m.$2 - at).distance < 9)
      .map((m) => m.$1.id)
      .lastOrNull;

  Rect _textBox(SketchConstraint c, Offset at) => Rect.fromCenter(
    center: at,
    width: 8.0 * widget.format(c).length + 8,
    height: 22,
  );

  DimensionShape _shape(Sketch s, SketchConstraint c) =>
      DimensionShape.of(s, c, toScreen, toSketch);

  void _tap(TapUpDetails d) {
    final reach = _reach(d.kind);
    final (x, y) = toSketch(d.localPosition);
    final add =
        HardwareKeyboard.instance.isShiftPressed ||
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed ||
        d.kind == PointerDeviceKind.touch;
    if (_m.tool == SketchTool.select) {
      final text = _textAt(d.localPosition) ?? _markAt(d.localPosition);
      if (text != null) {
        _m.select(text);
        return;
      }
      // A finger has no Shift: each tap adds, and one beside clears.
      final hit = _m.hit(x, y, reach);
      final sizes = _m.selected.any(_m.sketch.hasConstraint);
      _m.select(hit, add: add && hit != null && !sizes);
      return;
    }
    _m.tap(x, y, reach);
  }

  void _secondaryTap(TapUpDetails d) {
    if (_m.tool == SketchTool.select) {
      final (x, y) = toSketch(d.localPosition);
      final hit = _textAt(d.localPosition) ?? _m.hit(x, y, _reach(d.kind));
      // One of several selected keeps them all.
      if (hit == null || !_m.selected.contains(hit)) _m.select(hit);
    }
    widget.onContextMenu?.call(d.globalPosition);
  }

  void _scaleStart(ScaleStartDetails d) {
    _lastFocal = d.pointerCount > 1 ? d.localFocalPoint : _down;
    _lastScale = 1;
    _dragging = false;
    if (_m.tool != SketchTool.select ||
        d.pointerCount > 1 ||
        _buttons & (kSecondaryButton | kMiddleMouseButton) != 0) {
      return;
    }
    // The pointer has gone a little way before this is known for a drag.
    final (x, y) = toSketch(_down);
    final id = _textAt(_down) ?? _m.hit(x, y, _reach(d.kind));
    _dragging = id != null && _m.startDrag(id, x, y);
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    final delta = d.localFocalPoint - _lastFocal;
    _lastFocal = d.localFocalPoint;
    if (_dragging) {
      final (x, y) = toSketch(d.localFocalPoint);
      _m.drag(x, y);
      return;
    }
    setState(() {
      _origin += delta;
      _whole = _inView;
      if (d.scale > 0 && d.scale != _lastScale) {
        _zoom(d.scale / _lastScale, d.localFocalPoint);
        _lastScale = d.scale;
      }
    });
    _look();
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.escape:
        return _m.cancel() ? KeyEventResult.handled : KeyEventResult.ignored;
      case LogicalKeyboardKey.delete || LogicalKeyboardKey.backspace:
        _m.deleteSelected();
      case LogicalKeyboardKey.home:
        fit();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final font = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    return LayoutBuilder(
      builder: (context, box) {
        if (_size != box.biggest) {
          final first = _scale == 0;
          _origin += (box.biggest - _size as Offset) / 2;
          _size = box.biggest;
          if (first && !_size.isEmpty) _fit();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _scale > 0) _look();
          });
        }
        return Focus(
          focusNode: widget.focusNode,
          autofocus: true,
          onKeyEvent: _key,
          child: Builder(
            builder: (context) => MouseRegion(
              cursor: _m.tool == SketchTool.select
                  ? MouseCursor.defer
                  : SystemMouseCursors.precise,
              onHover: (e) => setState(() => _hover = e.localPosition),
              onExit: (_) => setState(() => _hover = null),
              child: Listener(
                onPointerDown: (e) {
                  _buttons = e.buttons;
                  _down = e.localPosition;
                  Focus.of(context).requestFocus();
                },
                onPointerSignal: (e) {
                  if (e is! PointerScrollEvent) return;
                  GestureBinding.instance.pointerSignalResolver.register(e, (
                    _,
                  ) {
                    setState(
                      () => _zoom(
                        math.exp(-e.scrollDelta.dy / 400),
                        e.localPosition,
                      ),
                    );
                    _look();
                  });
                },
                child: RawGestureDetector(
                  behavior: HitTestBehavior.opaque,
                  gestures: {
                    TapGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          TapGestureRecognizer
                        >(
                          TapGestureRecognizer.new,
                          (r) => r
                            ..onTapUp = _tap
                            ..onSecondaryTapUp = _secondaryTap,
                        ),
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
                            ..onEnd = (_) {
                              if (_dragging) _m.endDrag();
                              _dragging = false;
                            },
                        ),
                  },
                  child: ClipRect(
                    child: ListenableBuilder(
                      listenable: _m,
                      builder: (context, _) => CustomPaint(
                        size: Size.infinite,
                        painter: _SketchPainter(this, scheme, _hover, font),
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

/// The lines of a dimension, on screen.
class DimensionShape {
  DimensionShape._(this.text, this.lines, this.arrows, [this.arc]);

  /// The middle of the text.
  final Offset text;
  final List<(Offset, Offset)> lines;

  /// Tips, and the way each points.
  final List<(Offset, double)> arrows;

  /// Centre, radius, start and sweep of an angle's arc.
  final (Offset, double, double, double)? arc;

  /// The shape of [c], which has no text place of its own when made by
  /// anything but a click: then the text goes a little way off.
  factory DimensionShape.of(
    Sketch s,
    SketchConstraint c,
    Offset Function(double x, double y) toScreen,
    (double, double) Function(Offset) toSketch,
  ) {
    const off = 28.0;
    Offset at(int p) => toScreen(s.point(p).x, s.point(p).y);
    (Offset, Offset) ends(int line) {
      final l = s.curve(line) as SketchLine;
      return (at(l.start), at(l.end));
    }

    final label = switch (c.label) {
      (final x, final y) => toScreen(x, y),
      null => null,
    };
    Offset unit(Offset v) =>
        v.distance == 0 ? const Offset(1, 0) : v / v.distance;

    /// From [a] to [b], measured along [along].
    DimensionShape linear(Offset a, Offset b, Offset along) {
      final across = Offset(-along.dy, along.dx);
      double dot(Offset p, Offset q) => p.dx * q.dx + p.dy * q.dy;
      final middle = (a + b) / 2;
      final text =
          label ?? middle + across * (dot(b - a, across).abs() / 2 + off);
      Offset foot(Offset p) => p + across * dot(text - p, across);
      final p = foot(a), q = foot(b);
      final t = dot(text - p, along), l = dot(q - p, along);
      final dir = along * (l < 0 ? -1.0 : 1.0);
      // Text past an end takes the line with it.
      final from = t * l.sign < 0 ? text : p;
      final to = t.abs() > l.abs() && t * l.sign > 0 ? text : q;
      return DimensionShape._(
        text,
        [
          (a, p + unit(p - a) * (p == a ? 0 : 4)),
          (b, q + unit(q - b) * (q == b ? 0 : 4)),
          (from, to),
        ],
        [(p, (-dir).direction), (q, dir.direction)],
      );
    }

    switch (c.rule) {
      case SketchRule.distanceX:
        return linear(at(c.of[0]), at(c.of[1]), const Offset(1, 0));
      case SketchRule.distanceY:
        return linear(at(c.of[0]), at(c.of[1]), const Offset(0, 1));
      case SketchRule.radius || SketchRule.diameter:
        final round = s.curve(c.of[0]) as SketchRound;
        final o = at(round.center);
        final p = s.point(round.center);
        final r = s.radiusOf(round.id);
        final onScreen = (toScreen(p.x + r, p.y) - o).distance;
        var way = -math.pi / 4;
        if (round is SketchArc) {
          final a = at(round.start) - o;
          way = a.direction - s.sweepOf(round.id) / 2;
        }
        final text = label ?? o + Offset.fromDirection(way, onScreen + off);
        final dir = unit(text - o);
        final tip = o + dir * onScreen;
        final outside = (text - o).distance > onScreen;
        return c.rule == SketchRule.radius
            ? DimensionShape._(
                text,
                [(outside ? tip : o, outside ? text : tip)],
                [(tip, (outside ? -dir : dir).direction)],
              )
            : DimensionShape._(
                text,
                [(o - dir * onScreen, outside ? text : tip)],
                [(tip, dir.direction), (o - dir * onScreen, (-dir).direction)],
              );
      case SketchRule.angle:
        final (a0, a1) = ends(c.of[0]);
        var (b0, b1) = ends(c.of[1]);
        if (c.flip) (b0, b1) = (b1, b0);
        final u = unit(a1 - a0), v = unit(b1 - b0);
        final cross = u.dx * v.dy - u.dy * v.dx;
        final w = b0 - a0;
        final corner = cross.abs() < 1e-9
            ? a0
            : a0 + u * ((w.dx * v.dy - w.dy * v.dx) / cross);
        final start = u.direction, sweep = -s.measure(c);
        final text =
            label ?? corner + Offset.fromDirection(start + sweep / 2, 2 * off);
        final r = math.max((text - corner).distance, 8.0);
        // The label may be in the angle opposite, which is as large.
        final d = ((text - corner).direction - start) / math.pi;
        final opposite =
            math.cos(d * math.pi - sweep / 2) < 0 && sweep.abs() < math.pi;
        final from = opposite ? start + math.pi : start;
        final ends_ = [
          corner + Offset.fromDirection(from, r),
          corner + Offset.fromDirection(from + sweep, r),
        ];
        return DimensionShape._(
          text,
          [(corner, ends_[0]), (corner, ends_[1])],
          [
            (ends_[0], from + math.pi / 2),
            (ends_[1], from + sweep - math.pi / 2),
          ],
          (corner, r, from, sweep),
        );
      default:
        if (c.of.length == 1) {
          final (a, b) = ends(c.of[0]);
          return linear(a, b, unit(b - a));
        }
        if (s.hasPoint(c.of[1])) {
          final a = at(c.of[0]), b = at(c.of[1]);
          return linear(a, b, unit(b - a));
        }
        // To a line: from the point, or the middle of the other line.
        final (a, b) = s.hasPoint(c.of[0]) ? ends(c.of[1]) : ends(c.of[0]);
        final Offset p;
        if (s.hasPoint(c.of[0])) {
          p = at(c.of[0]);
        } else {
          final (m, n) = ends(c.of[1]);
          p = (m + n) / 2;
        }
        final u = unit(b - a);
        final t = (p - a).dx * u.dx + (p - a).dy * u.dy;
        final foot = a + u * t;
        return linear(p, foot, unit(foot - p));
    }
  }
}

class _SketchPainter extends CustomPainter {
  _SketchPainter(this.view, this.scheme, this.hover, this.font);

  final SketchViewState view;
  final ColorScheme scheme;
  final Offset? hover;
  final String? font;

  Color get _accent => const Color(0xFFFF9800);

  /// Curves that can still move stand out from those that are settled.
  Color get _loose => scheme.brightness == Brightness.dark
      ? const Color(0xFF82B1FF)
      : const Color(0xFF1565C0);

  void _text(
    Canvas canvas,
    String text,
    Offset at,
    Color color, {
    double size = 13,
    Color? behind,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontFamily: font),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = Rect.fromCenter(
      center: at,
      width: p.width + 6,
      height: p.height + 2,
    );
    if (behind != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(3)),
        Paint()..color = behind,
      );
    }
    p.paint(canvas, at - Offset(p.width / 2, p.height / 2));
    p.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final m = view._m;
    final s = m.sketch;
    if (view.widget.onLook == null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = scheme.surfaceContainerLowest,
      );
    }
    Offset at(int p) => view.toScreen(s.point(p).x, s.point(p).y);
    final o = view.toScreen(0, 0);
    final axis = Paint()..color = scheme.outlineVariant;
    canvas
      ..drawLine(Offset(0, o.dy), Offset(size.width, o.dy), axis)
      ..drawLine(Offset(o.dx, 0), Offset(o.dx, size.height), axis);

    for (final line in view.widget.ground) {
      canvas.drawPath(
        Path()
          ..addPolygon([for (final (x, y) in line) view.toScreen(x, y)], true),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = scheme.outline,
      );
    }

    int? near;
    SketchSnap? snap;
    var cut = const <(double, double)>[];
    if (hover case final h?) {
      final (x, y) = view.toSketch(h);
      final reach = view._reach(null);
      if (m.tool == SketchTool.select ||
          m.tool == SketchTool.dimension ||
          m.tool == SketchTool.fillet) {
        near = m.tool == SketchTool.select ? view._markAt(h) : null;
        near ??= m.hit(x, y, reach);
      } else if (m.tool == SketchTool.trim) {
        final id = m.trimAt(x, y, reach);
        if (id != null) cut = s.trimPath(id, x, y);
      } else {
        snap = m.snap(x, y, reach);
      }
    }
    // What the selected constraint is about is marked as well.
    final about = {
      ...m.measured,
      for (final i in m.selected)
        if (s.hasConstraint(i)) ...s.constraint(i).of else i,
    };
    final frame = s.frameLines.toSet();
    for (final c in s.curves) {
      final moves = m.loose.contains(c.id) || c.points.any(m.loose.contains);
      final marked = about.contains(c.id);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = marked || near == c.id ? 3.5 : 2
        ..color = marked || near == c.id
            ? _accent
            : frame.contains(c.id)
            ? scheme.outline
            : moves
            ? _loose
            : scheme.onSurface;
      final path = Path();
      switch (c) {
        case SketchLine():
          final a = at(c.start), b = at(c.end);
          path
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy);
        case SketchRound():
          final r = s.radiusOf(c.id) * view._scale;
          final box = Rect.fromCircle(center: at(c.center), radius: r);
          if (c is SketchArc) {
            path.addArc(
              box,
              (at(c.start) - at(c.center)).direction,
              -s.sweepOf(c.id),
            );
          } else {
            path.addOval(box);
          }
      }
      canvas.drawPath(c.construction ? _dashed(path, size) : path, paint);
    }
    if (cut.isNotEmpty) {
      canvas.drawPath(
        Path()
          ..addPolygon([for (final (x, y) in cut) view.toScreen(x, y)], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4
          ..color = scheme.error,
      );
    }
    for (final p in s.points) {
      final marked = about.contains(p.id) || near == p.id;
      canvas.drawCircle(
        at(p.id),
        marked ? 5 : 3,
        Paint()
          ..color = marked
              ? _accent
              : m.loose.contains(p.id)
              ? _loose
              : scheme.onSurface,
      );
    }
    _marks(canvas, m, near);
    for (final c in s.constraints) {
      if (c.rule.isDimension) {
        _dimension(canvas, s, c, m.selected.contains(c.id));
      }
    }
    _preview(canvas, s, m, snap);
  }

  /// [path] in dashes, where it is on a canvas of [size].
  static Path _dashed(Path path, Size size) {
    final out = Path();
    final seen = (Offset.zero & size).inflate(8);
    for (final m in path.computeMetrics()) {
      // Zoomed in far, a dash for each few pixels would never end.
      if (m.length > 20000) return path;
      for (var t = 0.0; t < m.length; t += 10) {
        final at = m.getTangentForOffset(t)?.position;
        if (at != null && seen.contains(at)) {
          out.addPath(m.extractPath(t, t + 6), Offset.zero);
        }
      }
    }
    return out;
  }

  /// The signs of constraints, beside the first thing each is about.
  void _marks(Canvas canvas, SketchModel m, int? near) {
    for (final (c, at) in view._marks()) {
      _text(
        canvas,
        sketchGlyph(c.rule),
        at,
        m.selected.contains(c.id) || near == c.id ? _accent : scheme.tertiary,
        size: 11,
        behind: scheme.surfaceContainerHigh,
      );
    }
  }

  void _dimension(Canvas canvas, Sketch s, SketchConstraint c, bool on) {
    final shape = view._shape(s, c);
    final color = on ? _accent : scheme.primary;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    for (final (a, b) in shape.lines) {
      canvas.drawLine(a, b, paint);
    }
    if (shape.arc case (final o, final r, final from, final sweep)?) {
      canvas.drawArc(
        Rect.fromCircle(center: o, radius: r),
        from,
        sweep,
        false,
        paint,
      );
    }
    for (final (tip, way) in shape.arrows) {
      final path = Path()..moveTo(tip.dx, tip.dy);
      for (final turn in [2.85, -2.85]) {
        final p = tip + Offset.fromDirection(way + turn, 9);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path..close(), Paint()..color = color);
    }
    _text(
      canvas,
      view.widget.format(c),
      shape.text,
      color,
      behind: scheme.surfaceContainerLowest,
    );
  }

  /// What the next click would make.
  void _preview(Canvas canvas, Sketch s, SketchModel m, SketchSnap? snap) {
    final paint = Paint()
      ..color = _accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    if (hover case final h? when m.measured.isNotEmpty) {
      final (x, y) = view.toSketch(h);
      if (m.dimensionAt(x, y) case (final next, final id)?) {
        _dimension(canvas, next, next.constraint(id), true);
      }
      return;
    }
    final at = [
      for (final p in m.pending) view.toScreen(p.x, p.y),
      if (snap != null) view.toScreen(snap.x, snap.y),
    ];
    if (at.isEmpty) return;
    final a = at.first, b = at.last;
    if (at.length > 1) {
      switch (m.tool) {
        case SketchTool.rectangle:
          canvas.drawRect(Rect.fromPoints(a, b), paint);
        case SketchTool.circle:
          canvas.drawCircle(a, (b - a).distance, paint);
        case SketchTool.arc when at.length == 3:
          // Through the three points, by its centre as the model finds it.
          final d = at[1] - a, q = b - a;
          final cross = d.dx * q.dy - d.dy * q.dx;
          if (cross.abs() < 1e-3 * d.distance) {
            canvas.drawLine(a, at[1], paint);
            break;
          }
          final l = d.distanceSquared, n = q.distanceSquared;
          final o =
              a +
              Offset(q.dy * l - d.dy * n, d.dx * n - q.dx * l) / (2 * cross);
          final from = (a - o).direction;
          final turn = ((at[1] - o).direction - from) % (2 * math.pi);
          canvas.drawArc(
            Rect.fromCircle(center: o, radius: (a - o).distance),
            from,
            cross < 0 ? turn : turn - 2 * math.pi,
            false,
            paint,
          );
        default:
          canvas.drawLine(a, b, paint);
      }
    }
    if (snap == null) return;
    if (snap.point != null || snap.curve != null) {
      canvas.drawCircle(b, 7, paint);
    } else if (snap.horizontal || snap.vertical) {
      _text(
        canvas,
        snap.horizontal ? 'H' : 'V',
        b + const Offset(14, -12),
        _accent,
      );
    }
  }

  @override
  bool shouldRepaint(_SketchPainter old) => true;
}
