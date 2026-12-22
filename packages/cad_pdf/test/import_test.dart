import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:pdf_document/pdf_document.dart';
import 'package:test/test.dart';

import 'support.dart' show boxFont;

/// A PDF of a page 200 by 100 points for each of [contents]. [objects] are
/// numbered from 10.
PdfDocument pdf(
  List<String> contents, {
  String resources = '',
  String page = '',
  List<Object> objects = const [],
}) {
  final all = <int, Object>{
    1: '<</Type/Catalog/Pages 2 0 R>>',
    2:
        '<</Type/Pages/Count ${contents.length}'
        '/Kids[${[for (var i = 0; i < contents.length; i++) '${100 + i * 2} 0 R'].join(' ')}]>>',
    3: '<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>',
    for (final (i, o) in objects.indexed) 10 + i: o,
    for (final (i, c) in contents.indexed) ...{
      100 + i * 2:
          '<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 100]'
          '/Contents ${101 + i * 2} 0 R'
          '/Resources<</Font<</F 3 0 R>>$resources>>$page>>',
      101 + i * 2: stream('', latin1.encode(c)),
    },
  };
  final out = BytesBuilder()..add(latin1.encode('%PDF-1.7\n'));
  final at = <int, int>{};
  for (final MapEntry(:key, :value) in all.entries) {
    at[key] = out.length;
    out
      ..add(latin1.encode('$key 0 obj\n'))
      ..add(value is String ? latin1.encode(value) : value as Uint8List)
      ..add(latin1.encode('\nendobj\n'));
  }
  final xref = out.length;
  final table = StringBuffer('xref\n0 1\n0000000000 65535 f \n');
  for (final MapEntry(:key, :value) in at.entries) {
    table.write('$key 1\n${'$value'.padLeft(10, '0')} 00000 n \n');
  }
  table.write('trailer\n<</Size 1000/Root 1 0 R>>\nstartxref\n$xref\n%%EOF\n');
  out.add(latin1.encode('$table'));
  return PdfDocument.open(out.takeBytes());
}

Uint8List stream(String dict, List<int> data) => Uint8List.fromList([
  ...latin1.encode('<<$dict/Length ${data.length}>>\nstream\n'),
  ...data,
  ...latin1.encode('\nendstream'),
]);

/// Points in place of millimetres, so that numbers are those in the PDF.
const points = PdfImportOptions(unitsPerMm: 72 / 25.4);

Future<List<CadEntity>> import(
  String content, {
  String resources = '',
  String page = '',
  List<Object> objects = const [],
  PdfImportOptions options = points,
}) async {
  final d = await importPdf(
    pdf([content], resources: resources, page: page, objects: objects),
    options: options,
  );
  expect(d.diagnostics, isEmpty);
  return d.modelSpace;
}

Matcher at(double x, double y) => isA<CadVec3>()
    .having((p) => p.x, 'x', closeTo(x, 0.01))
    .having((p) => p.y, 'y', closeTo(y, 0.01));

/// A circle as programs write it: four curves.
String circle(double x, double y, double rx, [double? ry, int quarters = 4]) {
  ry ??= rx;
  const k = 0.5522847498;
  final b = StringBuffer('${x + rx} $y m ');
  for (var i = 0; i < quarters; i++) {
    final a = i * math.pi / 2;
    final c = math.cos(a), s = math.sin(a);
    String p(double u, double v) =>
        '${(x + rx * (u * c - v * s)).toStringAsFixed(4)} '
        '${(y + ry! * (u * s + v * c)).toStringAsFixed(4)} ';
    b.write('${p(1, k)}${p(k, 1)}${p(0, 1)}c ');
  }
  return '$b';
}

void main() {
  group('pages', () {
    test('are to size, side by side, at the scale asked for', () async {
      final doc = pdf(['0 0 m 200 100 l S', '0 0 m 10 0 l S']);
      final d = await importPdf(
        doc,
        options: const PdfImportOptions(
          unitsPerMm: 0.1,
          units: CadUnits.meters,
        ),
      );
      expect(d.units, CadUnits.meters);
      final [a as CadLine, b as CadLine] = d.modelSpace;
      expect(a.start, at(0, 0));
      expect(a.end, at(20 / 72 * 25.4, 10 / 72 * 25.4));
      expect(b.start, at(22 / 72 * 25.4, 0));
      final second = await importPdf(doc, pages: [1], options: points);
      expect((second.modelSpace.single as CadLine).start, at(0, 0));
    });

    for (final (turn, x, y) in [
      (90, 20.0, 190.0),
      (180, 190.0, 80.0),
      (270, 80.0, 10.0),
    ]) {
      test('are turned by $turn', () async {
        final [e as CadLine] = await import(
          '10 20 m 50 20 l S',
          page: '/Rotate $turn',
        );
        expect(e.start, at(x, y));
      });
    }

    test('can be in larger units', () async {
      for (final unit in ['2', '2.0']) {
        final [e as CadLine] = await import(
          '10 20 m 50 20 l S',
          page: '/UserUnit $unit',
        );
        expect(e.end, at(100, 40));
      }
    });

    test('that are missing are noted', () async {
      final d = await importPdf(pdf(['0 0 m 9 0 l S']), pages: [0, 7]);
      expect(d.modelSpace, hasLength(1));
      expect(d.diagnostics.single.level, CadDiagnosticLevel.error);
    });
  });

  group('page scale', () {
    double? scale(String unit, [String c = '0.35277778']) => pdfPageScale(
      pdf(
        [''],
        page:
            '/VP[<</Type/Viewport/BBox[0 0 200 100]/Measure<</Type/Measure'
            '/Subtype/RL/R(x)/X[<</U($unit)/C $c>>]/D[<</U($unit)/C 1>>]'
            '/A[<</U($unit)/C 1>>]>>>>]',
      ).page(0),
    );

    test('comes from the measuring information', () {
      for (final (unit, mm) in [
        ('mm', 1), ('cm', 10), ('m', 1000), ('km', 1e6), ('in', 25.4), //
        ('ft', 304.8), ('yd', 914.4), ('mi', 1609344),
      ]) {
        expect(scale(unit), closeTo(mm, mm * 1e-6), reason: unit);
      }
      expect(scale('mm', '35.277778'), closeTo(100, 1e-4));
    });

    test('is unknown without', () {
      expect(scale('parsecs'), isNull);
      expect(scale('mm', '0'), isNull);
      expect(pdfPageScale(pdf(['']).page(0)), isNull);
    });
  });

  group('lines', () {
    test('drawn one after another become one', () async {
      final [a as CadPolyline, b as CadLine] = await import(
        '1 w 10 10 m 50 10 l S 50 10 m 50 50 l S 60 10 m 90 10 l S',
      );
      expect(a.vertices, hasLength(3));
      expect(a.closed, isFalse);
      expect(a.props.lineweight, 35);
      expect(b.end, at(90, 10));
    });

    test('close', () async {
      final [a as CadPolyline, b as CadPolyline] = await import(
        '10 10 m 50 10 l 50 50 l h S 60 10 30 40 re S',
      );
      expect((a.closed, a.vertices.length), (true, 3));
      expect((b.closed, b.vertices.length), (true, 4));
    });

    test('go on after closing', () async {
      final l = await import('10 10 m 50 10 l 50 50 l h 0 0 l S');
      expect((l.last as CadLine).start, at(10, 10));
      expect((l.last as CadLine).end, at(0, 0));
    });

    test('keep colours, dashes and widths', () async {
      final d = await importPdf(
        pdf([
          '1 0 0 RG 0 w [6 3] 0 d 10 10 m 50 10 l S '
              '0 0 1 RG 10 20 m 50 20 l S [5] 0 d 10 25 m 50 25 l S '
              '[0 0] 0 d 10 30 m 50 30 l S '
              '[] 0 d 0 G 10 w 10 50 m 50 50 l S '
              '10 60 m 20 70 30 90 50 60 c S',
        ]),
        options: points,
      );
      final [a, b, c, e, wide as CadPolyline, bent as CadPolyline] =
          d.modelSpace;
      expect(a.props.color, const CadTrueColor(0xFF0000));
      expect(a.props.lineweight, 0);
      expect(b.props.linetype.name, a.props.linetype.name);
      expect(d.linetypes[a.props.linetype.name]!.pattern, [
        closeTo(6, 1e-9),
        closeTo(-3, 1e-9),
      ]);
      expect(
        d.linetypes[c.props.linetype.name]!.patternLength,
        closeTo(10, 1e-9),
      );
      expect(e.props.linetype, same(CadLinetypeRef.byLayer));
      expect(wide.constantWidth, closeTo(10, 1e-9));
      expect(wide.props.color, const CadIndexColor(7));
      expect(bent.vertices.length, 17);
    });

    test('see-through ones are paler, unseen ones left out', () async {
      final [e] = await import(
        '/G gs 0 G 10 10 m 50 10 l S /N gs 10 20 m 50 20 l S '
        '10 20 30 30 re f BT /F 9 Tf (A) Tj ET',
        resources: '/ExtGState<</G<</CA 0.5>>/N<</CA 0/ca 0>>>>',
      );
      expect(e.props.color, const CadTrueColor(0x808080));
    });

    test('of no length are left out', () async {
      expect(await import('10 10 m S 10 10 m 10 10 l S'), isEmpty);
    });
  });

  group('curves', () {
    test('circles', () async {
      final [e as CadCircle] = await import('${circle(50, 50, 20)}h S');
      expect(e.center, at(50, 50));
      expect(e.radius, closeTo(20, 0.01));
    });

    test('arcs, both ways round', () async {
      final [a as CadArc, b as CadArc] = await import(
        '${circle(50, 50, 20, null, 1)}S 1 0 0 1 100 0 cm '
        '50 70 m 61.0457 70 70 61.0457 70 50 c S',
      );
      for (final e in [a, b]) {
        expect(e.radius, closeTo(20, 0.01));
        expect(math.sin(e.startAngle), closeTo(0, 0.01));
        expect(e.endAngle, closeTo(math.pi / 2, 0.01));
      }
    });

    test('ellipses', () async {
      final [e as CadEllipse, t as CadEllipse] = await import(
        '${circle(50, 50, 40, 20)}h S '
        '0.7071 0.7071 -0.7071 0.7071 100 0 cm ${circle(40, 0, 10, 20)}h S',
      );
      expect(e.majorAxis.length, closeTo(40, 0.01));
      expect(e.ratio, closeTo(0.5, 0.001));
      expect(t.majorAxis.x.abs(), closeTo(14.142, 0.01));
      expect(t.ratio, closeTo(0.5, 0.001));
    });

    test('that are lines', () async {
      final [e as CadLine] = await import('10 10 m 20 20 30 30 40 40 c S');
      expect(e.end, at(40, 40));
    });

    test('all others are splines', () async {
      final l = await import(
        '0.3 0 0 0.3 60 40 cm 10 10 m 20 60 30 -40 60 10 c 70 90 80 20 90 10 c S '
        // Handles behind the line, a loop, a lean, four curves of no
        // ellipse, and more than half a turn.
        '10 10 m 0 10 60 10 50 10 c S 10 10 m 60 60 0 60 10 10 c S '
        '10 10 m 12 40 40 20 50 10 c S '
        '10 10 m 0 30 0 40 10 50 c 20 70 40 70 50 50 c 90 40 60 20 50 10 c '
        '40 0 20 0 10 10 c S 10 10 m -80 90 140 90 50 10 c S',
      );
      expect(l, everyElement(isA<CadSpline>()));
      // Those that start where the one before ends are one with it.
      expect(l, hasLength(4));
      final s = l.first as CadSpline;
      expect(s.controlPoints, hasLength(7));
      expect(s.knots, [0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2]);
    });

    test('between lines', () async {
      final l = await import(
        '0.5 0 0 0.5 50 50 cm 10 10 m 30 10 l 40 60 50 -40 60 10 c 80 10 l 80 40 l S',
      );
      expect(l.map((e) => e.runtimeType), [CadLine, CadSpline, CadPolyline]);
    });

    String chords(double r, double turn, int n, [double from = 0]) => [
      for (var i = 0; i <= n; i++)
        '${(50 + r * math.cos(from + turn * i / n)).toStringAsFixed(4)} '
            '${(50 + r * math.sin(from + turn * i / n)).toStringAsFixed(4)} '
            '${i == 0 ? 'm' : 'l'}',
    ].join(' ');

    test('broken up into lines are found again', () async {
      final [c as CadCircle] = await import('${chords(30, 2 * math.pi, 48)} S');
      expect(c.radius, closeTo(30, 0.02));
      final [a as CadArc] = await import('${chords(30, -math.pi / 2, 12)} S');
      expect(a.startAngle, closeTo(1.5 * math.pi, 0.01));
      final [p as CadPolyline] = await import(
        '10 10 m ${chords(30, math.pi / 2, 12).replaceFirst(' m', ' l')} '
        '0 0 l S',
      );
      expect(p.vertices, hasLength(5));
      expect(p.vertices[1].bulge, closeTo(math.tan(math.pi / 16), 0.001));
    });

    test('that turn back or change size are not one arc', () async {
      // An S, a spiral, and a polygon.
      final [s as CadPolyline] = await import(
        '${chords(30, math.pi / 2, 12)} '
        '${[for (var i = 1; i <= 12; i++) '${(50 - 30 * math.sin(i * math.pi / 24)).toStringAsFixed(4)} ${(110 - 30 * math.cos(i * math.pi / 24)).toStringAsFixed(4)} l'].join(' ')} S',
      );
      expect(s.vertices.map((v) => v.bulge.sign).toSet(), containsAll([1, -1]));
      final [spiral as CadPolyline] = await import(
        '80 50 m ${[for (var i = 1; i < 30; i++) '${(50 + (30 - i) * math.cos(i / 5)).toStringAsFixed(4)} ${(50 + (30 - i) * math.sin(i / 5)).toStringAsFixed(4)} l'].join(' ')} S',
      );
      expect(spiral.vertices.length, greaterThan(20));
      final [hex as CadPolyline] = await import(
        '${chords(30, 2 * math.pi, 8)} S',
      );
      expect(hex.vertices.every((v) => v.bulge == 0), isTrue);
    });

    test('that go round twice are one circle', () async {
      final l = await import('${chords(30, 4 * math.pi, 96)} S');
      expect((l.single as CadCircle).radius, closeTo(30, 0.02));
    });
  });

  group('areas', () {
    test('are solid hatches with holes', () async {
      final [h as CadHatch] = await import(
        '1 0 0 rg 10 10 50 50 re 20 20 10 10 re f* 1 1 m 2 2 l f',
      );
      expect(h.solid, isTrue);
      expect(h.loops, hasLength(2));
      expect(h.loops.first, hasLength(4));
      expect(h.props.color, const CadTrueColor(0xFF0000));
    });

    test('keep arcs, and follow other curves', () async {
      final [a as CadHatch, b as CadHatch] = await import(
        '${circle(50, 50, 20)}h f 10 10 m 20 90 30 90 60 10 c h f',
      );
      expect(a.loops.single.first.bulge, closeTo(math.tan(math.pi / 8), 1e-3));
      expect(b.loops.single.length, greaterThan(10));
    });

    test('white ones hide, but not the paper', () async {
      final [a as CadWipeout, b as CadHatch] = await import(
        '1 g 0 0 200 100 re f 10 10 50 50 re f '
        '70 10 50 50 re 80 20 10 10 re f*',
      );
      expect(a.boundary, hasLength(4));
      expect(a.frame, isFalse);
      expect(b.props.color, const CadTrueColor(0xFFFFFF));
    });

    test('shaded ones have the middle colour, meshes are left out', () async {
      final d = await importPdf(
        pdf(
          ['/Pattern cs /P scn 10 10 50 50 re f /M sh'],
          resources:
              '/Pattern<</P<</PatternType 2/Shading<</ShadingType 2'
              '/ColorSpace/DeviceRGB/Coords[0 0 100 0]/Function<<'
              '/FunctionType 2/Domain[0 1]/C0[0 0 0]/C1[1 1 1]/N 1>>>>>>>>'
              '/Shading<</M 10 0 R>>',
          objects: [
            stream(
              '/ShadingType 4/ColorSpace/DeviceGray/BitsPerCoordinate 8'
              '/BitsPerComponent 8/BitsPerFlag 8/Decode[0 100 0 100 0 1]',
              [0, 0, 0, 0, 0, 255, 0, 0, 0, 0, 255, 0],
            ),
          ],
        ),
      );
      expect(d.modelSpace.single, isA<CadHatch>());
      expect(d.omitted, {'shaded area': 1});
      expect(d.diagnostics.single.message, contains('shaded area'));
    });

    test('can be left out', () async {
      expect(
        await import(
          '10 10 50 50 re f',
          options: const PdfImportOptions(fills: false),
        ),
        isEmpty,
      );
    });
  });

  group('clipping', () {
    test('cuts lines at a box and at other shapes', () async {
      final [a as CadLine, b as CadLine, c as CadLine] = await import(
        'q 20 20 50 50 re W n 0 30 m 100 30 l S 0 90 m 100 90 l S Q '
        // A triangle with a hole that isn't one.
        'q 0 0 m 100 0 l 50 100 l h 45 40 m 55 40 l 50 60 l h W* n '
        '0 50 m 100 50 l S Q',
      );
      expect(a.start, at(20, 30));
      expect(a.end, at(70, 30));
      expect(b.start, at(25, 50));
      expect(b.end, at(47.5, 50));
      expect(c.end, at(75, 50));
    });

    test('cuts areas', () async {
      List<double> box(CadEntity e) {
        final l = (e as CadHatch).loops.single;
        return [
          l.map((v) => v.x).reduce(math.min),
          l.map((v) => v.x).reduce(math.max),
        ];
      }

      final l = await import(
        'q 20 20 50 50 re W n 0 0 40 40 re f 150 0 9 9 re f Q '
        // Clockwise, with a corner given twice.
        'q 0 0 m 0 0 l 0 60 l 60 0 l h W n 0 0 40 90 re f Q '
        // Painted through a notched shape, and partly.
        'q 0 0 m 60 0 l 60 60 l 30 20 l 0 60 l h W n 0 0 90 90 re f '
        '0 0 40 90 re f Q '
        // Nothing shows through nothing.
        'q 5 5 m W n 0 0 90 90 re f Q',
      );
      expect(l, hasLength(4));
      expect(box(l[0]), [closeTo(20, 1e-6), closeTo(40, 1e-6)]);
      expect((l[1] as CadHatch).loops.single, hasLength(4));
      expect((l[2] as CadHatch).loops.single.length, 5);
      expect(box(l[3]), [closeTo(0, 1e-6), closeTo(40, 1e-6)]);
    });

    test('at a circle', () async {
      final [e as CadLine, h as CadHatch, ring as CadHatch] = await import(
        'q ${circle(50, 50, 20)}h W n 0 50 m 100 50 l S 0 0 50 100 re f Q '
        '10 10 80 80 re 50 50 9 9 re W* n ${circle(50, 50, 20)}h f',
      );
      expect(e.start, at(30, 50));
      expect(e.end, at(70, 50));
      expect(h.loops.single.length, greaterThan(20));
      expect(ring.loops, isNotEmpty);
    });

    test('through a star or a line', () async {
      final l = await import(
        'q 50 90 m 74 17 l 12 62 l 88 62 l 26 17 l h W n '
        '40 40 20 20 re f Q q 0 0 m 50 50 l h W n 0 0 40 40 re f Q',
      );
      expect(l.first, isA<CadHatch>());
    });
  });

  group('layers', () {
    Future<CadDrawing> layered(String content) => importPdf(
      pdf(
        [content],
        resources:
            '/Properties<</A 10 0 R/B 11 0 R/C 12 0 R/D 13 0 R/E 14 0 R>>',
        objects: [
          '<</Type/OCG/Name(Walls)>>',
          '<</Type/OCMD/OCGs[10 0 R]>>',
          '<</Type/OCG/Name(a/b*c)>>',
          '<</Type/OCMD/OCGs[]>>',
          '(no group)',
        ],
      ),
    );

    test('are those of the PDF', () async {
      const l = '0 0 m 9 0 l S ';
      final d = await layered(
        '/OC /A BDC $l /P BMC $l EMC EMC $l /OC /B BDC $l EMC '
        '/OC /C BDC $l EMC /OC /D BDC $l EMC /OC /E BDC $l EMC '
        '/OC /X BDC $l EMC /P <<>> BDC $l EMC EMC $l',
      );
      expect(d.modelSpace.map((e) => e.props.layer), [
        'Walls', 'Walls', '0', 'Walls', 'a_b_c', '0', '0', '0', '0', '0', //
      ]);
      expect(d.layers.keys, ['0', 'Walls', 'a_b_c']);
    });
  });

  group('text', () {
    test('has its place, size and width', () async {
      final [e as CadText] = await import(
        'BT /F 10 Tf 20 30 Td (Wall) Tj ( 3) Tj ET',
      );
      expect(e.text, 'Wall 3');
      expect(e.position, at(20, 30));
      expect(e.height, closeTo(7.2, 0.3));
      expect(e.widthFactor, 1);
      expect(e.style, 'Arial');
    });

    test('goes on only on its own line', () async {
      final l = await import(
        'BT /F 10 Tf 20 30 Td (A) Tj 9 0 Td (B) Tj 60 0 Td (C) Tj '
        '0 -20 Td (D) Tj ET',
      );
      expect(l.cast<CadText>().map((e) => e.text), ['A B', 'C', 'D']);
    });

    test('is turned, leaning, squeezed or mirrored', () async {
      final [
        a as CadText,
        b as CadText,
        c as CadText,
        d as CadText,
      ] = await import(
        'BT /F 10 Tf 0 1 -1 0 20 30 Tm (Up) Tj ET '
        'BT 1 0 0.3 1 50 30 Tm (Lean) Tj ET '
        'BT 0.5 0 0 1 90 30 Tm (Thin) Tj ET '
        'BT -1 0 0 1 150 30 Tm (Back) Tj ET',
      );
      expect(a.rotation, closeTo(math.pi / 2, 1e-6));
      expect(b.oblique, closeTo(math.atan(0.3), 1e-6));
      expect(c.widthFactor, closeTo(0.5, 0.01));
      expect(d.normal.z, -1);
      expect(d.position, at(-150, 30));
      expect(d.rotation, closeTo(0, 1e-6));
    });

    test('with wide gaps is several texts', () async {
      final l = await import(
        'BT /F 10 Tf 40 Tw 20 30 Td (A BC D) Tj ET '
        'BT 0 Tw 30 Tc 20 60 Td (XY ) Tj ET',
      );
      final [a, bc, d, x, y] = l.cast<CadText>();
      expect([a, bc, d, x, y].map((e) => e.text), ['A', 'BC', 'D', 'X', 'Y']);
      expect(bc.position.x, closeTo(20 + 6.67 + 2.78 + 40, 0.05));
      expect([a, bc, d, x, y].map((e) => e.widthFactor), everyElement(1));
      expect(y.position.x, closeTo(20 + 6.67 + 30, 0.05));
    });

    test('keeps the kind of font', () async {
      final d = await importPdf(
        pdf(
          [
            'BT /A 9 Tf 9 90 Td (a) Tj /B 9 Tf 0 -9 Td (b) Tj '
                '/C 9 Tf 0 -9 Td (c) Tj /D 9 Tf 0 -9 Td (d) Tj '
                '/E 9 Tf 0 -9 Td (e) Tj ET',
          ],
          resources: '',
          page:
              '/Resources<</Font<<${[('A', 'Times-Bold'), ('B', 'Courier-BoldOblique'), ('C', 'ABCDEF+ArialNarrow-Italic'), ('D', 'Helvetica-Bold'), ('E', 'Times-Roman')].map((f) => '/${f.$1}<</Type/Font/Subtype/Type1/BaseFont/${f.$2}>>').join()}>>>>',
        ),
      );
      expect(d.textStyles.values.map((s) => (s.name, s.font)), [
        ('Times New Roman Bold', 'timesbd.ttf'),
        ('Courier New Bold Italic', 'courbi.ttf'),
        ('Arial Narrow Italic', 'arialni.ttf'),
        ('Arial Bold', 'arialbd.ttf'),
        ('Times New Roman', 'times.ttf'),
      ]);
    });

    /// A font of [runes], whose codes are the places of its letters.
    Future<CadDrawing> embeddedIn(
      List<int> runes, {
      String font = '',
      String text = '<0001>',
      bool round = false,
    }) => importPdf(
      pdf(
        ['/X Do'],
        resources: '/XObject<</X 10 0 R/Y 10 0 R/Z 14 0 R>>',
        objects: [
          stream(
            '/Type/XObject/Subtype/Form/BBox[0 0 200 100]'
            '/Resources<</Font<</G 11 0 R>>>>',
            latin1.encode('BT /G 10 Tf 20 30 Td $text Tj ET'),
          ),
          '<</Type/Font/Subtype/Type0/BaseFont/Box/Encoding/Identity-H'
              '/DescendantFonts[<</Type/Font/Subtype/CIDFontType2/BaseFont/Box'
              '/CIDSystemInfo<</Registry(Adobe)/Ordering(Identity)/Supplement 0>>'
              '/DW 1000/FontDescriptor 12 0 R>>]$font>>',
          '<</Type/FontDescriptor/FontName/Box/Flags 4/FontFile2 13 0 R>>',
          stream('', boxFont(runes, round: round)),
          stream('/Type/XObject/Subtype/Form/BBox[0 0 1 1]', const []),
        ],
      ),
      options: points,
    );

    Future<List<CadEntity>> embedded(
      List<int> runes, {
      String font = '',
      String text = '<0001>',
      bool round = false,
    }) async {
      final d = await embeddedIn(runes, font: font, text: text, round: round);
      expect(d.diagnostics, isEmpty);
      return d.modelSpace;
    }

    test('without its letters is drawn', () async {
      final [round as CadHatch] = await embedded([0xE001], round: true);
      expect(round.loops.single.length, greaterThan(4));
      final [h as CadHatch] = await embedded([0xE001]);
      expect(h.loops.single, hasLength(4));
      expect(h.loops.single.first.x, greaterThanOrEqualTo(20));
    });

    test('without letters or shapes is noted', () async {
      final d = await embeddedIn([0xE001], text: '<0005>');
      expect(d.modelSpace, isEmpty);
      expect(d.omitted, {'text without its letters': 1});
    });

    test('has its letters from a table only named', () async {
      final [e as CadText] = await embedded(
        [0xE001],
        font: '/ToUnicode/Identity-H',
        text: '<0041>',
      );
      expect(e.text, 'A');
    });

    test('has its letters from the names of glyphs', () async {
      final [e as CadText] = await import(
        'BT /E 10 Tf 20 30 Td <010203> Tj ET',
        resources: '',
        page:
            '/Resources<</Font<</E<</Type/Font/Subtype/Type1'
            '/BaseFont/Helvetica/Encoding<</Type/Encoding'
            '/Differences[1/A/period/B/nosuchglyph(x)]>>>>'
            '/N<</Type/Font/Subtype/Type1/BaseFont/Helvetica'
            '/Encoding/WinAnsiEncoding>>>>>>',
      );
      expect(e.text, 'A.B');
    });

    test('drawn as shapes under hidden text is text', () async {
      const shapes = '1 0 0 RG 21 30 m 24 40 l S 26 30 m 29 40 l S ';
      final [far as CadLine, e as CadText] = await import(
        '10 20 m 90 20 l S $shapes BT 3 Tr /F 10 Tf 20 30 Td (AB) Tj ET '
        // A picture is under this one.
        'BT 3 Tr /F 10 Tf 120 60 Td (Scan) Tj ET',
      );
      expect(far.end, at(90, 20));
      expect(e.text, 'AB');
      expect(e.height, closeTo(10, 1e-6));
      expect(e.props.color, const CadTrueColor(0xFF0000));
    });

    test('can be left out', () async {
      expect(
        await import(
          'BT /F 10 Tf (A) Tj ET',
          options: const PdfImportOptions(text: false),
        ),
        isEmpty,
      );
    });
  });

  group('pictures', () {
    Future<CadDrawing> picture(
      Uint8List image, {
      String content = '40 0 0 20 10 30 cm /I Do',
      List<Object> more = const [],
      String states = '',
    }) => importPdf(
      pdf(
        [content],
        resources: '/XObject<</I 10 0 R>>$states',
        objects: [image, ...more],
      ),
      options: points,
    );

    const rgb =
        '/Type/XObject/Subtype/Image/Width 2/Height 1'
        '/BitsPerComponent 8/ColorSpace/DeviceRGB';

    test('become files the drawing refers to', () async {
      final d = await picture(
        stream(rgb, [255, 0, 0, 0, 0, 255]),
        content:
            'q 40 0 0 20 10 30 cm /I Do Q q 40 0 0 20 60 30 cm /I Do Q '
            '9 0 0 9 500 0 cm /I Do',
      );
      final [a as CadImage, b as CadImage] = d.modelSpace;
      expect(a.path, 'pdf-1-1.png');
      expect(b.path, a.path);
      expect(a.position, at(10, 30));
      expect(a.u, at(20, 0));
      expect((a.pixelWidth, a.frame, a.clipped), (2, false, false));
      final png = d.images.values.single;
      expect(d.images.keys.single, 'pdf-1-1.png');
      final data = 8 + 25 + 8;
      final length = ByteData.sublistView(png, 33).getUint32(0);
      expect(
        const ZLibDecoder().decodeBytes(png.sublist(data, data + length)),
        [1, 255, 0, 0, 1, 0, 255],
      );
    });

    test('are cut, faded and see-through', () async {
      final d = await picture(
        stream('$rgb/SMask 11 0 R', [255, 0, 0, 0, 0, 255]),
        content: '10 30 20 20 re W n /G gs 40 0 0 20 10 30 cm /I Do',
        states: '/ExtGState<</G<</ca 0.4>>>>',
        more: [
          stream(
            '/Type/XObject/Subtype/Image/Width 2/Height 1'
            '/BitsPerComponent 8/ColorSpace/DeviceGray',
            [128, 255],
          ),
        ],
      );
      final e = d.modelSpace.single as CadImage;
      expect(e.fade, 60);
      expect(e.clipped, isTrue);
      expect(e.clip.map((p) => p.x).reduce(math.max), closeTo(0.5, 1e-6));
      expect(d.images.values.single[25], 6, reason: 'with alpha');
    });

    test('cut by a shape with a hole keep its box', () async {
      final d = await picture(
        stream(rgb, [255, 0, 0, 0, 0, 255]),
        content:
            '20 30 20 20 re 25 35 5 5 re W* n 40 0 0 20 10 30 cm /I Do '
            '0 0 0 0 0 0 cm /I Do',
      );
      final e = d.modelSpace.first as CadImage;
      expect(e.clip.map((p) => p.x).reduce(math.min), closeTo(0, 1e-6));
    });

    test('of one ink have its colour', () async {
      final d = await picture(
        stream(
          '/Type/XObject/Subtype/Image/ImageMask true/Width 8/Height 1'
          '/BitsPerComponent 1',
          [0x0F],
        ),
        content: '1 0 0 rg 40 0 0 20 10 30 cm /I Do',
      );
      expect(d.modelSpace.single, isA<CadImage>());
    });

    // As much of a JPEG as says it is 3 by 2.
    List<int> jpeg(int channels) => [
      0xFF, 0xD8, 0xFF, 0xE0, 0, 4, 0, 0, 0xFF, 0xFF, 0xC0, 0, 17, 8, //
      0, 2, 0, 3, channels, 1, 0x11, 0, 2, 0x11, 0, 3, 0x11, 0, 0xFF, 0xD9,
    ];

    test('that are JPEG stay so', () async {
      for (final filter in ['/DCTDecode', '[/DCTDecode]']) {
        final d = await picture(stream('$rgb/Filter$filter', jpeg(3)));
        final e = d.modelSpace.single as CadImage;
        expect(e.path, 'pdf-1-1.jpg');
        expect((e.pixelWidth, e.pixelHeight), (3, 2));
        expect(d.images.values.single, jpeg(3));
      }
    });

    test('that are damaged are noted', () async {
      for (final data in [
        jpeg(4),
        [0xFF, 0xD8],
      ]) {
        final d = await picture(stream('$rgb/Filter/DCTDecode', data));
        expect(d.modelSpace, isEmpty);
        expect(d.omitted.values.single, 1);
      }
    });

    test('can be left out', () async {
      final d = await importPdf(
        pdf(
          ['/I Do'],
          resources: '/XObject<</I 10 0 R>>',
          objects: [
            stream(rgb, [255, 0, 0, 0, 0, 255]),
          ],
        ),
        options: const PdfImportOptions(images: false),
      );
      expect(d.modelSpace, isEmpty);
    });
  });

  test('see-through groups, masks and blends are drawn as they are', () async {
    final l = await import(
      '/B gs /X Do /M gs 0 0 m 9 0 l S',
      resources:
          '/XObject<</X 10 0 R>>/ExtGState<<'
          '/B<</BM/Multiply/OP true/op true/OPM 1/ca 0.5/CA 0.5>>'
          '/M<</SMask<</S/Luminosity/G 10 0 R>>>>>>',
      objects: [
        stream(
          '/Type/XObject/Subtype/Form/BBox[0 0 50 50]'
          '/Group<</S/Transparency/K true/CS/DeviceGray>>',
          latin1.encode('5 5 m 45 5 l S'),
        ),
      ],
    );
    expect(l, everyElement(isA<CadLine>()));
    expect(l, hasLength(2));
  });

  test('comments show', () async {
    final l = await import(
      '',
      page:
          '/Annots[<</Type/Annot/Subtype/Square/Rect[10 10 60 60]'
          '/AP<</N 10 0 R>>>><</Type/Annot/Subtype/Link/Rect[0 0 9 9]>>]',
      objects: [
        stream(
          '/Type/XObject/Subtype/Form/BBox[0 0 50 50]',
          latin1.encode('5 5 m 45 5 l S'),
        ),
      ],
    );
    expect((l.single as CadLine).start, at(15, 15));
  });
}
