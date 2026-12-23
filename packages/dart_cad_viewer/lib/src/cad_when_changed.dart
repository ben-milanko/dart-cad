import 'package:flutter/widgets.dart';

/// Builds again when [value] differs from what it was, however often
/// [listenable] tells of a change.
///
/// A `CadViewController` tells of everything, such as another selection, and
/// most bars show only little of it. [value] is all that [builder] reads: a
/// record is handy, as it compares by its fields.
class CadWhenChanged<T> extends StatefulWidget {
  const CadWhenChanged({
    super.key,
    required this.listenable,
    required this.value,
    required this.builder,
  });

  final Listenable listenable;
  final T Function() value;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<CadWhenChanged<T>> createState() => _CadWhenChangedState<T>();
}

class _CadWhenChangedState<T> extends State<CadWhenChanged<T>> {
  late T _value;

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_changed);
  }

  @override
  void didUpdateWidget(CadWhenChanged<T> old) {
    super.didUpdateWidget(old);
    if (old.listenable == widget.listenable) return;
    old.listenable.removeListener(_changed);
    widget.listenable.addListener(_changed);
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (widget.value() != _value) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _value = widget.value());
  }
}
