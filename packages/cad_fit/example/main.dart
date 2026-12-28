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
