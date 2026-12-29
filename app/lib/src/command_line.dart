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
  late Listenable _inputListenable = Listenable.merge([_c.changes, _text]);

  @override
  void didUpdateWidget(CommandLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      _inputListenable = Listenable.merge([_c.changes, _text]);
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
    final side = EdgeInsets.symmetric(horizontal: sizes.padding);
    final strings = cadL10n(context), l = appL10n(context);
    Widget historyPane({required bool bounded}) => CadWhenChanged(
      listenable: _c.changes,
      value: () => (
        _c.historyVersion,
        _c.lastCommand,
        _c.command == null,
        _c.drawing.format,
        _c.drawing.version,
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

    return Material(
      color: scheme.surfaceContainerLow,
      child: LayoutBuilder(
        builder: (context, box) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A panel gives it a height of its own, for the history to fill.
            if (box.hasBoundedHeight)
              Expanded(child: historyPane(bounded: true))
            else
              historyPane(bounded: false),
            Container(
              height: sizes.dense ? sizes.field + 2 : 36,
              padding: side.copyWith(right: 4),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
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
                        child: CadWhenChanged(
                          listenable: _inputListenable,
                          value: () {
                            final running = _c.commandName;
                            return (
                              running,
                              running == null ? null : _c.commandPrompt,
                              running != null && _text.text.isNotEmpty,
                            );
                          },
                          builder: (context, state) {
                            final (running, cmdPrompt, hasPrefix) = state;
                            final prompt = running == null
                                ? l.typeACommand
                                : '$running  $cmdPrompt';
                            return TextField(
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
                                prefixText: hasPrefix ? '$cmdPrompt: ' : null,
                                prefixStyle: mono,
                              ),
                              // Coming back from another window, one goes
                              // on where one was.
                              selectAllOnFocus: false,
                              onSubmitted: (v) => _submit(v),
                            );
                          },
                        ),
                      ),
                    ),
                    // Options scroll rather than leave no room to type.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.65,
                      ),
                      child: CadWhenChanged(
                        listenable: _inputListenable,
                        value: () => (
                          _c.commandName,
                          _zooming,
                          _c.commandOptions.join('\u0000'),
                          _query,
                        ),
                        builder: (context, _) {
                          final options = _c.commandOptions;
                          final zooms = _zoomSuggestions(_query);
                          final sugg = _suggestions(_query);
                          if (options.isEmpty &&
                              zooms.isEmpty &&
                              sugg.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final k in options)
                                  CommandOption(
                                    keywordLabel(k, strings),
                                    onPressed: () => _submit(k),
                                  ),
                                for (final (option, name) in zooms)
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
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
