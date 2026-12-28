# cad_graphics

Resolve layers, blocks, line styles and curves to drawing primitives. Render the list with your own backend or use dart_cad_viewer in Flutter. Rebuild after changing the drawing.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_graphics cad_model
```

## Example

See the [full example](example/main.dart).

```dart
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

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
  final display = CadDisplayListBuilder(drawing).buildModel();
  print(display.robustBounds());
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
