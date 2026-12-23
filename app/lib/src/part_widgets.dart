import 'package:cad_model/cad_model.dart' show CadViewStyle;
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'agent/person_only.dart';
import 'dock.dart';
import 'dock_layout.dart';
import 'notices.dart';
import 'preferences.dart';
import 'property_grid.dart';
import 'shortcuts.dart';
import 'view_styles.dart';

/// Asks before dropping an unsaved part, of the drawing [name] if given. True
/// to go ahead.
Future<bool> askDiscard(BuildContext context, [String? name]) async {
  final l = appL10n(context);
  final ok = await PersonOnly.ask(
    'Discard the changes to the part?',
    () => showDialog<bool>(
      context: context,
      builder: (context) => CadAlertDialog(
        title: Text(l.discardTitle),
        content: name == null ? null : Text(l.discardBody(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.discard),
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}

/// The page around a 3D part: its view and standard directions, undo, a
/// file menu, and a panel beside the view, or below it on a phone.
class PartScaffold extends StatefulWidget {
  const PartScaffold({
    super.key,
    required this.title,
    required this.view,
    required this.message,
    required this.onUndo,
    required this.onRedo,
    required this.onSave,
    required this.onOpen,
    required this.menu,
    required this.panel,
    this.toolbar,
    this.hint,
    this.footer,
    this.onTap,
    this.contextItems,
    this.keeps = false,
  });

  final String title;
  final CadPartController view;

  /// Whether the drawing gets the part on going back.
  final bool keeps;

  /// What went wrong last, shown over the view.
  final String? message;
  final VoidCallback? onUndo, onRedo;
  final VoidCallback onSave, onOpen;
  final List<Widget> menu;
  final Widget panel;

  /// Tools above the view.
  final Widget? toolbar;

  /// What to do in the view, for a tool that waits for it.
  final String? hint;

  /// Controls over the bottom of the view.
  final Widget? footer;

  /// See [CadPartView.onTap].
  final ValueChanged<Offset>? onTap;

  /// What a right-click at a place in the view offers besides undo and the
  /// standard views.
  final List<Widget> Function(Offset at)? contextItems;

  @override
  State<PartScaffold> createState() => _PartScaffoldState();
}

class _PartScaffoldState extends State<PartScaffold> {
  final _menu = GlobalKey<CadContextMenuState>();

  /// The [PartScaffold.message] that was read.
  String? _dismissed;

  static const _styleKey = 'partStyle';
  late final _preferences = Preferences.of(context);
  late final _dock = DockLayout(
    key: 'dockPart',
    preferences: _preferences,
    defaults: const {
      DockSide.end: [
        ['part'],
      ],
    },
  );

  @override
  void initState() {
    super.initState();
    final style = _preferences.getEnum(_styleKey, CadViewStyle.values);
    if (style != null) widget.view.style = style;
    widget.view.addListener(_keepStyle);
  }

  @override
  void didUpdateWidget(PartScaffold old) {
    super.didUpdateWidget(old);
    if (old.message != widget.message) _dismissed = null;
    if (old.view == widget.view) return;
    old.view.removeListener(_keepStyle);
    widget.view.addListener(_keepStyle);
  }

  @override
  void dispose() {
    widget.view.removeListener(_keepStyle);
    _dock.dispose();
    super.dispose();
  }

  void _keepStyle() => _preferences.setEnum(_styleKey, widget.view.style);

  static List<(String, OrbitCamera)> _views(AppLocalizations l) => [
    (l.sheetView3d, const OrbitCamera()),
    (l.sheetViewTop, OrbitCamera.top),
    (l.sheetViewFront, OrbitCamera.front),
    (l.sheetViewRight, OrbitCamera.right),
  ];

  void _open(Offset local, Offset global) {
    final l = appL10n(context);
    final view = widget.view;
    final own = widget.contextItems?.call(local) ?? const [];
    _menu.currentState?.open(global, [
      ...own,
      if (own.isNotEmpty) const CadMenuDivider(),
      CadMenuItem(
        l.undo,
        widget.onUndo,
        icon: Icons.undo,
        shortcut: platformShortcut(LogicalKeyboardKey.keyZ),
      ),
      CadMenuItem(
        l.redo,
        widget.onRedo,
        icon: Icons.redo,
        shortcut: platformShortcut(LogicalKeyboardKey.keyZ, shift: true),
      ),
      const CadMenuDivider(),
      CadMenuItem(l.zoomExtents, view.fit, icon: Icons.fit_screen),
      for (final (label, camera) in _views(l))
        CadMenuItem(label, () => view.fit(camera)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final PartScaffold(
      :title,
      :view,
      :onUndo,
      :onRedo,
      :onSave,
      :menu,
      :panel,
      :footer,
      :onTap,
    ) = widget;
    final l = appL10n(context);
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final dark = theme.brightness == Brightness.dark;
    final message = widget.message;
    final panels = [
      DockPanel(id: 'part', title: l.propertiesTab, builder: (_) => panel),
    ];

    final stack = Stack(
      children: [
        Positioned.fill(
          child: CadPartView(
            controller: view,
            background: theme.colorScheme.surfaceContainerLowest,
            edgeColor: dark ? const Color(0xFF0B1118) : const Color(0xFF1B2733),
            onTap: onTap,
            onContextMenu: _open,
          ),
        ),
        PositionedDirectional(
          top: 8,
          start: 8,
          end: 8,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: FloatingBar(
              children: [
                for (final (label, camera) in _views(l))
                  TextButton(
                    style: compactButton(context),
                    onPressed: () => view.fit(camera),
                    child: Text(label),
                  ),
                ListenableBuilder(
                  listenable: view,
                  builder: (context, _) => ViewStyleMenu(
                    style: view.style,
                    onChanged: (s) => view.style = s,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.hint case final text?)
          PositionedDirectional(
            top: 48,
            start: 16,
            end: 16,
            child: Center(
              child: Material(
                color: theme.colorScheme.inverseSurface,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    text,
                    style: TextStyle(color: theme.colorScheme.onInverseSurface),
                  ),
                ),
              ),
            ),
          ),
        if (footer != null)
          PositionedDirectional(bottom: 8, start: 16, end: 16, child: footer),
        Positioned.fill(
          child: NoticeLayer(
            problem: message == _dismissed ? null : message,
            onDismiss: () => setState(() => _dismissed = message),
            lift: footer == null ? 0 : 48,
          ),
        ),
        Positioned.fill(
          child: CadContextMenu(key: _menu, child: const SizedBox.expand()),
        ),
      ],
    );

    void undo() => onUndo?.call();
    void redo() => onRedo?.call();
    return CallbackShortcuts(
      bindings: {
        ...undoShortcuts(undo, redo),
        ...onShortcut(LogicalKeyboardKey.keyS, onSave),
        ...onShortcut(LogicalKeyboardKey.keyO, widget.onOpen),
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            IconButton(
              tooltip: tipWithShortcut(l.undo, LogicalKeyboardKey.keyZ),
              icon: const Icon(Icons.undo),
              onPressed: onUndo,
            ),
            IconButton(
              tooltip: tipWithShortcut(
                l.redo,
                LogicalKeyboardKey.keyZ,
                shift: true,
              ),
              icon: const Icon(Icons.redo),
              onPressed: onRedo,
            ),
            MenuAnchor(
              menuChildren: menu,
              builder: (context, menu, _) => IconButton(
                tooltip: l.fileMenu,
                icon: const Icon(Icons.folder_open),
                onPressed: () => menu.isOpen ? menu.close() : menu.open(),
              ),
            ),
            if (wide) DockMenuButton(layout: _dock, panels: panels),
            const SizedBox(width: 8),
            Tooltip(
              message: widget.keeps ? l.partFinishTip : '',
              child: FilledButton(
                onPressed: () => Navigator.maybePop(context),
                child: Text(l.sketchFinish),
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: Column(
          children: [
            if (widget.toolbar case final tools?) ...[
              tools,
              const Divider(height: 1),
            ],
            Expanded(
              child: wide
                  ? DockArea(
                      layout: _dock,
                      sideWidth: CadDensity.of(context).dense ? 290 : 360,
                      panels: panels,
                      child: stack,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: stack),
                        const Divider(height: 1),
                        Expanded(child: panel),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Around what is in a panel but isn't a [PanelRow] or a tile.
EdgeInsets panelInsets(BuildContext context) {
  final sizes = CadDensity.of(context);
  return sizes.dense
      ? EdgeInsets.fromLTRB(sizes.padding, 6, sizes.padding, 8)
      : const EdgeInsets.fromLTRB(16, 4, 16, 8);
}

/// Something on or off: a tick box for a mouse, a switch for a finger.
class OnOffTile extends StatelessWidget {
  const OnOffTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.contentPadding,
    this.dense,
  });

  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;

  @override
  Widget build(BuildContext context) => CadDensity.of(context).dense
      ? CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: contentPadding,
          title: title,
          subtitle: subtitle,
          value: value,
          onChanged: onChanged == null ? null : (v) => onChanged!(v!),
        )
      : SwitchListTile(
          dense: dense,
          contentPadding: contentPadding,
          title: title,
          subtitle: subtitle,
          value: value,
          onChanged: onChanged,
        );
}

/// An entry of [PartScaffold.menu].
class PartMenuItem extends StatelessWidget {
  const PartMenuItem(
    this.icon,
    this.label,
    this.onPressed, {
    super.key,
    this.shortcut,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// Only shown, with Cmd or Ctrl: the page listens for the keys.
  final LogicalKeyboardKey? shortcut;

  @override
  Widget build(BuildContext context) => MenuItemButton(
    leadingIcon: Icon(icon, size: 18),
    shortcut: shortcut == null ? null : platformShortcut(shortcut!),
    onPressed: onPressed,
    child: Text(label),
  );
}

/// A heading in a part's panel.
class PanelHeader extends StatelessWidget {
  const PanelHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => CadDensity.of(context).dense
      ? PropertyHeading(text)
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        );
}

/// A label with a value or control beside it.
class PanelRow extends StatelessWidget {
  const PanelRow(this.label, this.child, {super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => PropertyRow(label, child, share: 5 / 9);
}

/// A setting that is on or off, changed by a click anywhere on its label too.
class PanelToggle extends StatelessWidget {
  const PanelToggle(
    this.label,
    this.value,
    this.onChanged, {
    super.key,
    this.share = 5 / 9,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// See [PropertyRow.share].
  final double share;

  @override
  Widget build(BuildContext context) => PropertyRow(
    label,
    OnOff(value: value, onChanged: onChanged),
    share: share,
    onLabelTap: () => onChanged(!value),
  );
}

/// A number to edit. Give it a key that changes with what it belongs to.
class PanelNumber extends StatelessWidget {
  const PanelNumber(
    this.label,
    this.value,
    this.onSubmit, {
    super.key,
    this.autofocus = false,
    this.formula,
    this.onFormula,
  });

  final String label;

  /// See [NumberField.value].
  final double? value;
  final ValueChanged<double> onSubmit;

  /// See [NumberField.formula].
  final String? formula;
  final ValueChanged<String>? onFormula;

  /// See [NumberField.autofocus].
  final bool autofocus;

  @override
  Widget build(BuildContext context) => PanelRow(
    label,
    NumberField(
      label: label,
      value: value,
      onSubmit: onSubmit,
      autofocus: autofocus,
      formula: formula,
      onFormula: onFormula,
      boxed: false,
    ),
  );
}

/// A number that commits on Enter or when focus leaves.
class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.label,
    required this.value,
    required this.onSubmit,
    this.autofocus = false,
    this.formula,
    this.onFormula,
    this.boxed = true,
  });

  final String label;

  /// Null when what it is for has different ones: a new number is then for
  /// all of them.
  final double? value;
  final ValueChanged<double> onSubmit;

  /// What [value] is calculated from. It takes the number's place while the
  /// field has the focus.
  final String? formula;

  /// Called with anything typed that isn't a number, and with a number too
  /// when that takes the place of a [formula]. Null when only numbers will
  /// do.
  final ValueChanged<String>? onFormula;

  /// Whether it draws a box, where no [PropertyRow] does.
  final bool boxed;

  /// Takes the focus when it appears, with the number selected.
  final bool autofocus;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final _text = TextEditingController(text: _shown);
  final _scroll = ScrollController();
  final _focus = FocusNode();

  /// Up to four decimals, without trailing zeros. A period in every
  /// language, like the other fields a value is typed in.
  String get _shown {
    if (widget.formula case final f? when _focus.hasFocus) return f;
    final s = widget.value?.toStringAsFixed(4) ?? '';
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) {
        _commit();
      } else if (widget.formula != null) {
        _show();
      }
    });
    if (widget.autofocus) {
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
      // Clicking the canvas asks for the focus too, and later than a plain
      // autofocus.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(NumberField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus || old.formula != widget.formula) {
      _show();
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show() {
    _text.text = _shown;
    // A long formula scrolls the field, and it would stay so.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_focus.hasFocus && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  void _commit() {
    final text = _text.text.trim();
    if (text == (widget.formula ?? _shown)) {
      _show();
      return;
    }
    final v = double.tryParse(text);
    final onFormula = widget.onFormula;
    if (onFormula != null &&
        text.isNotEmpty &&
        (v == null || widget.formula != null)) {
      onFormula(text);
    } else if (v != null && v.isFinite) {
      widget.onSubmit(v);
    }
    // Refused, or not a number: back to what the part has.
    if (mounted) _show();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    scrollController: _scroll,
    focusNode: _focus,
    textDirection: TextDirection.ltr,
    keyboardType: widget.onFormula == null
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    autocorrect: false,
    inputFormatters: [
      if (widget.onFormula == null)
        FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
    ],
    style: Theme.of(context).textTheme.bodyMedium,
    decoration:
        (!widget.boxed && CadDensity.of(context).dense
                ? propertyField(context)
                : const InputDecoration(isDense: true))
            .copyWith(
              hintText: widget.value == null ? appL10n(context).varies : null,
              prefix: widget.formula == null
                  ? null
                  : Tooltip(
                      message: widget.formula,
                      child: Text(
                        'ƒ ',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
            ),
    onSubmitted: (_) => _commit(),
  );
}

/// Asks for one of [choices], each with what it is called. Null when
/// cancelled.
Future<T?> askChoice<T>(
  BuildContext context, {
  required String title,
  required List<(String, T)> choices,
}) => showDialog<T>(
  context: context,
  builder: (context) {
    final sizes = CadDensity.of(context);
    return CadAlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 260,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (label, value) in choices)
                InkWell(
                  borderRadius: BorderRadius.circular(sizes.radius),
                  onTap: () => Navigator.pop(context, value),
                  child: Container(
                    constraints: BoxConstraints(minHeight: sizes.menuRow),
                    padding: EdgeInsets.symmetric(horizontal: sizes.padding),
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(label),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(appL10n(context).cancel),
        ),
      ],
    );
  },
);
