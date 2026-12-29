# cad_model

Build a drawing from layers, blocks, layouts and immutable entities. Use `sniffCadFormat` on bytes before choosing a reader. Coordinates are in drawing units.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_model
```

## Example

See the [full example](example/main.dart).

```dart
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
  print(drawing.modelSpace.single.runtimeType);
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
