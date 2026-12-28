# cad_scan

Read STL, OBJ, PLY, LAS and XYZ data. Check the coordinate convention and units of your source before measuring or slicing. Compressed LAZ is unsupported.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_scan
```

## Example

See the [full example](example/main.dart).

```dart
import 'dart:typed_data';

import 'package:cad_scan/cad_scan.dart';

void main() {
  final bytes = Uint8List.fromList(
    '0 0 0\n10 0 0\n10 20 0\n0 20 0\n'.codeUnits,
  );
  final scan = readScan(bytes, CadScanFormat.xyz);
  print(scan.pointCount);
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
