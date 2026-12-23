import 'package:cad_trace/cad_trace.dart' show Pt, Stroke;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'filter_dropdown.dart';
import 'paper_trace.dart';
import 'part_widgets.dart';
import 'photo_page.dart';
import 'photo_trace.dart';

/// Traces a drawing on paper from a photo or scan. Closes with true when the
/// lines in [model] are to be added.
class PaperPage extends StatefulWidget {
  const PaperPage(this.model, {super.key, this.pick});
  final PaperTraceModel model;

  /// Asks for a picture file; null is what the platform offers.
  @visibleForTesting
  final Future<Uint8List?> Function()? pick;

  @override
  State<PaperPage> createState() => _PaperPageState();
}

class _PaperPageState extends State<PaperPage> {
  PaperTraceModel get _m => widget.model;
  String? _message;

  /// The photo is shown as it was taken, to put its corners right.
  bool _corners = false;

  Future<void> _open() async {
    final l = appL10n(context);
    setState(() {
      _message = null;
      _corners = false;
    });
    try {
      final file = await (widget.pick?.call() ?? pickPhoto(l.photoFile));
      if (file != null && mounted) await _m.open(file);
    } catch (e) {
      if (mounted) setState(() => _message = l.couldNotOpenPicker('$e'));
    }
  }

  void _toggleCorners() {
    if (_corners) _m.useCorners();
    setState(() => _corners = !_corners);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _m,
    builder: (context, _) {
      final l = appL10n(context);
      final m = _m;
      final trace = m.trace;
      return PhotoScaffold(
        title: l.paperTitle,
        busy: m.busy,
        problem:
            _message ??
            (m.problem == PhotoProblem.unreadable
                ? l.photoUnreadable
                : trace != null && trace.strokes.isEmpty && !m.busy
                ? l.paperNoLines
                : null),
        view: _corners && m.original != null
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Center(child: _Corners(m)),
              )
            : m.image == null
            ? PhotoSteps([l.paperStepTake, l.paperStepSize])
            : InteractiveViewer(maxScale: 40, child: Center(child: _Sheet(m))),
        panel: ListView(children: _panel(context)),
      );
    },
  );

  List<Widget> _panel(BuildContext context) {
    final l = appL10n(context);
    final m = _m;
    final insets = panelInsets(context);
    final small = Theme.of(context).textTheme.bodySmall;
    final number = NumberFormat('0.##', l.localeName);
    final picked = m.selectedStroke;
    final size = m.scale == null || m.trace == null ? null : m.bounds(1);
    final ready =
        !m.busy && !_corners && size != null && m.trace!.strokes.isNotEmpty;
    return [
      PanelHeader(l.photoFile),
      Padding(
        padding: insets,
        child: FilledButton.tonalIcon(
          onPressed: m.busy ? null : _open,
          icon: const Icon(Icons.photo_outlined),
          label: Text(l.openFile),
        ),
      ),
      PanelRow(
        l.pdfPaper,
        FilterDropdown<TracedPaper>(
          value: m.paper,
          choices: [
            for (final p in TracedPaper.values)
              DropdownChoice(
                p,
                p == TracedPaper.other ? l.paperOther : p.label,
              ),
          ],
          onChanged: m.setPaper,
        ),
      ),
      if (m.original != null)
        Padding(
          padding: insets,
          child: OutlinedButton.icon(
            onPressed: m.busy ? null : _toggleCorners,
            icon: Icon(_corners ? Icons.check : Icons.crop_free),
            label: Text(_corners ? l.paperUseCorners : l.paperCorners),
          ),
        ),
      if (_corners)
        Padding(
          padding: insets,
          child: Text(l.paperCornersHelp, style: small),
        ),
      if (m.trace != null && !_corners) ...[
        PanelRow(
          l.photoEdge,
          PhotoSlider(m.threshold, m.setThreshold, min: 0.05, max: 0.95),
        ),
        PanelRow(l.paperSmooth, PhotoSlider(m.wobble, m.setWobble)),
        PanelToggle(l.paperLetters, m.keepMarks, (v) => m.keepMarks = v),
        PanelHeader(l.sheetFlatSize),
        if (picked != null)
          PanelNumber(
            switch (picked) {
              Stroke(circle: != null) => l.paperDiameter,
              Stroke(bulge: 0) => l.paperLength,
              _ => l.paperRadius,
            },
            key: ValueKey(m.selected),
            m.selectedSize,
            m.setSelectedSize,
          ),
        Padding(
          padding: insets,
          child: Text(l.paperSizeHelp, style: small),
        ),
        if (size != null)
          Padding(
            padding: insets,
            child: Text(
              '${number.format(size.width)} × '
              '${number.format(size.height)} mm',
              textDirection: TextDirection.ltr,
            ),
          ),
        Padding(
          padding: insets,
          child: FilledButton(
            onPressed: ready ? () => Navigator.pop(context, true) : null,
            child: Text(l.photoPlace),
          ),
        ),
      ],
    ];
  }
}

/// The photo with a handle on each corner of the paper.
class _Corners extends StatelessWidget {
  const _Corners(this.model);
  final PaperTraceModel model;

  @override
  Widget build(BuildContext context) {
    final image = model.original!;
    final color = Theme.of(context).colorScheme.primary;
    final reach = CadDensity.of(context).button;
    return AspectRatio(
      aspectRatio: image.width / image.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final corners = model.corners;
          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              RawImage(image: image, fit: BoxFit.fill),
              CustomPaint(painter: _CornersPainter(corners, color)),
              for (final (i, p) in corners.indexed)
                Positioned(
                  left: p.x * size.width - reach / 2,
                  top: p.y * size.height - reach / 2,
                  width: reach,
                  height: reach,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.move,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanUpdate: (d) {
                        final at = model.corners[i];
                        model.moveCorner(i, (
                          x: at.x + d.delta.dx / size.width,
                          y: at.y + d.delta.dy / size.height,
                        ));
                      },
                      child: Center(
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color.withValues(alpha: 0.3),
                            border: Border.all(color: color, width: 2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CornersPainter extends CustomPainter {
  _CornersPainter(this.corners, this.color);
  final List<Pt> corners;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()..addPolygon([
      for (final p in corners) Offset(p.x * size.width, p.y * size.height),
    ], true),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color,
  );

  @override
  bool shouldRepaint(_CornersPainter old) =>
      old.color != color || !listEquals(old.corners, corners);
}

/// The straightened sheet with the lines found over it.
class _Sheet extends StatelessWidget {
  const _Sheet(this.model);
  final PaperTraceModel model;

  @override
  Widget build(BuildContext context) {
    final image = model.image!;
    return AspectRatio(
      aspectRatio: image.width / image.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final by = model.pixels / box.maxWidth;
          return GestureDetector(
            onTapUp: (d) => model.selectAt((
              x: d.localPosition.dx * by,
              y: d.localPosition.dy * by,
            ), 8 * by),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFFFFFFFF)),
                // Pale, for the lines found to stand out from those drawn.
                Opacity(
                  opacity: 0.45,
                  child: RawImage(image: image, fit: BoxFit.fill),
                ),
                CustomPaint(painter: _StrokesPainter(model)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StrokesPainter extends CustomPainter {
  _StrokesPainter(this.model)
    : trace = model.trace,
      selected = model.selected,
      marks = model.keepMarks;

  final PaperTraceModel model;
  final Object? trace;
  final int? selected;
  final bool marks;

  static const _found = Color(0xFFE65100);
  static const _dashed = Color(0xFF6A1B9A);
  static const _picked = Color(0xFF0D47A1);

  @override
  void paint(Canvas canvas, Size size) {
    final t = model.trace;
    if (t == null) return;
    final by = size.width / model.pixels;
    void draw(List<Pt> points, Color color, double wide) {
      final path = Path();
      for (final (i, q) in points.indexed) {
        final p = t.back(q);
        final x = (p.x + 0.5) * by, y = (p.y + 0.5) * by;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = wide
          ..color = color,
      );
    }

    if (marks) {
      for (final m in t.marks) {
        draw(m, _found, 0);
      }
    }
    for (final (i, s) in t.strokes.indexed) {
      if (i == selected) draw(strokePoints(s), _picked, 3);
      draw(strokePoints(s), s.dashed ? _dashed : _found, 0);
    }
  }

  @override
  bool shouldRepaint(_StrokesPainter old) =>
      old.trace != trace || old.selected != selected || old.marks != marks;
}
