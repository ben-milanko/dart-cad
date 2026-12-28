# cad_dxf

Read ASCII or binary DXF and write AutoCAD 2000 DXF. Use `encodeDxf` for file bytes or `writeDxf` for text. Inspect diagnostics for skipped objects.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_dxf cad_model
```

## Example

See the [full example](example/main.dart).

```dart
import 'package:cad_dxf/cad_dxf.dart';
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
  final bytes = encodeDxf(drawing);
  print(readDxf(bytes).modelSpace.length);
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
