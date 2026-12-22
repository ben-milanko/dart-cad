import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:pdf_cos/pdf_cos.dart';
import 'package:pdf_document/pdf_document.dart';

/// The pictures of a document. Each goes in once however often it shows,
/// JPEG files as they are.
class PdfImageSet {
  PdfImageSet(this._files, this._add);

  /// See `CadDrawing.images`.
  final Map<String, Uint8List> _files;
  final CosReference Function(CosObject object) _add;

  final _decoded = <String, PdfEmbeddableImage?>{};
  final _names = <(String, int, int), String>{};

  /// Resources, by the names the pages use.
  final xObjects = CosDictionary({});
  final states = CosDictionary({});

  /// Files that weren't supplied or aren't JPEG or PNG.
  final missing = <String>{};

  /// Resource name of the picture [r] shows; null when there is none.
  String? nameOf(CadRaster r) {
    final image = _decoded.putIfAbsent(r.file, () {
      try {
        if (_files[r.file] case final bytes?) {
          return PdfEmbeddableImage.decode(bytes);
        }
      } catch (_) {
        // A damaged file, or another format.
      }
      missing.add(r.file);
      return null;
    });
    if (image == null) return null;
    return _names.putIfAbsent((r.file, r.brightness, r.contrast), () {
      final object = image.toXObject(_add);
      if (r.brightness != 50 || r.contrast != 50) {
        // The same line as the viewer's: what black and white come out as.
        final c = r.contrast / 50;
        final low = 128 / 255 * (1 - c) + (r.brightness - 50) / 50;
        final gray =
            (object.dictionary['ColorSpace'] as CosName).value == 'DeviceGray';
        object.dictionary['Decode'] = CosArray([
          for (var i = 0; i < (gray ? 1 : 3); i++) ...[
            CosReal(low),
            CosReal(low + c),
          ],
        ]);
      }
      final name = 'I${_names.length}';
      xObjects[name] = _add(object);
      return name;
    });
  }

  /// Name of the graphics state that fades a picture of [opacity] (out of 255)
  /// by [fade] percent and, for [gray], takes only its lightness.
  String stateOf(int fade, int opacity, {required bool gray}) {
    fade = fade.clamp(0, 100);
    final name = '${gray ? 'L' : 'F'}$fade${opacity < 255 ? 'A$opacity' : ''}';
    states[name] ??= CosDictionary({
      'ca': CosReal((1 - fade / 100) * opacity / 255),
      'BM': CosName(gray ? 'Luminosity' : 'Normal'),
    });
    return name;
  }
}
