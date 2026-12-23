import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';

/// AutoCAD's command line: recent history, the current prompt with its
/// options, and an input that takes command names, coordinates and
/// values. Typing on the drawing lands here (see [CommandLineState.type]).
class CommandLine extends StatefulWidget {
  const CommandLine({super.key, required this.controller, this.onDone});

  final CadViewController controller;

  /// Called after input is submitted, so the host can give focus back to
  /// the drawing.
  final VoidCallback? onDone;

  @override
  State<CommandLine> createState() => CommandLineState();
}

class CommandLineState extends State<CommandLine> {
  final _text = TextEditingController();
  final focus = FocusNode(debugLabel: 'command line');

  /// Shows more of the history than the last two lines (F2, or a click on
  /// them).
  bool _expanded = false;

  void _toggleHistory() => setState(() => _expanded = !_expanded);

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
    final inText = _c.command?.acceptsText ?? false;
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

  /// Command names matching what's typed, for the suggestion row.
  List<(String, String, String)> _suggestions(String t) {
    final q = t.trim().toUpperCase();
    if (q.isEmpty || _c.command != null) return const [];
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
    if (e.logicalKey == LogicalKeyboardKey.space &&
        !(_c.command?.acceptsText ?? false)) {
      _submit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final mono = theme.textTheme.bodySmall?.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Menlo', 'Consolas', 'Courier'],
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: ListenableBuilder(
        listenable: Listenable.merge([_c, _text]),
        builder: (context, _) {
          final cmd = _c.command;
          final hist = _c.history;
          final recent = hist.length <= 2
              ? hist
              : hist.sublist(hist.length - 2);
          final prompt = cmd == null
              ? appL10n(context).typeACommand
              : '${cmd.name}  ${_c.commandPrompt}';
          final strings = cadL10n(context);
          final sugg = _suggestions(_text.text);
          return Padding(
            padding: sizes.dense
                ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
                : const EdgeInsets.fromLTRB(12, 4, 12, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CadContextMenu(
                  items: _historyItems,
                  child: _expanded
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 200),
                          child: SelectionArea(
                            child: ListView(
                              reverse: true, // starts at the newest
                              shrinkWrap: true,
                              children: [
                                for (final h in hist.reversed)
                                  Text(h, style: mono),
                              ],
                            ),
                          ),
                        )
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _toggleHistory,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Always two lines, so the drawing above doesn't
                              // shift as history fills.
                              for (var i = 0; i < 2 - recent.length; i++)
                                Text('', style: mono),
                              for (final h in recent)
                                Text(
                                  h,
                                  style: mono,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                ),
                SizedBox(
                  height: sizes.dense ? sizes.field : 32,
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      children: [
                        Icon(
                          Icons.chevron_right,
                          size: sizes.dense ? sizes.icon : 18,
                          color: theme.colorScheme.primary,
                        ),
                        Expanded(
                          child: Focus(
                            onKeyEvent: _onKey,
                            child: TextField(
                              controller: _text,
                              focusNode: focus,
                              style: mono?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: sizes.dense
                                    ? EdgeInsets.zero
                                    : null,
                                hintText: prompt,
                                hintStyle: mono,
                                prefixText: cmd == null || _text.text.isEmpty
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
                                if (cmd != null)
                                  for (final k in cmd.options)
                                    Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        start: 4,
                                      ),
                                      child: ActionChip(
                                        visualDensity: CadDensity.of(context)
                                            .tight,
                                        label: Text(keywordLabel(k, strings)),
                                        onPressed: () => _submit(k),
                                      ),
                                    ),
                                for (final (name, alias, _) in sugg)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      start: 4,
                                    ),
                                    child: Tooltip(
                                      message: commandDescription(
                                        name,
                                        strings,
                                      ),
                                      child: ActionChip(
                                        visualDensity: CadDensity.of(context)
                                            .tight,
                                        label: Text(
                                          alias.isEmpty
                                              ? name
                                              : '$name ($alias)',
                                        ),
                                        onPressed: () => _submit(name),
                                      ),
                                    ),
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
