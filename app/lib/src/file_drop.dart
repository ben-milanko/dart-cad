import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart' show XFile;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'windows.dart';

/// Takes files dropped on [child].
///
/// desktop_drop only knows the window its runner made. In a [window] of
/// [AppWindows] the runner reports drops itself, naming the window.
class FileDropTarget extends StatefulWidget {
  const FileDropTarget({
    super.key,
    this.window,
    required this.onEntered,
    required this.onExited,
    required this.onDropped,
    required this.child,
  });

  final AppWindow? window;
  final VoidCallback onEntered;
  final VoidCallback onExited;
  final ValueChanged<List<XFile>> onDropped;
  final Widget child;

  @override
  State<FileDropTarget> createState() => _FileDropTargetState();
}

class _FileDropTargetState extends State<FileDropTarget> {
  static const _channel = MethodChannel('dartcad/drop');
  static final _targets = <int, _FileDropTargetState>{};

  static Future<void> _handle(MethodCall call) async {
    final args = call.arguments as Map<Object?, Object?>;
    final target = _targets[args['window']]?.widget;
    switch (call.method) {
      case 'entered':
        target?.onEntered();
      case 'exited':
        target?.onExited();
      case 'dropped':
        target?.onDropped([
          for (final path in args['paths']! as List<Object?>)
            XFile(path! as String),
        ]);
    }
  }

  @override
  void initState() {
    super.initState();
    final handle = widget.window?.handle;
    if (handle == null) return;
    _targets[handle] = this;
    _channel
      ..setMethodCallHandler(_handle)
      ..invokeMethod<void>('accept', handle).catchError((_) {});
  }

  @override
  void dispose() {
    _targets.removeWhere((_, target) => target == this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.window != null
      ? widget.child
      : DropTarget(
          onDragEntered: (_) => widget.onEntered(),
          onDragExited: (_) => widget.onExited(),
          onDragDone: (details) => widget.onDropped(details.files),
          child: widget.child,
        );
}
