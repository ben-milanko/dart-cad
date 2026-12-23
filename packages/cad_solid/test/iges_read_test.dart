import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

import 'support/iges_text.dart';
import 'support/step_text.dart' show partMesh;

void main() {
  const pi = math.pi;
  CadVec3 v(double x, double y, [double z = 0]) => CadVec3(x, y, z);
  List<String> messages(CadDrawing d) => [
    for (final e in d.diagnostics) e.message,
  ];

  void expectVolume(CadDrawing d, double volume, [double off = 0.01]) {
    expect(messages(d), isEmpty);
    final m = partMesh(d);
    expect(m.isClosed, isTrue);
    expect(m.volume, closeTo(volume, volume * off));
  }

  final plate = subtractSolids(
    boxSolid(40, 30, 5),
    cylinderSolid(4, 20, frame: frameAt(v(20, 15, -5), CadVec3.unitZ)),
  );

  group('solids as this library has them', () {
    void both(String name, Solid s, [double off = 0.01]) {
      final own = meshSolid(s, tolerance: 0.001).volume;
      test('$name, as a solid', () {
        expectVolume((IgesText()..solid(s)).read(), own, off);
      });
      test('$name, as loose surfaces', () {
        expectVolume((IgesText()..loose(s)).read(), own, off);
      });
      test('$name, with lines turned about its axis', () {
        expectVolume((IgesText(turned: true)..solid(s)).read(), own, off);
        expectVolume((IgesText(turned: true)..loose(s)).read(), own, off);
      });
    }

    both('a box', boxSolid(10, 20, 30));
    both('a cylinder', cylinderSolid(5, 20));
    both('a cone', coneSolid(5, 10));
    both('a cut cone', coneSolid(5, 10, topRadius: 2));
    both('a ball', sphereSolid(10), 0.02);
    both('a ring', torusSolid(20, 5), 0.02);
    both('a plate with a hole', plate);
    both(
      'a cylinder cut at a slant',
      subtractSolids(
        cylinderSolid(5, 20),
        boxSolid(60, 60, 60, frame: frameAt(v(-30, -30, 0), v(-1, 0, 2))),
      ),
    );
  });

  test('is told from other files', () {
    final t = IgesText()..solid(boxSolid(1, 1, 1));
    expect(isIges(t.bytes), isTrue);
    expect(isIges(utf8.encode('\n\n$t')), isTrue);
    expect(isIges(utf8.encode('$t'.replaceAll('\n', '\r\n'))), isTrue);
    expect(isIges(ascii.encode('ISO-10303-21;')), isFalse);
    expect(isIges(ascii.encode('${''.padRight(72)}X      1\n')), isFalse);
    expect(isIges(ascii.encode('${''.padRight(72)}S      1\n')), isFalse);
    expect(isIges(ascii.encode('${''.padRight(72)}S      1\n' * 802)), isFalse);
    expect(isIges(Uint8List(0)), isFalse);
    expect(isIges(Uint8List.fromList(List.filled(90, 0xe9))), isFalse);
    expect(() => readIges(Uint8List(5)), throwsFormatException);
    expect(isSolidFile(t.bytes), isTrue);
    expectVolume(readSolidFile(t.bytes), 1);
  });

  group('units', () {
    double wide(IgesText t, [CadUnits units = CadUnits.millimeters]) =>
        partMesh((t..solid(boxSolid(1, 1, 1))).read(units: units)).volume;
    double cube(double x) => x * x * x;
    test('by number, name, or neither', () {
      expect(wide(IgesText(unit: 1)), closeTo(cube(25.4), 1e-3));
      expect(wide(IgesText(unit: 10)), closeTo(1000, 1e-6));
      expect(wide(IgesText(unit: 3, unitName: 'cm')), closeTo(1000, 1e-6));
      expect(wide(IgesText(unit: 3, unitName: 'ELL')), closeTo(1, 1e-9));
      expect(
        wide(IgesText(unit: null, unitName: null)),
        closeTo(cube(25.4), 1e-3),
      );
    });
    test('become those of the drawing', () {
      expect(wide(IgesText(unit: 6), CadUnits.centimeters), closeTo(1e6, 1e-3));
    });
  });

  test('other marks between values', () {
    final t = IgesText(comma: '/', end: '#')..solid(plate, label: 'A');
    expectVolume(t.read(), meshSolid(plate, tolerance: 0.001).volume);
  });

  test('numbers as Fortran has them, and texts that are not in UTF-8', () {
    final t = IgesText()..add(110, [0, 0, 0, 25, 0, 0]);
    final s = '$t'.replaceFirst('110,0,0,0,25,0,0;', '110,,,, 25D0,,0; ');
    final l = readIges(
      Uint8List.fromList(latin1.encode(s.replaceFirst('A file', 'Ä file'))),
    ).modelSpace.single;
    expect((l as CadLine).end, v(25, 0));
  });

  group('solids', () {
    test('with hollows', () {
      final d =
          (IgesText()..solid(
                boxSolid(10, 10, 10),
                hollows: [
                  boxSolid(2, 2, 2, frame: frameAt(v(4, 4, 4), CadVec3.unitZ)),
                ],
              ))
              .read();
      expectVolume(d, 992);
    });

    test('of a shell by itself', () {
      final t = IgesText()..solid(boxSolid(1, 2, 3), shellOnly: true);
      expectVolume(t.read(), 6);
    });

    test('have names and colours', () {
      final t = IgesText();
      final name = t.part(406, [1, 'Bracket'], form: 15);
      final other = t.part(406, [1, ' '], form: 15);
      final own = t.part(314, [100, 50, 0]);
      final s = boxSolid(1, 1, 1);
      t
        ..solid(s, more: [0, 2, other, name], color: 2)
        ..solid(s, label: 'LID', number: '7', color: -own)
        ..solid(s, label: 'BOLT', color: 1)
        ..solid(s, color: -99);
      final d = t.read(name: 'File');
      expect(
        [for (final e in d.modelSpace) (e as CadInsert).block],
        ['Bracket', 'LID7', 'BOLT', 'File'],
      );
      CadColor color(String b) => d.blocks[b]!.entities.first.props.color;
      expect(color('Bracket'), const CadTrueColor(0xff0000));
      expect(color('LID7'), const CadTrueColor(0xff8000));
      expect(color('BOLT'), CadColor.byLayer);
      expect(color('File'), CadColor.byLayer);
      expect(PartSource.decode(d.blocks['LID7']!.source)!.data['from'], 'iges');
    });

    test('moved by a matrix, or mirrored by one', () {
      final wedge = coneSolid(5, 10, topRadius: 2);
      final t = IgesText();
      final m = t.matrix(frameAt(v(100, 0), v(1, 0, 0)));
      final d = (t..solid(wedge, matrix: m)).read();
      expect(partMesh(d).points.every((p) => p.x > 99.9), isTrue);
      final mirrored = IgesText();
      final by = mirrored.matrix(
        Frame3(v(0, 0), v(-1, 0), v(0, 1), CadVec3.unitZ),
        form: 1,
      );
      final e = (mirrored..solid(wedge, matrix: by)).read();
      expect(partMesh(e).isClosed, isTrue);
      expect(partMesh(e).volume, greaterThan(0));
    });

    test('whose faces are missing', () {
      final t = IgesText();
      final shell = t.part(514, [
        2,
        0,
        1,
        t.part(510, [0, 0, 1]),
        1,
      ]);
      t.add(186, [shell, 1, 0]);
      final d = t.read();
      expect(d.modelSpace, isEmpty);
      expect(messages(d), hasLength(2));
    });
  });

  group('groups', () {
    test('used in two places', () {
      final t = IgesText();
      final s = t.solid(boxSolid(1, 1, 1), used: true, label: 'NUT');
      final l = t.line(v(0, 0), v(2, 0));
      final def = t.add(308, [0, 'Pair', 2, s, l], status: '00000201');
      final turned = t.matrix(frameAt(v(5, 0), v(1, 0)));
      t
        ..add(408, [def, 10, 0, 0, 2])
        ..add(408, [def, 0, 3, 0, 1], matrix: turned, color: 3);
      final d = t.read();
      final [a as CadInsert, b as CadInsert] = d.modelSpace;
      expect((a.block, a.position, a.scale.x), ('Pair', v(10, 0), 2.0));
      expect(b.block, 'Pair');
      expect(b.normal, v(1, 0));
      expect(b.props.color, const CadTrueColor(0x00ff00));
      expect(d.blocks['Pair']!.entities, [isA<CadInsert>(), isA<CadLine>()]);
      expect(d.blocks, contains('NUT'));
    });

    test('of solids, each at its own place', () {
      final t = IgesText();
      final s = t.solid(boxSolid(1, 1, 1), used: true);
      final m = t.matrix(frameAt(v(5, 0), CadVec3.unitZ));
      final mirror = t.matrix(
        Frame3(v(0, 0), v(-1, 0), v(0, 1), CadVec3.unitZ),
      );
      final inner = t.part(184, [2, s, s, 0, m]);
      final use = t.part(430, [inner], matrix: m);
      t.add(184, [3, use, s, s, m, mirror, 0], label: 'ALL');
      final d = t.read(name: 'P');
      expect(messages(d), hasLength(1));
      final all = d.blocks[(d.modelSpace.single as CadInsert).block]!;
      expect(all.name, 'ALL');
      final [a as CadInsert, b as CadInsert] = all.entities;
      expect(a.position.x, 10);
      expect(b.position.x, 0);
      expect(d.blocks[a.block]!.entities, hasLength(2));
    });

    test('of a solid moved, mirrored, or of nothing', () {
      final t = IgesText();
      final s = t.solid(boxSolid(1, 1, 1), used: true);
      final m = t.matrix(frameAt(v(5, 0), CadVec3.unitZ));
      final mirror = t.matrix(
        Frame3(v(0, 0), v(-1, 0), v(0, 1), CadVec3.unitZ),
      );
      t
        ..add(430, [s], matrix: m)
        ..add(430, [s], matrix: mirror)
        ..add(430, [0])
        ..add(408, [
          t.part(308, [0, 'Empty', 0]),
          0,
          0,
          0,
          1,
        ]);
      final d = t.read();
      expect((d.modelSpace.single as CadInsert).position.x, 5);
      expect(messages(d), hasLength(1));
    });

    test('inside themselves', () {
      // The second entity uses the first, and that the second.
      final t = IgesText()
        ..add(308, [0, 'A', 1, 3])
        ..add(408, [1, 0, 0, 0, 1])
        ..add(408, [1, 0, 0, 0, 1]);
      expect(t.read().modelSpace, isEmpty);
    });
  });

  group('surfaces', () {
    double area(CadDrawing d) => partMesh(d).area;

    /// Loops of straight lines on [on].
    int ring(IgesText t, int on, List<CadVec3> p, {int? flat}) => t.part(142, [
      0,
      on,
      flat ?? 0,
      if (flat == null)
        t.part(102, [
          p.length,
          for (var i = 0; i < p.length; i++)
            t.line(p[i], p[(i + 1) % p.length]),
        ])
      else
        0,
      1,
    ]);

    test('between two curves', () {
      final t = IgesText();
      final a = t.line(v(0, 0), v(10, 0));
      final b = t.line(v(10, 0, 5), v(0, 0, 5));
      t.trimmed(t.part(118, [a, b, 1, 0], form: 1), [], ownOutline: true);
      expect(area(t.read()), closeTo(50, 1e-6));
      // One with a bend, the other straight.
      final u = IgesText();
      final c = u.part(102, [
        3,
        u.line(v(0, 0), v(5, 0)),
        u.part(100, [0, 5, 5, 5, 0, 10, 5]),
        u.spline(BSpline(1, const [0, 0, 1, 1], [v(10, 5), v(10, 10)])),
      ]);
      final d = u.line(v(0, 0, 5), v(10, 10, 5));
      u.add(118, [c, d, 0, 0], form: 1);
      expect(messages(u.read()), isEmpty);
      expect(area(u.read()), greaterThan(70));
    });

    test('moved along a line', () {
      final t = IgesText();
      final c = t.part(100, [0, 0, 0, 5, 0, -5, 0]);
      t.add(122, [c, 5, 0, 10]);
      expect(area(t.read()), closeTo(50 * pi, 0.5));
      // With a square cut out by its parameters, and by points.
      for (final flat in [true, false]) {
        final u = IgesText();
        final on = u.part(122, [
          u.part(110, [0, 0, 0, 10, 0, 0]),
          0,
          0,
          10,
        ]);
        final p = [v(.2, .2), v(.2, .4), v(.4, .4), v(.4, .2)];
        u.trimmed(on, [
          ring(
            u,
            on,
            [for (final q in p) v(q.x * 10, 0, q.y * 10)],
            flat: flat
                ? u.part(106, [
                    1,
                    5,
                    0,
                    for (final q in [...p, p.first]) ...[q.x, q.y],
                  ], form: 11)
                : null,
          ),
        ], ownOutline: true);
        expect(area(u.read()), closeTo(96, 1e-6), reason: '$flat');
      }
    });

    test('of a chain of curves, straight and not', () {
      final t = IgesText();
      final s = BSpline(1, const [0, 0, 1, 1], [v(10, 0), v(10, 10)]);
      final c = t.part(102, [2, t.line(v(0, 0), v(10, 0)), t.spline(s)]);
      t.add(122, [c, 0, 0, 5]);
      expect(area(t.read()), closeTo(100, 0.01));
    });

    test('turned about a line', () {
      final t = IgesText();
      final axis = t.line(v(0, 0), v(0, 0, 1));
      final c = t.line(v(5, 0), v(5, 0, 10));
      t.add(120, [axis, c, 0, pi]);
      expect(area(t.read()), closeTo(50 * pi, 0.5));
      // Up to its axis, all the way round, and one given by parameters.
      final u = IgesText();
      final a = u.line(v(0, 0), v(0, 0, 1));
      final slope = u.line(v(0, 0), v(3, 0, 4));
      u.add(120, [a, slope, 0, 2 * pi]);
      expect(area(u.read()), closeTo(15 * pi, 0.3));
      final w = IgesText();
      final on = w.part(120, [
        w.line(v(0, 0), v(0, 0, 1)),
        w.line(v(5, 0), v(5, 0, 10)),
        1,
        0.5,
      ]);
      w.trimmed(on, [
        ring(
          w,
          on,
          const [],
          flat: w.part(102, [
            4,
            w.line(v(.1, 1), v(.6, 1)),
            w.line(v(.6, 1), v(.6, 2)),
            w.line(v(.6, 2), v(.1, 2)),
            w.line(v(.1, 2), v(.1, 1)),
          ]),
        ),
      ]);
      expect(area(w.read()), closeTo(25, 0.1));
    });

    test('in planes', () {
      final t = IgesText();
      final square = [v(0, 0, 3), v(10, 0, 3), v(10, 10, 3), v(0, 10, 3)];
      final edge = t.part(102, [
        4,
        for (var i = 0; i < 4; i++) t.line(square[i], square[(i + 1) % 4]),
      ]);
      t.add(108, [0, 0, 2, 6, edge], form: 1);
      expect(area(t.read()), closeTo(100, 1e-6));
      // By points in the plane, and one that has no end.
      final u = IgesText();
      final on = u.part(190, [
        u.point(v(1, 1)),
        u.direction(CadVec3.unitZ),
        u.direction(v(1, 0)),
      ], form: 1);
      u
        ..trimmed(on, [
          ring(u, on, const [], flat: u.part(100, [0, 0, 0, 2, 0, 2, 0])),
        ])
        ..add(108, [0, 0, 1, 0, 0]);
      expect(area(u.read()), closeTo(4 * pi, 0.05));
      expect(messages(u.read()), isEmpty);
    });

    test('of splines, all or part of them', () {
      final s = SplineSurface(1, const [0, 0, 1, 1], 1, const [0, 0, 1, 1], [
        [v(0, 0), v(0, 10)],
        [v(10, 0), v(10, 10)],
      ]);
      final t = IgesText();
      t.trimmed(t.splineSurface(s), [], ownOutline: true);
      expect(area(t.read()), closeTo(100, 1e-6));
      final u = IgesText();
      u.trimmed(
        u.splineSurface(s, range: [0.2, 0.7, 0, 1]),
        [],
        ownOutline: true,
      );
      expect(area(u.read()), closeTo(50, 1e-6));
      final w = IgesText();
      final weighted = SplineSurface(1, s.knotsU, 1, s.knotsV, s.poles, const [
        [1, 2],
        [2, 1],
      ]);
      final on = w.splineSurface(weighted);
      w.trimmed(on, [
        ring(w, on, const [], flat: w.part(100, [0, .5, .5, .9, .5, .9, .5])),
      ]);
      expect(area(w.read()), inInclusiveRange(20, 70));
    });

    test('of powers', () {
      // x = 10 s, y = 10 t, flat, in two patches along s.
      List<double> patch(double from) => [
        ...[from, 10, 0, 0, for (var i = 0; i < 12; i++) 0.0],
        ...[0, 0, 0, 0, 10, 0, 0, 0, for (var i = 0; i < 8; i++) 0.0],
        for (var i = 0; i < 16; i++) 0.0,
      ];
      final nothing = [for (var i = 0; i < 48; i++) 0.0];
      final values = [
        ...[3, 1, 2, 1, 0, 1, 2, 0, 1],
        ...patch(0),
        ...nothing,
        ...patch(10),
        ...[...nothing, ...nothing, ...nothing],
      ];
      expect(area((IgesText()..add(114, values)).read()), closeTo(200, 1e-6));
      for (final (i, wrong) in [(2, 0), (5, 9)]) {
        final d = (IgesText()..add(114, [...values]..[i] = wrong)).read();
        expect(messages(d), hasLength(2));
      }
      expect(
        messages((IgesText()..add(114, values.sublist(0, 60))).read()),
        hasLength(2),
      );
    });

    test('at a distance of others', () {
      for (final (side, radius) in [(1.0, 7.0), (-1.0, 3.0)]) {
        final t = IgesText();
        final c = t.part(192, [
          t.point(v(0, 0)),
          t.direction(CadVec3.unitZ),
          5,
        ]);
        final on = t.part(140, [side, 0, 0, 2, c]);
        final low = t.curve(
          EllipseCurve.circle(v(0, 0), v(1, 0), v(0, 1), radius),
          0,
          2 * pi,
        );
        final high = t.curve(
          EllipseCurve.circle(v(0, 0, 4), v(1, 0), v(0, -1), radius),
          0,
          2 * pi,
        );
        t.trimmed(on, [
          for (final c in [low, high]) t.part(142, [0, on, 0, c, 2]),
        ]);
        expect(area(t.read()), closeTo(8 * pi * radius, 0.5));
      }
      expect(
        messages((IgesText()..add(140, [0, 0, 1, 2, 0])).read()),
        hasLength(2),
      );
    });

    test('with a boundary of curves', () {
      final t = IgesText();
      final on = t.part(190, [t.point(v(0, 0)), t.direction(CadVec3.unitZ)]);
      final p = [v(0, 0), v(10, 0), v(10, 10), v(0, 10)];
      final b = t.part(141, [
        ...[0, 1, on, 4],
        ...[t.line(p[0], p[1]), 1, 0],
        // Drawn the other way, and with a curve by parameters.
        ...[t.line(p[2], p[1]), 2, 1, t.line(p[2], p[1])],
        ...[t.line(p[2], p[3]), 1, 0],
        ...[t.line(p[3], p[0]), 1, 0],
      ]);
      t.add(143, [0, on, 1, b]);
      expect(area(t.read()), closeTo(100, 1e-6));
    });

    test('whole balls and rings', () {
      final t = IgesText();
      t.add(196, [t.point(v(0, 0)), 5]);
      expectVolume(t.read(), 500 / 3 * pi, 0.03);
    });

    test('a ring by a circle turned, whichever way its edge goes', () {
      for (final back in [false, true]) {
        final t = IgesText();
        final m = t.matrix(frameAt(v(20, 0), v(0, -1), v(1, 0)));
        final on = t.part(120, [
          t.line(v(0, 0), v(0, 0, 1)),
          t.part(100, [0, 0, 0, 5, 0, 5, 0], matrix: m),
          0,
          2 * pi,
        ]);
        int round(double r, CadVec3 at, CadVec3 y) =>
            t.curve(EllipseCurve.circle(at, v(1, 0), y, r), 0, 2 * pi);
        final up = back ? -1.0 : 1.0;
        final outline = t.part(102, [
          4,
          round(25, v(0, 0), v(0, 1)),
          round(5, v(20, 0), v(0, 0, up)),
          round(25, v(0, 0), v(0, -1)),
          round(5, v(20, 0), v(0, 0, -up)),
        ]);
        t.trimmed(on, [
          t.part(142, [0, on, 0, outline, 2]),
        ]);
        expectVolume(t.read(), 2 * pi * pi * 20 * 25, 0.02);
      }
    });

    test('in inches, with a curve for an outline', () {
      final t = IgesText(unit: 1);
      final on = t.part(190, [t.point(v(0, 0)), t.direction(CadVec3.unitZ)]);
      t.trimmed(on, [
        t.part(100, [0, 0, 0, 1, 0, 1, 0]),
      ]);
      expect(area(t.read(units: CadUnits.inches)), closeTo(pi, 0.01));
    });

    test('that are there twice', () {
      final t = IgesText()
        ..loose(boxSolid(1, 1, 1))
        ..loose(
          boxSolid(1, 1, 1, frame: frameAt(v(1e-7, 1e-7, 1e-7), CadVec3.unitZ)),
        );
      expect(partMesh(t.read()).area, greaterThan(5.9));
    });

    test('inside each other are hollows', () {
      Solid box(double size, double at) => boxSolid(
        size,
        size,
        size,
        frame: frameAt(v(at, at, at), CadVec3.unitZ),
      );
      final d =
          (IgesText()
                ..loose(box(2, 4))
                ..loose(box(10, 0), color: 4)
                ..loose(box(1, 4.5))
                ..loose(box(3, 20)))
              .read(name: 'P');
      final volumes = [
        for (final b in d.blocks.values.where(isForeignSolid))
          meshOfBlock(b, d.block).volume.roundToDouble(),
      ]..sort();
      expect(volumes, [1, 27, 992]);
      expect(d.modelSpace, hasLength(3));
    });

    test('with gaps are one part, seen from the same side', () {
      final t = IgesText()..loose(boxSolid(10, 10, 10));
      // Without the last face.
      final open = Solid([
        SolidLump(
          SolidShell(boxSolid(10, 10, 10).faces.toList().sublist(0, 5)),
        ),
      ]);
      final u = IgesText()..loose(open);
      expect(partMesh(t.read()).isClosed, isTrue);
      final m = partMesh(u.read());
      expect(m.isClosed, isFalse);
      expect(m.area, closeTo(500, 1e-6));
    });

    test('that nobody could have', () {
      final t = IgesText();
      final p = t.point(v(0, 0)), z = t.direction(CadVec3.unitZ);
      final none = t.direction(v(0, 0));
      final short = t.line(v(0, 0), v(0, 0));
      final l = t.line(v(0, 0), v(1, 0));
      for (final (type, values) in [
        (108, [0, 0, 0, 1, 0]),
        (118, [short, l, 0, 0]),
        (
          122,
          [
            t.part(102, [0]),
            0,
            0,
            1,
          ],
        ),
        (120, [short, l, 0, 1]),
        (120, [l, 0, 0, 1]),
        (122, [0, 0, 0, 1]),
        (122, [l, 0, 0, 0]),
        (128, [0, 0, 0, 0]),
        (128, [1, 1, 1, 1, 0, 0, 1, 0, 0]),
        (190, [p, none, 0]),
        (190, [0, z, 0]),
        (192, [p, z, 0]),
        (194, [p, z, -1, 0]),
        (196, [p, 0]),
        (198, [p, z, 5, 0]),
        (150, [1, 1, 1]),
      ]) {
        t.add(type, values);
      }
      final d = t.read();
      expect(d.modelSpace, isEmpty);
      expect(messages(d).join(), contains('150 (block)'));
    });

    test('whose outline is not known', () {
      final t = IgesText();
      final on = t.part(192, [t.point(v(0, 0)), t.direction(CadVec3.unitZ), 5]);
      t
        ..trimmed(on, [ring(t, on, const [], flat: t.line(v(0, 0), v(1, 1)))])
        ..trimmed(on, [ring(t, on, const [], flat: 0)]);
      final d = t.read();
      expect(d.modelSpace, isEmpty);
      expect(messages(d), isNotEmpty);
    });
  });

  group('curves', () {
    List<CadEntity> read(void Function(IgesText t) add) {
      final t = IgesText();
      add(t);
      final d = t.read(units: CadUnits.centimeters);
      expect(messages(d), isEmpty);
      return d.modelSpace;
    }

    test('of lines', () {
      final all = read((t) {
        t
          ..add(110, [0, 0, 0, 10, 20, 30], color: 5)
          ..add(106, [1, 3, 7, 0, 0, 10, 0, 10, 10], form: 11)
          ..add(106, [2, 2, 0, 0, 1, 10, 0, 1], form: 12)
          ..add(106, [3, 2, 0, 0, 1, 0, 0, 1, 10, 0, 1, 0, 0, 1], form: 13)
          ..add(116, [1, 1, 1, 0])
          ..add(110, [0, 0, 0, 1, 1, 1], status: '01000000')
          ..add(110, [0, 0, 0, 1, 1, 1], status: '00000100');
      });
      final lines = all.cast<CadLine>();
      expect((lines.first.end - v(1, 2, 3)).length, lessThan(1e-12));
      expect(lines.first.props.color, const CadTrueColor(0xffff00));
      expect([
        for (final l in lines) l.end.z,
      ], [3, .7, .7, .1, .1].map((z) => closeTo(z, 1e-12)));
    });

    test('of circles', () {
      final [a as CadArc, c as CadCircle, u as CadArc] = read((t) {
        final m = t.matrix(frameAt(v(0, 0, 10), v(1, 0), v(0, 1)));
        t
          ..add(100, [5, 10, 20, 20, 20, 10, 30])
          ..add(100, [0, 0, 0, 10, 0, 10, 0])
          ..add(100, [0, 0, 0, 10, 0, 0, 10], matrix: m);
      });
      expect(a.center, v(1, 2, .5));
      expect((a.radius, a.startAngle), (1, 0));
      expect(a.endAngle, closeTo(pi / 2, 1e-12));
      expect(c.radius, 1);
      expect((u.normal - v(1, 0)).length, lessThan(1e-12));
      expect(u.endAngle - u.startAngle, closeTo(pi / 2, 1e-12));
    });

    test('of conics', () {
      final all = read((t) {
        t
          // 20 wide and 10 high, a quarter of it; higher than wide, whole.
          ..add(104, [25, 0, 100, 0, 0, -2500, 0, 10, 0, 0, 5], form: 1)
          ..add(104, [100, 0, 25, 0, 0, -2500, 0, 5, 0, 5, 0], form: 1)
          // y = x squared, and x y = 1.
          ..add(104, [1, 0, 0, 0, -1, 0, 0, -1, 1, 2, 4], form: 3)
          ..add(104, [0, 1, 0, 0, 0, -1, 0, .5, 2, 2, .5], form: 2);
      });
      final e = all[0] as CadEllipse, f = all[1] as CadEllipse;
      expect((e.majorAxis, e.ratio), (v(1, 0), .5));
      expect(e.endParam, closeTo(pi / 2, 1e-12));
      expect(f.majorAxis.y.abs(), closeTo(1, 1e-12));
      expect(f.endParam, closeTo(2 * pi, 1e-12));
      for (final (i, on) in [
        (2, (CadVec3 p) => p.y - p.x * p.x),
        (3, (CadVec3 p) => p.x * p.y - 1),
      ]) {
        final s = BSpline.fromEntity(all[i] as CadSpline)!;
        for (var k = 0; k <= 8; k++) {
          expect(on(s.at(k / 8).$1 * 10), closeTo(0, 1e-9));
        }
      }
    });

    test('of splines and powers', () {
      final [s as CadSpline, p as CadSpline] = read((t) {
        t
          ..spline(
            BSpline(2, const [0, 0, 0, 1, 1, 1], [v(0, 0), v(5, 5), v(10, 0)]),
            used: false,
            range: [0.5, 1],
          )
          ..add(112, [
            ...[3, 1, 3, 2, 0, 1, 3],
            // x = t, y = t cubed, then x = 1 + t, y = 1.
            ...[0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0],
            ...[1, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0],
          ]);
      });
      expect(s.controlPoints.first, v(.5, .25));
      expect(s.controlPoints.last, v(1, 0));
      final b = BSpline.fromEntity(p)!;
      expect((b.at(.5).$1 * 10 - v(.5, .125)).length, lessThan(1e-12));
      expect((b.at(2).$1 * 10 - v(2, 1)).length, lessThan(1e-12));
    });

    test('that nobody could have', () {
      for (final (type, form, values) in [
        (100, 0, [0, 0, 0, 0, 0, 0, 0]),
        (102, 0, [1, 0]),
        (104, 1, [1, 1, 1, 0, 0, -1, 0, 1, 0, 0, 1]),
        (104, 1, [1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1]),
        (104, 3, [1, 0, 0, 0, -1, 0, 0, 1, 1, 1, 1]),
        (104, 2, [0, 1, 0, 0, 0, -1, 0, 1, 1, -1, -2]),
        (106, 20, [1, 1, 0, 0, 0]),
        (112, 0, [3, 1, 3, 1, 1, 0, 0]),
        (126, 0, [0, 0]),
        (126, 0, [1, 1, 0, 0, 1, 0]),
        (126, 0, [1, 1, 0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 1]),
        (130, 0, [0]),
      ]) {
        final d = (IgesText()..add(type, values, form: form)).read();
        expect(d.modelSpace, isEmpty, reason: '$type $values');
        expect(messages(d).first, contains('IGES entity'));
      }
    });
  });

  test('broken files give what they have', () {
    final t = IgesText()
      ..solid(plate)
      ..loose(coneSolid(5, 10))
      ..add(408, [1, 0, 0, 0, 1]);
    final bytes = t.bytes;
    final r = math.Random(5);
    for (var i = 0; i < 150; i++) {
      final b = Uint8List.fromList(bytes);
      for (var k = 0; k < 1 + i % 12; k++) {
        b[162 + r.nextInt(b.length - 162)] = 0x20 + r.nextInt(0x40);
      }
      readIges(b);
      readIges(Uint8List.sublistView(bytes, 0, 500 + r.nextInt(5000)));
    }
  });
}
