import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_dxf/src/dxf_common.dart';
import 'package:cad_dxf/src/dxf_reader.dart' show evalSpline;
import 'package:cad_dxf/src/dxf_tags.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'compare.dart';
import 'fixtures.dart';
import 'snippet.dart';

void main() {
  group('string escapes', () {
    test('non-ASCII and control characters become \\U+ escapes', () {
      expect(escapeDxfString('plain'), 'plain');
      expect(escapeDxfString('é'), r'\U+00E9');
      expect(escapeDxfString('😀'), r'\U+D83D\U+DE00');
      expect(escapeDxfString('a\tb'), r'a\U+0009b');
      expect(escapeDxfString(r'\U+0041'), r'\U+005CU+0041');
      expect(escapeDxfString(r'\P\U+00'), r'\P\U+00');
    });

    test('escapes decode, surrogate pairs included', () {
      for (final s in ['é', '😀', 'a\tb', r'\U+0041', '漢字 ✓', r'\U+zz']) {
        expect(unescapeDxfString(escapeDxfString(s)), s);
      }
      expect(unescapeDxfString(r'x\u+00e9'), r'x\u+00e9');
      expect(unescapeDxfString(r'\U+00e9'), 'é');
      expect(unescapeDxfString(r'\M+5BCFE\U+00e9'), '件é');
      // A literal multi-byte escape survives a round trip.
      expect(escapeDxfString(r'\M+5BCFE'), r'\U+005CM+5BCFE');
      expect(unescapeDxfString(r'\U+005CM+5BCFE'), r'\M+5BCFE');
    });

    test('carets', () {
      expect(uncaretDxfString('a^Jb^Ic^Md^ e^Xf^'), 'a\nb\tc\rd^e^Xf^');
      expect(uncaretDxfString('none'), 'none');
      expect(caretSafe('x^J ^ ^a^'), r'x\U+005EJ \U+005E ^a^');
      expect(caretSafe('none'), 'none');
    });

    test('UTF-8 or not', () {
      expect(decodeUtf8(Uint8List.fromList([0xC3, 0xA9])), 'é');
      expect(decodeUtf8(Uint8List.fromList([0xE9])), isNull);
    });

    test('declared code page', () {
      String? of(String s) => declaredCodePage(latin1.encode(s));
      expect(of('  9\r\n\$DWGCODEPAGE\r\n  3\r\nANSI_1251\r\n'), 'ANSI_1251');
      expect(of('9\n\$DWGCODEPAGE\n3\ndos866\n'), 'dos866');
      expect(of('\x09\x00\$DWGCODEPAGE\x00\x03\x00iso8859-5\x00'), 'iso8859-5');
      expect(of('\x09\$DWGCODEPAGE\x00\x03ansi_1253\x00'), 'ansi_1253');
      expect(of('9\n\$DWGCODEPAGE\n3\n\n'), isNull);
      expect(of('0\nEOF\n'), isNull);
    });
  });

  test('numbers format for exact read-back', () {
    expect(formatDxfDouble(1), '1.0');
    expect(formatDxfDouble(-0.5), '-0.5');
    expect(formatDxfDouble(1e20), '100000000000000000000.0');
    expect(formatDxfDouble(1e-7), '1e-7');
    expect(double.parse(formatDxfDouble(1e300)), 1e300);
    expect(formatDxfDouble(0.1 + 0.2), '0.30000000000000004');
    expect(formatDxfDouble(double.nan), '0.0');
    expect(formatDxfDouble(double.infinity), '0.0');
  });

  test('lineweights snap to AutoCAD values', () {
    expect(snapLineweight(CadLineweight.byLayer), CadLineweight.byLayer);
    expect(snapLineweight(CadLineweight.byBlock), CadLineweight.byBlock);
    expect(snapLineweight(CadLineweight.byDefault), CadLineweight.byDefault);
    expect(snapLineweight(-9), CadLineweight.byDefault);
    expect(snapLineweight(0), 0);
    expect(snapLineweight(26), 25);
    expect(snapLineweight(500), 211);
    for (final v in validLineweights) {
      expect(snapLineweight(v), v);
    }
  });

  test('nearest ACI', () {
    expect(nearestAci(0xFF0000), 1);
    expect(nearestAci(0xFFFFFF), 7);
    expect(
      nearestAci(0x000000),
      inInclusiveRange(1, 255),
      reason: '0 is ByBlock',
    );
    for (var i = 1; i < 256; i++) {
      expect(aciToRgb(nearestAci(aciToRgb(i))), aciToRgb(i));
    }
  });

  test('extents', () {
    expect(modelExtents(const []), isNull);
    final all = richDrawing().modelSpace;
    final (lo, hi) = modelExtents([
      ...all,
      const CadViewport(
        CadEntityProps(),
        center: CadVec3(-100, -100),
        width: 1,
        height: 1,
        viewCenter: CadVec3.zero,
        viewHeight: 1,
      ),
    ])!;
    expect(lo.x, -100);
    expect(hi.y, greaterThanOrEqualTo(30));
  });

  test('spline evaluation', () {
    final line = evalSpline(
      1,
      [0, 0, 1, 1],
      const [CadVec3(0, 0), CadVec3(2, 2)],
      const [],
      const [],
    );
    expect(line.first, const CadVec3(0, 0));
    expect(line.last, const CadVec3(2, 2));
    final rational = evalSpline(
      2,
      [0, 0, 0, 1, 1, 1],
      const [CadVec3(1, 0), CadVec3(1, 1), CadVec3(0, 1)],
      const [1, 0.7071067811865476, 1],
      const [],
    );
    for (final p in rational) {
      expect(p.length, closeTo(1, 1e-9), reason: 'quarter circle');
    }
    final zeroSpan = evalSpline(
      1,
      [0, 0, 0, 0],
      const [CadVec3(0, 0), CadVec3(1, 1)],
      const [0, 0],
      const [],
    );
    expect(zeroSpan.first, CadVec3.zero);
  });

  group('spline interpolation', () {
    /// de Boor evaluation at [t].
    CadVec3 at(int p, List<double> k, List<CadVec3> c, double t) {
      var s = p;
      while (s < c.length - 1 && t >= k[s + 1]) {
        s++;
      }
      final d = [for (var j = 0; j <= p; j++) c[s - p + j]];
      for (var r = 1; r <= p; r++) {
        for (var j = p; j >= r; j--) {
          final i = s - p + j;
          final den = k[i + p - r + 1] - k[i];
          final a = den == 0 ? 0.0 : (t - k[i]) / den;
          d[j] = d[j - 1] * (1 - a) + d[j] * a;
        }
      }
      return d[p];
    }

    void passesThrough(List<CadVec3> pts, int degree) {
      final (p, knots, ctrl) = interpolateSpline(pts, degree)!;
      expect(knots, hasLength(ctrl.length + p + 1));
      var total = 0.0;
      for (var i = 1; i < pts.length; i++) {
        total += (pts[i] - pts[i - 1]).length;
      }
      var t = 0.0;
      for (var i = 0; i < pts.length; i++) {
        if (i > 0) t += (pts[i] - pts[i - 1]).length / total;
        expectVec(at(p, knots, ctrl, i == pts.length - 1 ? 1 : t), pts[i]);
      }
    }

    test('passes through its fit points', () {
      passesThrough(const [CadVec3(0, 0, 1), CadVec3(2, 3, 1)], 3);
      passesThrough(const [CadVec3(0, 0), CadVec3(2, 3), CadVec3(5, 1, 2)], 3);
      final rnd = [
        for (var i = 0; i < 300; i++)
          CadVec3(i * 1.5, ((i * 7919) % 13) - 6.0, (i % 5).toDouble()),
      ];
      passesThrough(rnd, 3);
      passesThrough(rnd.sublist(0, 9), 5);
    });

    test('gives up on too few or repeated points', () {
      expect(interpolateSpline(const [CadVec3.zero], 3), isNull);
      expect(
        interpolateSpline(const [
          CadVec3(0, 0),
          CadVec3(1, 1),
          CadVec3(1, 1),
          CadVec3(2, 0),
        ], 3),
        isNull,
      );
      final all = interpolateSpline(const [
        CadVec3(1, 1),
        CadVec3(1, 1),
        CadVec3(1, 1),
      ], 2);
      expect(all, isNotNull, reason: 'uniform parameters when all coincide');
    });
  });

  group('binary DXF', () {
    test('binary and ASCII forms of a written drawing read the same', () {
      final ascii = encodeDxf(richDrawing());
      final tags = tokenizeDxf(ascii, []);
      final binary = encodeBinaryDxf(tags);
      expect(isBinaryDxf(binary), isTrue);
      final a = readDxf(ascii), b = readDxf(binary);
      expectEntities(b.modelSpace, a.modelSpace);
      for (final k in a.blocks.keys) {
        expectEntities(b.blocks[k]!.entities, a.blocks[k]!.entities);
      }
      expect(b.layouts.map((l) => l.name), a.layouts.map((l) => l.name));
      expect(b.diagnostics.single.message, 'binary DXF');
    });

    test('every value kind', () {
      final tags = tagsOf('''
0 SECTION
2 ENTITIES
0 POINT
5 2A
62 3
90 -70000
160 -5000000000
290 1
310 00FFa0
1004 BEEF
1071 123456
420 255
10 1.5
1010 2.5
1060 9
0 ENDSEC
0 EOF
''');
      final back = tokenizeDxf(encodeBinaryDxf(tags), []);
      expect(back.map((t) => '${t.code}=${t.value}'), [
        '0=SECTION',
        '2=ENTITIES',
        '0=POINT',
        '5=2A',
        '62=3',
        '90=-70000',
        '160=-5000000000',
        '290=1',
        '310=00FFA0',
        '1004=BEEF',
        '1071=123456',
        '420=255',
        '10=1.5',
        '1010=2.5',
        '1060=9',
        '0=ENDSEC',
        '0=EOF',
      ]);
      expect(back.first.toString(), '0: SECTION');
    });
  });
}
