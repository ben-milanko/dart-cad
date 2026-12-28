# cad_pdf

Export model space or layouts to a vector PDF. Check missing images and characters when a drawing uses external resources. Import PDF page content as editable entities at a chosen scale.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_pdf cad_model
```

## Example

See the [full example](example/main.dart).

```dart
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';

void main() {
  final drawing = CadDrawing(
    modelSpace: [
      const CadLine(
        CadEntityProps(),
        start: CadVec3(0, 0),
        end: CadVec3(120, 40),
      ),
    ],
  );
  final pdf = exportCadPdf(drawing);
  print('${pdf.pages.length} pages, ${pdf.bytes.length} bytes');
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
