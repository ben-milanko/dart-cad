import 'dart:io';

import 'package:cad_dwg/src/r2007.dart';

void main(List<String> args) {
  final bytes = File(args[0]).readAsBytesSync();
  print('file length ${bytes.length}');
  print(r2007FileHeader(bytes));
}
