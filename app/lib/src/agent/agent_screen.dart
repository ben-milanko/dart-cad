import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../property_grid.dart';
import 'agent_access.dart';

/// Something to press, fill in or read on the screen.
class AgentControl {
  AgentControl._(this._node, this._data, this.box);

  final SemanticsNode _node;
  final SemanticsData _data;

  /// Where it is in the window.
  final Rect box;

  int get id => _node.id;

  /// What the row it is in is called, in a panel.
  String? row;

  String get label {
    final said = _data.label.trim();
    return said.isEmpty ? _data.tooltip.trim() : said;
  }

  bool get isEnabled => _data.flagsCollection.isEnabled != ui.Tristate.isFalse;

  /// Scrolled out of view.
  bool get isHidden => _data.flagsCollection.isHidden;

  bool get isField => _data.flagsCollection.isTextField;

  bool can(SemanticsAction action) => _data.hasAction(action);

  bool get isText =>
      !isField &&
      !_data.flagsCollection.isButton &&
      !can(SemanticsAction.tap) &&
      !can(SemanticsAction.increase) &&
      !can(SemanticsAction.longPress);

  String get kind {
    final f = _data.flagsCollection;
    return switch (_data.role) {
      _ when f.isTextField => 'field',
      _ when f.isSlider => 'slider',
      SemanticsRole.tab => 'tab',
      SemanticsRole.menuItem ||
      SemanticsRole.menuItemCheckbox ||
      SemanticsRole.menuItemRadio => 'menu item',
      _ when f.isToggled != ui.Tristate.none => 'switch',
      _ when f.isChecked != ui.CheckedState.none =>
        f.isInMutuallyExclusiveGroup ? 'radio' : 'checkbox',
      _ when isText => 'text',
      _ => 'button',
    };
  }

  /// Whether [words], in lower case, are in what it says.
  bool has(String words) =>
      label.toLowerCase().contains(words) ||
      (row?.toLowerCase().contains(words) ?? false) ||
      _data.value.toLowerCase().contains(words);

  Map<String, Object?> toJson(double scale) {
    final f = _data.flagsCollection;
    final value = _data.value.trim();
    return {
      'id': id,
      'kind': kind,
      if (label.isNotEmpty) 'label': label,
      'row': ?row,
      if (value.isNotEmpty || isField) 'value': f.isObscured ? '***' : value,
      if (_data.hint.isNotEmpty) 'hint': _data.hint,
      if (f.isChecked != ui.CheckedState.none)
        'on': f.isChecked == ui.CheckedState.isTrue
      else if (f.isToggled != ui.Tristate.none)
        'on': f.isToggled == ui.Tristate.isTrue,
      if (f.isSelected == ui.Tristate.isTrue) 'selected': true,
      if (f.isExpanded == ui.Tristate.isTrue) 'expanded': true,
      if (f.isFocused == ui.Tristate.isTrue) 'has_focus': true,
      if (!isEnabled) 'enabled': false,
      if (isHidden) 'scrolled_out': true,
      'box': [
        for (final v in [box.left, box.top, box.right, box.bottom])
          (v * scale).round(),
      ],
    };
  }
}

/// Reads what is on screen as a screen reader does, and works the pointer and
/// the keyboard, for what has no command: dialogs, panels, menus and pages.
///
/// Ordinary controls are here by themselves. One drawn by hand needs
/// [Semantics], as it does for people who can't see it.
class AgentScreen {
  SemanticsHandle? _handle;

  /// Has the app keep track of its controls from now on. It takes a frame.
  /// Their ids last as long as they are on screen.
  void open() => _handle ??= SemanticsBinding.instance.ensureSemantics();

  void close() {
    _handle?.dispose();
    _handle = null;
  }

  /// What is on screen in [window], from top to bottom. A dialog leaves out
  /// what is behind it.
  List<AgentControl> controls(AgentWindow window) {
    final root = _object(window).owner?.semanticsOwner?.rootSemanticsNode;
    if (root == null) return const [];
    final ratio = View.of(window.context).devicePixelRatio;
    final out = <AgentControl>[];
    void visit(SemanticsNode node, Matrix4 to) {
      if (node.isInvisible) return;
      final here = node.transform == null
          ? to
          : (to.clone()..multiply(node.transform!));
      final data = node.getSemanticsData();
      final whole = node.mergeAllDescendantsIntoThisNode;
      final box = MatrixUtils.transformRect(here, node.rect);
      final control = AgentControl._(
        node,
        data,
        Rect.fromLTRB(
          box.left / ratio,
          box.top / ratio,
          box.right / ratio,
          box.bottom / ratio,
        ),
      );
      // Something that only holds other things has no words of its own.
      if (control.label.isNotEmpty ||
          data.value.isNotEmpty ||
          !control.isText) {
        out.add(control);
      }
      if (whole) return;
      node.visitChildren((child) {
        visit(child, here);
        return true;
      });
    }

    visit(root, Matrix4.identity());
    return _named(out);
  }

  /// Without those that are the inside of another, such as a button in its
  /// tooltip, and with the names of rows.
  static List<AgentControl> _named(List<AgentControl> all) {
    final named = [
      for (final c in all)
        if (!c.isText && c.label.isNotEmpty) c,
    ];
    final rows = [
      for (final c in all)
        if (c._data.identifier == propertyLabel) c,
    ];
    bool same(Rect a, Rect b) {
      final both = a.intersect(b);
      if (both.width <= 0 || both.height <= 0) return false;
      final larger = math.max(a.width * a.height, b.width * b.height);
      return both.width * both.height > 0.6 * larger;
    }

    final out = [
      for (final c in all)
        if (c.isText ||
            c.isField ||
            c.label.isNotEmpty ||
            c._data.value.isNotEmpty ||
            // Nor what lies behind others, such as the drawing.
            !named.any(
              (n) => same(n.box, c.box) || c.box.contains(n.box.center),
            ))
          c,
    ];
    for (final c in out) {
      if (rows.contains(c) || c.box.height > 100) continue;
      final middle = c.box.center.dy;
      // The nearest label before it, on the left or, in Arabic, the right.
      AgentControl? nearest;
      double away(AgentControl r) =>
          math.max(c.box.left - r.box.right, r.box.left - c.box.right);
      for (final r in rows) {
        if (middle < r.box.top || middle > r.box.bottom || away(r) < -4) {
          continue;
        }
        if (nearest == null || away(r) < away(nearest)) nearest = r;
      }
      if (nearest != null && away(nearest) < 300) c.row = nearest.label;
    }
    return [
      for (final c in out)
        // The value says it.
        if (!rows.contains(c) || !out.any((o) => o.row == c.label)) c,
    ];
  }

  static RenderObject _object(AgentWindow window) =>
      window.context.findRenderObject()!;

  /// How large the window is.
  static Size sizeOf(AgentWindow window) => MediaQuery.sizeOf(window.context);

  void act(AgentControl control, SemanticsAction action, [Object? value]) =>
      control._node.owner?.performAction(control.id, action, value);

  /// The text field that is being typed in.
  static EditableTextState? get _typedIn {
    final at = FocusManager.instance.primaryFocus?.context;
    if (at == null || !at.mounted) return null;
    if (at case StatefulElement(:final EditableTextState state)) return state;
    return at.findAncestorStateOfType<EditableTextState>();
  }

  /// Puts [text] in the field that is being typed in, in place of what is
  /// there. Returns false when there is none.
  static bool type(String text) {
    final field = _typedIn;
    if (field == null || field.widget.readOnly) return false;
    field.userUpdateTextEditingValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
      SelectionChangedCause.keyboard,
    );
    return true;
  }

  // ---- The pointer

  /// Far from the numbers that real pointers get.
  static const _device = 0x0A6E7;
  static int _pointer = 0x0A6E7000;

  static const buttons = {
    'left': kPrimaryButton,
    'right': kSecondaryButton,
    'middle': kMiddleMouseButton,
  };

  /// Moves the pointer to [at], and presses there [count] times, or drags to
  /// [to]. With no [button] it only rests there. Presses no more once it has
  /// [ended].
  Future<void> point(
    AgentWindow window,
    Offset at, {
    Offset? to,
    int? button,
    int count = 1,
    Set<LogicalKeyboardKey> held = const {},
    required Future<void> Function() frame,
    required bool Function() ended,
  }) async {
    final view = View.of(window.context).viewId;
    final send = GestureBinding.instance.handlePointerEvent;
    int? down;
    const mouse = PointerDeviceKind.mouse;
    for (final key in held) {
      _key(key, down: true);
    }
    send(
      PointerAddedEvent(
        viewId: view,
        device: _device,
        kind: mouse,
        position: at,
      ),
    );
    send(
      PointerHoverEvent(
        viewId: view,
        device: _device,
        kind: mouse,
        position: at,
      ),
    );
    try {
      await frame();
      if (button == null) {
        // What shows under a resting pointer takes a moment.
        await Future<void>.delayed(const Duration(milliseconds: 600));
        await frame();
        return;
      }
      for (var i = 0; i < count && !ended(); i++) {
        final pointer = _pointer++;
        final start = DateTime.now();
        Duration now() =>
            Duration(microseconds: DateTime.now().microsecondsSinceEpoch);
        down = pointer;
        send(
          PointerDownEvent(
            viewId: view,
            timeStamp: now(),
            pointer: pointer,
            device: _device,
            kind: mouse,
            position: at,
            buttons: button,
          ),
        );
        var last = at;
        if (to != null) {
          const steps = 8;
          for (var s = 1; s <= steps; s++) {
            final next = Offset.lerp(at, to, s / steps)!;
            send(
              PointerMoveEvent(
                viewId: view,
                timeStamp: now(),
                pointer: pointer,
                device: _device,
                kind: mouse,
                position: next,
                delta: next - last,
                buttons: button,
              ),
            );
            last = next;
            await frame();
          }
        }
        send(
          PointerUpEvent(
            viewId: view,
            timeStamp: now(),
            pointer: pointer,
            device: _device,
            kind: mouse,
            position: last,
          ),
        );
        down = null;
        await frame();
        // Two presses closer together than this are taken for one.
        final passed = DateTime.now().difference(start);
        if (i + 1 < count && passed < kDoubleTapMinTime * 2) {
          await Future<void>.delayed(kDoubleTapMinTime * 2 - passed);
        }
      }
    } finally {
      if (down != null) {
        send(
          PointerCancelEvent(
            viewId: view,
            pointer: down,
            device: _device,
            kind: mouse,
            position: at,
          ),
        );
      }
      send(
        PointerRemovedEvent(
          viewId: view,
          device: _device,
          kind: mouse,
          position: to ?? at,
        ),
      );
      for (final key in held) {
        _key(key, down: false);
      }
    }
  }

  /// Turns the wheel at [at]: by [by] pixels, down and to the right.
  static void scroll(AgentWindow window, Offset at, Offset by) =>
      GestureBinding.instance.handlePointerEvent(
        PointerScrollEvent(
          viewId: View.of(window.context).viewId,
          device: _device,
          position: at,
          scrollDelta: by,
        ),
      );

  // ---- The keyboard

  static final modifiers = {
    'ctrl': LogicalKeyboardKey.controlLeft,
    'shift': LogicalKeyboardKey.shiftLeft,
    'alt': LogicalKeyboardKey.altLeft,
    'cmd': LogicalKeyboardKey.metaLeft,
  };

  static final keys = {
    'escape': LogicalKeyboardKey.escape,
    'enter': LogicalKeyboardKey.enter,
    'tab': LogicalKeyboardKey.tab,
    'space': LogicalKeyboardKey.space,
    'delete': LogicalKeyboardKey.delete,
    'backspace': LogicalKeyboardKey.backspace,
    'up': LogicalKeyboardKey.arrowUp,
    'down': LogicalKeyboardKey.arrowDown,
    'left': LogicalKeyboardKey.arrowLeft,
    'right': LogicalKeyboardKey.arrowRight,
    'home': LogicalKeyboardKey.home,
    'end': LogicalKeyboardKey.end,
    'pageup': LogicalKeyboardKey.pageUp,
    'pagedown': LogicalKeyboardKey.pageDown,
    for (var i = 1; i <= 12; i++)
      'f$i': LogicalKeyboardKey(LogicalKeyboardKey.f1.keyId + i - 1),
    for (final c in 'abcdefghijklmnopqrstuvwxyz0123456789'.split(''))
      c: LogicalKeyboardKey(c.codeUnitAt(0)),
  };

  static final _physical = {
    LogicalKeyboardKey.controlLeft: PhysicalKeyboardKey.controlLeft,
    LogicalKeyboardKey.shiftLeft: PhysicalKeyboardKey.shiftLeft,
    LogicalKeyboardKey.altLeft: PhysicalKeyboardKey.altLeft,
    LogicalKeyboardKey.metaLeft: PhysicalKeyboardKey.metaLeft,
  };

  /// Presses keys such as `escape` or `ctrl+shift+z`. Returns false when there
  /// is no such key.
  static bool press(String chord) {
    final names = chord.toLowerCase().split('+').map((n) => n.trim()).toList();
    final key = keys[names.removeLast()];
    final held = [for (final n in names) modifiers[n]];
    if (key == null || held.contains(null)) return false;
    // A field gets Enter from the system's text input, not from the keyboard.
    if (key == LogicalKeyboardKey.enter && held.isEmpty) {
      final field = _typedIn;
      if (field != null && field.widget.maxLines == 1) {
        field.performAction(
          field.widget.textInputAction ?? TextInputAction.done,
        );
        return true;
      }
    }
    for (final k in held) {
      _key(k!, down: true);
    }
    _key(key, down: true);
    _key(key, down: false);
    for (final k in held.reversed) {
      _key(k!, down: false);
    }
    return true;
  }

  static void _key(LogicalKeyboardKey key, {required bool down}) {
    // Made up where it doesn't matter, so as not to clash with a key that is
    // really down.
    final physical =
        _physical[key] ?? PhysicalKeyboardKey(0x1700000000 + key.keyId);
    // The way in for keys from the system, which reaches the shortcuts too.
    // Those marked synthesized are dealt with at once.
    // ignore: deprecated_member_use
    ServicesBinding.instance.keyEventManager.handleKeyData(
      ui.KeyData(
        timeStamp: Duration(
          microseconds: DateTime.now().microsecondsSinceEpoch,
        ),
        type: down ? ui.KeyEventType.down : ui.KeyEventType.up,
        physical: physical.usbHidUsage,
        logical: key.keyId,
        character: null,
        synthesized: true,
      ),
    );
  }
}
