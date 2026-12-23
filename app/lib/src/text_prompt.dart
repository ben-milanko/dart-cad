import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';

/// Asks for a line (or a few lines) of text; null when cancelled.
///
/// The dialog owns its text controller, so nothing is disposed while the
/// closing animation still draws the field.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
  int maxLines = 1,
  TextInputType? keyboardType,
}) => showDialog<String>(
  context: context,
  builder: (context) => _TextPrompt(
    title: title,
    initial: initial,
    hint: hint,
    maxLines: maxLines,
    keyboardType: keyboardType,
  ),
);

class _TextPrompt extends StatefulWidget {
  const _TextPrompt({
    required this.title,
    required this.initial,
    required this.hint,
    required this.maxLines,
    required this.keyboardType,
  });

  final String title, initial;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboardType;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void initState() {
    super.initState();
    // Typing puts another name in place of the one there.
    if (widget.maxLines == 1) {
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: widget.initial.length,
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CadAlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 420,
      child: TextField(
        controller: _text,
        autofocus: true,
        minLines: 1,
        maxLines: widget.maxLines,
        keyboardType: widget.keyboardType,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(appL10n(context).cancel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _text.text),
        child: Text(appL10n(context).ok),
      ),
    ],
  );
}
