import 'dart:typed_data';

import 'package:cad_scan/cad_scan.dart';

void main() {
  final bytes = Uint8List.fromList(
    '0 0 0\n10 0 0\n10 20 0\n0 20 0\n'.codeUnits,
  );
  final scan = readScan(bytes, CadScanFormat.xyz);
  print(scan.pointCount);
}
