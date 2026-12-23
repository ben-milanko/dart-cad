import 'dart:math' as math;

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One thing to pick in a [FilterDropdown].
class DropdownChoice<T> {
  const DropdownChoice(this.value, this.label, {this.leading});

  final T value;
  final String label;

  /// Before the label, such as the colour of a layer.
  final Widget? leading;
}

/// The app's dropdown: a list to pick from that is also a search field.
///
/// Opening it turns the value into a field, and typing there leaves the
/// choices that contain every word typed. The arrow keys, Page Up and Page
/// Down move through them, Enter picks and Escape closes. With the keyboard
/// on the closed dropdown, typing opens it. The list is as wide as its
/// longest label needs, not as the dropdown.
class FilterDropdown<T> extends StatefulWidget {
  const FilterDropdown({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
    this.hint,
    this.decoration,
    this.onText,
    this.tooltip,
  });

  final List<DropdownChoice<T>> choices;

  /// Of the [choices]; when none has it, [hint] shows.
  final T? value;

  /// Null when it can't be changed.
  final ValueChanged<T>? onChanged;
  final String? hint;

  /// A box and label around it, as text fields have in dialogs. Without,
  /// it is a plain value in a row.
  final InputDecoration? decoration;

  /// Takes what was typed when it is none of the labels, for values beyond
  /// the usual ones. False leaves the list open.
  final bool Function(String text)? onText;
  final String? tooltip;

  @override
  State<FilterDropdown<T>> createState() => _FilterDropdownState<T>();
}

class _FilterDropdownState<T> extends State<FilterDropdown<T>> {
  final _portal = OverlayPortalController();
  final _text = TextEditingController();
  final _field = FocusNode(debugLabel: 'dropdown filter');
  final _closed = FocusNode(debugLabel: 'dropdown');
  final _group = Object();
  ScrollController? _scroll;

  /// What had the keyboard before the list opened, and gets it back.
  FocusNode? _before;

  bool _open = false;
  bool _wasFocused = false;

  /// Moved with the arrows, so that Enter means the marked choice even
  /// where [FilterDropdown.onText] would take the text.
  bool _moved = false;
  int _marked = 0;
  double _listWidth = 0;
  List<DropdownChoice<T>> _shown = const [];

  bool get _enabled => widget.onChanged != null;

  DropdownChoice<T>? get _current {
    for (final c in widget.choices) {
      if (c.value == widget.value) return c;
    }
    return null;
  }

  double get _row => CadDensity.of(context).menuRow;

  @override
  void initState() {
    super.initState();
    _field.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(FilterDropdown<T> old) {
    super.didUpdateWidget(old);
    if (!_open) return;
    _shown = _matches(_text.text);
    _marked = _marked.clamp(0, math.max(0, _shown.length - 1));
  }

  @override
  void dispose() {
    _text.dispose();
    _field.dispose();
    _closed.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_field.hasFocus) {
      _wasFocused = true;
    } else if (_wasFocused && _open) {
      _close(restoreFocus: false);
    }
  }

  List<DropdownChoice<T>> _matches(String text) {
    final words = text.toLowerCase().split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    if (words.isEmpty) return widget.choices;
    return [
      for (final c in widget.choices)
        if (words.every(c.label.toLowerCase().contains)) c,
    ];
  }

  void _show([String typed = '']) {
    if (!_enabled || _open) return;
    _text.value = TextEditingValue(
      text: typed,
      selection: TextSelection.collapsed(offset: typed.length),
    );
    _before = FocusManager.instance.primaryFocus;
    _wasFocused = false;
    _moved = false;
    _shown = _matches(typed);
    final at = _shown.indexWhere((c) => c.value == widget.value);
    _marked = at < 0 ? 0 : at;
    _listWidth = _widest();
    _scroll?.dispose();
    // The value in use is in sight, with some of what comes before it.
    _scroll = ScrollController(
      initialScrollOffset: math.max(0, (_marked - 4) * _row),
    );
    setState(() => _open = true);
    _portal.show();
    // On a touch screen the keyboard would cover the list; a tap on the
    // field brings it.
    if (CadDensity.of(context).dense) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _open) _field.requestFocus();
      });
    }
  }

  void _close({bool restoreFocus = true}) {
    if (!_open) return;
    _portal.hide();
    setState(() => _open = false);
    if (restoreFocus) (_before ?? _closed).requestFocus();
    _before = null;
  }

  void _choose(DropdownChoice<T> c) {
    _close();
    if (c.value != widget.value) widget.onChanged?.call(c.value);
  }

  void _submit() {
    if (!_open) return;
    final text = _text.text.trim();
    if (widget.onText case final onText? when text.isNotEmpty && !_moved) {
      for (final c in widget.choices) {
        if (c.label.toLowerCase() == text.toLowerCase()) return _choose(c);
      }
      if (onText(text)) _close();
      return;
    }
    if (_shown.isNotEmpty) _choose(_shown[_marked]);
  }

  void _typed(String text) {
    setState(() {
      _shown = _matches(text);
      _moved = false;
      final q = text.trim().toLowerCase();
      // Of what is left, a name that starts so is meant most likely, and
      // then one with a word that does.
      int find(bool Function(String label) test) =>
          _shown.indexWhere((c) => test(c.label.toLowerCase()));
      var at = q.isEmpty
          ? _shown.indexWhere((c) => c.value == widget.value)
          : find((label) => label.startsWith(q));
      if (at < 0) {
        final word = RegExp('[^a-z0-9]${RegExp.escape(q)}');
        at = find((label) => label.contains(word));
      }
      _marked = math.max(0, at);
    });
    _reveal();
  }

  void _move(int by) {
    if (_shown.isEmpty) return;
    setState(() {
      _moved = true;
      _marked = (_marked + by).clamp(0, _shown.length - 1);
    });
    _reveal();
  }

  /// Scrolls the marked choice into sight.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final s = _scroll;
    if (!mounted || !_open || s == null || !s.hasClients) return;
    final p = s.position;
    final top = _marked * _row;
    if (top < p.pixels) {
      s.jumpTo(top);
    } else if (top + _row > p.pixels + p.viewportDimension) {
      s.jumpTo(math.min(top + _row - p.viewportDimension, p.maxScrollExtent));
    }
  });

  /// Room for the longest label beside its picture and tick.
  double _widest() {
    final sizes = CadDensity.of(context);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    final style = DefaultTextStyle.of(context).style.merge(_style);
    var widest = 0.0;
    for (final c in widget.choices) {
      painter
        ..text = TextSpan(text: c.label, style: style)
        ..layout();
      final leading = c.leading == null ? 0 : sizes.icon + sizes.gap;
      widest = math.max(widest, painter.width + leading);
    }
    painter.dispose();
    return widest + sizes.padding * 2 + sizes.icon + sizes.gap + 4;
  }

  TextStyle? get _style => Theme.of(context).textTheme.bodyMedium;

  KeyEventResult _openKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _move(1);
      case LogicalKeyboardKey.arrowUp:
        _move(-1);
      case LogicalKeyboardKey.pageDown:
        _move(10);
      case LogicalKeyboardKey.pageUp:
        _move(-10);
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        _submit();
      case LogicalKeyboardKey.escape:
        _close();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  KeyEventResult _closedKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent || _open || !_enabled) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed || keys.isAltPressed) {
      return KeyEventResult.ignored;
    }
    switch (e.logicalKey) {
      case LogicalKeyboardKey.enter ||
          LogicalKeyboardKey.numpadEnter ||
          LogicalKeyboardKey.space ||
          LogicalKeyboardKey.arrowDown ||
          LogicalKeyboardKey.arrowUp:
        _show();
        return KeyEventResult.handled;
    }
    final ch = e.character;
    if (ch == null || ch.isEmpty || ch.codeUnitAt(0) <= 0x20) {
      return KeyEventResult.ignored;
    }
    if (ch.codeUnitAt(0) == 0x7f) return KeyEventResult.ignored;
    _show(ch);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final current = _current;
    final label = current?.label ?? widget.hint ?? '';
    final faint = theme.colorScheme.onSurfaceVariant;
    final style = _style;

    final Widget value = _open
        ? Focus(
            canRequestFocus: false,
            onKeyEvent: _openKey,
            child: TextField(
              controller: _text,
              focusNode: _field,
              style: style,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration.collapsed(
                hintText: label,
                hintStyle: style?.copyWith(color: faint),
              ),
              onChanged: _typed,
              // Nothing else moves the keyboard: closing does.
              onEditingComplete: () {},
              onSubmitted: (_) => _submit(),
            ),
          )
        : Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style?.copyWith(
              color: current == null || !_enabled ? faint : null,
            ),
          );

    Widget child = Row(
      children: [
        if (!_open && current?.leading != null) ...[
          current!.leading!,
          SizedBox(width: sizes.dense ? 6 : 8),
        ],
        Expanded(child: value),
        Icon(
          _open ? Icons.arrow_drop_up : Icons.arrow_drop_down,
          size: sizes.dense ? 18 : 24,
          color: _enabled ? faint : theme.disabledColor,
        ),
      ],
    );
    child = widget.decoration == null
        ? ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: sizes.dense ? sizes.row : 32,
            ),
            child: child,
          )
        : InputDecorator(
            decoration: widget.decoration!,
            isFocused: _open || _closed.hasFocus,
            child: child,
          );
    child = InkWell(
      focusNode: _closed,
      canRequestFocus: _enabled,
      borderRadius: BorderRadius.circular(sizes.radius),
      onTap: !_enabled ? null : (_open ? _close : _show),
      child: child,
    );
    if (widget.tooltip case final tip? when !_open) {
      child = Tooltip(message: tip, child: child);
    }
    return TapRegion(
      groupId: _group,
      consumeOutsideTaps: _open,
      onTapOutside: (_) => _close(),
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: _portal,
        overlayChildBuilder: _list,
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _closedKey,
          child: child,
        ),
      ),
    );
  }

  Widget _list(BuildContext context, OverlayChildLayoutInfo info) {
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final anchor = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    final screen = info.overlaySize;
    const edge = 8.0, gap = 2.0;
    final insets = MediaQuery.viewInsetsOf(this.context).bottom;
    final below = screen.height - insets - anchor.bottom - gap - edge;
    final above = anchor.top - gap - edge;
    final wanted = math.max(1, _shown.length) * _row + 6;
    final most = math.min(wanted, _row * (sizes.dense ? 18 : 8) + 6);
    final down = below >= most || below >= above;
    final height = math.max(_row, math.min(most, down ? below : above));
    final width = math.min(
      math.max(anchor.width, _listWidth),
      screen.width - edge * 2,
    );
    final rtl = Directionality.of(this.context) == TextDirection.rtl;
    final left = (rtl ? anchor.right - width : anchor.left).clamp(
      edge,
      math.max(edge, screen.width - edge - width),
    );
    return Stack(
      children: [
        Positioned(
          left: left.toDouble(),
          width: width,
          top: down ? anchor.bottom + gap : null,
          bottom: down ? null : screen.height - anchor.top + gap,
          height: height,
          child: TapRegion(
            groupId: _group,
            child: Material(
              elevation: 6,
              color: theme.colorScheme.surfaceContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(sizes.radius),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: _shown.isEmpty
                  ? Center(
                      child: Text(
                        cadL10n(context).findNoMatches,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : Scrollbar(
                      controller: _scroll,
                      child: ListView.builder(
                        controller: _scroll,
                        primary: false,
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        itemExtent: _row,
                        itemCount: _shown.length,
                        itemBuilder: _item,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _item(BuildContext context, int i) {
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final c = _shown[i];
    return InkWell(
      canRequestFocus: false,
      onTap: () => _choose(c),
      child: ColoredBox(
        color: i == _marked
            ? theme.colorScheme.secondaryContainer
            : Colors.transparent,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sizes.padding),
          child: Row(
            children: [
              if (c.leading case final leading?) ...[
                SizedBox(
                  width: sizes.icon,
                  child: Center(child: leading),
                ),
                SizedBox(width: sizes.gap),
              ],
              Expanded(
                child: Text(
                  c.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style,
                ),
              ),
              if (c.value == widget.value) Icon(Icons.check, size: sizes.icon),
            ],
          ),
        ),
      ),
    );
  }
}
