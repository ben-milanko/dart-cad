# cad_dgn

Read V7 or V8 design files. Pass attachment bytes by file name in `references` to include linked models. For V8 edits, check `canEncodeDgn` and the result of `encodeDgn`. Keep the original and check the copy in your target application.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_dgn
```

## Example

See the [full example](example/main.dart) for the Dart VM.

```dart
import 'dart:io';

import 'package:cad_dgn/cad_dgn.dart';

void main(List<String> args) {
  if (args.length != 1) {
    print('Pass the path to a DGN drawing.');
    return;
  }
  final bytes = File(args.single).readAsBytesSync();
  final drawing = readDgn(bytes);
  print(
    '${drawing.modelSpace.length} entities on ${drawing.layers.length} layers',
  );
  for (final diagnostic in drawing.diagnostics) {
    print(diagnostic);
  }
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
