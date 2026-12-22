// Exports a DWG, DXF or DGN as PDF:
//   dart run tool/export_pdf.dart in.dwg out.pdf [font files...]
// The font files supply characters the standard PDF fonts don't have.
import 'dart:io';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';

void main(List<String> args) {
  final bytes = File(args[0]).readAsBytesSync();
  final drawing = switch (sniffCadFormat(bytes)) {
    CadFormat.dgnV7 || CadFormat.dgnV8 => readDgn(bytes),
    CadFormat.dwg => readDwg(bytes),
    _ => readDxf(bytes),
  };
  // Drawings name their pictures and SHX fonts; look beside the drawing.
  for (final f in File(args[0]).parent.listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last.toLowerCase();
    if (RegExp(r'\.(png|jpe?g)$').hasMatch(name)) {
      drawing.images[name] = f.readAsBytesSync();
    } else if (name.endsWith('.shx')) {
      drawing.fonts = {...drawing.fonts, name: f.readAsBytesSync()};
    }
  }
  final watch = Stopwatch()..start();
  final result = exportCadPdf(
    drawing,
    options: CadPdfOptions(
      title: args[0].split(Platform.pathSeparator).last,
      fallbackFonts: [for (final f in args.skip(2)) File(f).readAsBytesSync()],
    ),
  );
  File(args[1]).writeAsBytesSync(result.bytes);
  for (final p in result.pages) {
    stdout.writeln(
      '${p.layout?.name ?? 'Model'}: ${p.width.toStringAsFixed(1)} x '
      '${p.height.toStringAsFixed(1)} mm, 1 mm = '
      '${p.unitsPerMm.toStringAsPrecision(6)} units'
      '${p.layout?.page == null ? '' : ' (paper from the file)'}',
    );
  }
  stdout.writeln(
    '${result.bytes.length} bytes in ${watch.elapsedMilliseconds} ms'
    '${result.missingCharacters.isEmpty ? '' : ', no font for '
              '${result.missingCharacters.join(' ')}'}'
    '${result.missingImages.isEmpty ? '' : ', no picture for '
              '${result.missingImages.join(', ')}'}',
  );
}
