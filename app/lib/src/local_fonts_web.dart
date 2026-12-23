import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'local_fonts_stub.dart' show LocalFont;

export 'local_fonts_stub.dart' show LocalFont;

/// Of the Local Font Access API, which `package:web` leaves out as not every
/// browser has it.
extension type _FontData(JSObject _) implements JSObject {
  external String get family;
  external String get postscriptName;
  external String get style;
  external JSPromise<web.Blob> blob();
}

bool get hasLocalFonts => globalContext.has('queryLocalFonts');

Future<Uint8List?> readHostedFont(String file) async {
  final response = await web.window.fetch('fonts/$file'.toJS).toDart;
  if (!response.ok) return null;
  final buffer = await response.arrayBuffer().toDart;
  return Uint8List.view(buffer.toDart);
}

Future<List<LocalFont>> askLocalFonts() async {
  if (!hasLocalFonts) return const [];
  try {
    final found = await globalContext
        .callMethod<JSPromise<JSArray<_FontData>>>('queryLocalFonts'.toJS)
        .toDart;
    return [
      for (final f in found.toDart)
        (
          family: f.family,
          name: f.postscriptName,
          style: f.style,
          read: () async {
            final blob = await f.blob().toDart;
            final buffer = await blob.arrayBuffer().toDart;
            return Uint8List.view(buffer.toDart);
          },
        ),
    ];
  } catch (_) {
    return const []; // Refused, or not in a window the user looks at.
  }
}
