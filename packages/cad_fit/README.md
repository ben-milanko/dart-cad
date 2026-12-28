# cad_fit

Recover a candidate sheet metal part from a scan. Inspect deviation and gaps before using the result. Tested on simulated scans, so verify dimensions on the original part.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_fit cad_scan
```

## Example

See the [full example](example/main.dart) for the Dart VM.

```dart
import 'dart:io';

import 'package:cad_fit/cad_fit.dart';
import 'package:cad_scan/cad_scan.dart';

void main(List<String> args) {
  if (args.length != 1) {
    print('Pass a sheet metal scan in PLY format.');
    return;
  }
  final scan = readScan(File(args.single).readAsBytesSync(), CadScanFormat.ply);
  try {
    final fit = fitSheetMetal(scan, const SheetFitOptions());
    print('${fit.bends.length} bends, ${fit.deviation.within(0.95)} at 95%');
  } on SheetFitException catch (error) {
    print(error);
  }
}
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
