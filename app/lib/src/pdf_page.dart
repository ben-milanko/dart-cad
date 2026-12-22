import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show unitsPerMm;
import 'package:cad_pdf/cad_pdf.dart';
import 'package:cad_solid/cad_solid.dart' show unitsPerMm;
import 'package:dart_pdf_editor/dart_pdf_editor.dart'
    show PdfReader, PdfReaderFeatures, PdfViewerController;
import 'package:dart_pdf_printing/dart_pdf_printing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_document/pdf_document.dart';

import '../l10n/app_l10n.dart';

/// Whether [bytes] are a PDF. Some have a few bytes before the header.
bool isPdf(Uint8List bytes) {
  const header = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
  final end = math.min(1024, bytes.length - header.length);
  for (var i = 0; i <= end; i++) {
    var k = 0;
    while (k < header.length && bytes[i + k] == header[k]) {
      k++;
    }
    if (k == header.length) return true;
  }
  return false;
}

/// What to bring in from a PDF, and how.
class PdfImportChoices {
  const PdfImportChoices({
    required this.pages,
    required this.scale,
    required this.intoOpen,
    this.text = true,
    this.fills = true,
    this.images = true,
  });

  /// Counted from 0.
  final List<int> pages;

  /// The length in the drawing of 1 on paper: 100 for 1:100.
  final double scale;

  /// Add to the open drawing, rather than start a new one.
  final bool intoOpen;
  final bool text, fills, images;
}

/// Makes a drawing in [units] of the PDF, off the UI thread where the
/// platform allows it. Its pictures' names start with [prefix].
Future<CadDrawing> readPdf(
  Uint8List bytes,
  PdfImportChoices choices, {
  required CadUnits units,
  required String prefix,
}) => compute(_read, (
  bytes: bytes,
  pages: choices.pages,
  options: PdfImportOptions(
    unitsPerMm: choices.scale * unitsPerMm(units),
    units: units,
    text: choices.text,
    fills: choices.fills,
    images: choices.images,
    imagePrefix: prefix,
  ),
), debugLabel: 'readPdf');

Future<CadDrawing> _read(
  ({Uint8List bytes, List<int> pages, PdfImportOptions options}) job,
) => importPdf(
  PdfDocument.open(job.bytes),
  pages: job.pages,
  options: job.options,
);

/// Shows a PDF, to read, print, and import from: closes with the
/// [PdfImportChoices] when asked to import.
class PdfPageView extends StatefulWidget {
  const PdfPageView({
    super.key,
    required this.document,
    required this.bytes,
    required this.name,
    this.id,
    this.openDrawing,
    this.intoOpen = false,
  });

  final PdfDocument document;
  final Uint8List bytes;
  final String name;

  /// Remembers how far it was read, when the file can be found again.
  final String? id;

  /// Name of the drawing that can be added to, if any.
  final String? openDrawing;

  /// Offers adding to that drawing first.
  final bool intoOpen;

  @override
  State<PdfPageView> createState() => _PdfPageViewState();
}

class _PdfPageViewState extends State<PdfPageView> {
  final _viewer = PdfViewerController();

  @override
  void dispose() {
    _viewer.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    final choices = await showDialog<PdfImportChoices>(
      context: context,
      builder: (context) => _ImportDialog(
        document: widget.document,
        page: _viewer.currentPage,
        openDrawing: widget.openDrawing,
        intoOpen: widget.intoOpen,
      ),
    );
    if (choices != null && mounted) Navigator.pop(context, choices);
  }

  Future<void> _print() async {
    final messenger = ScaffoldMessenger.of(context);
    final l = appL10n(context);
    try {
      await printPdfWithPreview(
        context,
        document: widget.document,
        title: widget.name,
        currentPage: _viewer.currentPage,
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l.couldNotPrint('$e'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final compact = MediaQuery.sizeOf(context).width < 600;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyP, meta: true): _print,
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): _print,
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.name, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: l.print,
              icon: const Icon(Icons.print_outlined),
              onPressed: _print,
            ),
            const SizedBox(width: 8),
            if (compact)
              IconButton.filled(
                tooltip: l.importPdf,
                icon: const Icon(Icons.architecture),
                onPressed: _import,
              )
            else
              FilledButton.icon(
                icon: const Icon(Icons.architecture),
                label: Text(l.importPdfAsDrawing),
                onPressed: _import,
              ),
            const SizedBox(width: 12),
          ],
        ),
        body: PdfReader(
          bytes: widget.bytes,
          documentId: widget.id,
          controller: _viewer,
          // What is typed in a form couldn't be saved here.
          features: const PdfReaderFeatures(fillForms: false),
        ),
      ),
    );
  }
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({
    required this.document,
    required this.page,
    required this.openDrawing,
    required this.intoOpen,
  });
  final PdfDocument document;
  final int page;
  final String? openDrawing;
  final bool intoOpen;

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  /// What the PDF says its scale is.
  late final double? _own = pdfPageScale(widget.document.page(widget.page));
  late final _scale = TextEditingController(text: _short(_own ?? 1));
  bool _all = false;
  late bool _intoOpen = widget.openDrawing != null && widget.intoOpen;
  bool _text = true, _fills = true, _images = true;

  static const _usual = [1, 2, 5, 10, 20, 25, 50, 100, 200, 250, 500, 1000];

  /// To four digits, which hides how PDFs round.
  static String _short(double v) {
    final near = v.roundToDouble();
    if (near > 0 && (v / near - 1).abs() < 2e-3) return near.toStringAsFixed(0);
    return double.parse(v.toStringAsPrecision(4)).toString();
  }

  double? get _value {
    final v = double.tryParse(_scale.text.trim().replaceAll(',', '.'));
    return v != null && v.isFinite && v > 0 ? v : null;
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  void _done() {
    final scale = _value;
    if (scale == null) return;
    Navigator.pop(
      context,
      PdfImportChoices(
        pages: _all
            ? [for (var i = 0; i < widget.document.pageCount; i++) i]
            : [widget.page],
        scale: scale,
        intoOpen: _intoOpen,
        text: _text,
        fills: _fills,
        images: _images,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final labels = Theme.of(context).textTheme.labelLarge;
    final count = widget.document.pageCount;
    Widget check(String label, bool value, ValueChanged<bool> onChanged) =>
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: value,
          onChanged: (v) => setState(() => onChanged(v ?? false)),
          title: Text(label),
        );
    return AlertDialog(
      title: Text(l.importPdfTitle),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                if (count > 1) ...[
                  DropdownButtonFormField<bool>(
                    initialValue: _all,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.importPdfPages),
                    items: [
                      for (final (all, text) in [
                        (false, l.importPdfThisPage(widget.page + 1)),
                        (true, l.importPdfAllPages(count)),
                      ])
                        DropdownMenuItem(
                          value: all,
                          child: Text(text, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => _all = v ?? _all),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: _scale,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l.importPdfScale,
                    prefixText: '1 : ',
                    helperText: _own != null && _scale.text == _short(_own)
                        ? l.importPdfScaleFound
                        : l.importPdfScaleHelp,
                    helperMaxLines: 3,
                    suffixIcon: PopupMenuButton<int>(
                      tooltip: l.importPdfScale,
                      icon: const Icon(Icons.arrow_drop_down),
                      itemBuilder: (context) => [
                        for (final v in _usual)
                          PopupMenuItem(
                            value: v,
                            height: 36,
                            child: Text('1 : $v'),
                          ),
                      ],
                      onSelected: (v) => setState(() => _scale.text = '$v'),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _done(),
                ),
                const SizedBox(height: 16),
                if (widget.openDrawing case final name?) ...[
                  DropdownButtonFormField<bool>(
                    initialValue: _intoOpen,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.importPdfInto),
                    items: [
                      for (final (into, text) in [
                        (false, l.newDrawing),
                        (true, name),
                      ])
                        DropdownMenuItem(
                          value: into,
                          child: Text(text, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) =>
                        setState(() => _intoOpen = v ?? _intoOpen),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(l.importPdfInclude, style: labels),
                check(l.importPdfText, _text, (v) => _text = v),
                check(l.importPdfFills, _fills, (v) => _fills = v),
                check(l.importPdfPictures, _images, (v) => _images = v),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _value == null ? null : _done,
          child: Text(l.importButton),
        ),
      ],
    );
  }
}
