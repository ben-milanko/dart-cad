import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

import 'package:cad_solid/src/sat_file.dart' show SatBrace, SatFile, SatRef;

import 'support/sat_text.dart';
import 'support/step_text.dart' show partMesh;

void main() {
  const pi = math.pi;
  CadVec3 v(double x, double y, double z) => CadVec3(x, y, z);

  void expectVolume(CadDrawing d, double volume, [double off = 0.01]) {
    expect(d.diagnostics.map((e) => e.message), isEmpty);
    final m = partMesh(d);
    expect(m.isClosed, isTrue);
    expect(m.volume, closeTo(volume, volume * off));
  }

  group('solids as this library has them', () {
    void both(String name, Solid s, [double off = 0.01]) {
      final own = meshSolid(s, tolerance: 0.001).volume;
      for (final version in [106, 400, 700, 22800]) {
        test('$name, version $version', () {
          final t = SatText(version: version)..solid(s);
          expectVolume(readSat(t.text(numbered: version < 200)), own, off);
          expectVolume(readSat(t.binary(wide: version > 20000)), own, off);
        });
      }
    }

    both('a box', boxSolid(10, 20, 30));
    both('a cylinder', cylinderSolid(5, 20));
    both('a cone', coneSolid(5, 10));
    both('a cut cone', coneSolid(5, 10, topRadius: 2));
    both('a cone that widens', coneSolid(2, 10, topRadius: 5));
    both('a ball', sphereSolid(10), 0.02);
    both('a ring', torusSolid(20, 5), 0.02);
    both(
      'a plate with a hole',
      subtractSolids(
        boxSolid(40, 30, 5),
        cylinderSolid(4, 20, frame: frameAt(v(20, 15, -5), CadVec3.unitZ)),
      ),
    );
  });

  test('is told from other files', () {
    final t = SatText()..solid(boxSolid(1, 1, 1));
    expect(isSat(t.text()), isTrue);
    expect(isSat(t.binary()), isTrue);
    expect(isSat(ascii.encode('ISO-10303-21;')), isFalse);
    expect(isSat(ascii.encode('700 0 1 0\n1 2 3 4\n')), isFalse);
    expect(isSat(Uint8List(20)), isFalse);
    expect(isSat(Uint8List(0)), isFalse);
    expect(() => readSat(Uint8List(5)), throwsFormatException);
  });

  test('and STEP files are read by what is in them', () {
    final s = boxSolid(1, 2, 3);
    for (final (bytes, from) in [
      ((SatText()..solid(s)).text(), 'sat'),
      (utf8.encode(encodeStep([(name: 'P', solid: s)])), 'step'),
    ]) {
      expect(isSolidFile(bytes), isTrue);
      final d = readSolidFile(bytes, name: 'P', units: CadUnits.centimeters);
      expectVolume(d, 6e-3);
      expect(PartSource.decode(d.blocks['P']!.source)!.data['from'], from);
    }
    expect(isSolidFile(Uint8List(9)), isFalse);
    expect(() => readSolidFile(Uint8List(9)), throwsFormatException);
  });

  group('round faces', () {
    /// A cylinder of radius 5 and height 10, by two rings without a seam.
    SatText pipe({double ratio = 1, double sine = 0, List<Object>? range}) {
      final t = SatText();
      final shell = t.body();
      final z = CadVec3.unitZ, top = v(0, 0, 10);
      final big = sine == 0 ? 5.0 : 5 + 10 * sine / math.sqrt(1 - sine * sine);
      final a = t.vertex(v(5, 0, 0)), b = t.vertex(v(big, 0, 10));
      final low = t.edge(a, a, t.ellipse(CadVec3.zero, z, v(5, 0, 0), ratio));
      final high = t.edge(b, b, t.ellipse(top, z * -1, v(big, 0, 0), ratio));
      t
        ..face(
          shell,
          t.cone(
            CadVec3.zero,
            z,
            v(5, 0, 0),
            ratio: ratio,
            sine: sine,
            cosine: math.sqrt(1 - sine * sine),
            range: range,
          ),
          [
            [(low, false)],
            [(high, false)],
          ],
        )
        ..face(shell, t.plane(CadVec3.zero, z), [
          [(low, true)],
        ], reversed: true)
        ..face(shell, t.plane(top, z), [
          [(high, true)],
        ]);
      return t;
    }

    test('without a seam', () {
      expectVolume(readSat(pipe().text()), 250 * pi);
      expectVolume(readSat(pipe().binary()), 250 * pi);
    });

    test('with an ellipse across, straight and tapered', () {
      expectVolume(readSat(pipe(ratio: 0.5).text()), 125 * pi);
      final d = pipe(ratio: 0.5, sine: 0.6);
      final volume = pi / 2 * 10 / 3 * (25 + 5 * 12.5 + 12.5 * 12.5);
      expectVolume(readSat(d.text()), volume);
    });

    test('with part of the ellipse', () {
      const f = Word('F');
      final t = pipe(range: [f, 0.0, f, 2 * pi]);
      expectVolume(readSat(t.text()), 250 * pi);
      expectVolume(readSat(t.binary()), 250 * pi);
    });

    test('that say their normal points inwards', () {
      final t = SatText();
      final shell = t.body();
      final f = Frame3.world;
      t.face(
        shell,
        t.surface('sphere', [
          f.origin,
          -5.0,
          f.x,
          f.z,
          const Word('forward_v'),
        ]),
        [],
        reversed: true,
      );
      expectVolume(readSat(t.text()), 500 / 3 * pi, 0.02);
      final ring = SatText();
      ring.face(
        ring.body(),
        ring.surface('torus', [f.origin, f.z, 10.0, -2.0, f.x]),
        [],
        reversed: true,
      );
      expectVolume(readSat(ring.text()), 80 * pi * pi, 0.02);
      final hole = subtractSolids(
        boxSolid(20, 20, 5),
        cylinderSolid(4, 20, frame: frameAt(v(10, 10, -5), CadVec3.unitZ)),
      );
      for (final hollow in [false, true]) {
        final s = SatText(hollow: hollow)..solid(hole);
        expectVolume(readSat(s.text()), 2000 - 80 * pi);
      }
    });
  });

  group('splines', () {
    /// A block of 10 x 10 x 5 whose top bulges by [rise], as a spline.
    SatText pillow({
      double rise = 0,
      bool rational = false,
      bool reversed = false,
      List<Object> Function(List<Object> spline)? wrap,
    }) {
      final t = SatText();
      final shell = t.body();
      final c = [v(0, 0, 0), v(10, 0, 0), v(10, 10, 0), v(0, 10, 0)];
      final up = v(0, 0, 5);
      final low = [for (final p in c) t.vertex(p)];
      final high = [for (final p in c) t.vertex(p + up)];
      SatRef line(int i, int j, CadVec3 at, List<SatRef> of) =>
          t.edge(of[i], of[j], t.line(c[i] + at, c[j] - c[i]));
      final bottom = [
        for (var i = 0; i < 4; i++) line(i, (i + 1) % 4, CadVec3.zero, low),
      ];
      // One of them as a spline that runs the other way.
      final top = [for (var i = 1; i < 4; i++) line(i, (i + 1) % 4, up, high)];
      final curve = t.intcurve([
        const Word('surfintcur'),
        ...wrap?.call([]) ?? const [],
        ...SatText.bSpline(
          BSpline(
            2,
            const [0, 0, 0, 1, 1, 1],
            [c[1] + up, v(5, 0, 5), c[0] + up],
          ),
        ),
      ], reversed: true);
      top.insert(0, t.edge(high[0], high[1], curve));
      final sides = [
        for (var i = 0; i < 4; i++)
          t.edge(low[i], high[i], t.line(c[i], CadVec3.unitZ)),
      ];
      t.face(shell, t.plane(CadVec3.zero, CadVec3.unitZ), [
        [for (final e in bottom.reversed) (e, true)],
      ], reversed: true);
      for (var i = 0; i < 4; i++) {
        final j = (i + 1) % 4;
        final out = (c[j] - c[i]).cross(CadVec3.unitZ);
        t.face(shell, t.plane(c[i], out), [
          [
            (bottom[i], false),
            (sides[j], false),
            (top[i], true),
            (sides[i], true),
          ],
        ]);
      }
      final xs = reversed ? [10.0, 5.0, 0.0] : [0.0, 5.0, 10.0];
      final poles = [
        for (final x in xs)
          [
            for (final y in [0.0, 3.0, 7.0, 10.0])
              v(x, y, x == 5 && y > 0 && y < 10 ? 5 + rise : 5),
          ],
      ];
      final s = SplineSurface(
        2,
        const [0, 0, 0, 1, 1, 1],
        2,
        const [0, 0, 0, 0.5, 1, 1, 1],
        poles,
        rational
            ? [
                for (final r in poles) [for (final _ in r) 1.0],
              ]
            : null,
      );
      final spline = SatText.bSplineSurface(s);
      t.face(
        shell,
        t.splineSurface(
          wrap?.call(spline) ?? [const Word('exactsur'), ...spline],
          reversed: reversed,
        ),
        [
          [for (final e in top) (e, false)],
        ],
      );
      return t;
    }

    test('flat, risen, rational and backwards', () {
      expectVolume(readSat(pillow().text()), 500);
      double volume(SatText t) => partMesh(readSat(t.text())).volume;
      final risen = volume(pillow(rise: 6));
      expect(risen, greaterThan(520));
      for (final t in [
        pillow(rise: 6, rational: true),
        pillow(rise: 6, reversed: true),
      ]) {
        expectVolume(readSat(t.text()), risen, 1e-3);
        expectVolume(readSat(t.binary()), risen, 1e-3);
      }
    });

    test('after others that they are made from', () {
      // Those of a blend have the surfaces it lies between, in braces, and
      // flat curves on them.
      final flat = [const Word('nubs'), 1, 0, 2, 0.0, 1, 1.0, 1, 0.0, 0.0, 1.0];
      final t = pillow(
        rise: 6,
        wrap: (own) => own.isEmpty
            ? [
                const Word('spline'),
                false,
                SatBrace.open,
                const Word('exactsur'),
                const Word('nubs'),
                SatBrace.close,
                const Word('full'),
              ]
            : [const Word('rbblnsur'), ...flat, const Word('full'), ...own],
      );
      final plain = partMesh(readSat(pillow(rise: 6).text())).volume;
      expectVolume(readSat(t.text()), plain, 1e-6);
      expectVolume(readSat(t.binary()), plain, 1e-6);
    });

    test('that stand for ones written before', () {
      // A sheet used by two bodies, the second moved.
      final t = SatText();
      final s = SplineSurface(1, const [0, 0, 1, 1], 1, const [0, 0, 1, 1], [
        [v(0, 0, 0), v(0, 10, 0)],
        [v(10, 0, 0), v(10, 10, 4)],
      ]);
      final c = [v(0, 0, 0), v(10, 0, 0), v(10, 10, 4), v(0, 10, 0)];
      for (var k = 0; k < 2; k++) {
        final move = t.transform([
          ...[0, 1, 0, -1, 0, 0, 0, 0, 1],
          ...[100 * k, 0, 0],
          k + 1,
        ]);
        final shell = t.body(transform: move);
        final corners = [for (final p in c) t.vertex(p)];
        t.face(
          shell,
          t.splineSurface(
            k == 0
                ? [const Word('exactsur'), ...SatText.bSplineSurface(s)]
                : [const Word('ref'), 0],
          ),
          [
            [
              for (var i = 0; i < 4; i++)
                (
                  t.edge(
                    corners[i],
                    corners[(i + 1) % 4],
                    t.line(c[i], c[(i + 1) % 4] - c[i]),
                  ),
                  false,
                ),
            ],
          ],
        );
      }
      for (final bytes in [t.text(), t.binary()]) {
        final d = readSat(bytes);
        expect(d.diagnostics, isEmpty);
        expect(d.modelSpace, hasLength(2));
        final a = partMesh(d, 'Part'), b = partMesh(d, 'Part (2)');
        expect(b.area, closeTo(4 * a.area, 1e-6));
        final (low, high) = b.bounds;
        expect((low - v(80, 0, 0)).length, lessThan(1e-9));
        expect((high - v(100, 20, 8)).length, lessThan(1e-9));
      }
    });
  });

  group('bodies', () {
    test('that are mirrored stay the right way out', () {
      final t = SatText();
      t.solid(
        boxSolid(1, 2, 3),
        transform: t.transform([-1, 0, 0, 0, 1, 0, 0, 0, 1, 5, 0, 0, 1]),
      );
      expectVolume(readSat(t.text()), 6);
    });

    test('have the units of the file', () {
      final t = SatText(unit: 25.4)..solid(boxSolid(1, 2, 3));
      for (final bytes in [t.text(), t.binary()]) {
        expectVolume(readSat(bytes), 6 * 25.4 * 25.4 * 25.4);
        expectVolume(readSat(bytes, units: CadUnits.inches), 6);
      }
      // Unknown, as some programs write.
      final u = SatText(unit: -1)..solid(boxSolid(1, 2, 3));
      expectVolume(readSat(u.text()), 6);
    });

    test('have names and colours', () {
      final t = SatText()..solid(boxSolid(1, 1, 1));
      const body = SatRef(0);
      SatRef attribute(String name, SatRef of, List<Object> values) =>
          t.add('$name-attrib', [none, none, of, ...values]);
      attribute('string_attrib-name_attrib-gen', body, ['title', 'No']);
      attribute('string_attrib-name_attrib-gen', body, ['name', 'Base plate']);
      attribute('rgb_color-st', body, [1.0, 0.5, 0.0]);
      attribute('rgb_color-st', body, [1.0]);
      attribute('unknown-st', body, [1]);
      attribute('rgb_color-st', none, [1.0, 1.0, 1.0]);
      final faces = t.recordsNamed('face');
      attribute('color-adesk', faces[0], [3]);
      attribute('color-adesk', faces[1], [256]);
      attribute('truecolor-adesk', faces[1], [0xC2000000 + 0x102030]);
      attribute('truecolor-adesk', faces[2], []);
      final d = readSat(t.text(), name: 'File');
      expect(d.blocks.keys, contains('Base plate'));
      final colors = {
        for (final f in d.blocks['Base plate']!.entities) f.props.color,
      };
      expect(colors, {
        const CadIndexColor(3),
        const CadTrueColor(0x102030),
        const CadTrueColor(0xff8000),
      });
      expect(
        PartSource.decode(d.blocks['Base plate']!.source)!.importedFaces,
        List.filled(6, 2),
      );
    });

    test('have names and colours written in other ways', () {
      final t = SatText()..solid(boxSolid(1, 1, 1));
      const body = SatRef(0);
      t
        ..add('name_attrib-gen-attrib', [none, none, body])
        ..add('name_attrib-gen-attrib', [
          none,
          none,
          body,
          const Word('keep'),
          'Plinth cover',
        ])
        ..add('rgb_color-st-attrib', [none, none, body, 255, 128, 0]);
      final d = readSat(t.text());
      final faces = d.blocks['Plinth cover']!.entities;
      expect(faces.first.props.color, const CadTrueColor(0xff8000));
    });

    test('without faces are left out', () {
      final t = SatText()..body();
      final d = readSat(t.text());
      expect(d.diagnostics.map((e) => e.message), [
        '1 x body without faces left out',
        'There are no solids or surfaces in the file.',
      ]);
    });
  });

  test('headers that say more, and braces without space', () {
    final t = SatText()..solid(sphereSolid(5));
    final text = utf8.decode(t.text());
    final at = text.indexOf('body');
    for (final more in ['F\n', 'T @5 a b c\n']) {
      final d = readSat(
        utf8.encode(
          text.replaceRange(at, at, more).replaceFirst('700', '3300'),
        ),
      );
      expectVolume(d, 500 / 3 * pi, 0.02);
    }
    // In lines of its own each, as the length of a text says where it ends.
    final spread = text.replaceAll('@6 A test ', '@6 A\ntes\n');
    expectVolume(readSat(utf8.encode(spread)), 500 / 3 * pi, 0.02);
    final f = SatFile(ascii.encode('106 1 1 0\nbody \$-1 {ref 3}{ } x #'));
    expect(f.records[0]!.values.skip(1), [
      SatBrace.open,
      'ref',
      3,
      SatBrace.close,
      SatBrace.open,
      SatBrace.close,
      'x',
    ]);
  });

  test('odd ways of writing', () {
    // Numbers and texts of every length, and a text that isn't UTF-8.
    final d = ByteData(4)..setFloat32(0, 1);
    final o = BytesBuilder()
      ..add(ascii.encode('ACIS BinaryFile'))
      ..add(Uint8List(16))
      ..add([7, 0, 7, 0, 7, 0, 6, ...Uint8List(8), 6, ...Uint8List(8)])
      ..add([6, ...Uint8List(8)])
      ..add([14, 1, 0x61, 13, 1, 0x62, 2, 0, 3, 5, 0])
      ..add([5, ...d.buffer.asUint8List().reversed])
      ..add([8, 1, 0, 0xe9, 9, 1, 0, 0, 0, 0x63, 22, ...Uint8List(16)])
      ..add([14, 1, 0x64, 17, 17, 99, 17]);
    final f = SatFile(o.takeBytes());
    expect(f.records, hasLength(2));
    expect(f.unit, 1);
    expect(f.records[0]!.names, ['a', 'b']);
    expect(f.records[0]!.values, [5, 1.0, '\u00e9', 'c', 'd']);
    expect(f.records[1]!.kind, '');
  });

  group('damaged files', () {
    test('never stop the rest from being read', () {
      final t = SatText()..solid(cylinderSolid(5, 10));
      for (final all in [t.text(), t.binary(), t.binary(wide: true)]) {
        for (var n = 0; n < all.length; n += 7) {
          final cut = Uint8List.sublistView(all, 0, n);
          if (isSat(cut)) readSat(cut);
        }
        final r = math.Random(4);
        for (var i = 0; i < 300; i++) {
          final bad = Uint8List.fromList(all);
          bad[100 + r.nextInt(bad.length - 100)] = r.nextInt(256);
          if (isSat(bad)) readSat(bad);
        }
      }
    });

    test('unknown kinds of curves and surfaces are named', () {
      final t = SatText();
      final shell = t.body();
      final a = t.vertex(v(0, 0, 0)), b = t.vertex(v(1, 0, 0));
      final c = t.vertex(v(0, 1, 0));
      SatRef odd(String name) => t.add('$name-curve', [1.0]);
      final nothing = [const Word('law'), const Word('none')];
      final loop = [
        (t.edge(a, b, odd('law')), false),
        (t.edge(b, c, t.intcurve(nothing)), false),
        (t.edge(c, a, none), false),
      ];
      final flat = t.plane(CadVec3.zero, CadVec3.unitZ);
      t
        ..face(shell, flat, [loop])
        ..face(shell, t.surface('odd', []), [loop])
        ..face(shell, t.splineSurface(nothing), [loop])
        ..face(shell, flat, []);
      final d = readSat(t.text());
      expect(
        d.diagnostics.map((e) => e.message),
        unorderedEquals([
          '1 x law-curve left out',
          '1 x intcurve-curve left out',
          '1 x face on odd-surface left out',
          '1 x face on spline-surface left out',
          '1 x face left out',
        ]),
      );
      expect(partMesh(d).area, closeTo(0.5, 1e-9));
    });

    test('numbers that make no shape', () {
      const o = CadVec3.zero, z = CadVec3.unitZ;
      final x = v(1, 0, 0);
      List<Object> spline(int degree, int count, List<num> knots) => [
        const Word('exactsur'),
        const Word('nubs'),
        ...[degree, 1, 0, 0, 0, 0, count, 2],
        ...knots,
        ...[0.0, 1, 1.0, 1],
        ...List.filled(9, 0.0),
      ];
      final t = SatText();
      final shell = t.body();
      final surfaces = [
        t.plane(o, o),
        t.cone(o, o, x),
        t.cone(o, z, x, sine: 1, cosine: 0),
        t.surface('sphere', [o, 0.0]),
        t.surface('torus', [o, z, 5.0, 0.0]),
        t.splineSurface(spline(1, 2, [0.0, 9, 1.0, 1])),
        t.splineSurface(spline(1, 2, [1.0, 1, 1.0, 1])),
        t.splineSurface(spline(3, 2, [0.0, 1, 1.0, 1])),
        t.splineSurface(spline(1, 3, [0.0, 1, 1.0, 1, 2.0, 1])),
        t.splineSurface(spline(0, 2, [0.0, 1, 1.0, 1])),
        t.splineSurface([const Word('ref'), 99]),
        t.splineSurface(['x']),
      ];
      final a = t.vertex(o), b = t.vertex(x), c = t.vertex(v(0, 1, 0));
      for (final curve in [
        t.line(o, o),
        t.ellipse(o, o, x),
        t.ellipse(o, z, o),
        t.intcurve([const Word('nubs'), 0, 0, 2]),
        t.intcurve([const Word('nubs'), 1, 0, 2, 0.0, const Word('x')]),
        t.intcurve([const Word('nubs'), 3, 0, 2, 0.0, 1, 1.0, 1, 0.0]),
        t.intcurve([
          const Word('nubs'),
          ...[1, 0, 2, 0.0, 1, 1.0, 1],
          ...List.filled(6, const Word('x')),
        ]),
      ]) {
        t.face(shell, surfaces.first, [
          [(t.edge(a, b, curve), false)],
        ]);
      }
      for (final s in surfaces) {
        t.face(shell, s, [
          [
            (t.edge(a, b, none), false),
            (t.edge(b, c, none), false),
            (t.edge(c, a, none), false),
          ],
        ]);
      }
      final d = readSat(t.text());
      expect(d.modelSpace, isEmpty);
    });
  });
}
