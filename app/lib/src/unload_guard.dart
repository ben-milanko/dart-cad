/// Asks before the browser tab closes, reloads or leaves the page while
/// [unsaved] returns true. The browser shows its own dialog; pages can't
/// choose the text. Does nothing outside the browser. Returns a function
/// that removes the guard.
library;

export 'unload_guard_stub.dart'
    if (dart.library.js_interop) 'unload_guard_web.dart';
