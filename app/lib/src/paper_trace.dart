import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_trace/cad_trace.dart';
import 'package:flutter/foundation.dart';

import 'photo_trace.dart';

/// The size of a sheet that a drawing is on, millimetres, upright.
enum TracedPaper {
  a4('A4', 210, 297),
  a3('A3', 297, 420),
  a2('A2', 420, 594),
  a1('A1', 594, 841),
  a0('A0', 841, 1189),
  letter('Letter', 215.9, 279.4),
  tabloid('Tabloid', 279.4, 431.8),

  /// Any other; its size comes from a line whose length is known.
  other('', 0, 0);

  const TracedPaper(this.label, this.width, this.height);
  final String label;
  final double width, height;
}

/// A photo or scan of a drawing on paper, and the lines found in it.
class PaperTraceModel extends ChangeNotifier {
  Photo? _photo;

  /// The photo as it was taken, to put the corners on.
  ui.Image? original;

  /// The sheet by itself, straightened.
  ui.Image? image;
  PhotoProblem? problem;
  StrokeTrace? trace;

  /// How wide the straightened sheet is, pixels.
  int get pixels => _pixels;
  int _pixels = 1;
  bool _landscape = false;

  List<Pt> _corners = const [];

  /// Where the sheet's corners are, as shares of the photo's width and
  /// height, from the top left clockwise.
  List<Pt> get corners => [
    for (final p in _corners)
      (x: p.x / (_photo!.width - 1), y: p.y / (_photo!.height - 1)),
  ];

  TracedPaper _paper = TracedPaper.a4;
  TracedPaper get paper => _paper;

  double? _threshold;
  double get threshold => _threshold ?? trace?.threshold ?? 0.6;

  double _wobble = 0;

  /// How far lines meant to be straight stray, as a share of the most that
  /// can be allowed for.
  double get wobble => _wobble;

  bool _keepMarks = false;

  /// Whether letters and other small marks come along.
  bool get keepMarks => _keepMarks;
  set keepMarks(bool v) {
    _keepMarks = v;
    notifyListeners();
  }

  /// The stroke picked to say how long it is, by its number.
  int? selected;

  /// The sheet's width as worked out from a known length, millimetres.
  double? _knownWidth;

  /// Millimetres to a pixel, or null while the size isn't known.
  double? get scale {
    if (_knownWidth case final w?) return w / _pixels;
    if (_paper == TracedPaper.other) return null;
    return (_landscape ? _paper.height : _paper.width) / _pixels;
  }

  var _jobs = 0;
  bool get busy => _jobs > 0;
  var _latest = 0;
  var _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    original?.dispose();
    image?.dispose();
    super.dispose();
  }

  Future<void> _work(Future<void> Function() work) async {
    _jobs++;
    notifyListeners();
    try {
      await work();
    } finally {
      _jobs--;
      if (!_disposed) notifyListeners();
    }
  }

  /// Takes a picture file.
  Future<void> open(Uint8List file) => _work(() async {
    final job = ++_latest;
    problem = null;
    trace = _threshold = _knownWidth = selected = null;
    final Photo photo;
    try {
      photo = await decodePhoto(file);
    } catch (_) {
      if (job == _latest) {
        problem = PhotoProblem.unreadable;
        _photo = null;
      }
      return;
    }
    final found = await compute(findPaper, photo);
    final shown = await photoImage(photo);
    if (_disposed || job != _latest) {
      shown.dispose();
      return;
    }
    original?.dispose();
    original = shown;
    _photo = photo;
    _corners = found;
    if (_whole) {
      // A scan of all of the sheet has its shape. Anything else is a piece.
      final long = math.max(photo.width, photo.height);
      final ratio = long / math.min(photo.width, photo.height);
      bool fits(TracedPaper p) =>
          (ratio / (p.height / p.width) - 1).abs() < .03;
      if (_paper == TracedPaper.other || !fits(_paper)) {
        _paper = TracedPaper.values.firstWhere(
          (p) => p == TracedPaper.other || fits(p),
        );
      }
    }
    await _straighten();
  });

  /// Whether the sheet fills the photo.
  bool get _whole {
    final p = _photo!;
    return _corners.first.x < 1 &&
        _corners.first.y < 1 &&
        _corners[2].x > p.width - 2 &&
        _corners[2].y > p.height - 2;
  }

  /// Moves a corner while it is dragged; [corners] says how places are given.
  void moveCorner(int i, Pt to) {
    final p = _photo!;
    _corners = [..._corners]
      ..[i] = (
        x: to.x.clamp(0.0, 1.0) * (p.width - 1),
        y: to.y.clamp(0.0, 1.0) * (p.height - 1),
      );
    notifyListeners();
  }

  /// Goes by the corners as they are now, or by the paper's edges where these
  /// are near.
  Future<void> useCorners() => _work(() async {
    final photo = _photo;
    if (photo == null) return;
    final job = ++_latest;
    final placed = _corners;
    final snapped = await compute(_snapJob, (photo: photo, corners: placed));
    if (_disposed || job != _latest) return;
    _corners = snapped;
    // The pixels no longer are what they were.
    _knownWidth = null;
    await _straighten();
  });

  Future<void> _straighten() async {
    final photo = _photo;
    if (photo == null) return;
    final job = ++_latest;
    final [a, b, c, d] = _corners;
    double long(Pt p, Pt q) =>
        math.sqrt(math.pow(p.x - q.x, 2) + math.pow(p.y - q.y, 2));
    _landscape = long(a, b) + long(d, c) > long(a, d) + long(b, c);
    final ratio = _paper == TracedPaper.other
        ? null
        : _landscape
        ? _paper.height / _paper.width
        : _paper.width / _paper.height;
    final whole = _whole;
    final flat = whole
        ? photo
        : await compute(_straightenJob, (
            photo: photo,
            corners: _corners,
            ratio: ratio,
          ));
    final shown = await photoImage(flat);
    if (_disposed || job != _latest) {
      shown.dispose();
      return;
    }
    image?.dispose();
    image = shown;
    _flat = flat;
    _pixels = flat.width;
    // The table shows a little at the sides of a sheet that isn't quite flat.
    _margin = whole ? 1 : math.max(flat.width, flat.height) ~/ 120;
    await _trace();
  }

  Photo? _flat;
  int _margin = 1;

  Future<void> _trace() async {
    final flat = _flat;
    if (flat == null) return;
    final job = ++_latest;
    final diagonal = math.sqrt(
      flat.width * flat.width + flat.height * flat.height,
    );
    final got = await compute(_strokesJob, (
      flat: flat,
      options: StrokeOptions(
        threshold: _threshold,
        wobble: _wobble * diagonal * 0.004,
        margin: _margin,
      ),
    ));
    if (_disposed || job != _latest) return;
    trace = got;
    selected = null;
  }

  Future<void> setPaper(TracedPaper v) {
    _paper = v;
    _knownWidth = null;
    return _work(_straighten);
  }

  Future<void> setThreshold(double v) {
    _threshold = v;
    return _work(_trace);
  }

  Future<void> setWobble(double v) {
    _wobble = v;
    return _work(_trace);
  }

  /// Picks the stroke within [reach] pixels of a place on the straightened
  /// sheet, or none.
  void selectAt(Pt p, double reach) {
    final t = trace;
    if (t == null) return;
    int? best;
    var nearest = reach;
    for (final (i, s) in t.strokes.indexed) {
      final d = _apart(t, s, p);
      if (d < nearest) (best, nearest) = (i, d);
    }
    selected = best;
    notifyListeners();
  }

  static double _apart(StrokeTrace t, Stroke s, Pt p) {
    final points = [for (final q in strokePoints(s)) t.back(q)];
    var least = double.infinity;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final dx = b.x - a.x, dy = b.y - a.y;
      final long = dx * dx + dy * dy;
      final u = long == 0
          ? 0.0
          : (((p.x - a.x) * dx + (p.y - a.y) * dy) / long).clamp(0.0, 1.0);
      final ex = p.x - a.x - u * dx, ey = p.y - a.y - u * dy;
      least = math.min(least, math.sqrt(ex * ex + ey * ey));
    }
    return least;
  }

  Stroke? get selectedStroke =>
      selected == null ? null : trace?.strokes[selected!];

  /// The selected line's length, circle's diameter or arc's radius, pixels.
  double get _selectedPixels {
    final s = selectedStroke!;
    if (s.circle case final c?) return c.radius * 2;
    final chord = math.sqrt(
      math.pow(s.to.x - s.from.x, 2) + math.pow(s.to.y - s.from.y, 2),
    );
    if (s.bulge == 0) return chord;
    return chord * (1 + s.bulge * s.bulge) / (4 * s.bulge.abs());
  }

  /// The same in millimetres, or 0 while the scale isn't known.
  double get selectedSize => _selectedPixels * (scale ?? 0);

  /// Says how long the selected stroke really is, which sets the scale.
  void setSelectedSize(double mm) {
    if (selectedStroke == null || !(mm > 0)) return;
    _knownWidth = mm / _selectedPixels * _pixels;
    notifyListeners();
  }

  /// The place all of the lines take, [by] units to a millimetre.
  CadBounds bounds(double by) {
    final b = CadBounds();
    final k = (scale ?? 0) * by;
    for (final s in trace?.strokes ?? const <Stroke>[]) {
      for (final p in strokePoints(s)) {
        b.add(p.x * k, p.y * k);
      }
    }
    return b;
  }

  /// The lines as parts of a drawing, [by] units to a millimetre.
  /// [dashed] is what lines with gaps are given.
  List<CadEntity> entities(
    double by,
    CadEntityProps props,
    CadEntityProps dashed,
  ) {
    final t = trace, mm = scale;
    if (t == null || mm == null) return const [];
    final k = mm * by;
    CadVec3 at(Pt p) => CadVec3(p.x * k, p.y * k);
    return [
      for (final s in t.strokes)
        if (s.circle case (:final center, :final radius)?)
          CadCircle(props, center: at(center), radius: radius * k)
        else if (s.bulge == 0)
          CadLine(s.dashed ? dashed : props, start: at(s.from), end: at(s.to))
        else
          () {
            final arc = strokeArc(s);
            final end = arc.start + arc.sweep;
            return CadArc(
              props,
              center: at(arc.center),
              radius: arc.radius * k,
              startAngle: arc.sweep > 0 ? arc.start : end,
              endAngle: arc.sweep > 0 ? end : arc.start,
            );
          }(),
      if (_keepMarks)
        for (final m in t.marks)
          CadPolyline(
            props,
            vertices: [for (final p in m) CadPolylineVertex(p.x * k, p.y * k)],
          ),
    ];
  }
}

/// The circle an arc is part of, where it starts and how far it goes,
/// radians, counter-clockwise when positive.
({Pt center, double radius, double start, double sweep}) strokeArc(Stroke s) {
  final b = s.bulge;
  final dx = s.to.x - s.from.x, dy = s.to.y - s.from.y;
  final off = (1 - b * b) / (4 * b);
  final center = (
    x: (s.from.x + s.to.x) / 2 - dy * off,
    y: (s.from.y + s.to.y) / 2 + dx * off,
  );
  final x = s.from.x - center.x, y = s.from.y - center.y;
  return (
    center: center,
    radius: math.sqrt(x * x + y * y),
    start: math.atan2(y, x),
    sweep: 4 * math.atan(b),
  );
}

/// Points along [s], near enough to draw it by.
List<Pt> strokePoints(Stroke s) {
  final ({Pt center, double radius, double start, double sweep}) arc;
  if (s.circle case (:final center, :final radius)?) {
    arc = (center: center, radius: radius, start: 0, sweep: 2 * math.pi);
  } else if (s.bulge == 0) {
    return [s.from, s.to];
  } else {
    arc = strokeArc(s);
  }
  final n = math.max(2, (arc.sweep.abs() * 12).ceil());
  return [
    for (var i = 0; i <= n; i++)
      (
        x: arc.center.x + arc.radius * math.cos(arc.start + arc.sweep * i / n),
        y: arc.center.y + arc.radius * math.sin(arc.start + arc.sweep * i / n),
      ),
  ];
}

List<Pt> _snapJob(({Photo photo, List<Pt> corners}) job) => snapToPaper(
  job.photo,
  job.corners,
  math.max(job.photo.width, job.photo.height) * 0.008,
);

Photo _straightenJob(({Photo photo, List<Pt> corners, double? ratio}) job) =>
    straighten(job.photo, job.corners, ratio: job.ratio);

StrokeTrace _strokesJob(({Photo flat, StrokeOptions options}) job) =>
    traceStrokes(job.flat, job.options);
