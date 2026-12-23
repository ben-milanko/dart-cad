/// The fonts of the computer a browser runs on, where the browser tells of
/// them (Chrome and Edge do, once the user agrees).
library;

export 'local_fonts_stub.dart'
    if (dart.library.js_interop) 'local_fonts_web.dart';
