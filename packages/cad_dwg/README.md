# cad_dwg

Read AutoCAD R13 through the 2018 file format (AC1012–AC1032). Inspect diagnostics before relying on a recovered drawing. Earlier versions and DWG output are unsupported.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_dwg
```

## Example

See the [full example](example/main.dart) for the Dart VM.

```dart
import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';

void main(List<String> args) {
  if (args.length != 1) {
    print('Pass the path to a DWG drawing.');
    return;
  }
  final bytes = File(args.single).readAsBytesSync();
  final drawing = readDwg(bytes);
  print(
    '${drawing.modelSpace.length} entities on ${drawing.layers.length} layers',
  );
  for (final diagnostic in drawing.diagnostics) {
    print(diagnostic);
  }
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
