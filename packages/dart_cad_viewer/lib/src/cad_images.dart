import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Longest side a picture is decoded at. Scans can be far bigger than any
/// screen, and than the textures some devices allow.
const _maxSide = 4096;

/// Pixels all of a drawing's pictures may take together (4 bytes each).
const _maxPixels = 64 * 1024 * 1024;

/// Decodes [files] one after another, giving each to [onImage] as it is
/// ready, or null when it can't be decoded. Stops when that returns false.
/// Big pictures come out smaller than they are.
Future<void> decodeCadImages(
  Map<String, Uint8List> files,
  bool Function(String file, ui.Image? image) onImage, {
  int maxSide = _maxSide,
  int maxPixels = _maxPixels,
}) async {
  var pixels = maxPixels, left = files.length;
  for (final MapEntry(key: file, value: bytes) in files.entries.toList()) {
    ui.Image? image;
    try {
      // The codec takes over the buffer.
      final codec = await ui.instantiateImageCodecWithSize(
        await ui.ImmutableBuffer.fromUint8List(bytes),
        getTargetSize: (w, h) {
          final k = math.min(
            maxSide / math.max(w, h),
            math.sqrt(pixels / left / (w * h)),
          );
          return k >= 1
              ? const ui.TargetImageSize()
              : ui.TargetImageSize(
                  width: math.max(1, (w * k).floor()),
                  height: math.max(1, (h * k).floor()),
                );
        },
      );
      image = (await codec.getNextFrame()).image;
      codec.dispose();
    } catch (_) {
      // Not a picture, a damaged one, or a format the platform lacks.
    }
    if (image != null) pixels -= image.width * image.height;
    left--;
    if (!onImage(file, image)) return;
  }
}
