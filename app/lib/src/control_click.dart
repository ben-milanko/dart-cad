import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Makes a click with Control held a right-click on a Mac, as everywhere
/// else there. Flutter passes it on as a plain click.
class ControlClicks {
  /// The pointers that went down with Control held.
  final _pointers = <int>{};

  PointerEvent translate(PointerEvent e) {
    if (e is PointerDownEvent) {
      if (defaultTargetPlatform == TargetPlatform.macOS &&
          e.kind == PointerDeviceKind.mouse &&
          e.buttons == kPrimaryButton &&
          HardwareKeyboard.instance.isControlPressed) {
        _pointers.add(e.pointer);
      }
    } else if (e is PointerUpEvent || e is PointerCancelEvent) {
      _pointers.remove(e.pointer);
      return e;
    }
    return _pointers.contains(e.pointer) && e.buttons & kPrimaryButton != 0
        ? e.copyWith(buttons: e.buttons & ~kPrimaryButton | kSecondaryButton)
        : e;
  }
}

/// The app's binding: Flutter's, with [ControlClicks].
class DartCadBinding extends WidgetsFlutterBinding {
  /// Makes this the binding unless there is one, as in tests.
  static void ensureInitialized() {
    try {
      WidgetsBinding.instance;
    } catch (_) {
      DartCadBinding();
    }
  }

  final _controlClicks = ControlClicks();

  @override
  void handlePointerEvent(PointerEvent event) =>
      super.handlePointerEvent(_controlClicks.translate(event));
}
