# cad_solid

Build solids, sketches and sheet metal parts in Dart. Export STEP in millimetres, or supply the scale for your drawing units. Check flat patterns against your bend rules.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_solid
```

## Example

See the [full example](example/main.dart).

```dart
import 'package:cad_solid/cad_solid.dart';

void main() {
  final plate = boxSolid(120, 80, 2);
  final step = encodeStep([(name: 'Plate', solid: plate)]);
  print(step.split('\n').first);
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
