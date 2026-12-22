import 'dart:js_interop';

import 'package:web/web.dart' as web;

void Function() guardUnload(bool Function() unsaved) {
  final listener = (web.BeforeUnloadEvent e) {
    if (!unsaved()) return;
    e.preventDefault();
    e.returnValue = 'unsaved'; // Older browsers only look at this.
  }.toJS;
  web.window.addEventListener('beforeunload', listener);
  return () => web.window.removeEventListener('beforeunload', listener);
}
