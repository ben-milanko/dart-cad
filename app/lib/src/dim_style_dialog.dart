import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'text_prompt.dart';

/// Chooses the style new dimensions get, and edits or adds styles: all in
/// one step to undo. Dimensions already in an edited style follow it.
Future<void> editDimStylesDialog(
  BuildContext context,
  CadViewController c,
) async {
  final label = appL10n(context).dimStyleEdit;
  final result = await showDialog<(String?, List<CadDimStyle>)>(
    context: context,
    builder: (context) => _DimStyleDialog(c: c),
  );
  if (result == null) return;
  final (chosen, changed) = result;
  if (changed.isNotEmpty) c.setDimStyles(changed, label: label);
  if (chosen != null) c.useDimStyle(chosen);
}

class _DimStyleDialog extends StatefulWidget {
  const _DimStyleDialog({required this.c});
  final CadViewController c;

  @override
  State<_DimStyleDialog> createState() => _DimStyleDialogState();
}

class _DimStyleDialogState extends State<_DimStyleDialog> {
  /// As they are now, by upper-case name.
  final _styles = <String, CadDimStyle>{};

  /// Upper-case names of those that were edited or added.
  final _changed = <String>{};
  late String _current;

  /// The one shown at first, when it stands for sizing to the text height.
  String? _automatic;

  /// Whether the last name typed for a new style belongs to another.
  bool _taken = false;

  CadDimStyle get _style => _styles[_current]!;

  @override
  void initState() {
    super.initState();
    final c = widget.c;
    for (final s in c.drawing.dimStyles.values) {
      // Those of referenced drawings belong to them.
      if (!s.name.contains('|')) _styles[s.name.toUpperCase()] = s;
    }
    var style = c.dimStyle;
    if (style == null || !_styles.containsKey(style.name.toUpperCase())) {
      // What dimensions are drawn with while there is no style.
      style = sizedDimStyle(
        c.drawing.dimStyle('Standard') ?? const CadDimStyle('Standard'),
        c.textHeight,
      );
      _styles[style.name.toUpperCase()] = style;
      _automatic = style.name.toUpperCase();
    }
    _current = style.name.toUpperCase();
  }

  void _set(Map<int, Object> values) => setState(() {
    _styles[_current] = _style.withValues(values);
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
      _styles[key] = CadDimStyle(name, _style.values);
      _changed.add(key);
      _current = key;
      _taken = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final s = _style;
    Widget number(String label, int code, {bool zero = true}) => _Field(
      // Another style starts the field afresh.
      key: ValueKey((_current, code)),
      label: label,
      value: _plain(s.number(code)),
      number: true,
      onChanged: (v) {
        final n = double.tryParse(v);
        if (n != null && n.isFinite && (n > 0 || zero && n == 0)) {
          _set({code: n});
        }
      },
    );
    final (prefix, suffix) = _around(s);
    void around(String prefix, String suffix) =>
        _set({CadDimVar.post: prefix.isEmpty ? suffix : '$prefix<>$suffix'});
    final level = s.flag(CadDimVar.levelInside);
    final place = s.integer(CadDimVar.textAbove);
    final ticks = s.number(CadDimVar.tickSize) > 0;
    final block = ticks ? '' : s.arrowBlock(second: false);

    return AlertDialog(
      title: Text(l.dimStyles),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Choice<String>(
                      label: l.dimStyle,
                      value: _current,
                      items: {
                        for (final MapEntry(:key, :value) in _styles.entries)
                          key: value.name,
                      },
                      error: _taken ? l.dimStyleTaken : null,
                      onChanged: (v) => setState(() {
                        _current = v;
                        _taken = false;
                      }),
                    ),
                  ),
                  IconButton(
                    tooltip: l.dimStyleNew,
                    icon: const Icon(Icons.add),
                    onPressed: _add,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Preview(style: s, drawing: widget.c.drawing),
              _Pair(
                number(l.dimTextHeight, CadDimVar.textHeight, zero: false),
                number(l.dimArrowSize, CadDimVar.arrowSize),
              ),
              _Pair(
                _Choice<int>(
                  label: l.dimDecimals,
                  value: s.integer(CadDimVar.decimals).clamp(0, 8),
                  items: {for (var i = 0; i <= 8; i++) i: '$i'},
                  onChanged: (v) => _set({CadDimVar.decimals: v}),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(l.dimTrailingZeros),
                  // Bit 8 leaves them out.
                  value: s.integer(CadDimVar.zeros) & 8 == 0,
                  onChanged: (v) => _set({
                    CadDimVar.zeros:
                        s.integer(CadDimVar.zeros) & ~8 | (v ? 0 : 8),
                  }),
                ),
              ),
              _Pair(
                _Field(
                  key: ValueKey((_current, 'prefix')),
                  label: l.dimPrefix,
                  value: prefix,
                  onChanged: (v) => around(v, _around(_style).$2),
                ),
                _Field(
                  key: ValueKey((_current, 'suffix')),
                  label: l.dimSuffix,
                  value: suffix,
                  onChanged: (v) => around(_around(_style).$1, v),
                ),
              ),
              _Pair(
                number(l.dimScale, CadDimVar.scale),
                number(l.dimFactor, CadDimVar.lengthFactor, zero: false),
              ),
              _Pair(
                _Choice<String>(
                  label: l.dimArrowheads,
                  value: ticks ? '/' : block,
                  items: {
                    '': l.dimArrow,
                    '/': l.dimTick,
                    // One the drawing brought along.
                    if (block.isNotEmpty) block: block,
                  },
                  onChanged: (v) => _set({
                    CadDimVar.tickSize: v == '/' ? _tick(s) : 0.0,
                    if (v.isEmpty) ...{
                      CadDimVar.block: '',
                      CadDimVar.separateArrows: 0,
                    },
                  }),
                ),
                _Choice<int>(
                  label: l.dimTextPlace,
                  value: place == 0 || place == 4 ? place : 1,
                  items: {
                    1: l.dimTextAbove,
                    0: l.dimTextInLine,
                    4: l.dimTextBelow,
                  },
                  onChanged: (v) => _set({CadDimVar.textAbove: v}),
                ),
              ),
              _Pair(
                _Choice<bool>(
                  label: l.dimTextTurn,
                  value: level,
                  items: {false: l.dimTextAlong, true: l.dimTextLevel},
                  onChanged: (v) => _set({
                    CadDimVar.levelInside: v ? 1 : 0,
                    CadDimVar.levelOutside: v ? 1 : 0,
                  }),
                ),
                const SizedBox.shrink(),
              ),
              _Pair(
                number(l.dimLineGap, CadDimVar.extensionOffset),
                number(l.dimLinePast, CadDimVar.extensionPast),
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
            // Automatic sizing goes on until a style is chosen or changed.
            _current == _automatic && !_changed.contains(_current)
                ? null
                : _style.name,
            [for (final key in _changed) _styles[key]!],
          )),
          child: Text(l.ok),
        ),
      ],
    );
  }

  /// Ticks as long as the arrows they replace.
  static double _tick(CadDimStyle s) => s.arrowSize > 0 ? s.arrowSize : 1;

  /// The text before and after the measurement.
  static (String, String) _around(CadDimStyle s) {
    final post = s.string(CadDimVar.post);
    final at = post.indexOf('<>');
    return at < 0
        ? ('', post)
        : (post.substring(0, at), post.substring(at + 2));
  }

  /// [v] without zeros that say nothing. Typed values keep the period in
  /// every language.
  static String _plain(double v) =>
      v.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
}

/// A length and an angle dimension in [style], as large as fits.
class _Preview extends StatefulWidget {
  const _Preview({required this.style, required this.drawing});
  final CadDimStyle style;

  /// Has the arrowheads and text styles that [style] names.
  final CadDrawing drawing;

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  late CadViewController _c = _make();

  CadViewController _make() {
    const p = CadEntityProps();
    final s = widget.style;
    // In proportion to the text, whatever the drawing's size. The number
    // is the same for every scale.
    final h = s.textHeight * s.scale;
    final shown = s.withValues({
      CadDimVar.lengthFactor: s.number(CadDimVar.lengthFactor) / h,
    });
    CadVec3 v(double x, double y) => CadVec3(x * h, y * h);
    return CadViewController(
      CadDrawing(
        units: widget.drawing.units,
        blocks: widget.drawing.blocks,
        textStyles: widget.drawing.textStyles,
        modelSpace: [
          for (final (a, b) in [
            (v(0, 0), v(20.25, 0)),
            (v(20.25, 0), v(14, 7)),
            (v(14, 7), v(0, 7)),
            (v(0, 7), v(0, 0)),
          ])
            CadLine(p, start: a, end: b),
          ?newLinearDimension(
            p,
            p1: v(0, 0),
            p2: v(20.25, 0),
            at: v(0, -4),
            direction: 0,
            style: shown,
          ),
          ?newLinearDimension(
            p,
            p1: v(0, 0),
            p2: v(0, 7),
            at: v(-4, 0),
            direction: 1.5707963267948966,
            style: shown,
          ),
        ],
      ),
      editable: false,
    );
  }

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
            height: 170,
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

/// Two settings side by side.
class _Pair extends StatelessWidget {
  const _Pair(this.first, this.second);
  final Widget first, second;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      children: [
        Expanded(child: first),
        const SizedBox(width: 16),
        Expanded(child: second),
      ],
    ),
  );
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.error,
  });
  final String label;
  final String? error;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      errorText: error,
      isDense: true,
    ),
    child: DropdownButton<T>(
      isExpanded: true,
      isDense: true,
      underline: const SizedBox.shrink(),
      value: value,
      items: [
        for (final MapEntry(:key, :value) in items.entries)
          DropdownMenuItem(
            value: key,
            child: Text(value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    ),
  );
}

/// A text or number that applies as it is typed, for the preview.
class _Field extends StatefulWidget {
  const _Field({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.number = false,
  });
  final String label, value;
  final bool number;
  final ValueChanged<String> onChanged;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late final _text = TextEditingController(text: widget.value);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    keyboardType: widget.number
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    inputFormatters: widget.number
        ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
        : null,
    decoration: InputDecoration(labelText: widget.label, isDense: true),
    onChanged: widget.onChanged,
  );
}

/// The choice of dimension style in the Properties palette: that of the
/// selected [dimensions], or with none the one new dimensions get.
class DimStyleRow extends StatelessWidget {
  const DimStyleRow({
    super.key,
    required this.controller,
    this.dimensions = const [],
  });
  final CadViewController controller;
  final List<CadDimension> dimensions;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final l = appL10n(context);
    final names = {for (final d in dimensions) d.style.name.toUpperCase()};
    final current = dimensions.isEmpty ? c.dimStyle?.name : null;
    final shown = dimensions.isEmpty
        ? current ?? ''
        : names.length == 1
        ? dimensions.first.style.name
        : null;
    return Row(
      children: [
        Expanded(
          child: DropdownButton<String>(
            isExpanded: true,
            isDense: true,
            underline: const SizedBox.shrink(),
            value: shown?.toUpperCase(),
            hint: Text(l.varies),
            items: [
              for (final MapEntry(:key, :value) in {
                if (shown == '') '': l.dimStyleAuto,
                for (final s in c.drawing.dimStyles.values)
                  s.name.toUpperCase(): s.name,
                // Named by a dimension and never defined.
                if (shown != null && shown != '') shown.toUpperCase(): shown,
              }.entries)
                DropdownMenuItem(
                  value: key,
                  child: Text(value, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: c.editable ? (v) => _choose(v ?? '', l) : null,
          ),
        ),
        if (c.editable)
          IconButton(
            tooltip: l.dimStyleEdit,
            visualDensity: CadDensity.of(context).tight,
            icon: const Icon(Icons.tune, size: 18),
            onPressed: () => editDimStylesDialog(context, c),
          ),
      ],
    );
  }

  void _choose(String name, AppLocalizations l) {
    final style = controller.drawing.dimStyle(name);
    if (style == null) return;
    if (dimensions.isEmpty) {
      controller.useDimStyle(style.name);
    } else {
      controller.replaceEntities({
        for (final d in dimensions) d: restyleDimension(d, style),
      }, label: l.dimStyle);
    }
  }
}
