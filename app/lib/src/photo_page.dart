import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart' show Loop, flattenLoop;
import 'package:cad_trace/cad_trace.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_pdf_printing/dart_pdf_printing.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:pdf_document/pdf_document.dart';

import '../l10n/app_l10n.dart';
import 'filter_dropdown.dart';
import 'part_widgets.dart';
import 'photo_trace.dart';

/// What was traced and what to do with it.
class PhotoResult {
  const PhotoResult(this.loops, this.thickness, {required this.makePart});

  /// The outside, then the holes; millimetres.
  final List<Loop> loops;
  final double thickness;

  /// Make a sheet metal part of it, rather than add it to the drawing.
  final bool makePart;
}

/// Traces a flat part from a photo. Closes with a [PhotoResult].
class PhotoPage extends StatefulWidget {
  const PhotoPage({super.key, this.pick});

  /// Asks for a picture file; null is what the platform offers.
  @visibleForTesting
  final Future<Uint8List?> Function()? pick;

  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<PhotoPage> {
  final _m = PhotoTraceModel();
  String? _message;

  @override
  void dispose() {
    _m.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final l = appL10n(context);
    setState(() => _message = null);
    try {
      final file = await (widget.pick?.call() ?? pickPhoto(l.photoFile));
      if (file != null && mounted) await _m.open(file);
    } catch (e) {
      if (mounted) setState(() => _message = l.couldNotOpenPicker('$e'));
    }
  }

  Future<void> _print() async {
    final l = appL10n(context);
    setState(() => _message = null);
    try {
      await printPdfWithPreview(
        context,
        document: PdfDocument.open(markerSheetPdf(_m.paper)),
        title: '${l.photoSheet} ${_m.paper.label}.pdf',
        currentPage: 0,
      );
    } catch (e) {
      if (mounted) setState(() => _message = l.couldNotPrint('$e'));
    }
  }

  void _finish({required bool makePart}) => Navigator.pop(
    context,
    PhotoResult(_m.loops, _m.thickness, makePart: makePart),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _m,
    builder: (context, _) {
      final l = appL10n(context);
      final problem =
          _message ??
          switch (_m.problem) {
            PhotoProblem.unreadable => l.photoUnreadable,
            PhotoProblem.noSheet => l.photoNoSheet,
            PhotoProblem.notFlat => l.photoNotFlat,
            null when _m.trace != null && _m.part == null => l.photoNoPart,
            null when _m.part?.cutOff ?? false => l.photoCutOff,
            null => null,
          };
      return PhotoScaffold(
        title: l.photoTitle,
        problem: problem,
        busy: _m.busy,
        view: _m.image == null
            ? PhotoSteps([l.photoStepPrint, l.photoStepLay, l.photoStepTake])
            : InteractiveViewer(
                maxScale: 40,
                child: Center(child: _Traced(_m)),
              ),
        panel: _Panel(
          _m,
          onPrint: _print,
          onOpen: _open,
          onFinish: _m.part == null || _m.busy ? null : _finish,
        ),
      );
    },
  );
}

/// Asks for a picture file, called [label] in the dialog.
Future<Uint8List?> pickPhoto(String label) async {
  final file = await openFile(
    acceptedTypeGroups: [
      XTypeGroup(
        label: label,
        extensions: const ['jpg', 'jpeg', 'png', 'heic', 'heif', 'webp'],
        mimeTypes: const ['image/*'],
        uniformTypeIdentifiers: const ['public.image'],
      ),
    ],
  );
  return file?.readAsBytes();
}

/// A picture with what was found in it, and a panel beside it, or under it on
/// a phone.
class PhotoScaffold extends StatelessWidget {
  const PhotoScaffold({
    super.key,
    required this.title,
    required this.problem,
    required this.busy,
    required this.view,
    required this.panel,
  });

  final String title;

  /// Shown over the picture.
  final String? problem;
  final bool busy;
  final Widget view, panel;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final colors = Theme.of(context).colorScheme;
    final main = Column(
      children: [
        if (problem case final text?)
          Material(
            color: colors.errorContainer,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: EdgeInsets.all(CadDensity.of(context).padding),
                child: Text(
                  text,
                  style: TextStyle(color: colors.onErrorContainer),
                ),
              ),
            ),
          ),
        SizedBox(
          height: 3,
          child: busy ? const LinearProgressIndicator() : null,
        ),
        Expanded(child: view),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: main),
                  const VerticalDivider(width: 1),
                  SizedBox(width: 300, child: panel),
                ],
              )
            : Column(
                children: [
                  Expanded(child: main),
                  const Divider(height: 1),
                  Expanded(child: panel),
                ],
              ),
      ),
    );
  }
}

/// What to do, before there is a photo.
class PhotoSteps extends StatelessWidget {
  const PhotoSteps(this.steps, {super.key});
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, step) in steps.indexed)
                ListTile(
                  leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
                  title: Text(step),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel(
    this.model, {
    required this.onPrint,
    required this.onOpen,
    required this.onFinish,
  });

  final PhotoTraceModel model;
  final VoidCallback onPrint, onOpen;
  final void Function({required bool makePart})? onFinish;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final m = model;
    final number = NumberFormat('0.##', l.localeName);
    final insets = panelInsets(context);
    final small = Theme.of(context).textTheme.bodySmall;
    final part = m.part;
    final flat = m.flat;
    return ListView(
      children: [
        PanelHeader(l.photoSheet),
        PanelRow(
          l.pdfPaper,
          FilterDropdown<MarkerSheet>(
            value: m.paper,
            choices: [
              for (final s in MarkerSheet.values) DropdownChoice(s, s.label),
            ],
            // A photo says which it is.
            onChanged: flat == null ? (v) => m.paper = v : null,
          ),
        ),
        Padding(
          padding: insets,
          child: OutlinedButton.icon(
            onPressed: onPrint,
            icon: const Icon(Icons.print_outlined),
            label: Text(l.print),
          ),
        ),
        PanelHeader(l.photoFile),
        Padding(
          padding: insets,
          child: FilledButton.tonalIcon(
            onPressed: m.busy ? null : onOpen,
            icon: const Icon(Icons.photo_outlined),
            label: Text(l.openFile),
          ),
        ),
        if (flat != null) ...[
          PanelNumber(
            l.photoRulerAcross,
            m.checkWidth,
            (v) => m.setRuler(width: v),
          ),
          PanelNumber(
            l.photoRulerDown,
            m.checkHeight,
            (v) => m.setRuler(height: v),
          ),
          Padding(
            padding: insets,
            child: Text(l.photoRulerHelp, style: small),
          ),
          PanelNumber(l.sheetThickness, m.thickness, m.setThickness),
          PanelRow(
            l.photoEdge,
            PhotoSlider(m.threshold, m.setThreshold, min: 0.05, max: 0.95),
          ),
          PanelRow(
            l.photoRound,
            FilterDropdown<double>(
              value: m.roundTo,
              choices: [
                DropdownChoice(0, l.infoNone),
                for (final v in const [0.1, 0.5, 1.0])
                  DropdownChoice(v, '${number.format(v)} mm'),
              ],
              onChanged: m.setRoundTo,
            ),
          ),
        ],
        if (part != null) ...[
          PanelHeader(l.sheetFlatSize),
          Padding(
            padding: insets,
            child: Text(_sizes(m, number), textDirection: TextDirection.ltr),
          ),
          if (part.shape.outlines.length > 1)
            Padding(
              padding: insets,
              child: Text(l.photoLeaveOut, style: small),
            ),
        ],
        if (flat != null) ...[
          Padding(
            padding: insets,
            child: FilledButton(
              onPressed: onFinish == null
                  ? null
                  : () => onFinish!(makePart: true),
              child: Text(l.photoMakePart),
            ),
          ),
          Padding(
            padding: insets,
            child: OutlinedButton(
              onPressed: onFinish == null
                  ? null
                  : () => onFinish!(makePart: false),
              child: Text(l.photoPlace),
            ),
          ),
        ],
      ],
    );
  }

  /// How large the part is, and how many round holes of each size it has.
  static String _sizes(PhotoTraceModel m, NumberFormat number) {
    final (w, h) = _extent(m.loops.first);
    final holes = <String, int>{};
    for (final (i, o) in m.part!.shape.outlines.indexed) {
      if (i == 0 || m.leftOut.contains(i)) continue;
      if (o.circle case (center: _, :final radius)?) {
        final d = number.format(radius * 2);
        holes[d] = (holes[d] ?? 0) + 1;
      }
    }
    return [
      '${number.format(w)} × ${number.format(h)} mm',
      for (final MapEntry(key: d, value: n) in holes.entries) '$n × Ø$d',
    ].join('\n');
  }

  static (double, double) _extent(Loop loop) {
    var x0 = double.infinity, y0 = double.infinity;
    var x1 = double.negativeInfinity, y1 = double.negativeInfinity;
    for (final v in flattenLoop(loop)) {
      x0 = math.min(x0, v.x);
      x1 = math.max(x1, v.x);
      y0 = math.min(y0, v.y);
      y1 = math.max(y1, v.y);
    }
    return (x1 - x0, y1 - y0);
  }
}

/// A setting from [min] to [max] that takes effect when it is let go.
class PhotoSlider extends StatefulWidget {
  const PhotoSlider(
    this.value,
    this.onChanged, {
    super.key,
    this.min = 0,
    this.max = 1,
  });

  final double value, min, max;
  final ValueChanged<double> onChanged;

  @override
  State<PhotoSlider> createState() => _PhotoSliderState();
}

class _PhotoSliderState extends State<PhotoSlider> {
  double? _dragged;

  @override
  Widget build(BuildContext context) => Slider(
    min: widget.min,
    max: widget.max,
    value: (_dragged ?? widget.value).clamp(widget.min, widget.max),
    onChanged: (v) => setState(() => _dragged = v),
    onChangeEnd: (v) {
      setState(() => _dragged = null);
      widget.onChanged(v);
    },
  );
}

/// The straightened photo with the outlines over it.
class _Traced extends StatelessWidget {
  const _Traced(this.model);
  final PhotoTraceModel model;

  @override
  Widget build(BuildContext context) {
    final image = model.image!, flat = model.flat;
    return AspectRatio(
      aspectRatio: image.width / image.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          return GestureDetector(
            onTapUp: flat == null
                ? null
                : (d) {
                    final by = flat.image.width / size.width;
                    final p = flat.toSheet(
                      d.localPosition.dx * by,
                      d.localPosition.dy * by,
                    );
                    model.toggleAt(p.x, p.y);
                  },
            child: Stack(
              fit: StackFit.expand,
              children: [
                RawImage(image: image, fit: BoxFit.fill),
                if (flat != null)
                  CustomPaint(
                    painter: _OutlinePainter(
                      flat,
                      model.part,
                      {...model.leftOut},
                      // A part that is lighter or darker shows it either way.
                      kept: const Color(0xFFFF6D00),
                      left: const Color(0xFF9E9E9E),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OutlinePainter extends CustomPainter {
  _OutlinePainter(
    this.flat,
    this.part,
    this.leftOut, {
    required this.kept,
    required this.left,
  });

  final FlatPhoto flat;
  final TracedPart? part;
  final Set<int> leftOut;
  final Color kept, left;

  @override
  void paint(Canvas canvas, Size size) {
    final p = part;
    if (p == null) return;
    final by = size.width / flat.image.width * flat.perMm;
    // What is left of the sheet between the outside and the holes.
    final solid = Path()..fillType = PathFillType.evenOdd;
    for (final (i, o) in p.shape.outlines.indexed) {
      final path = Path();
      for (final (k, v) in flattenLoop(o.vertices).indexed) {
        final q = p.shape.back(v.x, v.y);
        final x = (q.x - flat.left) * by, y = (flat.top - q.y) * by;
        k == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      path.close();
      final out = leftOut.contains(i);
      if (!out) solid.addPath(path, Offset.zero);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          // The thinnest there is, however far in the view is zoomed.
          ..strokeWidth = 0
          ..color = out ? left : kept,
      );
    }
    canvas.drawPath(solid, Paint()..color = kept.withValues(alpha: 0.2));
  }

  @override
  bool shouldRepaint(_OutlinePainter old) =>
      old.part != part || old.flat != flat || !setEquals(old.leftOut, leftOut);
}
