// Turns the pages of a PDF into a DXF, pictures beside it:
//   dart run tool/import_pdf.dart in.pdf out.dxf [units per mm] [page]
import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:pdf_document/pdf_document.dart';

Future<void> main(List<String> args) async {
  final document = PdfDocument.open(File(args[0]).readAsBytesSync());
  final watch = Stopwatch()..start();
  final drawing = await importPdf(
    document,
    pages: args.length > 3 ? [int.parse(args[3]) - 1] : null,
    options: PdfImportOptions(
      unitsPerMm: args.length > 2 ? double.parse(args[2]) : 1,
      imagePrefix: File(args[1]).uri.pathSegments.last.split('.').first,
    ),
  );
  final kinds = <String, int>{};
  for (final e in drawing.modelSpace) {
    kinds.update('${e.runtimeType}', (n) => n + 1, ifAbsent: () => 1);
  }
  stdout
    ..writeln('${watch.elapsedMilliseconds} ms, $kinds')
    ..writeln('layers ${drawing.layers.keys.join(', ')}')
    ..writeln('scale on page 1: ${pdfPageScale(document.page(0))}');
  drawing.diagnostics.forEach(stdout.writeln);
  File(args[1]).writeAsBytesSync(encodeDxf(drawing));
  for (final MapEntry(:key, :value) in drawing.images.entries) {
    File.fromUri(File(args[1]).parent.uri.resolve(key)).writeAsBytesSync(value);
  }
}
