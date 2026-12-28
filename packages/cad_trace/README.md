# cad_trace

Fit lines, arcs and circles to measured points or trace a flat part photographed on a marker sheet. Verify dimensions against the physical part before fabrication.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_trace
```

## Example

See the [full example](example/main.dart).

```dart
import 'package:cad_trace/cad_trace.dart';

void main() {
  final circle = fitCircle([
    (x: 5, y: 0),
    (x: 0, y: 5),
    (x: -5, y: 0),
    (x: 0, y: -5),
  ]);
  if (circle != null) print(circle.radius);
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
