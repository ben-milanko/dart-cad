import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import 'cad_density.dart';
import 'cad_l10n.dart';
import 'cad_view_controller.dart';

/// Finds text in the drawing: what to look for, how many matches there are,
/// and buttons (or Enter and Shift+Enter) to go through them. Show it while
/// [CadViewController.finding].
class CadFindBar extends StatefulWidget {
  const CadFindBar({super.key, required this.controller, this.onClosed});

  final CadViewController controller;

  /// Called after the bar closes, so the host can give focus back to the
  /// drawing.
  final VoidCallback? onClosed;

  @override
  State<CadFindBar> createState() => _CadFindBarState();
}

class _CadFindBarState extends State<CadFindBar> {
  late final _text = TextEditingController(text: _c.findQuery);
  final _focus = FocusNode(debugLabel: 'find text');
  int _request = -1;

  CadViewController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
    _changed();
  }

  @override
  void didUpdateWidget(CadFindBar old) {
    super.didUpdateWidget(old);
    if (old.controller == _c) return;
    old.controller.removeListener(_changed);
    _c.addListener(_changed);
    _text.text = _c.findQuery;
  }

  @override
  void dispose() {
    _c.removeListener(_changed);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Takes focus, with the text selected, each time finding is asked for.
  void _changed() {
    if (_c.findRequests == _request) return;
    _request = _c.findRequests;
    // After the frame: a command line that ran FIND gives focus to the
    // drawing first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focus.requestFocus();
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _close() {
    _c.closeFind();
    widget.onClosed?.call();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.escape:
        _close();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter
          when _text.value.composing.isCollapsed:
        HardwareKeyboard.instance.isShiftPressed
            ? _c.findPrevious()
            : _c.findNext();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = cadL10n(context);
    return Material(
      elevation: 3,
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 2, 2, 2),
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) {
            final n = _c.findMatches.length;
            final none = n == 0 && _c.findQuery.trim().isNotEmpty;
            final f = NumberFormat.decimalPattern(s.localeName);
            return Row(
              children: [
                const Icon(Icons.search, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Focus(
                    canRequestFocus: false,
                    onKeyEvent: _onKey,
                    child: TextField(
                      controller: _text,
                      focusNode: _focus,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: s.findHint,
                      ),
                      onChanged: (v) => _c.findQuery = v,
                      // The search key of an on-screen keyboard.
                      onEditingComplete: _c.findNext,
                    ),
                  ),
                ),
                if (none || n > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      none
                          ? s.findNoMatches
                          : '${f.format(_c.findIndex + 1)}/${f.format(n)}',
                      textDirection: none ? null : TextDirection.ltr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: none
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (final (tip, icon, go) in [
                  (
                    s.findPrevious,
                    Icons.keyboard_arrow_up,
                    n == 0 ? null : _c.findPrevious,
                  ),
                  (
                    s.findNext,
                    Icons.keyboard_arrow_down,
                    n == 0 ? null : _c.findNext,
                  ),
                  (s.findClose, Icons.close, _close),
                ])
                  IconButton(
                    tooltip: tip,
                    icon: Icon(icon, size: 20),
                    visualDensity: CadDensity.of(context).tight,
                    onPressed: go,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
