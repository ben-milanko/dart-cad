import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/proxy_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

/// Writes a stored picture call by call.
class _Picture {
  final _calls = BytesBuilder();
  var _count = 0;

  /// [parts] are ints (32 bits), doubles, points, lists of them and strings
  /// (Unicode; [_Ansi] for 8-bit ones).
  void call(int type, [List<Object> parts = const []]) {
    final b = BytesBuilder();
    void put(Object o) {
      switch (o) {
        case int():
          b.add(
            Uint8List(4)..buffer.asByteData().setInt32(0, o, Endian.little),
          );
        case double():
          b.add(
            Uint8List(8)..buffer.asByteData().setFloat64(0, o, Endian.little),
          );
        case CadVec3():
          [o.x, o.y, o.z].forEach(put);
        case String():
          for (final c in [...o.codeUnits, 0]) {
            b.add([c & 0xFF, c >> 8]);
          }
          b.add(List.filled(-b.length & 3, 0));
        case _Ansi(:final text):
          b.add([...text.codeUnits, 0]);
          b.add(List.filled(-b.length & 3, 0));
        case List<Object>():
          o.forEach(put);
      }
    }

    parts.forEach(put);
    final body = b.toBytes();
    raw(type, body.length + 8, body);
  }

  void raw(int type, int size, [List<int> body = const []]) {
    final head = ByteData(8)
      ..setInt32(0, size, Endian.little)
      ..setInt32(4, type, Endian.little);
    _calls
      ..add(head.buffer.asUint8List())
      ..add(body);
    _count++;
  }

  void line(CadVec3 a, CadVec3 b) => call(6, [
    2,
    [a, b],
  ]);

  Uint8List get bytes {
    final body = _calls.toBytes();
    final head = ByteData(8)
      ..setInt32(0, body.length + 8, Endian.little)
      ..setInt32(4, _count, Endian.little);
    return Uint8List.fromList([...head.buffer.asUint8List(), ...body]);
  }

  List<CadEntity> read() => readProxyGraphics(
    bytes,
    linetype: (i) => CadLinetypeRef.named('#$i'),
    textStyle: (font, bigFont) => '$font|$bigFont',
    codePage: CadCodePage.windows1252,
  );
}

class _Ansi {
  const _Ansi(this.text);
  final String text;
}

const _x = CadVec3(1, 0), _y = CadVec3(0, 1), _z = CadVec3.unitZ;

/// A matrix by rows: columns [x], [y], [z] and the move [o].
List<double> _matrix(CadVec3 x, CadVec3 y, CadVec3 z, CadVec3 o) => [
  x.x, y.x, z.x, o.x, //
  x.y, y.y, z.y, o.y,
  x.z, y.z, z.z, o.z,
  0, 0, 0, 1,
];

/// Two triangles of a square standing on its edge, with their shared
/// diagonal hidden.
const _square = <Object>[
  4,
  [CadVec3(0, 0), CadVec3(2, 0), CadVec3(2, 0, 2), CadVec3(0, 0, 2)],
  8,
  [3, 0, 1, 2, 3, 0, 2, 3],
];

void _near(CadVec3 a, CadVec3 b) {
  expect(a.x, closeTo(b.x, 1e-9));
  expect(a.y, closeTo(b.y, 1e-9));
  expect(a.z, closeTo(b.z, 1e-9));
}

void main() {
  test('lines, polylines, points and polygons', () {
    final p = _Picture()
      ..line(CadVec3.zero, _x)
      ..line(_x, _x)
      ..call(6, [0])
      ..call(32, [
        3,
        [_x, _y, _z],
        _z,
      ])
      ..call(7, [
        3,
        [_x, _y, _z],
      ]);
    final [line, point, open, closed] = p.read();
    expect((line as CadLine).end, _x);
    expect((point as CadPoint).position, _x);
    open as CadPolyline;
    expect(open.is3d, isTrue);
    expect(open.closed, isFalse);
    expect(open.vertices.last.z, 1);
    expect((closed as CadPolyline).closed, isTrue);
    expect(line.props.layer, '0');
    expect(line.props.color, CadColor.byBlock);
  });

  test('colours, linetypes, weights and scales last until changed', () {
    final p = _Picture()
      ..call(14, [3])
      ..call(18, [4])
      ..call(23, [25])
      ..call(24, [2.5])
      ..line(CadVec3.zero, _x)
      ..call(22, [0xC2102030 - 0x100000000])
      ..call(23, [5000])
      ..line(CadVec3.zero, _x);
    final [a, b] = p.read();
    expect(a.props.color, const CadIndexColor(3));
    expect(a.props.linetype.name, '#4');
    expect(a.props.lineweight, 25);
    expect(a.props.linetypeScale, 2.5);
    expect(b.props.color, const CadTrueColor(0x102030));
    expect(b.props.lineweight, CadLineweight.byBlock);
  });

  test('matrices nest, and an extra pop does nothing', () {
    final p = _Picture()
      ..call(31)
      ..call(29, _matrix(_x, _y, _z, const CadVec3(10, 0)))
      ..call(30, _matrix(_y, _x * -1, _z, const CadVec3(0, 5)))
      ..line(CadVec3.zero, _x)
      ..call(31)
      ..line(CadVec3.zero, _x);
    final [a, b] = p.read().cast<CadLine>();
    _near(a.start, const CadVec3(10, 5));
    _near(a.end, const CadVec3(10, 6));
    _near(b.end, const CadVec3(11, 0));
  });

  group('arcs', () {
    test('circle and arc in the plane', () {
      final p = _Picture()
        ..call(2, [const CadVec3(1, 2, 3), 4.0, _z])
        ..call(4, [CadVec3.zero, 2.0, _z, _y, math.pi / 2, 0])
        ..call(4, [CadVec3.zero, 0.0, _z, _y, 1.0, 0]);
      final [circle, arc] = p.read();
      circle as CadCircle;
      expect((circle.center, circle.radius), (const CadVec3(1, 2, 3), 4));
      arc as CadArc;
      expect(arc.startAngle, closeTo(math.pi / 2, 1e-9));
      expect(arc.endAngle, closeTo(math.pi, 1e-9));
    });

    test(
      'turned out of the plane and scaled, from its start the right way',
      () {
        final p = _Picture()
          ..call(29, _matrix(_x * 2, _z * 2, _y * -2, const CadVec3(0, 7)))
          ..call(4, [_x, 1.0, _z, _x, math.pi / 2, 0])
          ..call(4, [_x, 1.0, _z, _x, -math.pi / 2, 0]);
        final [up, down] = p.read().cast<CadArc>();
        CadVec3 at(CadArc a, double t) => ocsToWcs(
          a.normal,
          a.center + CadVec3(math.cos(t), math.sin(t)) * a.radius,
        );
        expect(up.radius, closeTo(2, 1e-9));
        _near(at(up, up.startAngle), const CadVec3(4, 7));
        _near(at(up, up.endAngle), const CadVec3(2, 7, 2));
        _near(at(down, down.startAngle), const CadVec3(4, 7));
        _near(at(down, down.endAngle), const CadVec3(2, 7, -2));
      },
    );

    test('stretched by a matrix becomes points on the ellipse', () {
      final p = _Picture()
        ..call(29, _matrix(_x * 3, _y, _z, CadVec3.zero))
        ..call(2, [CadVec3.zero, 1.0, _z]);
      final line = p.read().single as CadPolyline;
      for (final v in line.vertices) {
        expect(v.x * v.x / 9 + v.y * v.y, closeTo(1, 1e-9));
      }
    });

    test('flattened to nothing is left out', () {
      final p = _Picture()
        ..call(29, _matrix(CadVec3.zero, CadVec3.zero, _z, CadVec3.zero))
        ..call(2, [CadVec3.zero, 1.0, _z]);
      expect(p.read(), isEmpty);
    });

    test('through three points', () {
      final p = _Picture()
        ..call(3, [_x, _y, _x * -1])
        ..call(5, [_x, _y, _x * -1, 0])
        ..call(5, [_x, _y, _y * -1, 0])
        ..call(5, [CadVec3.zero, _x, _x * 2, 0]);
      final [circle, half, most, straight] = p.read();
      circle as CadCircle;
      _near(circle.center, CadVec3.zero);
      expect(circle.radius, closeTo(1, 1e-9));
      double sweep(CadEntity e) => (e as CadArc).endAngle - e.startAngle;
      expect(sweep(half), closeTo(math.pi, 1e-9));
      expect(sweep(most), closeTo(math.pi * 1.5, 1e-9));
      expect((straight as CadPolyline).vertices, hasLength(3));
    });

    test('elliptical', () {
      final p = _Picture()
        ..call(44, [CadVec3.zero, _z, 3.0, 1.0, 0.0, math.pi, math.pi / 2]);
      final v = (p.read().single as CadPolyline).vertices;
      expect(v.first.y, closeTo(3, 1e-9));
      expect(v.last.y, closeTo(-3, 1e-9));
      expect(v[v.length ~/ 2].x, closeTo(-1, 1e-9));
    });
  });

  group('fills', () {
    _Picture filled([int color = 1]) => _Picture()
      ..call(14, [color])
      ..call(20, [1]);

    test('triangles and quadrilaterals', () {
      final p = filled()
        ..call(9, _square)
        ..call(7, [
          4,
          [CadVec3.zero, _x, const CadVec3(1, 1), _y],
        ])
        ..call(7, [
          2,
          [_x, _y],
        ])
        ..call(7, [
          3,
          [_x, _x, _x],
        ])
        ..call(20, [2])
        ..line(_x, _y);
      final e = p.read();
      expect(e, hasLength(4));
      final a = e[0] as CadSolid;
      _near(ocsToWcs(a.normal, a.corners[2]), const CadVec3(2, 0, 2));
      // Corners 3 and 4 are the other way round in a SOLID.
      final quad = e[2] as CadSolid;
      expect(quad.normal, _z);
      expect(quad.corners, [CadVec3.zero, _x, _y, const CadVec3(1, 1)]);
      expect(e[3], isA<CadLine>());
    });

    test('more corners make a solid hatch', () {
      final p = filled()
        ..call(7, [
          5,
          [
            for (var i = 0; i < 5; i++)
              CadVec3(math.cos(i * 1.2), math.sin(i * 1.2), 3),
          ],
        ]);
      final h = p.read().single as CadHatch;
      expect((h.solid, h.elevation), (true, 3));
      expect(h.loops.single, hasLength(5));
    });

    test('white ones mask what is behind', () {
      final p = _Picture()
        ..call(22, [0xC2FFFFFF - 0x100000000])
        ..call(20, [1])
        ..call(7, [
          3,
          [CadVec3.zero, _x, _y],
        ]);
      final w = p.read().single as CadWipeout;
      expect(w.frame, isFalse);
      expect(w.boundary, hasLength(3));
    });
  });

  group('shells', () {
    test('show their edges but for hidden ones', () {
      final p = _Picture()
        ..call(9, [
          ..._square,
          0x41, // colours, which are passed over, and what shows
          List.filled(6, 1),
          [1, 1, 0, 0, 1, 1],
        ]);
      expect(p.read(), hasLength(4));
    });

    test('show every edge when they say nothing of them', () {
      expect((_Picture()..call(9, _square)).read(), hasLength(6));
    });

    test('are left to the lines when there are any', () {
      final p = _Picture()
        ..call(9, _square)
        ..line(CadVec3.zero, _x);
      expect(p.read(), hasLength(1));
    });

    test('damaged ones are passed over', () {
      final p = _Picture()
        ..call(9, [
          1,
          [_x],
          4,
          [3, 0, 7, 9],
        ])
        ..call(9, [99])
        ..call(9, [
          3,
          [_x, _y, _z],
          5,
          [3, 0, 1, 2, 8],
        ]);
      expect(p.read(), hasLength(3));
    });
  });

  test('the faces of a solid are read apart from its edges', () {
    final p = _Picture()
      ..call(22, [3])
      ..call(6, [
        2,
        [_x, _y],
      ])
      ..call(9, _square)
      ..call(9, [
        3,
        [_x, _y, _z],
        8,
        [3, 0, 1, 2, -3, 0, 1, 2],
      ])
      ..call(9, [
        1,
        [_x],
        4,
        [3, 0, 7, 9],
      ])
      ..line(_x, _y);
    expect(hasProxySurfaces(p.bytes), isTrue);
    final [square, holed] = readProxySurfaces(p.bytes);
    expect(square.points[2], const CadVec3(2, 0, 2));
    expect(square.faces, [
      [0, 1, 2],
      [0, 2, 3],
    ]);
    expect(square.props.layer, '0');
    expect(holed.faces, hasLength(1), reason: 'holes are no faces');
    expect(hasProxySurfaces((_Picture()..line(_x, _y)).bytes), isFalse);
    expect(hasProxySurfaces((_Picture()..raw(6, 4)).bytes), isFalse);
  });

  test('a mesh shows its grid', () {
    final p = _Picture()
      ..call(8, [
        2,
        3,
        [for (var i = 0; i < 6; i++) CadVec3(i % 3 * 1.0, i ~/ 3 * 1.0)],
      ])
      ..call(8, [9, 9]);
    final e = p.read();
    expect(e.whereType<CadPolyline>(), hasLength(2));
    expect(e.whereType<CadLine>(), hasLength(3));
  });

  group('text', () {
    final style = [3.0, 0.8, 0.1, 1.0, List.filled(5, 0)];

    test('of every kind', () {
      final p = _Picture()
        ..call(10, [_x, _z, _y, 2.0, 0.9, 0.2, const _Ansi('abcde')])
        ..call(36, [_x, _z, _x, 2.0, 0.0, 0.0, 'Ωx'])
        ..call(11, [
          [_x, _z, _x, const _Ansi('ab'), 2, 0],
          style,
          [const _Ansi('romans.shx'), const _Ansi('big.shx')],
        ])
        ..call(38, [
          [_x, _z, _x, 'cd', 2, 0],
          style,
          [0, 0, 0, 0, 'Arial', 'arial.ttf', ''],
        ])
        ..call(38, [
          [_x, _z, _x, 'ef', 2, 0],
          style,
          [0, 0, 0, 0, 'Arial', '', ''],
        ])
        ..call(36, [_x, _z, _x, 2.0, 1.0, 0.0, '']);
      final [a, b, c, d, e] = p.read().cast<CadText>();
      expect((a.text, a.height, a.widthFactor), ('abcde', 2, 0.9));
      expect(a.rotation, closeTo(math.pi / 2, 1e-9));
      expect(a.oblique, 0.2);
      expect((b.text, b.widthFactor, b.style), ('Ωx', 1, '|'));
      expect((c.text, c.height, c.style), ('ab', 3, 'romans.shx|big.shx'));
      expect((d.text, d.style), ('cd', 'arial.ttf|'));
      expect(e.style, 'Arial|');
    });

    test('without an end is left out', () {
      final p = _Picture()..call(36, [_x, _z, _x, 2.0, 1.0, 0.0, 0x410041]);
      expect(p.read(), isEmpty);
    });
  });

  test('damage costs only the call it is in', () {
    final p = _Picture()
      ..call(6, [-1])
      ..call(6, [50, _x])
      ..call(2, [_x])
      ..call(14)
      ..line(CadVec3(double.nan, 0), _x)
      ..call(77, [1])
      ..line(CadVec3.zero, _x)
      ..raw(6, 4)
      ..line(CadVec3.zero, _x);
    expect(p.read(), hasLength(1));
    expect((_Picture()..raw(6, 4000)).read(), isEmpty);
  });

  for (final version in [DwgVersion.r2000, DwgVersion.r2018]) {
    group('in a $version drawing', () {
      const part = 500;
      CadDrawing build(
        List<(_Picture?, Ent)> objects, {
        void Function(DwgBuild b)? also,
      }) {
        final b = DwgBuild(version);
        b.standardTables();
        b.classes.add(const ClassDef(part, 'MCSPART', isEntity: true));
        also?.call(b);
        for (final (i, (picture, ent)) in objects.indexed) {
          b.add(b.ent(part, 0x100 + i, gfx: picture?.bytes)..entity(ent));
        }
        return DwgDrawingBuilder(b.toFile()).build();
      }

      test('unknown objects are drawn from their picture, as one', () {
        final picture = _Picture()
          ..line(CadVec3.zero, _x)
          ..line(_x, _y);
        final d = build([
          (picture, const Ent(color: 1)),
          (picture, const Ent()),
          (picture, const Ent(invisible: true)),
          (null, const Ent()),
          (_Picture(), const Ent()),
        ]);
        final [a, b] = d.modelSpace.whereType<CadInsert>().toList();
        expect(a.props.color, const CadIndexColor(1));
        expect(a.block, isNot(b.block));
        expect(d.block(a.block)!.entities, hasLength(2));
        expect(d.block(a.block)!.isAnonymous, isTrue);
        final notes = d.diagnostics.join('\n');
        expect(d.simplified['MCSPART'], 2);
        expect(d.omitted['MCSPART'], 3);
        expect(notes, contains('pictures stored with them: MCSPART x2'));
        expect(notes, contains('not drawn yet: MCSPART x2'));
      });

      test('solids keep their faces', () {
        final solid = _Picture()
          ..call(9, _square)
          ..line(_x, _y);
        final d = build([
          (solid, const Ent()),
          (_Picture()..line(_x, _y), const Ent()),
        ]);
        final [a, b] = [
          for (final i in d.modelSpace.whereType<CadInsert>())
            d.block(i.block)!,
        ];
        expect((a.hasSurfaces, b.hasSurfaces), (true, false));
        expect(a.entities, hasLength(1));
        expect(a.surfaces.single.faces, hasLength(2));
        expect(a.surfaces, same(a.surfaces));
        expect(b.surfaces, isEmpty);
      });

      test('text finds or makes a style with its font', () {
        _Picture text(String font, [String bigFont = '']) =>
            _Picture()..call(38, [
              [_x, _z, _x, 'cd', 2, 0],
              [3.0, 1.0, 0.0, 1.0, List.filled(9, 0)],
              ['', font, bigFont],
            ]);
        final d = build(also: (b) => b.style(0x90, 'new.ttf', font: 'b'), [
          (text('romans.SHX', 'BIG.shx'), const Ent()),
          (text('new.ttf'), const Ent()),
          (text('odd.ttf'), const Ent()),
          (text('ODD.ttf'), const Ent()),
          (_Picture()..call(36, [_x, _z, _x, 2.0, 1.0, 0.0, 'x']), const Ent()),
        ]);
        final styles = [
          for (final i in d.modelSpace.whereType<CadInsert>())
            (d.block(i.block)!.entities.single as CadText).style,
        ];
        expect(styles, [
          'Romans',
          'new.ttf 2',
          'odd.ttf',
          'odd.ttf',
          'Standard',
        ]);
        expect(d.textStyles['odd.ttf']!.font, 'odd.ttf');
      });
    });
  }
}
