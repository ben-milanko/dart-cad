import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';

/// AutoCAD's command line: recent history, the current prompt with its
/// options, and an input that takes command names, coordinates and
/// values. Typing on the drawing lands here (see [CommandLineState.type]).
class CommandLine extends StatefulWidget {
  const CommandLine({
    super.key,
    required this.controller,
    this.onDone,
    this.onHistory,
  });

  final CadViewController controller;

  /// Called after input is submitted, so the host can give focus back to
  /// the drawing.
  final VoidCallback? onDone;

  /// Shows more or less of the history (F2) when the height comes from
  /// outside. Without it that is done here.
  final VoidCallback? onHistory;

  @override
  State<CommandLine> createState() => CommandLineState();
}

class CommandLineState extends State<CommandLine> {
  final _text = TextEditingController();
  final focus = FocusNode(debugLabel: 'command line');

  /// Shows more of the history than the last line (F2, or a click on it).
  bool _expanded = false;

  void _toggleHistory() => widget.onHistory != null
      ? widget.onHistory!()
      : setState(() => _expanded = !_expanded);

  CadViewController get _c => widget.controller;

  @override
  void dispose() {
    _text.dispose();
    focus.dispose();
    super.dispose();
  }

  /// Keys pressed while the drawing has focus: printable characters are
  /// typed here without moving focus (as in AutoCAD, the cursor stays in
  /// the drawing), and Backspace, Enter, Space and Escape edit or submit
  /// that text. Returns true when the key was used.
  bool handleKey(KeyEvent e) {
    final k = e.logicalKey;
    final text = _text.text;
    final inText = _c.takesText;
    if (k == LogicalKeyboardKey.f2) {
      _toggleHistory();
      return true;
    }
    if (k == LogicalKeyboardKey.backspace) {
      if (text.isEmpty) return false;
      _set(text.substring(0, text.length - 1));
      return true;
    }
    if (k == LogicalKeyboardKey.escape) {
      if (text.isEmpty) return false;
      _set('');
      return true;
    }
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      if (text.isEmpty && !inText) return false;
      _submit();
      return true;
    }
    if (k == LogicalKeyboardKey.space && !inText) {
      if (text.isEmpty) return false;
      _submit();
      return true;
    }
    final ch = e.character;
    if (ch == null || ch.isEmpty) return false;
    final code = ch.codeUnitAt(0);
    if (code < 0x20 || code == 0x7f) return false;
    _set(text + ch);
    return true;
  }

  /// Backspace held with another key while the drawing has focus: takes away
  /// a word or the whole line, with the keys that do so in a text field of
  /// the platform. Returns true when the key was used.
  bool handleErase(KeyEvent e) {
    if (e is KeyUpEvent ||
        e.logicalKey != LogicalKeyboardKey.backspace ||
        _text.text.isEmpty) {
      return false;
    }
    final keys = HardwareKeyboard.instance;
    final apple = switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.iOS => true,
      _ => false,
    };
    final word = apple ? keys.isAltPressed : keys.isControlPressed;
    final line = apple ? keys.isMetaPressed : keys.isAltPressed;
    final field = focus.context;
    if (word == line || field == null) return false;
    // As for the other keys, the end is where typing goes on.
    _set(_text.text);
    // The field's own actions, so that a word is the same with and without
    // the focus.
    Actions.invoke(
      field,
      word
          ? const DeleteToNextWordBoundaryIntent(forward: false)
          : const DeleteToLineBreakIntent(forward: false),
    );
    return true;
  }

  void _set(String t) {
    _text.value = TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }

  void _submit([String? value]) {
    final v = value ?? _text.text;
    _text.clear();
    _c.commandInput(v);
    widget.onDone?.call();
  }

  /// ZOOM's options that have a name of their own, to be typed in one go.
  static const _zooms = [
    ('Extents', 'ZE'),
    ('Previous', 'ZP'),
    ('Object', 'ZO'),
  ];

  /// Those of [_zooms] that start with what's typed.
  List<(String, String)> _zoomSuggestions(String t) {
    final q = t.trim().toUpperCase();
    if (q.isEmpty || _c.command != null || _zooming) return const [];
    return [
      for (final z in _zooms)
        if (z.$2.startsWith(q)) z,
    ];
  }

  /// Whether what is typed answers ZOOM, and so is no command.
  bool get _zooming => _c.tool == CadTool.zoomWindow;

  /// Command names matching what's typed, for the suggestion row.
  List<(String, String, String)> _suggestions(String t) {
    final q = t.trim().toUpperCase();
    if (q.isEmpty || _c.command != null || _zooming) return const [];
    return [
      for (final h in commandHelp)
        if (h.$1.startsWith(q) || (h.$2.isNotEmpty && h.$2.startsWith(q))) h,
    ].take(6).toList();
  }

  List<Widget> _historyItems() {
    final last = _c.lastCommand, l = appL10n(context);
    return [
      if (last != null && _c.command == null)
        CadMenuItem(l.repeatCommand(last), () {
          _c.runCommand(last);
          widget.onDone?.call();
        }, icon: Icons.replay),
      CadMenuItem(
        l.copyHistory,
        _c.history.isEmpty
            ? null
            : () =>
                  Clipboard.setData(ClipboardData(text: _c.history.join('\n'))),
        icon: Icons.content_copy,
      ),
    ];
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.f2) {
      _toggleHistory();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.escape) {
      _text.clear();
      _c.cancel();
      widget.onDone?.call();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.space && !_c.takesText) {
      _submit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    final mono = theme.textTheme.bodySmall?.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Menlo', 'Consolas', 'Courier'],
      color: scheme.onSurfaceVariant,
    );
    final measured = TextPainter(
      text: TextSpan(text: 'X', style: mono),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final line = measured.height;
    measured.dispose();
    return Material(
      color: scheme.surfaceContainerLow,
      child: ListenableBuilder(
        listenable: Listenable.merge([_c, _text]),
        builder: (context, _) {
          final running = _c.commandName;
          final strings = cadL10n(context), l = appL10n(context);
          final hist = _c.history;
          // Always one line, so that the drawing above stays put when the
          // first command starts. Until then it says what is open.
          final last = hist.isNotEmpty
              ? hist.last
              : [
                  l.appTitle,
                  if (_c.drawing.format != CadFormat.unknown)
                    describeDrawing(_c.drawing, strings),
                ].join(' · ');
          final prompt = running == null
              ? l.typeACommand
              : '$running  ${_c.commandPrompt}';
          final sugg = _suggestions(_text.text);
          final side = EdgeInsets.symmetric(horizontal: sizes.padding);
          final lines = SelectionArea(
            // Inside, as a selection has a menu of its own.
            child: CadContextMenu(
              items: _historyItems,
              child: ListView(
                reverse: true, // starts at the newest
                shrinkWrap: true,
                padding: side.copyWith(top: 3, bottom: 3),
                children: [for (final h in hist.reversed) Text(h, style: mono)],
              ),
            ),
          );
          return LayoutBuilder(
            builder: (context, box) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A panel gives it a height of its own, for the history to fill.
                if (box.hasBoundedHeight)
                  Expanded(
                    child: CadContextMenu(
                      items: _historyItems,
                      child: LayoutBuilder(
                        builder: (context, box) => Align(
                          alignment: Alignment.bottomCenter,
                          // Whole lines, so that none is cut in half.
                          child: SizedBox(
                            height: math.min(
                              box.maxHeight,
                              (math.max(0, box.maxHeight - 6) / line).floor() *
                                      line +
                                  6,
                            ),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: lines,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else if (_expanded)
                  CadContextMenu(
                    items: _historyItems,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: lines,
                    ),
                  )
                else
                  CadContextMenu(
                    items: _historyItems,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleHistory,
                      child: Padding(
                        padding: side.copyWith(top: 3, bottom: 3),
                        child: Text(
                          last,
                          style: mono,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                Container(
                  height: sizes.dense ? sizes.field + 2 : 36,
                  padding: side.copyWith(right: 4),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    border: Border(
                      top: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      children: [
                        Icon(
                          Icons.chevron_right,
                          size: sizes.icon,
                          color: scheme.primary,
                        ),
                        SizedBox(width: sizes.gap),
                        Expanded(
                          child: Focus(
                            onKeyEvent: _onKey,
                            child: TextField(
                              controller: _text,
                              focusNode: focus,
                              style: mono?.copyWith(color: scheme.onSurface),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: false,
                                border: InputBorder.none,
                                contentPadding: sizes.dense
                                    ? EdgeInsets.zero
                                    : null,
                                hintText: prompt,
                                hintStyle: running == null
                                    ? mono
                                    : mono?.copyWith(color: scheme.onSurface),
                                prefixText:
                                    running == null || _text.text.isEmpty
                                    ? null
                                    : '${_c.commandPrompt}: ',
                                prefixStyle: mono,
                              ),
                              onSubmitted: (v) => _submit(v),
                            ),
                          ),
                        ),
                        // Options scroll rather than leave no room to type.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth * 0.65,
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final k in _c.commandOptions)
                                  CommandOption(
                                    keywordLabel(k, strings),
                                    onPressed: () => _submit(k),
                                  ),
                                for (final (option, name) in _zoomSuggestions(
                                  _text.text,
                                ))
                                  CommandOption(
                                    '${keywordLabel(option, strings)} ($name)',
                                    onPressed: () => _submit(name),
                                  ),
                                for (final (name, alias, _) in sugg)
                                  CommandOption(
                                    alias.isEmpty ? name : '$name ($alias)',
                                    tooltip: commandDescription(name, strings),
                                    onPressed: () => _submit(name),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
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

/// Something to click instead of typing it.
class CommandOption extends StatelessWidget {
  const CommandOption(
    this.label, {
    super.key,
    required this.onPressed,
    this.tooltip,
  });

  final String label;
  final String? tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    final button = Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Material(
        color: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(sizes.radius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          canRequestFocus: false,
          onTap: onPressed,
          child: SizedBox(
            height: sizes.dense ? 20 : 30,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: sizes.padding - 1),
              child: Center(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
