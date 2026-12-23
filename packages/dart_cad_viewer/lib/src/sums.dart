import 'package:cad_solid/cad_solid.dart' show Formula, FormulaException;

/// What the sum [text] comes to, such as `1200/2-15` or `SQRT(2)*50`, or
/// null when it isn't one. Capitals don't matter, as everywhere on the
/// command line.
double? calculate(String text) {
  try {
    return Formula(text.toLowerCase())
        .value((name) => throw FormulaException('There is no $name'));
  } on FormulaException {
    return null;
  }
}

/// [v] as the command line tells it: without the digits that only come from
/// calculating in binary, as in 0.1 + 0.2.
String sumLabel(double v) =>
    double.parse(v.toStringAsPrecision(12))
        .toString()
        .replaceFirst(RegExp(r'\.0$'), '');

/// Works out the sums in a [typed] number or point, such as `1200/2-15`,
/// `@100+25,50*2` or `300/4<90/2`: the same with plain numbers, in full for
/// reading it and as [sumLabel] for showing it. Null when there is no sum in
/// it, or something that is neither.
({String plain, String shown})? workOutSums(String typed) {
  final plain = StringBuffer(), shown = StringBuffer();
  var start = 0;
  if (typed.startsWith('@')) {
    plain.write('@');
    shown.write('@');
    start = 1;
  }
  var found = false, depth = 0;
  for (var i = start; i <= typed.length; i++) {
    final end = i == typed.length;
    if (!end) {
      if (typed[i] == '(') depth++;
      if (typed[i] == ')') depth--;
      // A comma in brackets is between the numbers of min or max.
      if (depth > 0 || !',<'.contains(typed[i])) continue;
    }
    final part = typed.substring(start, i).replaceAll(RegExp(r'\s+'), ' ');
    final number = part.replaceAll(' ', '');
    if (double.tryParse(number) != null) {
      plain.write(number);
      shown.write(number);
    } else {
      final v = calculate(part);
      if (v == null) return null;
      found = true;
      plain.write(v);
      shown.write(sumLabel(v));
    }
    if (!end) {
      plain.write(typed[i]);
      shown.write(typed[i]);
    }
    start = i + 1;
  }
  return found ? (plain: '$plain', shown: '$shown') : null;
}
