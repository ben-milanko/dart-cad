import 'dart:collection';
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'devtools_memory.dart';
import 'document_tab.dart';

/// A line of the log.
class DevLogLine {
  DevLogLine(this.time, this.text, {this.isError = false});

  final DateTime time;
  final String text;
  final bool isError;

  @override
  String toString() {
    final at = time.toIso8601String().substring(11, 23);
    return '$at ${isError ? 'ERROR ' : ''}$text';
  }
}

/// How long one frame took.
class DevFrame {
  const DevFrame({
    required this.start,
    required this.end,
    required this.build,
    required this.raster,
  });

  /// Microseconds of a clock that all frames share.
  final int start, end;

  /// Milliseconds for the widgets, and for drawing what they came to.
  final double build, raster;

  /// The two run side by side, so a frame is late when either is.
  double get longest => build > raster ? build : raster;
}

/// Frames that came one after another: a pan, a zoom or an animation.
class DevFrameStats {
  const DevFrameStats(this.frames, this.budget);

  final List<DevFrame> frames;

  /// Milliseconds there are for a frame on this screen.
  final double budget;

  /// Null for too few frames to tell.
  double? get perSecond {
    if (frames.length < 3) return null;
    final took = frames.last.start - frames.first.start;
    return took <= 0 ? null : (frames.length - 1) * 1e6 / took;
  }

  double _average(double Function(DevFrame f) of) => frames.isEmpty
      ? 0
      : frames.fold(0.0, (sum, f) => sum + of(f)) / frames.length;
  double _worst(double Function(DevFrame f) of) =>
      frames.fold(0.0, (most, f) => of(f) > most ? of(f) : most);

  double get build => _average((f) => f.build);
  double get raster => _average((f) => f.raster);
  double get worstBuild => _worst((f) => f.build);
  double get worstRaster => _worst((f) => f.raster);

  int get late => frames.where((f) => f.longest > budget).length;
}

/// Something the developer tools tell, with what it means.
typedef DevFact = ({String label, String value, String help});

/// What the developer tools (F12) show: frame times, memory, what takes the
/// viewer time, and a log. As in DartPDF.
///
/// It gathers these from the start, so that opening the panel after
/// something went wrong still shows it, but tells nobody of them: the panel
/// looks for itself while it is open. Otherwise showing a frame would make
/// the next one.
///
/// The log can hold file names and what is typed. It is only in memory, and
/// leaves the computer only when the person copies or saves it, or lets an
/// agent in.
///
/// All of its text is English in every language, as in DartPDF.
class DevTools {
  @visibleForTesting
  DevTools();

  static final instance = DevTools();

  static const _mostLines = 1000, _mostFrames = 240;

  final _log = ListQueue<DevLogLine>();
  final _frames = ListQueue<DevFrame>();

  /// Frames made only to show the tools themselves.
  final _own = <int>{};

  /// Changes with the log and with the frames.
  int logVersion = 0, frameVersion = 0;

  /// The frame rate in a corner of the window.
  final showMeter = ValueNotifier(false);

  /// Flutter's own graphs of frame times.
  final showGraphs = ValueNotifier(false);

  List<DevLogLine> get log => List.unmodifiable(_log);
  List<DevFrame> get frames => List.unmodifiable(_frames);

  bool _reporting = false;
  VoidCallback? _uninstall;

  /// Starts gathering. Everything still goes where it went before too.
  void install() {
    if (_uninstall != null) return;
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      // An error is there already, and is printed in many lines.
      if (!_reporting && message != null) add(message);
      print(message, wrapWidth: wrapWidth);
    };
    final report = FlutterError.onError;
    FlutterError.onError = (details) {
      addError(
        details.exceptionAsString(),
        details.stack,
        details.context?.toDescription(),
      );
      _reporting = true;
      try {
        report?.call(details);
      } finally {
        _reporting = false;
      }
    };
    final uncaught = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (error, stack) {
      addError(error, stack);
      return uncaught?.call(error, stack) ?? false;
    };
    CadDiagnostics.log = add;
    SchedulerBinding.instance.addTimingsCallback(addTimings);
    _uninstall = () {
      debugPrint = print;
      FlutterError.onError = report;
      PlatformDispatcher.instance.onError = uncaught;
      CadDiagnostics.log = null;
      SchedulerBinding.instance.removeTimingsCallback(addTimings);
    };
  }

  /// Puts back what [install] changed, as a test has to at its end.
  @visibleForTesting
  void uninstall() {
    _uninstall?.call();
    _uninstall = null;
  }

  void add(String text, {bool isError = false}) {
    _log.add(DevLogLine(DateTime.now(), text, isError: isError));
    if (_log.length > _mostLines) _log.removeFirst();
    logVersion++;
  }

  /// [doing] is what was going on, such as `during a build`.
  void addError(Object error, [StackTrace? stack, String? doing]) {
    final lines = '${stack ?? ''}'.trim().split('\n');
    add(
      [
        '$error${doing == null ? '' : ' ($doing)'}',
        if (lines.first.isNotEmpty) ...lines.take(12).map((l) => '    $l'),
      ].join('\n'),
      isError: true,
    );
  }

  void clearLog() {
    _log.clear();
    logVersion++;
  }

  /// The lines that have all the words of [words].
  List<DevLogLine> find(String words, {bool errorsOnly = false}) {
    final wanted = words.toLowerCase().split(RegExp(r'\s+'));
    return [
      for (final l in _log)
        if (!errorsOnly || l.isError)
          if (wanted.every(l.text.toLowerCase().contains)) l,
    ];
  }

  // ---- Frames

  /// Leaves the coming frame out, when there would be none but for the
  /// tools. To be called before asking for it.
  void leaveOutNextFrame() {
    final binding = SchedulerBinding.instance;
    if (binding.hasScheduledFrame) return;
    binding.addPostFrameCallback((_) {
      if (_own.length > 100) _own.clear();
      _own.add(PlatformDispatcher.instance.frameData.frameNumber);
    });
  }

  @visibleForTesting
  void addTimings(List<ui.FrameTiming> timings) {
    for (final t in timings) {
      if (_own.remove(t.frameNumber)) continue;
      _frames.add(
        DevFrame(
          start: t.timestampInMicroseconds(ui.FramePhase.vsyncStart),
          end: t.timestampInMicroseconds(ui.FramePhase.rasterFinish),
          build: t.buildDuration.inMicroseconds / 1000,
          raster: t.rasterDuration.inMicroseconds / 1000,
        ),
      );
      if (_frames.length > _mostFrames) _frames.removeFirst();
      frameVersion++;
    }
  }

  static double _budget() {
    final rate = PlatformDispatcher.instance.displays.firstOrNull?.refreshRate;
    return 1000 / (rate == null || rate < 1 ? 60 : rate);
  }

  /// The last frames that came one after another. Flutter makes none while
  /// nothing moves, so counting over a pause would say nothing.
  DevFrameStats lastMovement() {
    const pause = 100000;
    final all = _frames.toList();
    var end = all.length;
    while (end > 0) {
      var start = end - 1;
      while (start > 0 && all[start].start - all[start - 1].end < pause) {
        start--;
      }
      // Lighting up a button is no movement.
      if (end - start >= 3) {
        return DevFrameStats(all.sublist(start, end), _budget());
      }
      end = start;
    }
    return DevFrameStats(const [], _budget());
  }

  // ---- What there is to tell

  static String _ms(double ms) => '${ms.toStringAsFixed(1)} ms';
  static String _took(Duration d) => _ms(d.inMicroseconds / 1000);
  static String _mb(int bytes) => '${(bytes / (1 << 20)).round()} MB';

  /// By the heading they go under. [context] is of the window and [tab] what
  /// it shows.
  Map<String, List<DevFact>> facts(BuildContext context, DocumentTab? tab) => {
    'Frames': _frameFacts(),
    'Memory': _memoryFacts(),
    'Time taken by the viewer': _timeFacts(),
    if (tab != null) 'Open drawing': _drawingFacts(tab),
    'App': _appFacts(context),
  };

  List<DevFact> _frameFacts() {
    final s = lastMovement();
    final none = s.frames.isEmpty;
    return [
      (
        label: 'Frame rate',
        value: switch (s.perSecond) {
          final n? => '${n.round()} a second',
          null => 'nothing has moved yet',
        },
        help:
            'Over the last movement, such as a pan. Nothing is drawn while '
            'nothing moves.',
      ),
      (
        label: 'Building',
        value: none ? '-' : '${_ms(s.build)}, worst ${_ms(s.worstBuild)}',
        help: 'Time for a frame in Dart: widgets, layout and recording.',
      ),
      (
        label: 'Drawing',
        value: none ? '-' : '${_ms(s.raster)}, worst ${_ms(s.worstRaster)}',
        help: 'Time for a frame in the engine, to turn it into pixels.',
      ),
      (
        label: 'Late frames',
        value: none ? '-' : '${s.late} of ${s.frames.length}',
        help:
            'Those where building or drawing took longer than the '
            '${_ms(s.budget)} this screen leaves for a frame.',
      ),
    ];
  }

  List<DevFact> _memoryFacts() {
    final images = PaintingBinding.instance.imageCache;
    return [
      (
        label: 'In use',
        value: switch (memoryInUse) {
          final n? => _mb(n),
          null => 'unknown in a browser',
        },
        help: 'By the whole app, with all windows and tabs.',
      ),
      if (memoryAtMost case final n?)
        (label: 'At most', value: _mb(n), help: 'Since the app started.'),
      (
        label: 'Image cache',
        value: '${_mb(images.currentSizeBytes)}, ${images.currentSize} images',
        help: 'Pictures Flutter keeps to show again.',
      ),
    ];
  }

  List<DevFact> _timeFacts() => [
    for (final MapEntry(key: name, value: t) in CadDiagnostics.timings.entries)
      (
        label: name,
        value: t.count == 1
            ? _took(t.last)
            : '${_took(t.last)}, worst ${_took(t.worst)}, ${t.count} times',
        help:
            'The last time, and the worst since the app started. On average '
            '${_took(t.average)}.',
      ),
    (
      label: '3D drawn by',
      value: switch (CadDiagnostics.sceneOnGpu) {
        true => 'graphics card',
        false => switch (CadDiagnostics.noGpu) {
          final why? => 'processor ($why)',
          null => 'processor',
        },
        null => switch (CadDiagnostics.noGpu) {
          final why? => 'not drawn yet, no graphics card ($why)',
          null => 'not drawn yet',
        },
      },
      help:
          'The graphics card is much faster. Drawings with scans are drawn by '
          'the processor.',
    ),
  ];

  static List<DevFact> _drawingFacts(DocumentTab tab) {
    DevFact fact(String label, String value, [String help = '']) =>
        (label: label, value: value, help: help);
    final c = tab.controller;
    if (c == null) {
      return [
        fact('File', tab.title),
        fact('Kind', tab.pdf == null ? 'not read yet' : 'PDF'),
      ];
    }
    final d = c.drawing;
    final problems = d.diagnostics
        .where((x) => x.level != CadDiagnosticLevel.info)
        .length;
    return [
      fact('File', tab.title),
      fact('Format', '${d.format.name.toUpperCase()} ${d.version}'.trim()),
      fact('Units', d.units.name),
      fact('Shown', '${c.space}${tab.scene == null ? '' : ', in 3D'}'),
      fact('Objects', '${c.entities.length}'),
      fact(
        'Lines and shapes',
        '${c.displayList.primitives.length}',
        'What the objects come to when they are drawn, blocks included.',
      ),
      fact('Blocks, layers', '${d.blocks.length}, ${d.layers.length}'),
      fact('Selected', '${c.selection.length}'),
      fact('Pixels per unit', c.scale.toStringAsPrecision(4)),
      fact('Running command', c.commandName ?? 'none'),
      fact(
        'Read with problems',
        problems == 0 ? 'none' : '$problems',
        'Drawing info in the File menu lists them.',
      ),
    ];
  }

  static List<DevFact> _appFacts(BuildContext context) {
    DevFact fact(String label, String value, [String help = '']) =>
        (label: label, value: value, help: help);
    final view = View.of(context);
    final size = view.physicalSize / view.devicePixelRatio;
    return [
      fact(
        'Build',
        kReleaseMode
            ? 'release'
            : kProfileMode
            ? 'profile'
            : 'debug',
        'Debug builds are several times slower than release builds.',
      ),
      fact('Flutter', FlutterVersion.version ?? 'unknown'),
      fact(
        'Flutter draws with',
        ui.ImageFilter.isShaderFilterSupported ? 'Impeller' : 'Skia',
      ),
      fact(
        'System',
        [
          if (kIsWeb) 'browser on',
          defaultTargetPlatform.name,
          ?systemVersion,
        ].join(' '),
      ),
      fact(
        'Screen',
        '${view.display.refreshRate.round()} Hz, '
            'scale ${view.devicePixelRatio}',
      ),
      fact('Window', '${size.width.round()} x ${size.height.round()}'),
      fact('Language', '${Localizations.localeOf(context)}'),
    ];
  }

  /// All of it as text, for a report of a fault.
  String report(BuildContext context, DocumentTab? tab) {
    final out = StringBuffer('DartCAD, ${DateTime.now().toIso8601String()}\n');
    facts(context, tab).forEach((heading, facts) {
      out.writeln('\n$heading');
      for (final f in facts) {
        out.writeln('  ${f.label}: ${f.value}');
      }
    });
    out.writeln('\nLast frames, building + drawing in ms');
    out.writeln(
      '  ${[for (final f in _frames) '${f.build.toStringAsFixed(1)}+${f.raster.toStringAsFixed(1)}'].join(' ')}',
    );
    out.writeln('\nLog');
    _log.forEach(out.writeln);
    return '$out';
  }
}
