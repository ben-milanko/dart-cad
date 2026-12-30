import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'tools.dart';

/// AutoCAD's command line: recent history, the current prompt with its
/// options, and an input that takes command names, coordinates and
/// values. Typing on the drawing lands here (see [CommandLineState.type]).
class CommandLine extends StatefulWidget {
  const CommandLine({
    super.key,
    required this.controller,
    this.onDone,
    this.onHistory,
    this.compact = false,
  });

  final CadViewController controller;

  /// Below a phone drawing, outside the desktop docks.
  final bool compact;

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

  void _toggleHistory() {
    if (widget.compact && _c.history.isEmpty) return;
    if (widget.onHistory != null) {
      widget.onHistory!();
    } else {
      setState(() => _expanded = !_expanded);
    }
  }

  CadViewController get _c => widget.controller;
  late Listenable _inputListenable = Listenable.merge([
    _c.changes,
    _text,
    focus,
  ]);

  @override
  void didUpdateWidget(CommandLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      _inputListenable = Listenable.merge([_c.changes, _text, focus]);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    focus.dispose();
    super.dispose();
  }

  /// Which of what was typed before is shown, and what was being typed when
  /// Up was first pressed.
  int? _recalled;
  String _draft = '';

  /// Up and Down bring back what was typed before, as in AutoCAD. Shift
  /// leaves them to the drawing.
  bool _recall(KeyEvent e) {
    final up = e.logicalKey == LogicalKeyboardKey.arrowUp;
    if (e is KeyUpEvent ||
        !up && e.logicalKey != LogicalKeyboardKey.arrowDown ||
        HardwareKeyboard.instance.isShiftPressed) {
      return false;
    }
    final typed = _c.typed;
    var at = _recalled;
    // Changed since, so it is something new.
    if (at != null && typed.elementAtOrNull(at) != _text.text) at = null;
    if (at == null) {
      if (!up || typed.isEmpty) return true;
      _draft = _text.text;
      at = typed.length;
    }
    at += up ? -1 : 1;
    if (at < 0) return true;
    _recalled = at < typed.length ? at : null;
    _set(_recalled == null ? _draft : typed[at]);
    return true;
  }

  /// What was typed when Tab first completed it, and what it became.
  String _typedName = '', _completed = '';

  /// What to suggest commands for.
  String get _query => _completed.isNotEmpty && _text.text == _completed
      ? _typedName
      : _text.text;

  /// Tab puts the first suggestion on the line, and then the next ones;
  /// Shift+Tab goes back.
  bool _complete(KeyEvent e) {
    if (e is KeyUpEvent ||
        e.logicalKey != LogicalKeyboardKey.tab ||
        _text.text.isEmpty) {
      return false;
    }
    final query = _query;
    final names = [for (final (name, _, _) in _suggestions(query)) name];
    if (names.isEmpty) return true;
    final back = HardwareKeyboard.instance.isShiftPressed;
    final at = query == _text.text ? -1 : names.indexOf(_completed);
    final next = at < 0
        ? (back ? names.length - 1 : 0)
        : (at + (back ? -1 : 1)) % names.length;
    _typedName = query;
    _completed = names[next];
    _set(_completed);
    return true;
  }

  /// Keys pressed while the drawing has focus: printable characters are
  /// typed here without moving focus (as in AutoCAD, the cursor stays in
  /// the drawing), and Backspace, Enter, Space and Escape edit or submit
  /// that text. Returns true when the key was used.
  bool handleKey(KeyEvent e) {
    final k = e.logicalKey;
    final text = _text.text;
    final inText = _c.takesText;
    if (_recall(e) || _complete(e)) return true;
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
    _recalled = null;
    _c.keepTyped(v);
    // A series of coordinates should take one tap to start typing. A tap
    // on the drawing gives focus back to it for placing points by hand.
    final typing = focus.hasFocus && _touch;
    final accepted = _c.commandInput(v);
    if (typing && (!accepted || _c.commandName != null)) return;
    widget.onDone?.call();
  }

  bool get _touch => widget.compact || !CadDensity.of(context).dense;

  void _cancel() {
    _text.clear();
    _c.cancel();
    widget.onDone?.call();
  }

  void _insert(String symbol) {
    final v = _text.value;
    final range = v.selection.isValid
        ? v.selection
        : TextSelection.collapsed(offset: v.text.length);
    _text.value = v
        .replaced(range, symbol)
        .copyWith(
          selection: TextSelection.collapsed(
            offset: range.start + symbol.length,
          ),
          composing: TextRange.empty,
        );
    focus.requestFocus();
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

  static final _knownCommands = {for (final (name, _, _) in commandHelp) name};

  /// Command names matching what's typed, with their short names and what
  /// they do, for the suggestion row. What is typed in full comes first.
  List<(String, String, String)> _suggestions(String t) {
    final q = t.trim().toUpperCase();
    if (q.isEmpty || _c.command != null || _zooming) return const [];
    final strings = cadL10n(context);
    final exact = <(String, String, String)>[], others = [...exact];
    void offer(String name, String alias, String Function() help) {
      if (!name.startsWith(q) && (alias.isEmpty || !alias.startsWith(q))) {
        return;
      }
      (name == q || alias == q ? exact : others).add((name, alias, help()));
    }

    for (final (name, alias, _) in commandHelp) {
      offer(name, alias, () => commandDescription(name, strings));
    }
    // And what the app does itself.
    for (final t in tools.values) {
      final name = t.typed ?? t.command;
      if (_knownCommands.contains(name) || !_c.hostCommands.containsKey(name)) {
        continue;
      }
      offer(name, t.alias, () => t.labelIn(context));
    }
    return [...exact, ...others].take(6).toList();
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
    final keys = HardwareKeyboard.instance;
    if (!keys.isControlPressed &&
        !keys.isMetaPressed &&
        !keys.isAltPressed &&
        (_recall(e) || _complete(e))) {
      return KeyEventResult.handled;
    }
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.f2) {
      _toggleHistory();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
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
    final side = EdgeInsets.symmetric(horizontal: sizes.padding);
    final strings = cadL10n(context), l = appL10n(context);
    final compact = widget.compact;
    Widget historyPane({required bool bounded}) => CadWhenChanged(
      listenable: _c.changes,
      value: () => (
        _c.historyVersion,
        _c.lastCommand,
        _c.command == null,
        _c.drawing.format,
        _c.drawing.version,
        compact ? _c.commandName : null,
        compact ? _c.commandPrompt : null,
      ),
      builder: (context, _) {
        final hist = _c.history;
        Widget lines() => SelectionArea(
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
        if (compact) {
          final running = _c.commandName;
          final last = hist.lastOrNull;
          final expanded = _expanded && hist.isNotEmpty;
          final feedback =
              !expanded &&
              last != null &&
              (running == null || last != strings.historyCommand(running));
          if (!expanded && !feedback && running == null) {
            return const SizedBox.shrink();
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (expanded)
                Flexible(
                  flex: 3,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 180),
                    child: lines(),
                  ),
                ),
              if (running != null || feedback)
                Flexible(
                  child: InkWell(
                    onTap: _toggleHistory,
                    child: SingleChildScrollView(
                      reverse: true,
                      padding: side.copyWith(top: 4, bottom: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (feedback)
                            Text(
                              last,
                              style: mono,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (running != null)
                            Text(
                              '$running  ${_c.commandPrompt}',
                              style: mono?.copyWith(color: scheme.onSurface),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        }
        if (bounded) {
          return CadContextMenu(
            items: _historyItems,
            child: LayoutBuilder(
              builder: (context, box) => Align(
                alignment: Alignment.bottomCenter,
                // Whole lines, so that none is cut in half.
                child: SizedBox(
                  height: math.min(
                    box.maxHeight,
                    (math.max(0, box.maxHeight - 6) / line).floor() * line + 6,
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: lines(),
                  ),
                ),
              ),
            ),
          );
        }
        if (_expanded) {
          return CadContextMenu(
            items: _historyItems,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: lines(),
            ),
          );
        }
        // Always one line, so that the drawing above stays put when the
        // first command starts. Until then it says what is open.
        final last = hist.isNotEmpty
            ? hist.last
            : [
                l.appTitle,
                if (_c.drawing.format != CadFormat.unknown)
                  describeDrawing(_c.drawing, strings),
              ].join(' · ');
        return CadContextMenu(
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
        );
      },
    );

    final choices = CadWhenChanged(
      listenable: _inputListenable,
      value: () => (
        _c.commandName,
        _zooming,
        _c.commandOptions.join('\u0000'),
        _query,
        compact && focus.hasFocus && _c.takesPoint,
      ),
      builder: (context, _) {
        final running = _c.commandName;
        final sugg = _suggestions(_query);
        final options = <Widget>[
          for (final k in _c.commandOptions)
            CommandOption(
              keywordLabel(k, strings),
              onPressed: () => _submit(k),
            ),
          for (final (option, name) in _zoomSuggestions(_query))
            CommandOption(
              '${keywordLabel(option, strings)} ($name)',
              onPressed: () => _submit(name),
            ),
          for (final (name, alias, help) in sugg)
            CommandOption(
              alias.isEmpty ? name : '$name ($alias)',
              tooltip: help,
              onPressed: () => _submit(name),
            ),
          if (compact && focus.hasFocus && _c.takesPoint)
            for (final symbol in ['@', ',', '<', '-'])
              CommandOption(symbol, onPressed: () => _insert(symbol)),
        ];
        if (options.isEmpty) return const SizedBox.shrink();
        return TextFieldTapRegion(
          child: SingleChildScrollView(
            key: ValueKey((running, _c.commandPrompt)),
            scrollDirection: Axis.horizontal,
            child: Row(children: options),
          ),
        );
      },
    );
    Widget input(double width) => CadWhenChanged(
      listenable: _inputListenable,
      value: () => (
        _c.commandName,
        _c.commandPrompt,
        _c.commandName != null && _text.text.isNotEmpty,
        compact && _c.history.isEmpty,
        focus.hasFocus,
      ),
      builder: (context, _) {
        final running = _c.commandName;
        final prompt = running == null
            ? l.typeACommand
            : '$running  ${_c.commandPrompt}';
        final field = Focus(
          onKeyEvent: _onKey,
          child: TextField(
            controller: _text,
            focusNode: focus,
            style: mono?.copyWith(color: scheme.onSurface),
            autocorrect: false,
            enableSuggestions: false,
            smartDashesType: SmartDashesType.disabled,
            smartQuotesType: SmartQuotesType.disabled,
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              border: InputBorder.none,
              contentPadding: sizes.dense || compact ? EdgeInsets.zero : null,
              hintText: compact && running != null ? l.typeAValue : prompt,
              hintStyle: running == null
                  ? mono
                  : mono?.copyWith(color: scheme.onSurface),
              prefixText:
                  compact ||
                      running == null ||
                      _text.text.isEmpty ||
                      (_touch && MediaQuery.viewInsetsOf(context).bottom > 0)
                  ? null
                  : '${_c.commandPrompt}: ',
              prefixStyle: mono,
            ),
            selectAllOnFocus: false,
            // Let _submit decide when to dismiss the software keyboard.
            onEditingComplete: _touch ? () {} : null,
            onSubmitted: _submit,
          ),
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            children: [
              if (compact)
                IconButton(
                  tooltip: l.sheetHistory,
                  icon: Icon(
                    _expanded ? Icons.expand_more : Icons.history,
                    size: sizes.icon,
                  ),
                  onPressed: _c.history.isEmpty ? null : _toggleHistory,
                )
              else ...[
                SizedBox(width: sizes.padding),
                Icon(
                  Icons.chevron_right,
                  size: sizes.icon,
                  color: scheme.primary,
                ),
                SizedBox(width: sizes.gap),
              ],
              Expanded(child: field),
              if (!compact)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: width * (_touch ? 0.5 : 0.65),
                  ),
                  child: choices,
                ),
              if (_touch && focus.hasFocus)
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: Icon(Icons.keyboard_hide, size: sizes.icon),
                  onPressed: widget.onDone ?? focus.unfocus,
                ),
              if (_touch && (compact || running != null || focus.hasFocus)) ...[
                IconButton(
                  tooltip: l.enterKey,
                  color: scheme.primary,
                  icon: Icon(Icons.keyboard_return, size: sizes.icon),
                  onPressed: _submit,
                ),
                IconButton(
                  tooltip: l.cancel,
                  icon: Icon(Icons.close, size: sizes.icon),
                  onPressed: _cancel,
                ),
              ],
              if (!compact) const SizedBox(width: 4),
            ],
          ),
        );
      },
    );
    return Material(
      color: scheme.surfaceContainerLow,
      child: LayoutBuilder(
        builder: (context, box) {
          final height = compact
              ? math.min(box.maxHeight, kMinInteractiveDimension)
              : sizes.dense
              ? sizes.field + 2
              : sizes.row;
          // Leave at least one prompt line above the input in landscape.
          final roomForChoices = box.maxHeight - height >= sizes.row + line + 4;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (compact) ...[
                Flexible(child: historyPane(bounded: false)),
                if (roomForChoices) choices,
              ] else if (box.hasBoundedHeight)
                Expanded(child: historyPane(bounded: true))
              else
                historyPane(bounded: false),
              SizedBox(
                key: const ValueKey('input'),
                height: height,
                child: input(box.maxWidth),
              ),
            ],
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
            height: sizes.dense ? 20 : sizes.row,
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
