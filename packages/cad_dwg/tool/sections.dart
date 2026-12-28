import 'dart:io';

import 'package:cad_dwg/src/r2004.dart';

void main(List<String> args) {
  final bytes = File(args[0]).readAsBytesSync();
  final s = R2004Sections.open(bytes);
  for (final n in s.names) {
    try {
      final d = s.section(n)!;
      print('$n ${d.length}');
    } catch (e, st) {
      print('$n FAIL $e ${st.toString().split('\n').take(2).join(' | ')}');
    }
  }
}
