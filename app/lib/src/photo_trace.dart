import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:cad_solid/cad_solid.dart' show Loop;
import 'package:cad_trace/cad_trace.dart';
import 'package:flutter/foundation.dart';

/// Why a photo gave nothing to trace.
enum PhotoProblem { unreadable, noSheet, notFlat }

/// A photo of a part on a marker sheet, and the outlines found in it.
class PhotoTraceModel extends ChangeNotifier {
  MarkerSheet _paper = MarkerSheet.a4;

  /// The sheet to print; the one in a photo is found by itself.
  MarkerSheet get paper => flat?.sheet ?? _paper;
  set paper(MarkerSheet v) {
    _paper = v;
    notifyListeners();
  }

  double? _checkWidth, _checkHeight;

  /// What a ruler reads across and down the printed squares, millimetres.
  double get checkWidth => _checkWidth ?? paper.checkWidth;
  double get checkHeight => _checkHeight ?? paper.checkHeight;

  double _thickness = 2;

  /// The part's, millimetres.
  double get thickness => _thickness;

  double? _threshold;

  /// How dark counts as part, as a share of the paper's brightness.
  double get threshold => _threshold ?? trace?.threshold ?? 0.5;

  double _roundTo = 0.1;
  double get roundTo => _roundTo;

  ({Photo photo, double? focal35})? _photo;
  FlatPhoto? flat;
  PhotoTrace? trace;

  /// The straightened photo, to show.
  ui.Image? image;
  PhotoProblem? problem;

  /// Holes left out, by their number among the part's outlines.
  final leftOut = <int>{};

  var _jobs = 0;
  bool get busy => _jobs > 0;
  var _latest = 0;
  var _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    image?.dispose();
    super.dispose();
  }

  /// The part to use: the largest.
  TracedPart? get part => trace?.parts.firstOrNull;

  /// Its outside and the holes that are kept, millimetres from its lower
  /// left.
  List<Loop> get loops => [
    for (final (i, o)
        in (part?.shape.outlines ?? const <FittedOutline>[]).indexed)
      if (!leftOut.contains(i)) o.vertices,
  ];

  /// Takes a picture file.
  Future<void> open(Uint8List file) => _work(() async {
    problem = null;
    _photo = flat = trace = _threshold = _checkWidth = _checkHeight = null;
    leftOut.clear();
    notifyListeners();
    final Photo photo;
    try {
      photo = await decodePhoto(file);
    } catch (_) {
      problem = PhotoProblem.unreadable;
      return;
    }
    _photo = (photo: photo, focal35: focalLength35(file));
    await _flatten();
  });

  /// Runs [work] with [busy] on.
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

  Future<void> _flatten() async {
    final source = _photo;
    if (source == null) return;
    final job = ++_latest;
    problem = null;
    try {
      final got = await compute(_flattenJob, (
        photo: source.photo,
        focal35: source.focal35,
        width: _checkWidth,
        height: _checkHeight,
      ));
      if (_disposed || job != _latest) return;
      final shown = await photoImage(got.image);
      if (_disposed || job != _latest) {
        shown.dispose();
        return;
      }
      image?.dispose();
      image = shown;
      flat = got;
    } on TraceException catch (e) {
      if (job != _latest) return;
      flat = trace = null;
      problem = switch (e.problem) {
        TraceProblem.noSheet => PhotoProblem.noSheet,
        TraceProblem.notFlat => PhotoProblem.notFlat,
      };
      return;
    }
    await _trace();
  }

  Future<void> _trace() async {
    final f = flat;
    if (f == null) return;
    final job = ++_latest;
    final got = await compute(_traceJob, (
      flat: f,
      options: TraceOptions(
        thickness: _thickness,
        threshold: _threshold,
        fit: OutlineFitOptions(
          // A blurred or coarse photo says less.
          tolerance: math.max(0.2, 1.5 / f.perMm),
          blur: math.max(0.2, 2 / f.perMm),
          roundTo: _roundTo,
        ),
      ),
    ));
    if (_disposed || job != _latest) return;
    // Holes keep their numbers only while there are as many.
    if (got.parts.firstOrNull?.shape.outlines.length !=
        part?.shape.outlines.length) {
      leftOut.clear();
    }
    trace = got;
  }

  Future<void> setRuler({double? width, double? height}) {
    // A slip of the finger, not a print.
    bool fits(double v, double nominal) => (v / nominal - 1).abs() < 0.2;
    if (width != null && fits(width, paper.checkWidth)) _checkWidth = width;
    if (height != null && fits(height, paper.checkHeight)) {
      _checkHeight = height;
    }
    return _work(_flatten);
  }

  Future<void> setThickness(double v) {
    if (v >= 0 && v < 100) _thickness = v;
    return _work(_trace);
  }

  Future<void> setThreshold(double v) {
    _threshold = v;
    return _work(_trace);
  }

  Future<void> setRoundTo(double v) {
    _roundTo = v;
    return _work(_trace);
  }

  /// Leaves out the hole at a place on the sheet, or takes it back.
  void toggleAt(double x, double y) {
    final p = part;
    if (p == null) return;
    for (var i = 1; i < p.measured.length; i++) {
      if (_inside(x, y, p.measured[i])) {
        if (!leftOut.remove(i)) leftOut.add(i);
        notifyListeners();
        return;
      }
    }
  }

  static bool _inside(double x, double y, List<Pt> loop) {
    var inside = false;
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i], b = loop[(i + 1) % loop.length];
      if (a.y > y != b.y > y &&
          x < a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y)) {
        inside = !inside;
      }
    }
    return inside;
  }
}

FlatPhoto _flattenJob(
  ({Photo photo, double? focal35, double? width, double? height}) job,
) => flattenPhoto(
  job.photo,
  focal35: job.focal35,
  checkWidth: job.width,
  checkHeight: job.height,
);

PhotoTrace _traceJob(({FlatPhoto flat, TraceOptions options}) job) =>
    traceParts(job.flat, job.options);

/// The picture in a [file] that the platform can read.
Future<Photo> decodePhoto(Uint8List file) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(file);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    // More pixels than this say nothing new and take a phone's memory.
    getTargetSize: (w, h) {
      final by = math.max(w, h) / 6000;
      return by <= 1
          ? const ui.TargetImageSize()
          : ui.TargetImageSize(
              width: (w / by).round(),
              height: (h / by).round(),
            );
    },
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  final image = frame.image;
  try {
    final bytes = await image.toByteData();
    return Photo.fromRgba(
      image.width,
      image.height,
      Uint8List.sublistView(bytes!),
    );
  } finally {
    image.dispose();
  }
}

/// [photo] as a picture, no larger than a screen can show.
Future<ui.Image> photoImage(Photo photo) async {
  final p = photo.shrunk((math.max(photo.width, photo.height) / 2400).ceil());
  // Light back to what screens take, by way of a table.
  final gray = Uint8List(4096);
  for (var i = 0; i < gray.length; i++) {
    final v = i / (gray.length - 1);
    gray[i] =
        (255 *
                (v <= 0.0031308
                    ? v * 12.92
                    : 1.055 * math.pow(v, 1 / 2.4) - 0.055))
            .round();
  }
  final rgba = Uint8List(p.light.length * 4);
  for (var i = 0, at = 0; i < p.light.length; i++, at += 4) {
    rgba[at] = rgba[at + 1] = rgba[at + 2] = gray[p.light[i] >> 4];
    rgba[at + 3] = 255;
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: p.width,
    height: p.height,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  final frame = await codec.getNextFrame();
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return frame.image;
}

/// The sheet to print, as a PDF at full size.
Uint8List markerSheetPdf(MarkerSheet sheet) => exportCadPdf(
  sheet.toDrawing(),
  sheets: const [null],
  options: CadPdfOptions(
    paper: CadPaper(sheet.width, sheet.height),
    modelUnitsPerMm: 1,
    modelArea: CadBounds()
      ..add(0, 0)
      ..add(sheet.width, sheet.height),
    title: 'DartCAD ${sheet.label}',
  ),
).bytes;
