import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import 'preferences.dart';

/// A small bar over the drawing, in one of its corners or halfway along the
/// top or bottom. Its grip drags it to another of those, which is kept.
class CornerBar extends StatefulWidget {
  const CornerBar({
    super.key,
    required this.preferenceKey,
    required this.child,
    this.margin = 8,
    this.movable = true,
  });

  /// Where in [Preferences] its place is kept.
  final String preferenceKey;
  final Widget child;
  final double margin;

  /// Without a grip it is at the top start.
  final bool movable;

  @override
  State<CornerBar> createState() => _CornerBarState();
}

class _CornerBarState extends State<CornerBar> {
  static const _places = {
    'topStart': AlignmentDirectional.topStart,
    'topCenter': AlignmentDirectional.topCenter,
    'topEnd': AlignmentDirectional.topEnd,
    'bottomStart': AlignmentDirectional.bottomStart,
    'bottomCenter': AlignmentDirectional.bottomCenter,
    'bottomEnd': AlignmentDirectional.bottomEnd,
  };

  final _bar = GlobalKey();
  late final _preferences = Preferences.of(context);

  /// How far it has been dragged, while it is.
  Offset? _by;

  /// Its middle before that.
  Offset _center = Offset.zero;

  void _start() {
    final bar = _bar.currentContext!.findRenderObject()! as RenderBox;
    _center = bar.localToGlobal(
      bar.size.center(Offset.zero),
      ancestor: context.findRenderObject(),
    );
    setState(() => _by = Offset.zero);
  }

  void _drop() {
    final area = context.findRenderObject()! as RenderBox;
    final bar = _bar.currentContext!.findRenderObject()! as RenderBox;
    final at = _center + _by!;
    final direction = Directionality.of(context);
    double distance(AlignmentDirectional a) {
      final place = a
          .resolve(direction)
          .inscribe(bar.size, Offset.zero & area.size);
      return (place.center - at).distanceSquared;
    }

    final nearest = _places.entries.reduce(
      (a, b) => distance(a.value) <= distance(b.value) ? a : b,
    );
    setState(() => _by = null);
    _preferences.set(widget.preferenceKey, nearest.key);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _preferences.changesOf(widget.preferenceKey),
    builder: (context, child) {
      final scheme = Theme.of(context).colorScheme;
      final sizes = CadDensity.of(context);
      return Padding(
        padding: EdgeInsets.all(widget.margin),
        child: Align(
          alignment:
              (widget.movable
                  ? _places[_preferences.get<String>(widget.preferenceKey)]
                  : null) ??
              AlignmentDirectional.topStart,
          child: Transform.translate(
            offset: _by ?? Offset.zero,
            child: Row(
              key: _bar,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.movable)
                  MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (_) => _start(),
                      onPanUpdate: (d) => setState(() => _by = _by! + d.delta),
                      onPanEnd: (_) => _drop(),
                      onPanCancel: () => setState(() => _by = null),
                      child: Icon(
                        Icons.drag_indicator,
                        size: sizes.icon,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                Flexible(child: child!),
              ],
            ),
          ),
        ),
      );
    },
    child: widget.child,
  );
}
