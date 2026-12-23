import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart';
import 'package:test/test.dart';

Uint8List text(String s) => Uint8List.fromList(latin1.encode(s));

/// Every point with its colour, in an order of its own.
List<String> pointsOf(CadScan s) => [
  for (var i = 0; i < s.pointCount; i++)
    [
      for (final v in [s.point(i).x, s.point(i).y, s.point(i).z])
        v.toStringAsFixed(3),
      if (s.colors case final c?) c[i].toRadixString(16).padLeft(6, '0'),
    ].join(' '),
]..sort();

/// The corners of every triangle, from the lowest on.
Set<String> trianglesOf(CadScan s) {
  final t = s.triangles ?? Int32List(0);
  return {
    for (var i = 0; i < t.length; i += 3)
      () {
        final c = [for (var k = 0; k < 3; k++) '${s.point(t[i + k])}'];
        while (c[0].compareTo(c[1]) > 0 || c[0].compareTo(c[2]) > 0) {
          c.add(c.removeAt(0));
        }
        return c.join();
      }(),
  };
}

class Bytes {
  final _b = BytesBuilder();
  Endian endian = Endian.little;
  void _add(int n, void Function(ByteData d) set) {
    final d = ByteData(n);
    set(d);
    _b.add(d.buffer.asUint8List());
  }

  void raw(String s) => _b.add(latin1.encode(s));
  void zeros(int n) => _b.add(Uint8List(n));
  void i8(int v) => _add(1, (d) => d.setInt8(0, v));
  void u8(int v) => _add(1, (d) => d.setUint8(0, v));
  void i16(int v) => _add(2, (d) => d.setInt16(0, v, endian));
  void u16(int v) => _add(2, (d) => d.setUint16(0, v, endian));
  void i32(int v) => _add(4, (d) => d.setInt32(0, v, endian));
  void u32(int v) => _add(4, (d) => d.setUint32(0, v, endian));
  void f32(double v) => _add(4, (d) => d.setFloat32(0, v, endian));
  void f64(double v) => _add(8, (d) => d.setFloat64(0, v, endian));
  int get length => _b.length;
  Uint8List take() => _b.toBytes();
}

Matcher problem(ScanProblem p) => throwsA(
  isA<ScanException>()
      .having((e) => e.problem, 'problem', p)
      .having((e) => '$e', 'message', isNotEmpty),
);

const square = {
  '(0.0, 0.0, 0.0)(1.0, 0.0, 0.0)(1.0, 1.0, 0.0)',
  '(0.0, 0.0, 0.0)(1.0, 1.0, 0.0)(0.0, 1.0, 0.0)',
};

void main() {
  test('names say the format', () {
    expect(scanFormatOf('Rack.PLY'), CadScanFormat.ply);
    expect(scanFormatOf('a.b.pts'), CadScanFormat.xyz);
    expect(scanFormatOf('a.dwg'), isNull);
    expect(CadScanFormat.obj.isYUp, isTrue);
    expect(CadScanFormat.las.isYUp, isFalse);
  });

  group('STL', () {
    Uint8List binary({String header = '', int? says, int cut = 0}) {
      final b = Bytes()
        ..raw(header.padRight(80))
        ..u32(says ?? 2);
      for (final t in [
        [0, 0, 0, 1, 0, 0, 1, 1, 0],
        [0, 0, 0, 1, 1, 0, 0, 1, 0],
      ]) {
        b
          ..f32(0)
          ..f32(0)
          ..f32(1);
        for (final v in t) {
          b.f32(v.toDouble());
        }
        b.u16(0);
      }
      final all = b.take();
      return Uint8List.sublistView(all, 0, all.length - cut);
    }

    test('binary, with corners shared', () {
      final s = readScan(binary(), CadScanFormat.stl);
      expect(s.pointCount, 4);
      expect(trianglesOf(s), square);
      expect(s.colors, isNull);
    });

    test('binary that begins like a text one', () {
      final s = readScan(binary(header: 'solid part'), CadScanFormat.stl);
      expect(trianglesOf(s), square);
    });

    test('binary cut short, or without a count', () {
      expect(readScan(binary(cut: 10), CadScanFormat.stl).triangleCount, 1);
      expect(readScan(binary(says: 0), CadScanFormat.stl).triangleCount, 2);
    });

    test('text, with a broken corner', () {
      final s = readScan(
        text('''

solid
 facet normal 0 0 1
  outer loop
   vertex 0 0 0
   vertex 1.0e0 0 0
   vertex 1 1 -0
  endloop
 endfacet
 facet normal 0 0 1
   vertex 0 0 0
   vertex 1 +1 0
   vertex 0 1 0
   vertex 7 7 7
 endfacet
 facet
   vertex 0 zero 0
   vertex 5
 endfacet
endsolid'''),
        CadScanFormat.stl,
      );
      expect(s.triangleCount, 2);
      expect(s.pointCount, 4);
    });

    test('nothing in it', () {
      expect(
        () => readScan(text('solid x\nendsolid'), CadScanFormat.stl),
        problem(ScanProblem.empty),
      );
      expect(
        () => readScan(Uint8List(3), CadScanFormat.stl),
        problem(ScanProblem.empty),
      );
    });
  });

  group('OBJ', () {
    test('faces of any length, from either end, with colours', () {
      final s = readScan(
        text('''
# made by a phone
mtllib a.mtl
v 0 0 0 1 0 0
v 1 0 0 0 1 0
v 1 1 0 0 0 1
v 0 1 0
vt 0 0
f 1/1/1 2/1/1 3//1 -1
f 1 2 9
f 1 x 2
f 1 2
'''),
        CadScanFormat.obj,
      );
      expect(trianglesOf(s), square);
      expect(pointsOf(s), [
        '0.000 0.000 0.000 ff0000',
        '0.000 1.000 0.000 c0c0c0',
        '1.000 0.000 0.000 00ff00',
        '1.000 1.000 0.000 0000ff',
      ]);
    });

    test('points alone, a broken one left out, colours out of 255', () {
      final s = readScan(
        text('v 0 0 0 255 128 0\nv 1 2\nv 3 4 5 nan 0 0'),
        CadScanFormat.obj,
      );
      expect(pointsOf(s), [
        '0.000 0.000 0.000 ff8000',
        '3.000 4.000 5.000 c0c0c0',
      ]);
      expect(s.triangles, isNull);
    });

    test('a weight before the colour', () {
      final s = readScan(text('v 0 0 0 1 0 1 0'), CadScanFormat.obj);
      expect(s.colors, [0x00FF00]);
    });
  });

  group('PLY', () {
    test('text', () {
      final s = readScan(
        text('''
ply
format ascii 1.0
comment by hand
element vertex 4
property float x
property float y
property float z
property uchar red
property uchar green
property uchar blue
element face 1
property list uchar int vertex_indices
end_header
0 0 0 1 2 3
1 0 0 1 2 3

1 1 0 1 2 3
0 1 0 1 2 3
4 0 1 2 3
'''),
        CadScanFormat.ply,
      );
      expect(trianglesOf(s), square);
      expect(s.colors!.toSet(), {0x010203});
    });

    for (final big in [false, true]) {
      test('binary, ${big ? 'big' : 'little'} end first, every type', () {
        final b = Bytes()
          ..endian = big ? Endian.big : Endian.little
          ..raw(
            'ply\r\nformat binary_${big ? 'big' : 'little'}_endian 1.0\r\n'
            'element extra 1\r\nproperty list uchar short odd\r\n'
            'property char c\r\n'
            'element vertex 3\r\nproperty double x\r\nproperty float y\r\n'
            'property int z\r\nproperty ushort red\r\nproperty ushort green\r\n'
            'property ushort blue\r\nproperty uint id\r\n'
            'property list uchar uchar seen\r\n'
            'element face 1\r\nproperty int8 flag\r\n'
            'property list uchar uint vertex_index\r\n'
            'property list uchar float texcoord\r\nend_header\n',
          )
          ..u8(2)
          ..i16(-5)
          ..i16(6)
          ..i8(-1);
        for (final (x, y, z) in [(0, 0, 0), (1, 0, 0), (0, 1, 2)]) {
          b
            ..f64(x.toDouble())
            ..f32(y.toDouble())
            ..i32(z)
            ..u16(65535)
            ..u16(0)
            ..u16(32896)
            ..u32(7)
            ..u8(1)
            ..u8(9);
        }
        b
          ..i8(1)
          ..u8(3)
          ..u32(0)
          ..u32(1)
          ..u32(2)
          ..u8(1)
          ..f32(0.5);
        final s = readScan(b.take(), CadScanFormat.ply);
        expect(trianglesOf(s), {
          '(0.0, 0.0, 0.0)(1.0, 0.0, 0.0)(0.0, 1.0, 2.0)',
        });
        expect(s.colors!.toSet(), {0xFF0080});
      });
    }

    test('cut short shows what is there; float colours', () {
      final b = Bytes()
        ..raw(
          'ply\nformat binary_little_endian 1.0\nelement vertex 1000\n'
          'property float x\nproperty float y\nproperty float z\n'
          'property float r\nproperty float g\nproperty float b\nend_header\n',
        );
      for (var i = 0; i < 9; i++) {
        b.f32(i == 3 ? double.nan : (i < 3 ? i.toDouble() : 1));
      }
      final s = readScan(b.take(), CadScanFormat.ply);
      expect(pointsOf(s), ['0.000 1.000 2.000 00ffff']);
      final words = readScan(
        text(
          'ply\nformat ascii 1.0\nelement vertex 3\nproperty float x\n'
          'property float y\nproperty float z\nelement face 0\n'
          'property list uchar int vertex_indices\nend_header\n1 2 3\n4 5',
        ),
        CadScanFormat.ply,
      );
      expect(words.pointCount, 1);
    });

    test('what it can not be', () {
      for (final bad in [
        'plot',
        'ply\nproperty float x\nproperty list uchar int y\n',
        'ply\nformat odd 1.0\nelement vertex 1\nend_header\n',
        'ply\nformat ascii 1.0\nelement vertex 1\nproperty float x\n'
            'end_header\n1\n',
        'ply\nelement vertex 1\nproperty complex x\nend_header\n',
      ]) {
        expect(
          () => readScan(text(bad), CadScanFormat.ply),
          problem(ScanProblem.unknown),
          reason: bad,
        );
      }
    });
  });

  group('LAS', () {
    /// [points] as x, y, z in centimetres, brightness, and red.
    Uint8List las(
      List<(int, int, int, int, int)> points, {
      int format = 2,
      int minor = 2,
      int size = 26,
      int colorAt = 20,
    }) {
      final header = minor == 4 ? 375 : 227;
      final b = ByteData(header + points.length * size);
      const e = Endian.little;
      for (final (i, c) in 'LASF'.codeUnits.indexed) {
        b.setUint8(i, c);
      }
      b
        ..setUint8(24, 1)
        ..setUint8(25, minor)
        ..setUint32(96, header, e)
        ..setUint8(104, format)
        ..setUint16(105, size, e)
        ..setUint32(107, minor == 4 ? 0 : points.length, e);
      if (minor == 4) b.setUint32(247, points.length, e);
      for (final (i, v) in [0.01, 0.01, 0.01, 320000.0, 5810000, 50].indexed) {
        b.setFloat64(131 + i * 8, v.toDouble(), e);
      }
      for (final (i, (x, y, z, bright, red)) in points.indexed) {
        final at = header + i * size;
        b
          ..setInt32(at, x, e)
          ..setInt32(at + 4, y, e)
          ..setInt32(at + 8, z, e)
          ..setUint16(at + 12, bright, e);
        if (colorAt > 0) b.setUint16(at + colorAt, red, e);
      }
      return b.buffer.asUint8List();
    }

    test('far from zero, exactly, in colours of 16 bits or 8', () {
      final s = readScan(
        las([(100, 200, 300, 0, 65535), (101, 200, 300, 0, 256)]),
        CadScanFormat.las,
      );
      expect(pointsOf(s), [
        '320001.000 5810002.000 53.000 ff0000',
        '320001.010 5810002.000 53.000 010000',
      ]);
      final low = readScan(las([(0, 0, 0, 0, 255)]), CadScanFormat.las);
      expect(low.colors, [0xFF0000]);
    });

    test('1.4 with its longer count', () {
      final s = readScan(
        las([(1, 2, 3, 0, 65535)], format: 7, minor: 4, size: 36, colorAt: 30),
        CadScanFormat.las,
      );
      expect(pointsOf(s), ['320000.010 5810000.020 50.030 ff0000']);
    });

    test('grey by brightness without colours', () {
      final s = readScan(
        las(
          [(0, 0, 0, 100, 0), (1, 0, 0, 300, 0)],
          format: 0,
          size: 20,
          colorAt: 0,
        ),
        CadScanFormat.las,
      );
      expect(s.colors!.toSet(), {0x282828, 0xFFFFFF});
      final plain = readScan(
        las([(0, 0, 0, 5, 0)], format: 0, size: 20, colorAt: 0),
        CadScanFormat.las,
      );
      expect(plain.colors, isNull);
    });

    test('compressed, unknown and damaged ones', () {
      expect(
        () => readScan(las([(0, 0, 0, 0, 0)], format: 130), CadScanFormat.las),
        problem(ScanProblem.compressed),
      );
      expect(
        () => readScan(las([(0, 0, 0, 0, 0)], format: 44), CadScanFormat.las),
        problem(ScanProblem.unknown),
      );
      expect(
        () => readScan(Uint8List(300), CadScanFormat.las),
        problem(ScanProblem.unknown),
      );
    });
  });

  group('XYZ', () {
    CadScan read(String s) => readScan(text(s), CadScanFormat.xyz);

    test('coordinates with anything between them', () {
      final s = read('// X Y Z\nx,y,z\n1,2,3\n4;5;6\r\n\n7\t8  -9.5e-1\n1 2\n');
      expect(pointsOf(s), [
        '1.000 2.000 3.000',
        '4.000 5.000 6.000',
        '7.000 8.000 -0.950',
      ]);
    });

    test('PTS: how many, then brightness and colour', () {
      final s = read('2\n0 0 0 -1200 255 0 0\n1 0 0 300 0 255 9\n');
      expect(pointsOf(s), [
        '0.000 0.000 0.000 ff0000',
        '1.000 0.000 0.000 00ff09',
      ]);
    });

    test('colours without brightness, of 255 or of 1', () {
      expect(read('0 0 0 10 20 30').colors, [0x0A141E]);
      expect(read('0 0 0 0.5 0 1').colors, [0x8000FF]);
      expect(read('0 0 0 1 0 1').colors, [0xFF00FF]);
    });

    test('directions are no colours', () {
      expect(read('0 0 0 0.6 -0.8 0\n1 0 0 0 0 1').colors, isNull);
    });

    test('numbers come out as Dart reads them', () {
      for (final n in [
        '0.1', '-12345.678901', '123456789012345678', '1e-30', '.5', '5.', //
        '5810123.4567', '0.000012345', '1234567890.1234567', '+3',
      ]) {
        final p = read('$n 0 0').point(0);
        expect(p.x, closeTo(double.parse(n), double.parse(n).abs() * 1e-14));
      }
    });

    test('nothing in it', () {
      expect(() => read('hello\n'), problem(ScanProblem.empty));
    });

    test('keeps an even part of too many', () {
      final s = readScan(
        text([for (var i = 0; i < 1000; i++) '$i 0 0 9 9 9'].join('\n')),
        CadScanFormat.xyz,
        mostPoints: 100,
      );
      expect(s.thinnedBy, 16);
      expect([for (var i = 0; i < s.pointCount; i++) s.point(i).x]..sort(), [
        for (var i = 0; i < 1000; i += 16) i,
      ]);
      expect(s.colors!.toSet(), {0x090909});
    });
  });

  test('many points grow the arrays and keep their colours', () {
    final s = readScan(
      text(
        [for (var i = 0; i < 5000; i++) '$i 0 ${i % 256} ${i % 256} 0 255']
            .join('\n'),
      ),
      CadScanFormat.xyz,
    );
    expect(s.pointCount, 5000);
    for (var i = 0; i < 5000; i++) {
      expect(s.colors![i], s.point(i).z.toInt() << 16 | 255);
    }
  });
}
