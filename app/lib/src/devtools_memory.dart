/// The memory the app takes, and what it runs on; unknown in a browser.
library;

export 'devtools_memory_stub.dart'
    if (dart.library.io) 'devtools_memory_io.dart';
