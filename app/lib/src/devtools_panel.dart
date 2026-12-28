import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart'
    show RendererBinding, debugRepaintRainbowEnabled;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'cut_text.dart';
import 'devtools.dart';
import 'document_tab.dart';
import 'export_file.dart';
import 'notices.dart';
import 'part_widgets.dart';
import 'property_grid.dart';

/// The developer tools: frame times, memory and other facts, and the log.
/// See [DevTools].
class DevToolsPanel extends StatefulWidget {
  const DevToolsPanel({super.key, required this.tab});

  /// What the window shows, if anything.
  final DocumentTab? tab;

  @override
  State<DevToolsPanel> createState() => _DevToolsPanelState();
}

class _DevToolsPanelState extends State<DevToolsPanel> {
  static bool _showLog = false;

  final _tools = DevTools.instance;
  final _filter = TextEditingController();
  late final Timer _timer;
  bool _errorsOnly = false;

  Map<String, List<DevFact>> _facts = const {};
  int _frames = -1, _log = -1;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) => _look());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _facts = _tools.facts(context, widget.tab);
  }

  @override
  void didUpdateWidget(DevToolsPanel old) {
    super.didUpdateWidget(old);
    _facts = _tools.facts(context, widget.tab);
  }

  @override
  void dispose() {
    _timer.cancel();
    _filter.dispose();
    super.dispose();
  }

  /// Shows what is new, if anything is.
  void _look() {
    if (_showLog) {
      if (_log == _tools.logVersion) return;
    } else {
      final now = _tools.facts(context, widget.tab);
      final same =
          _frames == _tools.frameVersion &&
          now.length == _facts.length &&
          now.entries.every((e) => listEquals(e.value, _facts[e.key]));
      if (same) return;
      _facts = now;
    }
    _tools.leaveOutNextFrame();
    setState(() {});
  }

  Future<void> _save() async {
    final text = _tools.report(context, widget.tab);
    try {
      final name = await exportFile(
        context,
        utf8.encode(text),
        name: 'dartcad-report.txt',
        label: 'Text',
        mimeType: 'text/plain',
      );
      if (name != null && mounted) {
        notify(context, 'Saved $name', kind: NoticeKind.done);
      }
    } catch (e) {
      if (mounted) {
        notify(
          context,
          'Could not save the report: $e',
          kind: NoticeKind.problem,
        );
      }
    }
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: _tools.report(context, widget.tab)));
    notify(context, 'Report copied', kind: NoticeKind.done);
  }

  @override
  Widget build(BuildContext context) {
    _frames = _tools.frameVersion;
    _log = _tools.logVersion;
    final sizes = CadDensity.of(context);
    // Its text is English in every language.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.all(sizes.dense ? 4 : 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: false, label: Text('Speed')),
                            ButtonSegment(value: true, label: Text('Log')),
                          ],
                          selected: {_showLog},
                          onSelectionChanged: (s) => setState(() {
                            _showLog = s.first;
                            _facts = _tools.facts(context, widget.tab);
                          }),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy report',
                      icon: Icon(Icons.copy, size: sizes.icon),
                      onPressed: _copy,
                    ),
                    IconButton(
                      tooltip: 'Save report',
                      icon: Icon(Icons.save_alt, size: sizes.icon),
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
              Expanded(child: _showLog ? _logView(sizes) : _factsView()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _factsView() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: heading, value: facts) in _facts.entries)
          PropertySection(heading, [
            if (heading == 'Frames')
              _FrameChart(_tools.frames, _tools.lastMovement().budget),
            for (final f in facts)
              PropertyRow(
                f.label,
                f.help.isEmpty
                    ? CutText(f.value, maxLines: 3)
                    : Tooltip(
                        message: f.help,
                        child: Text(
                          f.value,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                fixed: true,
              ),
            if (heading == 'Frames') ..._switches(),
          ]),
      ],
    ),
  );

  List<Widget> _switches() => [
    PanelToggle(
      'Show over the window',
      _tools.showMeter.value,
      (on) => setState(() => _tools.showMeter.value = on),
    ),
    if (!kReleaseMode)
      PanelToggle(
        'Flutter’s graphs',
        _tools.showGraphs.value,
        (on) => setState(() => _tools.showGraphs.value = on),
      ),
    if (kDebugMode)
      PanelToggle('Colour what is redrawn', debugRepaintRainbowEnabled, (on) {
        setState(() => debugRepaintRainbowEnabled = on);
        // Only what is drawn again gets the colours, or loses them.
        for (final v in RendererBinding.instance.renderViews) {
          void repaint(RenderObject o) {
            o
              ..markNeedsPaint()
              ..visitChildren(repaint);
          }

          repaint(v);
        }
      }),
  ];

  Widget _logView(CadDensity sizes) {
    final theme = Theme.of(context);
    final found = _tools.find(_filter.text, errorsOnly: _errorsOnly);
    final style = theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sizes.dense ? 4 : 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _filter,
                  decoration: const InputDecoration(
                    hintText: 'Find in the log',
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              IconButton(
                tooltip: 'Errors only',
                isSelected: _errorsOnly,
                icon: Icon(Icons.error_outline, size: sizes.icon),
                selectedIcon: Icon(
                  Icons.error,
                  size: sizes.icon,
                  color: theme.colorScheme.error,
                ),
                onPressed: () => setState(() => _errorsOnly = !_errorsOnly),
              ),
              IconButton(
                tooltip: 'Clear the log',
                icon: Icon(Icons.delete_outline, size: sizes.icon),
                onPressed: () => setState(_tools.clearLog),
              ),
            ],
          ),
        ),
        Expanded(
          child: found.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(sizes.padding),
                  child: Text(
                    _tools.log.isEmpty ? 'Nothing yet.' : 'Nothing found.',
                    style: theme.textTheme.bodySmall,
                  ),
                )
              : SelectionArea(
                  // From the bottom up, so that the newest stay in view.
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: ListView.builder(
                      reverse: true,
                      shrinkWrap: true,
                      padding: EdgeInsets.all(sizes.dense ? 4 : 12),
                      itemCount: found.length,
                      itemBuilder: (context, i) {
                        final line = found[found.length - 1 - i];
                        return Text(
                          '$line',
                          style: line.isError
                              ? style?.copyWith(color: theme.colorScheme.error)
                              : style,
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// A bar for each of the last frames, with a line at the time there is for
/// one.
class _FrameChart extends StatelessWidget {
  const _FrameChart(this.frames, this.budget);

  final List<DevFrame> frames;
  final double budget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    Widget key(Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ColoredBox(color: color, child: const SizedBox.square(dimension: 8)),
        const SizedBox(width: 4),
        Text(text, style: theme.textTheme.bodySmall),
      ],
    );
    return Padding(
      padding: EdgeInsets.all(sizes.dense ? 6 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: 'Times of the last ${frames.length} frames',
            child: SizedBox(
              height: 64,
              child: CustomPaint(
                painter: _FramePainter(
                  frames,
                  budget,
                  build: scheme.primary,
                  raster: _rasterColor,
                  late: scheme.error,
                  ground: scheme.surfaceContainerLowest,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            children: [
              key(scheme.primary, 'Building'),
              key(_rasterColor, 'Drawing'),
              key(scheme.error, 'Limit, ${budget.toStringAsFixed(1)} ms'),
            ],
          ),
        ],
      ),
    );
  }
}

const _rasterColor = Color(0xFFE39A2D);

class _FramePainter extends CustomPainter {
  _FramePainter(
    this.frames,
    this.budget, {
    required this.build,
    required this.raster,
    required this.late,
    required this.ground,
  });

  final List<DevFrame> frames;
  final double budget;
  final Color build, raster, late, ground;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    const each = 4.0;
    final n = math.min(frames.length, size.width ~/ each);
    // The limit is a third of the way up, and higher bars are cut off.
    final perMs = size.height / 3 / budget;
    for (var i = 0; i < n; i++) {
      final f = frames[frames.length - n + i];
      final x = size.width - (n - i) * each;
      void bar(double x, double ms, Color color) {
        final h = math.min(size.height, math.max(1, ms * perMs));
        canvas.drawRect(
          Rect.fromLTWH(x, size.height - h, 1.5, h.toDouble()),
          Paint()..color = color,
        );
      }

      bar(x, f.build, build);
      bar(x + 1.5, f.raster, raster);
    }
    final y = size.height * 2 / 3;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()..color = late);
  }

  @override
  bool shouldRepaint(_FramePainter old) => true;
}

/// [child] with the frame rate in a corner over it while that is asked for,
/// and with Flutter's own graphs.
class DevToolsOverlay extends StatelessWidget {
  const DevToolsOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    fit: StackFit.expand,
    children: [
      child,
      for (final (shown, what) in [
        (DevTools.instance.showGraphs, _graphs),
        (DevTools.instance.showMeter, _meter),
      ])
        ValueListenableBuilder(
          valueListenable: shown,
          builder: (context, on, _) => on ? what() : const SizedBox.shrink(),
        ),
    ],
  );

  static Widget _graphs() => Positioned(
    left: 0,
    right: 0,
    top: 0,
    child: IgnorePointer(child: PerformanceOverlay.allEnabled()),
  );

  static Widget _meter() => const Align(
    alignment: Alignment.bottomCenter,
    child: IgnorePointer(
      child: Padding(
        padding: EdgeInsets.only(bottom: 120),
        child: RepaintBoundary(child: FrameMeter()),
      ),
    ),
  );
}

/// The frame rate in a few words.
class FrameMeter extends StatefulWidget {
  const FrameMeter({super.key});

  @override
  State<FrameMeter> createState() => _FrameMeterState();
}

class _FrameMeterState extends State<FrameMeter> {
  late final Timer _timer;
  int _shown = -1;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final tools = DevTools.instance;
      if (_shown == tools.frameVersion) return;
      tools.leaveOutNextFrame();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tools = DevTools.instance, s = tools.lastMovement();
    _shown = tools.frameVersion;
    final late = s.late * 10 > s.frames.length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xD9101215),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        switch (s.perSecond) {
          final n? =>
            '${n.round()} fps   building ${s.build.toStringAsFixed(1)} ms   '
                'drawing ${s.raster.toStringAsFixed(1)} ms',
          null => 'Move the drawing to see the frame rate',
        },
        textDirection: TextDirection.ltr,
        style: TextStyle(
          fontSize: 12,
          decoration: TextDecoration.none,
          color: late ? const Color(0xFFFFB74D) : const Color(0xFFE3E5E9),
        ),
      ),
    );
  }
}
