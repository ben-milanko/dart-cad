import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a menu at the pointer when [child] is right-clicked, or from code
/// with [CadContextMenuState.open].
///
/// The menu is as dense as desktop CAD programs have theirs: only a mouse
/// opens it.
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

  @override
  Widget build(BuildContext context) {
    final make = widget.items;
    return CadMenuDensity(
      child: MenuAnchor(
        controller: _menu,
        consumeOutsideTap: true,
        // Lets go of what the menu was for.
        onClose: () => _items = const [],
        menuChildren: _items,
        child: make == null
            ? widget.child
            : GestureDetector(
                behavior: HitTestBehavior.translucent,
                onSecondaryTapUp: (d) => open(d.globalPosition, make()),
                child: widget.child,
              ),
      ),
    );
  }
}

/// Makes the menus below it low and narrow, for more to fit.
class CadMenuDensity extends StatelessWidget {
  const CadMenuDensity({super.key, required this.child});
  final Widget child;

  static const _row = 26.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodySmall;
    return MenuButtonTheme(
      data: MenuButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, _row)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10),
          ),
          textStyle: WidgetStatePropertyAll(text),
          iconSize: const WidgetStatePropertyAll(16),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      child: MenuTheme(
        data: const MenuThemeData(
          style: MenuStyle(
            padding: WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 4)),
            visualDensity: VisualDensity.standard,
          ),
        ),
        child: child,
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

/// A line between groups of items in a dense menu.
class CadMenuDivider extends StatelessWidget {
  const CadMenuDivider({super.key});

  @override
  Widget build(BuildContext context) => const Divider(height: 7);
}
