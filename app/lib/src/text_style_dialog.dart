import 'dart:async';
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'filter_dropdown.dart';
import 'part_widgets.dart' show PanelToggle;
import 'property_grid.dart';
import 'system_fonts.dart';
import 'text_prompt.dart';

/// Chooses the style new text gets, and edits or adds styles: all in one
/// step to undo. Text already in an edited style follows it.
Future<void> editTextStylesDialog(
  BuildContext context,
  CadViewController c,
  SystemFonts fonts,
) async {
  final label = appL10n(context).textStyleEdit;
  final result = await showDialog<(String, List<CadTextStyle>)>(
    context: context,
    builder: (context) => _TextStyleDialog(c: c, fonts: fonts),
  );
  if (result == null) return;
  final (chosen, changed) = result;
  if (changed.isNotEmpty) c.setTextStyles(changed, label: label);
  c.useTextStyle(chosen);
}

/// A font to pick: the computer's and the CAD fonts. Picking one gets it
/// ready to draw in first.
class FontDropdown extends StatefulWidget {
  const FontDropdown({
    super.key,
    required this.fonts,
    required this.value,
    required this.onChanged,
  });

  final SystemFonts fonts;

  /// As [SystemFonts.nameOf] has it; null when it varies.
  final String? value;
  final ValueChanged<String>? onChanged;

  @override
  State<FontDropdown> createState() => _FontDropdownState();
}

class _FontDropdownState extends State<FontDropdown> {
  /// The choice that asks the browser. No font has such a name.
  static const _ask = '\u0000';

  @override
  void initState() {
    super.initState();
    unawaited(widget.fonts.load());
  }

  Future<void> _pick(String name) async {
    final fonts = widget.fonts;
    if (name == _ask) {
      await fonts.askBrowser();
      return;
    }
    if (!name.toLowerCase().endsWith('.shx')) await fonts.prepare([name]);
    if (mounted) widget.onChanged?.call(name);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.fonts,
    builder: (context, _) {
      final l = appL10n(context);
      final fonts = widget.fonts, value = widget.value;
      return FilterDropdown<String>(
        value: value,
        hint: l.varies,
        choices: [
          if (fonts.canAskBrowser) DropdownChoice(_ask, l.fontsOfComputer),
          if (value == '') DropdownChoice('', l.fontDefault),
          // One that isn't here.
          if (value != null &&
              value != '' &&
              !fonts.families.contains(value) &&
              !fonts.cadFonts.contains(value))
            DropdownChoice(value, value),
          for (final f in fonts.families) DropdownChoice(f, f),
          for (final f in fonts.cadFonts) DropdownChoice(f, f),
        ],
        onChanged: widget.onChanged == null ? null : _pick,
      );
    },
  );
}

/// The text style and font in the Properties palette: those of the selected
/// [texts], or with none those new text gets.
List<Widget> textStyleRows(
  BuildContext context,
  CadViewController c,
  SystemFonts fonts, {
  List<CadEntity> texts = const [],
}) {
  final l = appL10n(context);
  final names = {
    for (final name in texts.map(_styleOf).nonNulls) name.toUpperCase(): name,
  };
  CadTextStyle styleOf(String name) =>
      textStyleNamed(c.drawing, name) ?? CadTextStyle(name);
  final styles = texts.isEmpty
      ? [c.textStyle]
      : [for (final n in names.values) styleOf(n)];
  final shown = styles.length == 1 ? styles.single : null;
  final families = {for (final s in styles) fonts.nameOf(s)};
  void restyle(String key) {
    final style = styleOf(key);
    if (texts.isEmpty) return c.useTextStyle(style.name);
    c.replaceEntities({
      for (final e in texts) e: withTextStyle(e, style),
    }, label: l.textStyle);
  }

  return [
    PropertyRow(
      l.textStyle,
      Row(
        children: [
          Expanded(
            child: FilterDropdown<String>(
              value: shown?.name.toUpperCase(),
              hint: l.varies,
              choices: [
                for (final MapEntry(:key, :value) in {
                  for (final s in c.drawing.textStyles.values)
                    s.name.toUpperCase(): s.name,
                  // Named by a text and never defined.
                  if (shown != null) shown.name.toUpperCase(): shown.name,
                }.entries)
                  DropdownChoice(key, value),
              ],
              onChanged: c.editable ? restyle : null,
            ),
          ),
          if (c.editable)
            IconButton(
              tooltip: l.textStyleEdit,
              visualDensity: CadDensity.of(context).tight,
              icon: const Icon(Icons.tune, size: 18),
              onPressed: () => editTextStylesDialog(context, c, fonts),
            ),
        ],
      ),
    ),
    PropertyRow(
      l.propFont,
      FontDropdown(
        fonts: fonts,
        value: families.length == 1 ? families.single : null,
        onChanged: c.editable
            ? (name) {
                // What was selected can have changed while the font loaded.
                final still = [...texts.where(c.selection.contains)];
                if (name.isEmpty || still.length != texts.length) return;
                c.setTextFont(
                  fonts.choice(
                    name,
                    bold: styles.every((s) => s.bold),
                    italic: styles.every((s) => s.italic),
                  ),
                  texts: still,
                  label: l.propFont,
                );
              }
            : null,
      ),
    ),
  ];
}

String? _styleOf(CadEntity e) => switch (e) {
  CadText(:final style) || CadMText(:final style) => style,
  _ => null,
};

class _TextStyleDialog extends StatefulWidget {
  const _TextStyleDialog({required this.c, required this.fonts});
  final CadViewController c;
  final SystemFonts fonts;

  @override
  State<_TextStyleDialog> createState() => _TextStyleDialogState();
}

class _TextStyleDialogState extends State<_TextStyleDialog> {
  /// As they are now, by upper-case name.
  final _styles = <String, CadTextStyle>{};

  /// Upper-case names of those that were edited or added.
  final _changed = <String>{};
  late String _current;

  /// Whether the last name typed for a new style belongs to another.
  bool _taken = false;

  CadTextStyle get _style => _styles[_current]!;

  @override
  void initState() {
    super.initState();
    for (final s in widget.c.drawing.textStyles.values) {
      // Those of referenced drawings belong to them.
      if (!s.fromXref) _styles[s.name.toUpperCase()] = s;
    }
    // The style of a selected text, if there is one.
    final selected = widget.c.selection.map(_styleOf).nonNulls.toSet();
    final style = selected.length == 1
        ? textStyleNamed(widget.c.drawing, selected.single)
        : null;
    final first = style == null || style.fromXref ? widget.c.textStyle : style;
    _current = first.name.toUpperCase();
    _styles[_current] ??= first;
  }

  void _set(CadTextStyle style) => setState(() {
    _styles[_current] = style;
    _changed.add(_current);
  });

  Future<void> _add() async {
    final l = appL10n(context);
    final name = (await promptText(context, title: l.dimStyleNew))?.trim();
    if (name == null || name.isEmpty || !mounted) return;
    final key = name.toUpperCase();
    if (_styles.containsKey(key)) {
      setState(() => _taken = true);
      return;
    }
    setState(() {
      _styles[key] = _style.copyWith(name: name);
      _changed.add(key);
      _current = key;
      _taken = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = appL10n(context);
    final s = _style, fonts = widget.fonts;
    void font(String name, {bool? bold, bool? italic}) {
      if (name.isEmpty) return;
      _set(
        fonts
            .choice(name, bold: bold ?? s.bold, italic: italic ?? s.italic)
            .applyTo(s),
      );
    }

    Widget number(
      String label,
      double value,
      CadTextStyle? Function(double v) change,
    ) => _Number(
      // Another style starts the field afresh.
      key: ValueKey((_current, label)),
      label: label,
      value: value,
      onChanged: (v) {
        if (change(v) case final next?) _set(next);
      },
    );
    return ListenableBuilder(
      listenable: fonts,
      builder: (context, _) {
        final name = fonts.nameOf(s);
        final isShx = name.endsWith('.shx');
        return CadAlertDialog(
          title: Text(l.textStyles),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PropertyRow(
                    l.textStyle,
                    Row(
                      children: [
                        Expanded(
                          child: FilterDropdown<String>(
                            value: _current,
                            choices: [
                              for (final MapEntry(:key, :value)
                                  in _styles.entries)
                                DropdownChoice(key, value.name),
                            ],
                            onChanged: (v) => setState(() {
                              _current = v;
                              _taken = false;
                            }),
                          ),
                        ),
                        IconButton(
                          tooltip: l.dimStyleNew,
                          visualDensity: CadDensity.of(context).tight,
                          icon: const Icon(Icons.add, size: 18),
                          onPressed: _add,
                        ),
                      ],
                    ),
                  ),
                  if (_taken)
                    Text(
                      l.dimStyleTaken,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 8),
                  _Preview(style: s, drawing: widget.c.drawing),
                  const SizedBox(height: 8),
                  PropertyRow(
                    l.propFont,
                    FontDropdown(fonts: fonts, value: name, onChanged: font),
                  ),
                  if (!isShx && name.isNotEmpty) ...[
                    PanelToggle(
                      l.fontBold,
                      s.bold,
                      (v) => font(name, bold: v),
                      share: 0.4,
                    ),
                    PanelToggle(
                      l.fontItalic,
                      s.italic,
                      (v) => font(name, italic: v),
                      share: 0.4,
                    ),
                  ],
                  number(
                    l.textFixedHeight,
                    s.height,
                    (v) => v < 0 ? null : s.copyWith(height: v),
                  ),
                  number(
                    l.textWidthFactor,
                    s.widthFactor,
                    (v) =>
                        v <= 0 || v > 100 ? null : s.copyWith(widthFactor: v),
                  ),
                  number(
                    l.textSlant,
                    s.oblique * 180 / math.pi,
                    (v) => v.abs() > 85
                        ? null
                        : s.copyWith(oblique: v * math.pi / 180),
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
              onPressed: () => Navigator.pop(context, (
                s.name,
                [for (final key in _changed) _styles[key]!],
              )),
              child: Text(l.ok),
            ),
          ],
        );
      },
    );
  }
}

/// A line of text in [style].
class _Preview extends StatefulWidget {
  const _Preview({required this.style, required this.drawing});
  final CadTextStyle style;

  /// Has the SHX fonts.
  final CadDrawing drawing;

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  late CadViewController _c = _make();

  CadViewController _make() => CadViewController(
    CadDrawing(
      textStyles: {widget.style.name: widget.style},
      fonts: widget.drawing.fonts,
      codePage: widget.drawing.codePage,
      modelSpace: [
        // A paragraph about its middle, which is then that of the view.
        CadMText(
          const CadEntityProps(),
          text: 'AaBbCc 0123 ⌀±°',
          position: CadVec3.zero,
          height: 1,
          attachment: 5,
          style: widget.style.name,
        ),
      ],
    ),
    editable: false,
  )..gridOn = false;

  @override
  void didUpdateWidget(_Preview old) {
    super.didUpdateWidget(old);
    if (identical(old.style, widget.style)) return;
    final gone = _c;
    _c = _make();
    WidgetsBinding.instance.addPostFrameCallback((_) => gone.dispose());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _c.darkBackground = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ExcludeFocus(
          child: SizedBox(
            height: 70,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CadView(
                key: ObjectKey(_c),
                controller: _c,
                autofocus: false,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A number that applies as it is typed, for the preview.
class _Number extends StatefulWidget {
  const _Number({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  State<_Number> createState() => _NumberState();
}

class _NumberState extends State<_Number> {
  // Typed values keep the period in every language.
  late final _text = TextEditingController(
    text: widget.value.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), ''),
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PropertyRow(
    widget.label,
    TextField(
      controller: _text,
      style: Theme.of(context).textTheme.bodyMedium,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]'))],
      decoration: propertyField(context),
      onChanged: (text) {
        final v = double.tryParse(text);
        if (v != null && v.isFinite) widget.onChanged(v);
      },
    ),
  );
}
