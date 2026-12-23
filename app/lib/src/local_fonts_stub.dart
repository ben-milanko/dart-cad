import 'dart:typed_data';

/// A font that the browser has told of.
typedef LocalFont = ({
  String family,
  String name,
  String style,
  Future<Uint8List> Function() read,
});

/// Whether [askLocalFonts] can work here.
bool get hasLocalFonts => false;

/// Reads one of the fonts that the web version comes with (`web/fonts`).
Future<Uint8List?> readHostedFont(String file) async => null;

/// Asks the browser for the fonts, and it the user the first time. Call it
/// from a click. Empty when refused.
Future<List<LocalFont>> askLocalFonts() async => const [];
