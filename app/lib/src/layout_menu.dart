import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'filter_dropdown.dart';
import 'pdf_export.dart';

/// Menu items for what can be done to [layout]. [context] must outlive the
/// menu: the dialogs open from it.
List<Widget> layoutMenuItems(
  BuildContext context,
  CadViewController c,
  CadLayout layout,
) {
  final s = cadL10n(context);
  Widget item(IconData icon, String label, VoidCallback onPressed) =>
      MenuItemButton(
        leadingIcon: Icon(icon, size: 18),
        onPressed: onPressed,
        child: Text(label),
      );
  return [
    item(
      Icons.description_outlined,
      s.pageSetup,
      () => _askPaper(context, c, layout),
    ),
    item(
      Icons.drive_file_rename_outline,
      s.renameLayout,
      () => renameLayoutDialog(context, c, layout),
    ),
    item(Icons.copy, s.copyLayout, () => c.copyOfLayout(layout)),
    item(Icons.delete_outline, s.deleteLayout, () => c.deleteLayout(layout)),
  ];
}

/// Asks for another name for [layout].
Future<void> renameLayoutDialog(
  BuildContext context,
  CadViewController c,
  CadLayout layout,
) => showDialog<void>(
  context: context,
  builder: (context) => _NameDialog(controller: c, layout: layout),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.controller, required this.layout});
  final CadViewController controller;
  final CadLayout layout;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _text = TextEditingController(text: widget.layout.name)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.layout.name.length,
    );
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final c = widget.controller, s = cadL10n(context);
    if (c.renameLayout(widget.layout, _text.text)) {
      Navigator.pop(context);
      return;
    }
    setState(
      () => _error = switch (layoutNameProblem(
        c.drawing,
        _text.text,
        widget.layout,
      )) {
        CadLayoutNameProblem.empty => s.layerNameEmpty,
        CadLayoutNameProblem.invalid => s.layoutNameInvalid,
        _ => s.layoutNameTaken,
      },
    );
  }

  @override
  Widget build(BuildContext context) => CadAlertDialog(
    title: Text(cadL10n(context).renameLayout),
    content: SizedBox(
      width: 360,
      child: TextField(
        controller: _text,
        autofocus: true,
        decoration: InputDecoration(
          labelText: cadL10n(context).layerNameLabel,
          errorText: _error,
          errorMaxLines: 3,
        ),
        onSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(appL10n(context).cancel),
      ),
      FilledButton(onPressed: _submit, child: Text(appL10n(context).ok)),
    ],
  );
}

Future<void> _askPaper(
  BuildContext context,
  CadViewController c,
  CadLayout layout,
) async {
  final size = await showDialog<(double, double)>(
    context: context,
    builder: (context) => _PaperDialog(page: layout.page),
  );
  if (size != null) c.setPaper(layout, size.$1, size.$2);
}

class _PaperDialog extends StatefulWidget {
  const _PaperDialog({required this.page});
  final CadPageSetup? page;

  @override
  State<_PaperDialog> createState() => _PaperDialogState();
}

class _PaperDialogState extends State<_PaperDialog> {
  /// Short and long side, by what they are called.
  late final _sizes = {
    for (final MapEntry(:key, :value) in pdfPapers.entries)
      key: (value.width, value.height),
  };
  late String _paper;
  late bool _landscape;

  @override
  void initState() {
    super.initState();
    final page = widget.page;
    _landscape = page == null || page.width > page.height;
    if (page == null) {
      _paper = 'A3';
      return;
    }
    final (short, long) = _landscape
        ? (page.height, page.width)
        : (page.width, page.height);
    // Drawings keep sizes to a tenth of a millimetre or so.
    final known = _sizes.entries
        .where(
          (e) =>
              (e.value.$1 - short).abs() < 0.6 &&
              (e.value.$2 - long).abs() < 0.6,
        )
        .firstOrNull;
    if (known != null) {
      _paper = known.key;
      return;
    }
    String mm(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);
    _paper = '${mm(page.width)} × ${mm(page.height)} mm';
    _sizes[_paper] = (short, long);
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    return CadAlertDialog(
      title: Text(cadL10n(context).pageSetup),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilterDropdown<String>(
              value: _paper,
              decoration: InputDecoration(labelText: l.pdfPaper),
              choices: [
                for (final name in _sizes.keys) DropdownChoice(name, name),
              ],
              onChanged: (v) => setState(() => _paper = v),
            ),
            SizedBox(height: CadDensity.of(context).padding),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.crop_portrait),
                  label: Text(l.paperPortrait),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.crop_landscape),
                  label: Text(l.paperLandscape),
                ),
              ],
              selected: {_landscape},
              onSelectionChanged: (v) => setState(() => _landscape = v.first),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () {
            final (short, long) = _sizes[_paper]!;
            Navigator.pop(context, _landscape ? (long, short) : (short, long));
          },
          child: Text(l.ok),
        ),
      ],
    );
  }
}
