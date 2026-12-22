import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'device_fonts.dart';

/// What goes in a PDF and how it looks.
class PdfChoices {
  const PdfChoices(this.spaces, {this.paper, this.colors = CadPdfColors.color});

  /// A page each.
  final List<CadSpace> spaces;

  /// Null is the paper each layout is set up for.
  final CadPaper? paper;
  final CadPdfColors colors;
}

/// Paper sizes to choose from. Their names are the same in every language.
const pdfPapers = {
  'A4': CadPaper.a4,
  'A3': CadPaper.a3,
  'A2': CadPaper.a2,
  'A1': CadPaper.a1,
  'A0': CadPaper.a0,
  'Letter': CadPaper.letter,
  'Legal': CadPaper.legal,
  'Tabloid': CadPaper.tabloid,
  'ANSI C': CadPaper.ansiC,
  'ANSI D': CadPaper.ansiD,
  'ANSI E': CadPaper.ansiE,
};

/// Makes the PDF, off the UI thread where the platform allows it. Layers
/// and hidden objects are as they are in [c]. Fonts come from [fontFolders],
/// and [language] is the UI's.
Future<CadPdfResult> makePdf(
  CadViewController c,
  PdfChoices choices, {
  required String title,
  String language = '',
  List<String>? fontFolders,
}) {
  final d = c.drawing;
  return compute(_make, (
    drawing: d,
    sheets: [
      for (final s in choices.spaces)
        switch (s) {
          CadModelSpace() => null,
          CadLayoutSpace(:final layout) => layout,
          // Never offered: it is part of the others.
          CadBlockSpace() => null,
        },
    ],
    hidden: {
      for (final name in {...c.layers, for (final l in d.layers.values) l.name})
        if (!c.isLayerVisible(name)) name.toUpperCase(),
    },
    hiddenObjects: c.hiddenObjects,
    paper: choices.paper,
    colors: choices.colors,
    title: title,
    language: language,
    fontFolders: fontFolders,
  ), debugLabel: 'makePdf');
}

typedef _Job = ({
  CadDrawing drawing,
  List<CadLayout?> sheets,
  Set<String> hidden,
  Set<CadEntity> hiddenObjects,
  CadPaper? paper,
  CadPdfColors colors,
  String title,
  String language,
  List<String>? fontFolders,
});

CadPdfResult _make(_Job job) {
  // Browsers don't let a page read the device's fonts.
  final fonts = kIsWeb
      ? null
      : deviceFonts(job.fontFolders ?? fontFolders(), language: job.language);
  return exportCadPdf(
    job.drawing,
    sheets: job.sheets,
    options: CadPdfOptions(
      paper: job.paper,
      colors: job.colors,
      title: job.title,
      hidden: job.hiddenObjects,
      isLayerVisible: (layer) => !job.hidden.contains(layer.toUpperCase()),
      fontLookup: fonts?.find,
      fontsFor: fonts?.fontsFor,
    ),
  );
}

/// Asks what to export, or to print when [printing]. Null when cancelled.
Future<PdfChoices?> askPdfChoices(
  BuildContext context,
  CadViewController c, {
  bool printing = false,
}) => showDialog<PdfChoices>(
  context: context,
  builder: (context) =>
      _PdfDialog(spaces: c.spaces, current: c.space, printing: printing),
);

class _PdfDialog extends StatefulWidget {
  const _PdfDialog({
    required this.spaces,
    required this.current,
    required this.printing,
  });
  final List<CadSpace> spaces;
  final CadSpace current;
  final bool printing;

  @override
  State<_PdfDialog> createState() => _PdfDialogState();
}

class _PdfDialogState extends State<_PdfDialog> {
  /// Every layout while looking at one, else the model alone.
  late final Set<CadSpace> _chosen = widget.current is CadLayoutSpace
      ? {...widget.spaces.whereType<CadLayoutSpace>()}
      : {const CadModelSpace()};
  String? _paper;
  CadPdfColors _colors = CadPdfColors.color;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final cad = cadL10n(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.printing ? l.printTitle : l.exportPdfTitle),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.spaces.length > 1) ...[
                Text(l.pdfSheets, style: theme.textTheme.labelLarge),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final s in widget.spaces)
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _chosen.contains(s),
                            onChanged: (on) => setState(
                              () => on ?? false
                                  ? _chosen.add(s)
                                  : _chosen.remove(s),
                            ),
                            title: Text(spaceLabel(s, cad)),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              DropdownButtonFormField<String?>(
                initialValue: _paper,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l.pdfPaper,
                  helperText: _paper == null ? null : l.pdfPaperFit,
                  helperMaxLines: 3,
                ),
                items: [
                  DropdownMenuItem(
                    child: Text(
                      l.pdfPaperFromDrawing,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  for (final name in pdfPapers.keys)
                    DropdownMenuItem(value: name, child: Text(name)),
                ],
                onChanged: (v) => setState(() => _paper = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<CadPdfColors>(
                initialValue: _colors,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.pdfColors),
                items: [
                  for (final v in CadPdfColors.values)
                    DropdownMenuItem(
                      value: v,
                      child: Text(switch (v) {
                        CadPdfColors.color => l.pdfColorsDrawn,
                        CadPdfColors.grayscale => l.pdfColorsGray,
                        CadPdfColors.monochrome => l.pdfColorsBlack,
                      }, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _colors = v ?? _colors),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _chosen.isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  PdfChoices(
                    [
                      for (final s in widget.spaces)
                        if (_chosen.contains(s)) s,
                    ],
                    paper: pdfPapers[_paper],
                    colors: _colors,
                  ),
                ),
          child: Text(widget.printing ? l.printPreview : l.exportButton),
        ),
      ],
    );
  }
}
