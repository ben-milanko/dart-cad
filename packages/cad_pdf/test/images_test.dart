import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:pdf_cos/pdf_cos.dart';
import 'package:pdf_document/pdf_document.dart';
import 'package:test/test.dart';

import 'support.dart';

/// A PNG of one grey ([rgb] false) or coloured pixel.
Uint8List png({bool rgb = true}) {
  final out = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final body = [...latin1.encode(type), ...data];
    final head = ByteData(4)..setUint32(0, data.length);
    final tail = ByteData(4)..setUint32(0, getCrc32(body));
    out
      ..add(head.buffer.asUint8List())
      ..add(body)
      ..add(tail.buffer.asUint8List());
  }

  chunk('IHDR', [0, 0, 0, 1, 0, 0, 0, 1, 8, rgb ? 2 : 0, 0, 0, 0]);
  chunk(
    'IDAT',
    const ZLibEncoder().encodeBytes([
      0,
      ...rgb ? [255, 0, 0] : [99],
    ]),
  );
  chunk('IEND', const []);
  return out.takeBytes();
}

/// As much of a JPEG as says it is 1 by 1.
final jpeg = Uint8List.fromList([
  0xFF, 0xD8, 0xFF, 0xC0, 0, 17, 8, 0, 1, 0, 1, 3, //
  1, 0x11, 0, 2, 0x11, 0, 3, 0x11, 0, 0xFF, 0xD9,
]);

/// An image 40 by 20 points with its corner at (10, 30).
CadImage image(
  String path, {
  double x = 10,
  int brightness = 50,
  int contrast = 50,
  int fade = 0,
}) => CadImage(
  plain,
  path: path,
  position: CadVec3(x, 30),
  u: const CadVec3(40, 0),
  v: const CadVec3(0, 20),
  pixelWidth: 1,
  pixelHeight: 1,
  brightness: brightness,
  contrast: contrast,
  fade: fade,
);

CadPdfResult export(
  List<CadEntity> entities, {
  Map<String, Uint8List> files = const {},
  CadPdfOptions options = const CadPdfOptions(),
}) => exportCadPdf(sheet(entities)..images.addAll(files), options: options);

/// The page's resources of a [kind], by name.
Map<String, CosObject> resources(CadPdfResult r, String kind) {
  final doc = PdfDocument.open(r.bytes);
  final all = doc.cos.resolve(doc.page(0).resources[kind]) as CosDictionary;
  return {
    for (final MapEntry(:key, :value) in all.entries.entries)
      key: doc.cos.resolve(value),
  };
}

List<double> decodeOf(CosObject stream) => [
  for (final v
      in ((stream as CosStream).dictionary['Decode'] as CosArray).items)
    double.parse('$v'),
];

void main() {
  test('pictures go beneath the lines, clipped, at their place', () {
    final r = export(
      [line(0, 0, 9, 9), image(r'C:\Scans\Site.PNG')],
      files: {'site.png': png()},
    );
    expect(r.missingImages, isEmpty);
    final content = contentOf(r);
    expect(
      content,
      contains(
        'q\n10 30 m\n50 30 l\n50 50 l\n10 50 l\nh\nW n\n/F0 gs\n'
        '40 0 0 20 10 30 cm\n/I0 Do\nQ\n',
      ),
    );
    expect(content.indexOf('Do'), lessThan(content.indexOf('9 9 l')));
    expect(resources(r, 'XObject').keys, ['I0']);
  });

  test('a file goes in once for each way it looks, JPEG as it is', () {
    final r = export(
      [
        image('a.jpg'),
        image('A.JPG', x: 50, fade: 40),
        image('a.jpg', brightness: 75, contrast: 25),
        image('b.png', brightness: 0),
      ],
      files: {'a.jpg': jpeg, 'b.png': png(rgb: false)},
    );
    final pictures = resources(r, 'XObject');
    expect(pictures.keys, ['I0', 'I1', 'I2']);
    expect((pictures['I0'] as CosStream).rawBytes, jpeg);
    expect((pictures['I0'] as CosStream).dictionary['Decode'], isNull);
    final adjusted = decodeOf(pictures['I1']!);
    expect(adjusted, hasLength(6));
    expect(adjusted[0], closeTo(0.751, 1e-3));
    expect(adjusted[1], closeTo(1.251, 1e-3));
    expect(decodeOf(pictures['I2']!), [closeTo(-1, 1e-6), closeTo(0, 1e-6)]);
    final faded = resources(r, 'ExtGState')['F40'] as CosDictionary;
    expect(double.parse('${faded['ca']}'), closeTo(0.6, 1e-6));
  });

  test('without colour, only the lightness shows', () {
    final r = export(
      [image('a.jpg')],
      files: {'a.jpg': jpeg},
      options: const CadPdfOptions(colors: CadPdfColors.grayscale),
    );
    expect(contentOf(r), contains('q\n/G255 gs 1 g\n10 30 m\n'));
    expect(contentOf(r), contains('h\nW f\n/L0 gs\n'));
    final state = resources(r, 'ExtGState')['L0'] as CosDictionary;
    expect((state['BM'] as CosName).value, 'Luminosity');
  });

  test('a picture that is missing or unreadable shows its name', () {
    final r = export(
      [image('gone.png'), image('scan.tif'), image('gone.png')],
      files: {'scan.tif': Uint8List(20)},
    );
    expect(r.missingImages, {'gone.png', 'scan.tif'});
    expect(resources(r, 'XObject'), isEmpty);
    expect(contentOf(r), contains('(gone.png) Tj'));
    expect(contentOf(r), contains('(scan.tif) Tj'));
  });

  test('a picture too thin to name is only a frame', () {
    final r = export([
      const CadImage(
        plain,
        path: '',
        position: CadVec3(10, 10),
        u: CadVec3(5, 0),
        v: CadVec3(0, 5),
        pixelWidth: 1,
        pixelHeight: 1,
      ),
    ]);
    expect(contentOf(r), isNot(contains('Tj')));
    expect(r.missingImages, {''});
  });

  test('damaged coordinates are skipped', () {
    final r = export(
      [
        image('a.jpg'),
        const CadImage(
          plain,
          path: 'a.jpg',
          position: CadVec3(10, 10),
          u: CadVec3(double.nan, 0),
          v: CadVec3(0, 5),
          pixelWidth: 1,
          pixelHeight: 1,
        ),
      ],
      files: {'a.jpg': jpeg},
    );
    expect(' Do'.allMatches(contentOf(r)), hasLength(1));
  });
}
