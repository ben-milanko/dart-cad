import 'dart:async';
import 'dart:math' as math;

import 'package:dart_pdf_tabs/dart_pdf_tabs.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'document_tab.dart';

/// The app's strings for the tab widgets.
DocumentTabsLabels tabLabels(BuildContext context) {
  final l = appL10n(context);
  return DocumentTabsLabels(
    untitled: l.untitled,
    closeTab: l.closeTab,
    openTab: l.openDrawing,
    viewAllTabs: l.viewAllTabs,
    openTabs: l.openTabs,
    tabs: l.tabs,
    selectTabs: l.selectTabs,
    searchTabs: l.searchTabs,
    clearTabSearch: l.clearTabSearch,
    noMatchingTabs: l.noMatchingTabs,
    closeSelectedTabs: l.closeSelectedTabs,
    tabsOpenCount: l.tabsOpenCount,
  );
}

/// What [tab] showed when it was last left, or an icon before that.
class TabPreview extends StatelessWidget {
  const TabPreview({super.key, required this.tab});
  final DocumentTab tab;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final image = tab.preview;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: ColoredBox(
          color: scheme.surface,
          child: image == null
              ? Center(
                  child: Icon(
                    tab.title.toLowerCase().endsWith('.pdf')
                        ? Icons.picture_as_pdf_outlined
                        : Icons.architecture,
                    size: 40,
                    color: scheme.onSurfaceVariant,
                  ),
                )
              : RawImage(image: image, fit: BoxFit.cover),
        ),
      ),
    );
  }
}

/// Wraps a tab of the strip: resting the mouse on it shows its whole name
/// and, unless it is the one on screen, what it holds; the middle button
/// closes it.
class HoverTab extends StatefulWidget {
  const HoverTab({
    super.key,
    required this.tab,
    required this.active,
    required this.onClose,
    this.onDrag,
    required this.child,
  });

  final DocumentTab tab;
  final bool active;
  final VoidCallback onClose;

  /// It is being dragged by the mouse, and dropped when [down] is false.
  /// True when that is outside the row, which is not for the row to handle.
  final bool Function(Offset at, {required bool down})? onDrag;
  final Widget child;

  @override
  State<HoverTab> createState() => _HoverTabState();
}

class _HoverTabState extends State<HoverTab> {
  static const _delay = Duration(milliseconds: 400);
  static const _width = 260.0, _margin = 8.0;

  Timer? _timer;

  // Not an OverlayPortal or a Tooltip: the tab is in a reorderable list,
  // which moves it while it lays out.
  OverlayEntry? _card;
  bool _middle = false, _drag = false;

  void _show() {
    final overlay = Overlay.of(context, rootOverlay: true);
    final box = context.findRenderObject();
    final over = overlay.context.findRenderObject();
    if (box is! RenderBox || over is! RenderBox) return;
    final at = box.localToGlobal(Offset.zero, ancestor: over);
    final left = at.dx + (box.size.width - _width) / 2;
    overlay.insert(
      _card = OverlayEntry(
        builder: (context) => Positioned(
          left: left.clamp(
            _margin,
            math.max(_margin, over.size.width - _width - _margin),
          ),
          top: at.dy + box.size.height + 4,
          width: _width,
          child: IgnorePointer(
            child: _Card(tab: widget.tab, preview: !widget.active),
          ),
        ),
      ),
    );
  }

  void _hide() {
    _timer?.cancel();
    _card?.remove();
    _card?.dispose();
    _card = null;
  }

  @override
  void didUpdateWidget(HoverTab old) {
    super.didUpdateWidget(old);
    if (old.tab != widget.tab || old.active != widget.active) _hide();
  }

  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => _timer = Timer(_delay, _show),
    onExit: (_) => _hide(),
    child: Listener(
      onPointerDown: (e) {
        _hide();
        _middle = e.buttons == kMiddleMouseButton;
        _drag =
            e.buttons == kPrimaryMouseButton &&
            e.kind == PointerDeviceKind.mouse;
      },
      onPointerMove: (e) {
        if (_drag) widget.onDrag?.call(e.position, down: true);
      },
      onPointerCancel: (_) => _drag = false,
      onPointerUp: (e) {
        final box = context.findRenderObject()! as RenderBox;
        if (_middle && box.size.contains(e.localPosition)) widget.onClose();
        _middle = false;
        if (_drag && (widget.onDrag?.call(e.position, down: false) ?? false)) {
          SliverReorderableList.maybeOf(context)?.cancelReorder();
        }
        _drag = false;
      },
      child: widget.child,
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.tab, required this.preview});
  final DocumentTab tab;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      key: const ValueKey('tab-card'),
      elevation: 8,
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (preview) ...[
              SizedBox(height: 170, child: TabPreview(tab: tab)),
              const SizedBox(height: 8),
            ],
            Text(tab.title, style: theme.textTheme.labelLarge),
            if (tab.path case final path?)
              Text(
                path,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
