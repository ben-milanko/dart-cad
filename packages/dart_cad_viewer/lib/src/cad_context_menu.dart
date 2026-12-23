import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a menu at the pointer when [child] is right-clicked, or from code
/// with [CadContextMenuState.open].
///
/// Its sizes come from the theme (see CadDensity).
class CadContextMenu extends StatefulWidget {
  const CadContextMenu({super.key, this.items, required this.child});

  /// Makes the items each time the menu opens. No menu when there are none.
  /// Null when it only opens from code.
  final List<Widget> Function()? items;

  final Widget child;

  @override
  State<CadContextMenu> createState() => CadContextMenuState();
}

class CadContextMenuState extends State<CadContextMenu> {
  final _menu = MenuController();
  List<Widget> _items = const [];

  bool get isOpen => _menu.isOpen;

  /// Opens a menu of [items] with its corner at [global].
  void open(Offset global, List<Widget> items) {
    if (items.isEmpty) return;
    final box = context.findRenderObject()! as RenderBox;
    setState(() => _items = items);
    _menu.open(position: box.globalToLocal(global));
  }

  /// Lets go of what the menu was for, unless it only closed to open again
  /// for another right-click.
  void _closed() => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (mounted && !isOpen) _items = const [];
  });

  @override
  Widget build(BuildContext context) {
    final make = widget.items;
    return MenuAnchor(
      controller: _menu,
      consumeOutsideTap: true,
      onClose: _closed,
      menuChildren: _items,
      child: make == null
          ? widget.child
          : GestureDetector(
              behavior: HitTestBehavior.translucent,
              onSecondaryTapUp: (d) => open(d.globalPosition, make()),
              child: widget.child,
            ),
    );
  }
}

/// A menu within a menu. Pointing at it opens it, and a click then leaves it
/// open, where a [SubmenuButton] would close again.
class CadSubmenu extends StatefulWidget {
  const CadSubmenu({
    super.key,
    this.icon,
    required this.items,
    required this.child,
  });

  final Widget? icon;
  final List<Widget> items;
  final Widget child;

  @override
  State<CadSubmenu> createState() => _CadSubmenuState();
}

class _CadSubmenuState extends State<CadSubmenu> {
  bool _open = false;

  /// It can close while the menu around it is being taken down.
  void _set(bool open) => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (mounted) setState(() => _open = open);
  });

  @override
  Widget build(BuildContext context) => AbsorbPointer(
    absorbing: _open,
    child: SubmenuButton(
      leadingIcon: SizedBox(width: 16, child: widget.icon),
      onOpen: () => _set(true),
      onClose: () => _set(false),
      menuChildren: widget.items,
      child: widget.child,
    ),
  );
}

/// An item of a [CadContextMenu].
class CadMenuItem extends StatelessWidget {
  const CadMenuItem(
    this.label,
    this.onPressed, {
    super.key,
    this.icon,
    this.leading,
    this.shortcut,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// A picture 16 pixels wide, in place of [icon].
  final Widget? leading;

  /// Only shown: the page has to listen for the keys.
  final MenuSerializableShortcut? shortcut;

  @override
  Widget build(BuildContext context) => MenuItemButton(
    leadingIcon: SizedBox(
      width: 16,
      child: leading ?? (icon == null ? null : Icon(icon, size: 16)),
    ),
    shortcut: shortcut,
    onPressed: onPressed,
    child: Text(label),
  );
}

/// A line between groups of items in a dense menu.
class CadMenuDivider extends StatelessWidget {
  const CadMenuDivider({super.key});

  @override
  Widget build(BuildContext context) => const Divider(height: 7);
}
