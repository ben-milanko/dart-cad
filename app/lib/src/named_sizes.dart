import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'part_widgets.dart';

/// Something with a table of named sizes that formulas in it can use.
mixin NamedSizes on ChangeNotifier {
  Parameters get parameters;

  /// Why the latest change was refused, in English, or null.
  String? get error;

  /// Takes [next] for [parameters], and calculates all that uses them again.
  /// False when that can't be, see [error].
  bool applyParameters(Parameters next);

  /// Puts the reason for a refusal in [error].
  void refuse(String why);

  /// Whether a name can be changed: not where some of what uses it is out of
  /// reach.
  bool get canRename => true;

  bool renameParameter(String from, String to);

  bool _change(Parameters Function() make) {
    try {
      return applyParameters(make());
    } on FormulaException catch (e) {
      refuse(e.message);
      return false;
    }
  }

  bool setParameter(String name, String formula) =>
      _change(() => parameters.set(name, formula));

  bool addParameter(String name, String formula) =>
      _change(() => parameters.typed('$name = $formula').$2);

  bool removeParameter(String name) => _change(() => parameters.remove(name));
}

/// A button in a panel that opens the table of [sizes].
class NamedSizesButton extends StatelessWidget {
  const NamedSizesButton(this.sizes, {super.key});

  final NamedSizes sizes;

  @override
  Widget build(BuildContext context) => Padding(
    padding: panelInsets(context),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.functions),
        label: Text(appL10n(context).namedSizes),
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => NamedSizesDialog(sizes),
        ),
      ),
    ),
  );
}

/// The table to change named sizes in. Each change counts at once, and is one
/// step to undo.
class NamedSizesDialog extends StatefulWidget {
  const NamedSizesDialog(this.sizes, {super.key});

  final NamedSizes sizes;

  @override
  State<NamedSizesDialog> createState() => _NamedSizesDialogState();
}

class _NamedSizesDialogState extends State<NamedSizesDialog> {
  final _name = TextEditingController(), _formula = TextEditingController();
  final _nameFocus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _formula.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _did(bool done) =>
      setState(() => _error = done ? null : widget.sizes.error);

  void _add() {
    final name = _name.text.trim(), formula = _formula.text.trim();
    if (name.isEmpty || formula.isEmpty) return;
    final done = widget.sizes.addParameter(name, formula);
    _did(done);
    if (!done) return;
    _name.clear();
    _formula.clear();
    _nameFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final sizes = widget.sizes;
    final table = sizes.parameters;
    final number = NumberFormat('0.####', l.localeName);
    final gap = SizedBox(width: CadDensity.of(context).gap);
    Widget row(Widget name, Widget formula, Widget value, Widget? end) => Row(
      children: [
        Expanded(flex: 3, child: name),
        gap,
        Expanded(flex: 5, child: formula),
        gap,
        Expanded(flex: 2, child: value),
        SizedBox(width: 40, child: end),
      ],
    );
    Widget head(String text) => Text(text, style: theme.textTheme.labelMedium);
    return CadAlertDialog(
      title: Text(l.namedSizes),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.namedSizesHint, style: theme.textTheme.bodySmall),
              SizedBox(height: CadDensity.of(context).gap),
              row(
                head(l.propName),
                head(l.namedSizesFormula),
                head(l.namedSizesValue),
                null,
              ),
              for (final name in table.names)
                row(
                  sizes.canRename
                      ? _Entry(
                          key: ValueKey('name $name'),
                          text: name,
                          onSubmit: (v) => _did(sizes.renameParameter(name, v)),
                        )
                      : Text(name),
                  _Entry(
                    key: ValueKey('formula $name'),
                    text: table.formulaOf(name)!,
                    onSubmit: (v) => _did(sizes.setParameter(name, v)),
                  ),
                  Text(number.format(table.valueOf(name))),
                  IconButton(
                    tooltip: '${l.sheetDeleteForm}: $name',
                    icon: const Icon(Icons.close),
                    onPressed: () => _did(sizes.removeParameter(name)),
                  ),
                ),
              row(
                TextField(
                  key: const ValueKey('new name'),
                  controller: _name,
                  focusNode: _nameFocus,
                  autofocus: table.isEmpty,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(isDense: true),
                ),
                TextField(
                  key: const ValueKey('new formula'),
                  controller: _formula,
                  autocorrect: false,
                  decoration: const InputDecoration(isDense: true),
                  onSubmitted: (_) => _add(),
                ),
                const SizedBox.shrink(),
                IconButton(
                  tooltip: l.solidAdd,
                  icon: const Icon(Icons.add),
                  onPressed: _add,
                ),
              ),
              if (_error case final why?)
                Padding(
                  padding: EdgeInsets.only(top: CadDensity.of(context).gap),
                  child: Text(
                    why,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    );
  }
}

/// A text that commits on Enter or when focus leaves, and goes back to what
/// it was when that is refused.
class _Entry extends StatefulWidget {
  const _Entry({super.key, required this.text, required this.onSubmit});

  final String text;
  final ValueChanged<String> onSubmit;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  late final _text = TextEditingController(text: widget.text);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(_Entry old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus || old.text != widget.text) _text.text = widget.text;
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    final typed = _text.text.trim();
    if (typed != widget.text && typed.isNotEmpty) widget.onSubmit(typed);
    if (mounted) _text.text = widget.text;
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    focusNode: _focus,
    autocorrect: false,
    decoration: const InputDecoration(isDense: true),
    onSubmitted: (_) => _commit(),
  );
}
