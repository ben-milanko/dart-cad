import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:pdf_cos/pdf_cos.dart';
import 'package:pdf_document/pdf_document.dart';

const helveticaFont = PdfStandardFont.helvetica;

const plain = CadEntityProps();

CadLine line(
  double x0,
  double y0,
  double x1,
  double y1, [
  CadEntityProps props = plain,
]) => CadLine(props, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

/// A drawing in which a point is a unit, so that content streams can be
/// read: the page is [size] points square with its corner at the origin.
CadDrawing sheet(
  List<CadEntity> entities, {
  double size = 100,
  Map<String, CadLayer>? layers,
  List<CadEntity>? model,
  Map<String, CadBlock>? blocks,
  Map<String, CadTextStyle>? textStyles,
}) => CadDrawing(
  layers: layers,
  modelSpace: model,
  textStyles: textStyles,
  blocks: {
    '*Paper_Space': CadBlock(
      '*Paper_Space',
      entities: [
        // The first viewport is the sheet itself.
        const CadViewport(
          plain,
          center: CadVec3.zero,
          width: 1,
          height: 1,
          viewCenter: CadVec3.zero,
          viewHeight: 1,
        ),
        ...entities,
      ],
    ),
    ...?blocks,
  },
  layouts: [
    CadLayout(
      'Sheet',
      block: '*Paper_Space',
      unitsPerMm: 72 / 25.4,
      page: CadPageSetup(width: size * 25.4 / 72, height: size * 25.4 / 72),
    ),
  ],
);

/// The content of page [index].
String contentOf(CadPdfResult r, [int index = 0]) {
  final doc = PdfDocument.open(r.bytes);
  return latin1.decode(doc.page(index).contentBytes());
}

/// A TrueType font showing each of [runes] as the same box, 1 em wide, with
/// [extra] tables. One corner is a curve when [round].
Uint8List boxFont(
  List<int> runes, {
  Map<String, Uint8List> extra = const {},
  bool round = false,
}) {
  Uint8List words(List<int> w) {
    final b = ByteData(w.length * 2);
    for (final (i, v) in w.indexed) {
      b.setUint16(i * 2, v & 0xFFFF);
    }
    return b.buffer.asUint8List();
  }

  runes = [...runes]..sort();
  final glyph = words([
    1, 0, 0, 1000, 700, 3, 0, // one contour of 4 points, no instructions
    0x0101, round ? 0x0001 : 0x0101, // on the curve
    0, 1000, 0, (-1000), // x steps
    0, 0, 700, 0, // y steps
  ]);
  final n = runes.length;
  final segments = [for (final r in runes) (r, r, 1 - r), (0xFFFF, 0xFFFF, 1)];
  final cmap4 = [
    for (final s in segments) s.$2,
    0,
    for (final s in segments) s.$1,
    for (final s in segments) s.$3,
    for (final _ in segments) 0,
  ];
  final tables = <String, Uint8List>{
    'cmap': words([
      0, 1, 3, 1, 0, 12, //
      4, 14 + cmap4.length * 2, 0, segments.length * 2, 0, 0, 0, ...cmap4,
    ]),
    'glyf': glyph,
    'head': words([
      1, 0, 1, 0, 0, 0, 0x5F0F, 0x3CF5, 0, 1000, //
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1000, 700, 0, 8, 2, 0, 0,
    ]),
    'hhea': words([
      1,
      0,
      800,
      -200,
      0,
      1000,
      0,
      0,
      1000,
      1,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      1,
    ]),
    'hmtx': words([1000, 0, if (n > 0) 0]),
    'loca': words([0, 0, glyph.length ~/ 2]),
    'maxp': words([1, 0, 2, 4, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0]),
    ...extra,
  };
  final out = BytesBuilder();
  out.add(words([1, 0, tables.length, 0, 0, 0]));
  var at = 12 + tables.length * 16;
  for (final MapEntry(:key, :value) in tables.entries) {
    out
      ..add(latin1.encode(key))
      ..add(words([0, 0, at >> 16, at, 0, value.length]));
    at += (value.length + 3) & ~3;
  }
  for (final t in tables.values) {
    out
      ..add(t)
      ..add(Uint8List(-t.length & 3));
  }
  return out.takeBytes();
}

/// Subtypes of the fonts page [index] can use, by resource name.
Map<String, String> fontsOf(CadPdfResult r, [int index = 0]) {
  final doc = PdfDocument.open(r.bytes);
  final fonts =
      doc.cos.resolve(doc.page(index).resources['Font']) as CosDictionary;
  return {
    for (final MapEntry(:key, :value) in fonts.entries.entries)
      key: ((doc.cos.resolve(value) as CosDictionary)['Subtype'] as CosName)
          .value,
  };
}
