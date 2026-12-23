import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

import 'support/step_text.dart';

void main() {
  const pi = math.pi;
  CadVec3 v(double x, double y, double z) => CadVec3(x, y, z);

  /// Expects one closed part of this volume, give or take a part of it.
  void expectVolume(CadDrawing d, double volume, [double off = 0.01]) {
    expect(d.diagnostics.map((e) => e.message), isEmpty);
    final m = partMesh(d);
    expect(m.isClosed, isTrue);
    expect(m.volume, closeTo(volume, volume * off));
  }

  group('what this library writes', () {
    void both(String name, Solid s, [double off = 0.01]) {
      test(name, () {
        final own = meshSolid(s, tolerance: 0.001);
        final d = readStep(utf8.encode(encodeStep([(name: 'P', solid: s)])));
        expectVolume(d, own.volume, off);
      });
    }

    both('a box', boxSolid(10, 20, 30));
    both('a cylinder', cylinderSolid(5, 20));
    both('a cone', coneSolid(5, 10));
    both('a cut cone', coneSolid(5, 10, topRadius: 2));
    both('a ball', sphereSolid(10), 0.02);
    both('a ring', torusSolid(20, 5), 0.02);
    both(
      'a plate with a hole',
      subtractSolids(
        boxSolid(40, 30, 5),
        cylinderSolid(4, 20, frame: frameAt(v(20, 15, -5), CadVec3.unitZ)),
      ),
    );
    both(
      'two cylinders across each other',
      uniteSolids(
        cylinderSolid(10, 40),
        cylinderSolid(6, 40, frame: frameAt(v(-20, 0, 20), v(1, 0, 0))),
      ),
      0.02,
    );

    test('is told from other files', () {
      expect(isStep(ascii.encode('\n\nISO-10303-21;')), isTrue);
      expect(isStep(ascii.encode('0\nSECTION')), isFalse);
      expect(isStep(Uint8List(0)), isFalse);
      expect(() => readStep(Uint8List(5)), throwsFormatException);
    });

    test('keeps names and gives parts a source', () {
      final d = readStep(
        utf8.encode(
          encodeStep([
            (name: 'Left/right', solid: boxSolid(1, 1, 1)),
            (name: 'Left/right', solid: boxSolid(2, 1, 1)),
          ]),
        ),
      );
      final names = d.blocks.values.where(isForeignSolid).map((b) => b.name);
      expect(names, ['Left_right', 'Left_right (2)']);
      final source = PartSource.decode(d.block('Left_right')!.source)!;
      expect(source.kind, PartSource.importedKind);
      expect(source.name, 'Left_right');
      expect(source.importedFaces, List.filled(6, 2));
      expect(source.mesh(), isNull);
    });
  });

  group('faces that go all the way round', () {
    /// A cylinder as other programs write it: one side with a seam.
    CadDrawing cylinder({
      bool wrongLoops = false,
      String kind = 'FACE_BOUND',
      double height = 10,
    }) {
      final t = StepText();
      final a = t.vertex(v(5, 0, 0)), b = t.vertex(v(5, 0, height));
      final low = t.edge(a, a, t.circle(5));
      final high = t.edge(b, b, t.circle(5, v(0, 0, height)));
      final seam = t.edge(a, b, t.line(v(5, 0, 0), v(5, 0, height)));
      final side = t.add("CYLINDRICAL_SURFACE('',${t.axis()},5.)");
      return (t..product(
            t.shape([
              t.solid([
                if (wrongLoops)
                  // Two rings without a seam, both turning the same way.
                  t.face(side, [
                    t.loop([(low, true)]),
                    t.loop([(high, true)]),
                  ])
                else
                  t.face(side, [
                    t.loop([
                      (low, true),
                      (seam, true),
                      (high, false),
                      (seam, false),
                    ], as: kind),
                  ]),
                t.face(t.add("PLANE('',${t.axis()})"), [
                  t.loop([(low, false)]),
                ], false),
                t.face(t.add("PLANE('',${t.axis(v(0, 0, height))})"), [
                  t.loop([(high, true)]),
                ]),
              ]),
            ]),
            'Rod',
          ))
          .read();
    }

    test('a cylinder with a seam', () => expectVolume(cylinder(), 250 * pi));
    test('one with two rings', () {
      expectVolume(cylinder(wrongLoops: true), 250 * pi);
    });

    test('a ball with a seam between its poles', () {
      final t = StepText();
      final a = t.vertex(v(0, 0, -5)), b = t.vertex(v(0, 0, 5));
      final seam = t.edge(
        a,
        b,
        t.circle(5, CadVec3.zero, v(0, -1, 0), v(1, 0, 0)),
      );
      final s = t.add("SPHERICAL_SURFACE('',${t.axis()},5.)");
      t.product(
        t.shape([
          t.solid([
            t.face(s, [
              t.loop([(seam, true), (seam, false)]),
            ]),
          ]),
        ]),
        'Ball',
      );
      expectVolume(t.read(), 4 / 3 * pi * 125, 0.03);
    });

    test('a ball bounded by a single vertex, or by nothing', () {
      for (final bare in [true, false]) {
        final t = StepText();
        final s = t.add("SPHERICAL_SURFACE('',${t.axis()},5.)");
        final l = t.add("VERTEX_LOOP('',${t.vertex(v(0, 0, 5))})");
        t.product(
          t.shape([
            t.solid([
              t.face(s, [if (!bare) t.add("FACE_BOUND('',$l,.T.)")]),
            ]),
          ]),
          'Ball',
        );
        expectVolume(t.read(), 4 / 3 * pi * 125, 0.03);
      }
    });

    test('a ring with two seams', () {
      final t = StepText();
      final a = t.vertex(v(12, 0, 0));
      final round = t.edge(a, a, t.circle(12));
      final across = t.edge(a, a, t.circle(2, v(10, 0, 0), v(0, -1, 0)));
      final s = t.add("TOROIDAL_SURFACE('',${t.axis()},10.,2.)");
      t.product(
        t.shape([
          t.solid([
            t.face(s, [
              t.loop([
                (round, true),
                (across, true),
                (round, false),
                (across, false),
              ]),
            ]),
          ]),
        ]),
        'Ring',
      );
      expectVolume(t.read(), 2 * pi * pi * 10 * 4, 0.03);
    });

    /// A ball cut level at [z], keeping what is below, or above.
    CadDrawing cap(double z, {required bool below, bool backwards = false}) {
      final t = StepText();
      final r = math.sqrt(25 - z * z);
      final a = t.vertex(v(r, 0, z));
      final rim = t.edge(a, a, t.circle(r, v(0, 0, z)));
      final ball = t.add("SPHERICAL_SURFACE('',${t.axis()},5.)");
      final flat = t.add("PLANE('',${t.axis(v(0, 0, z))})");
      t.product(
        t.shape([
          t.solid([
            t.face(ball, [
              t.loop([(rim, below == backwards)]),
            ]),
            t.face(flat, [
              t.loop([(rim, below)]),
            ], below),
          ]),
        ]),
        'Cap',
      );
      return t.read();
    }

    test('part of a ball round its pole', () {
      const h = 3.0;
      const small = pi * h * h * (15 - h) / 3;
      expectVolume(cap(2, below: false), small, 0.03);
      expectVolume(cap(2, below: true), 500 / 3 * pi - small, 0.03);
      // Some programs write the outline the wrong way round.
      expectVolume(cap(-2, below: true, backwards: true), small, 0.03);
      expectVolume(cap(2, below: false, backwards: true), small, 0.03);
    });

    test('a cone to its tip', () {
      final t = StepText();
      final a = t.vertex(v(5, 0, 0)), b = t.vertex(v(0, 0, 10));
      final rim = t.edge(a, a, t.circle(5));
      final seam = t.edge(a, b, t.line(v(5, 0, 0), v(0, 0, 10)));
      // The angle is in degrees here, and the cone opens downwards.
      final s = t.add(
        "CONICAL_SURFACE('',${t.axis(CadVec3.zero, v(0, 0, -1))},5.,"
        '${math.atan(0.5) * 180 / pi})',
      );
      final degree = t.add(
        "(CONVERSION_BASED_UNIT('DEGREE',"
        "${t.add('PLANE_ANGLE_MEASURE_WITH_UNIT(PLANE_ANGLE_MEASURE('
        '${pi / 180}),${t.add(r'(NAMED_UNIT(*)PLANE_ANGLE_UNIT()'
        r'SI_UNIT($,.RADIAN.))')})')})"
        'NAMED_UNIT(*)PLANE_ANGLE_UNIT())',
      );
      final mm = t.add(StepText.millimetres);
      final context = t.add(
        '(GEOMETRIC_REPRESENTATION_CONTEXT(3)'
        'GLOBAL_UNIT_ASSIGNED_CONTEXT(($mm,$degree)))',
      );
      t.product(
        t.shape([
          t.solid([
            t.face(s, [
              t.loop([(rim, true), (seam, true), (seam, false)]),
            ]),
            t.face(t.add("PLANE('',${t.axis()})"), [
              t.loop([(rim, false)]),
            ], false),
          ]),
        ], context: context),
        'Cone',
      );
      expectVolume(t.read(), pi * 25 * 10 / 3);
    });
  });

  group('kinds of solids', () {
    test('flat faces with corners only', () {
      final t = StepText();
      final p = [v(0, 0, 0), v(6, 0, 0), v(0, 6, 0), v(0, 0, 6)];
      String side(List<int> c) =>
          t.add("FACE('',(${t.poly([for (final i in c) p[i]])}))");
      // Faces of this kind say no surface, so it can only be left out.
      final bare = side([0, 2, 1]);
      String flat(List<int> c) {
        final n = (p[c[1]] - p[c[0]]).cross(p[c[2]] - p[c[0]]);
        return t.add(
          "FACE_SURFACE('',(${t.poly([for (final i in c) p[i]])}),"
          "${t.add("PLANE('',${t.axis(p[c[0]], n, p[c[1]] - p[c[0]])})")},.T.)",
        );
      }

      final faces = [
        flat([0, 2, 1]),
        flat([0, 1, 3]),
        flat([1, 2, 3]),
        flat([0, 3, 2]),
      ];
      final solid = t.add("FACETED_BREP('',${t.shell(faces)})");
      t.shape([solid], kind: 'FACETED_BREP_SHAPE_REPRESENTATION');
      expectVolume(t.read(name: 'Tip'), 36);
      expect(t.read(name: 'Tip').block('Tip'), isNotNull);

      final other = t.add("FACETED_BREP('',${t.shell([bare])})");
      t.shape([other]);
      expect(
        t.read().diagnostics.map((d) => d.message),
        contains('1 x face on  left out'),
      );
    });

    test('hollow ones, written both ways', () {
      for (final complex in [false, true]) {
        final t = StepText();
        final out = t.shell(t.box(10, 10, 10));
        // Small enough to be inside, and not where it touches.
        final hole = t.shell(t.box(4, 4, 4));
        final inner = t.add("ORIENTED_CLOSED_SHELL('',*,$hole,.F.)");
        t.product(
          t.shape([
            t.add(
              complex
                  ? "(BREP_WITH_VOIDS(($inner))GEOMETRIC_REPRESENTATION_ITEM()"
                        "MANIFOLD_SOLID_BREP($out)REPRESENTATION_ITEM('')"
                        'SOLID_MODEL())'
                  : "BREP_WITH_VOIDS('',$out,($inner))",
            ),
          ]),
          'Hollow',
        );
        final d = t.read();
        expect(d.diagnostics, isEmpty);
        expect(partMesh(d).volume, closeTo(1000 - 64, 1e-6));
      }
    });

    test('surfaces alone, and faces used backwards', () {
      final t = StepText();
      final box = t.box(2, 3, 4);
      final turned = [for (final f in box) t.add("ORIENTED_FACE('',*,$f,.F.)")];
      final shell = t.add("OPEN_SHELL('',(${turned.join(',')}))");
      final back = t.add("ORIENTED_OPEN_SHELL('',*,$shell,.F.)");
      final model = t.add("SHELL_BASED_SURFACE_MODEL('',($back))");
      t.product(
        t.shape([model], kind: 'MANIFOLD_SURFACE_SHAPE_REPRESENTATION'),
        'Skin',
      );
      expectVolume(t.read(), 24);
      expect(partMesh(t.read()).volume, greaterThan(0));

      final direct = StepText();
      direct.product(
        direct.shape([direct.shell(direct.box(2, 3, 4))]),
        'Shell',
      );
      expectVolume(direct.read(), 24);
    });

    test('says what it leaves out', () {
      final t = StepText();
      t.product(t.shape([t.add("CSG_SOLID('',#1)"), t.axis(), r'$']), 'Other');
      final d = t.read();
      expect(d.modelSpace, isEmpty);
      expect(d.diagnostics.map((e) => e.message), [
        '1 x CSG_SOLID left out',
        'There are no solids or surfaces in the file.',
      ]);
    });
  });

  group('units', () {
    test('inches, and a drawing in other units', () {
      final t = StepText();
      final mm = t.add(StepText.millimetres);
      final inch = t.add(
        "(CONVERSION_BASED_UNIT('INCH',"
        "${t.add('LENGTH_MEASURE_WITH_UNIT(LENGTH_MEASURE(25.4),$mm)')})"
        'LENGTH_UNIT()NAMED_UNIT(*))',
      );
      final context = t.add(
        '(GEOMETRIC_REPRESENTATION_CONTEXT(3)'
        'GLOBAL_UNIT_ASSIGNED_CONTEXT(($inch)))',
      );
      t.product(t.shape([t.solid(t.box(1, 2, 3))], context: context), 'Inches');
      expectVolume(t.read(), 6 * 25.4 * 25.4 * 25.4);
      final d = t.read(units: CadUnits.inches);
      expect(d.units, CadUnits.inches);
      expectVolume(d, 6);
      expect(
        PartSource.decode(d.block('Inches')!.source)!.units,
        CadUnits.inches,
      );
    });

    test('other names of units', () {
      for (final (unit, mm) in const [
        ('(LENGTH_UNIT()SI_UNIT(.MICRO.,.METRE.))', 1e-3),
        ('(LENGTH_UNIT()SI_UNIT(.CENTI.,.METRE.))', 10.0),
        ('(LENGTH_UNIT()SI_UNIT(.DECI.,.METRE.))', 100.0),
        (r'(LENGTH_UNIT()SI_UNIT($,.METRE.))', 1000.0),
        ('(LENGTH_UNIT()SI_UNIT(.KILO.,.METRE.))', 1e6),
        (r"(CONVERSION_BASED_UNIT('INCH',$)LENGTH_UNIT())", 25.4),
        (r"(CONVERSION_BASED_UNIT('foot',$)LENGTH_UNIT())", 304.8),
        (r"(CONVERSION_BASED_UNIT('SMOOT',$)LENGTH_UNIT())", 1000.0),
      ]) {
        final t = StepText();
        t.product(
          t.shape([t.solid(t.box(10, 10, 10))], context: t.context(unit)),
          'Box',
        );
        expectVolume(t.read(), 1000 * mm * mm * mm);
      }
      final t = StepText();
      t.product(
        t.shape(
          [t.solid(t.box(10, 10, 10))],
          context: t.context(
            StepText.millimetres,
            r"(CONVERSION_BASED_UNIT('DEGREE',$)PLANE_ANGLE_UNIT())",
          ),
        ),
        'Box',
      );
      expectVolume(t.read(), 1000);
      // A shape that doesn't say is in millimetres.
      final bare = StepText();
      bare.shape([bare.solid(bare.box(10, 10, 10))], context: r'$');
      expectVolume(bare.read(), 1000);
    });
  });

  group('colours', () {
    String paint(StepText t, String color, String of, {bool line = false}) {
      final fill = line
          ? t.add("CURVE_STYLE('',\$,\$,$color)")
          : t.add(
              "SURFACE_STYLE_USAGE(.BOTH.,${t.add("SURFACE_SIDE_STYLE('',(${t.add('SURFACE_STYLE_FILL_AREA(${t.add("FILL_AREA_STYLE('',(${t.add("FILL_AREA_STYLE_COLOUR('',$color)")}))")})')}))")})",
            );
      final style = t.add('PRESENTATION_STYLE_ASSIGNMENT(($fill))');
      return t.add("STYLED_ITEM('',($style),$of)");
    }

    test('of a solid, a face and lines', () {
      final t = StepText();
      final faces = t.box(1, 1, 1);
      final solid = t.solid(faces);
      t.product(t.shape([solid]), 'Box');
      paint(t, t.add("COLOUR_RGB('',1.,0.5,0.)"), solid);
      paint(t, t.add("DRAUGHTING_PRE_DEFINED_COLOUR('blue')"), faces.first);
      paint(
        t,
        t.add("DRAUGHTING_PRE_DEFINED_COLOUR('green')"),
        faces.last,
        line: true,
      );
      t.add("STYLED_ITEM('',(\$),${faces[1]})");
      final all = t.read().block('Box')!.entities;
      expect(all.map((e) => e.props.color).toSet(), {
        const CadTrueColor(0x0000ff),
        const CadTrueColor(0xff8000),
        const CadTrueColor(0x00ff00),
      });
      expect(all.first.props.color, const CadTrueColor(0x0000ff));
      expect(all.last.props.color, const CadTrueColor(0x00ff00));
    });

    test('of a whole shape', () {
      final t = StepText();
      final shape = t.shape([t.solid(t.box(1, 1, 1))]);
      t.product(shape, 'Box');
      paint(t, t.add("DRAUGHTING_PRE_DEFINED_COLOUR('odd')"), shape);
      expect(
        t.read().block('Box')!.entities.first.props.color,
        const CadTrueColor(0xffffff),
      );
    });
  });

  group('assemblies', () {
    /// A box twice in a pair, and the pair in the whole. With [flipped] the
    /// relationships name the outer shape first.
    CadDrawing build({required bool flipped}) {
      final t = StepText();
      final context = t.context();
      final box = t.shape([t.solid(t.box(1, 2, 3))], context: context);
      final pair = t.shape(
        [t.axis()],
        context: context,
        kind: 'SHAPE_REPRESENTATION',
      );
      final top = t.shape(
        [t.axis()],
        context: context,
        kind: 'SHAPE_REPRESENTATION',
      );
      final boxes = t.product(box, 'Box'), pairs = t.product(pair, '', id: '7');
      final whole = t.product(top, 'Whole');
      void put(
        (String, String) child,
        (String, String) parent,
        CadVec3 at, [
        CadVec3 x = const CadVec3(1, 0, 0),
      ]) {
        final use = t.add(
          "NEXT_ASSEMBLY_USAGE_OCCURRENCE('','','',${parent.$2},${child.$2},\$)",
        );
        final here = t.axis(), there = t.axis(at, CadVec3.unitZ, x);
        final (a, b) = flipped ? (parent, child) : (child, parent);
        final (from, to) = flipped ? (there, here) : (here, there);
        final move = t.add("ITEM_DEFINED_TRANSFORMATION('','',$from,$to)");
        final relation = t.add(
          "(REPRESENTATION_RELATIONSHIP('','',${a.$1},${b.$1})"
          'REPRESENTATION_RELATIONSHIP_WITH_TRANSFORMATION($move)'
          'SHAPE_REPRESENTATION_RELATIONSHIP())',
        );
        final shape = t.add("PRODUCT_DEFINITION_SHAPE('','',$use)");
        t.add('CONTEXT_DEPENDENT_SHAPE_REPRESENTATION($relation,$shape)');
      }

      put((box, boxes), (pair, pairs), v(0, 0, 0));
      put((box, boxes), (pair, pairs), v(10, 0, 0), v(0, 1, 0));
      put((pair, pairs), (top, whole), v(0, 0, 100));
      return t.read();
    }

    test('in either order', () {
      for (final flipped in [false, true]) {
        final d = build(flipped: flipped);
        expect(d.diagnostics, isEmpty);
        // The whole is the drawing.
        expect(d.blocks.keys, unorderedEquals(['Box', '7']));
        final top = d.modelSpace.single as CadInsert;
        expect(top.block, '7');
        expect(top.position, v(0, 0, 100));
        expect(d.block('7')!.source, isNull);
        final [a, b] = d.block('7')!.entities.cast<CadInsert>();
        expect((a.block, b.block), ('Box', 'Box'));
        expect(b.position, v(10, 0, 0));
        expect(b.rotation, closeTo(pi / 2, 1e-9));
      }
    });

    test('of mapped items, in units of their own', () {
      final t = StepText();
      final cm = t.context('(LENGTH_UNIT()SI_UNIT(.CENTI.,.METRE.))');
      final box = t.shape([t.solid(t.box(1, 1, 1))], context: cm);
      final map = t.add('REPRESENTATION_MAP(${t.axis()},$box)');
      final item = t.add("MAPPED_ITEM('',$map,${t.axis(v(5, 0, 0))})");
      final o = t.point(v(0, 7, 0));
      final x = t.direction(v(0, 1, 0)), y = t.direction(v(-1, 0, 0));
      String turned(String z) => t.add(
        "MAPPED_ITEM('',$map,${t.add("CARTESIAN_TRANSFORMATION_OPERATOR_3D('',\$,$x,$y,$o,1.,$z)")})",
      );
      final none = t.add(
        "MAPPED_ITEM('',${t.add(r'REPRESENTATION_MAP($,$)')},\$)",
      );
      t.shape([
        item,
        turned(t.direction(CadVec3.unitZ)),
        turned(r'$'),
        none,
      ], kind: 'SHAPE_REPRESENTATION');
      final d = t.read();
      final all = d.modelSpace.cast<CadInsert>();
      expect(all.map((e) => e.position), [v(5, 0, 0), v(0, 7, 0), v(0, 7, 0)]);
      expect(all[1].rotation, closeTo(pi / 2, 1e-9));
      expect(all[2].rotation, closeTo(pi / 2, 1e-9));
      expect(partMesh(d).volume, closeTo(1000, 1e-6));
    });

    test('moved by an operator, and one inside itself', () {
      final t = StepText();
      final context = t.context();
      final box = t.shape([t.solid(t.box(1, 1, 1))], context: context);
      final top = t.shape(
        [t.axis()],
        context: context,
        kind: 'SHAPE_REPRESENTATION',
      );
      final move = t.add(
        "CARTESIAN_TRANSFORMATION_OPERATOR_3D('',\$,\$,\$,${t.point(v(3, 0, 0))},1.,\$)",
      );
      void relate(String a, String b) => t.add(
        "(REPRESENTATION_RELATIONSHIP('','',$a,$b)"
        'REPRESENTATION_RELATIONSHIP_WITH_TRANSFORMATION($move)'
        'SHAPE_REPRESENTATION_RELATIONSHIP())',
      );
      relate(box, top);
      final inner = t.shape(
        [t.axis()],
        context: context,
        kind: 'SHAPE_REPRESENTATION',
      );
      relate(inner, inner);
      relate(inner, top);
      final d = t.read();
      final e = d.modelSpace.single as CadInsert;
      expect((e.block, e.position), ('Part', v(3, 0, 0)));
    });

    test('a shape in two representations is one part', () {
      final t = StepText();
      final context = t.context();
      final plain = t.shape(
        [t.axis()],
        context: context,
        kind: 'SHAPE_REPRESENTATION',
      );
      final box = t.shape([t.solid(t.box(1, 1, 1))], context: context);
      t.product(plain, 'Joined');
      t.add("SHAPE_REPRESENTATION_RELATIONSHIP('','',$plain,$box)");
      // Of something else, and to nothing.
      t
        ..add(r"SHAPE_REPRESENTATION_RELATIONSHIP('','',$,$)")
        ..add("REPRESENTATION_RELATIONSHIP('')")
        ..add(
          "SHAPE_DEFINITION_REPRESENTATION(${t.add("SHAPE_ASPECT('','',\$,.T.)")},$box)",
        )
        ..add(
          "SHAPE_DEFINITION_REPRESENTATION(${t.add(r"PRODUCT_DEFINITION_SHAPE('','',$)")},$box)",
        )
        ..add(
          "SHAPE_DEFINITION_REPRESENTATION(${t.add("PRODUCT_DEFINITION_SHAPE('','',$box)")},$box)",
        );
      final d = t.read();
      expect(d.blocks.keys, ['Joined']);
      expect(d.modelSpace, hasLength(1));
    });
  });

  group('names', () {
    String nameOf(String name) {
      final t = StepText();
      t.product(t.shape([t.solid(t.box(1, 1, 1))]), name);
      return t.read(name: 'File').blocks.keys.single;
    }

    test('are made fit for blocks', () {
      expect(nameOf('Bracket'), 'Bracket');
      expect(nameOf("Bob''s*part"), "Bob's_part");
      expect(nameOf(r'Gr\X\F6\S\_e'), startsWith('Gr'));
      expect(nameOf(''), 'File');
      expect(nameOf('Open CASCADE STEP translator 7.8 1'), 'File');
      expect(nameOf('x' * 300), hasLength(200));
      final t = StepText();
      t.shape([t.solid(t.box(1, 1, 1))]);
      expect(t.read(name: ' ').blocks.keys, ['Part']);
    });
  });
  group('curves and surfaces', () {
    /// The size of a single face on [surface], bounded by [edges].
    double area(
      String Function(StepText t) surface,
      List<(CadVec3, CadVec3, String Function(StepText t)?)> edges, {
      List<String> says = const [],
    }) {
      final t = StepText();
      final corners = <CadVec3, String>{};
      String corner(CadVec3 p) => corners[p] ??= t.vertex(p);
      final loop = t.loop([
        for (final (a, b, curve) in edges)
          (t.edge(corner(a), corner(b), curve?.call(t) ?? t.line(a, b)), true),
      ]);
      t.product(
        t.shape([
          t.shell([
            t.face(surface(t), [loop]),
          ]),
        ]),
        'Face',
      );
      final d = t.read();
      final heard = d.diagnostics.map((e) => e.message);
      expect(
        says.isEmpty ? heard : heard.toSet().containsAll(says),
        says.isEmpty ? isEmpty : isTrue,
      );
      final block = d.blocks.values.firstOrNull;
      return block == null ? 0 : partMesh(d).area;
    }

    String flat(StepText t) => t.add("PLANE('',${t.axis()})");
    final (o, a, b) = (v(0, 0, 0), v(5, 0, 0), v(0, 5, 0));
    // A quarter of a circle, exactly.
    final quarter = [v(5, 0, 0), v(5, 5, 0), v(0, 5, 0)];

    test('arcs written in many ways', () {
      final h = math.sqrt1_2;
      for (final (name, curve) in <(String, String Function(StepText))>[
        ('circle', (t) => t.circle(5)),
        ('ellipse', (t) => t.add("ELLIPSE('',${t.axis()},5.,5.)")),
        (
          'trimmed',
          (t) => t.add(
            "TRIMMED_CURVE('',${t.circle(5)},(0.),(1.),.T.,.PARAMETER.)",
          ),
        ),
        (
          'trimmed backwards',
          (t) => t.add(
            "TRIMMED_CURVE('',${t.circle(5, o, v(0, 0, -1))},(0.),(1.),"
            '.F.,.PARAMETER.)',
          ),
        ),
        (
          'on a surface',
          (t) => t.add("SURFACE_CURVE('',${t.circle(5)},(),.CURVE_3D.)"),
        ),
        (
          'rational Bezier',
          (t) => t.add(
            '(BEZIER_CURVE()BOUNDED_CURVE()'
            'B_SPLINE_CURVE(2,${poleList(t, quarter)},.UNSPECIFIED.,.F.,.F.)'
            'CURVE()GEOMETRIC_REPRESENTATION_ITEM()'
            "RATIONAL_B_SPLINE_CURVE((1.,$h,1.))REPRESENTATION_ITEM(''))",
          ),
        ),
        (
          'rational with knots',
          (t) => t.add(
            '(BOUNDED_CURVE()'
            'B_SPLINE_CURVE(2,${poleList(t, quarter)},.UNSPECIFIED.,.F.,.F.)'
            'B_SPLINE_CURVE_WITH_KNOTS((3,3),(0.,1.),.UNSPECIFIED.)'
            "RATIONAL_B_SPLINE_CURVE((1.,$h,1.))REPRESENTATION_ITEM(''))",
          ),
        ),
        (
          'rational and quasi uniform',
          (t) => t.add(
            '(BOUNDED_CURVE()'
            'B_SPLINE_CURVE(2,${poleList(t, quarter)},.UNSPECIFIED.,.F.,.F.)'
            'QUASI_UNIFORM_CURVE()'
            "RATIONAL_B_SPLINE_CURVE((1.,$h,1.))REPRESENTATION_ITEM(''))",
          ),
        ),
      ]) {
        expect(
          area(flat, [(o, a, null), (a, b, curve), (b, o, null)]),
          closeTo(25 * pi / 4, 0.1),
          reason: name,
        );
      }
    });

    test('splines with their values in one', () {
      // A parabola: the area under it is two thirds of its box.
      const under = 25 / 2 + 25 / 3 / 2 * 2;
      for (final curve in <String Function(StepText)>[
        (t) => t.add(
          "B_SPLINE_CURVE_WITH_KNOTS('',2,${poleList(t, quarter)},"
          '.UNSPECIFIED.,.F.,.F.,(3,3),(0.,1.),.UNSPECIFIED.)',
        ),
        (t) => t.add(
          "BEZIER_CURVE('',2,${poleList(t, quarter)},.UNSPECIFIED.,.F.,.F.)",
        ),
        (t) => t.add(
          "QUASI_UNIFORM_CURVE('',2,${poleList(t, quarter)},"
          '.UNSPECIFIED.,.F.,.F.)',
        ),
        // Where a uniform one of the second degree starts is half way from
        // its first point to the second.
        (t) => t.add(
          "UNIFORM_CURVE('',2,${poleList(t, [v(5, -5, 0), v(5, 5, 0), v(-5, 5, 0)])},"
          '.UNSPECIFIED.,.F.,.F.)',
        ),
      ]) {
        expect(
          area(flat, [(o, a, null), (a, b, curve), (b, o, null)]),
          // Lines within 0.02 of a curve about 8 long.
          closeTo(under, 0.16),
        );
      }
    });

    test('curves that make no sense become straight', () {
      for (final (kind, curve) in <(String, String Function(StepText))>[
        ('CIRCLE', (t) => t.circle(0)),
        ('ELLIPSE', (t) => t.add("ELLIPSE('',${t.axis()},5.,0.)")),
        ('LINE', (t) => t.add(r"LINE('',$,$)")),
        ('PARABOLA', (t) => t.add("PARABOLA('',${t.axis()},5.)")),
        (
          'B_SPLINE_CURVE',
          (t) => t.add("B_SPLINE_CURVE('',2,${poleList(t, quarter)})"),
        ),
        ('BEZIER_CURVE', (t) => t.add("BEZIER_CURVE('',3,(${t.point(o)}))")),
        (
          'BEZIER_CURVE',
          (t) => t.add("BEZIER_CURVE('',2,${poleList(t, [a, a, b, b])})"),
        ),
        ('', (t) => '#9999'),
      ]) {
        expect(
          area(
            flat,
            [(o, a, null), (a, b, curve), (b, o, null)],
            says: ['1 x $kind left out'],
          ),
          closeTo(12.5, 1e-6),
          reason: kind,
        );
      }
    });

    /// A square of 4 by 4 with a height of nothing at its corners.
    final square = [
      (v(0, 0, 0), v(4, 0, 0), null),
      (v(4, 0, 0), v(4, 4, 0), null),
      (v(4, 4, 0), v(0, 4, 0), null),
      (v(0, 4, 0), v(0, 0, 0), null),
    ];
    String grid(StepText t, List<double> at) =>
        '(${[
          for (final x in at) poleList(t, [for (final y in at) v(x, y, 0)]),
        ].join(',')})';
    const tail = '.UNSPECIFIED.,.F.,.F.,.F.';

    test('spline surfaces of every kind', () {
      for (final surface in <String Function(StepText)>[
        (t) => t.add(
          "B_SPLINE_SURFACE_WITH_KNOTS('',1,1,${grid(t, [0, 4])},$tail,"
          '(2,2),(2,2),(0.,1.),(0.,1.),.UNSPECIFIED.)',
        ),
        (t) => t.add("BEZIER_SURFACE('',2,2,${grid(t, [0, 2, 4])},$tail)"),
        (t) =>
            t.add("QUASI_UNIFORM_SURFACE('',1,1,${grid(t, [0, 2, 4])},$tail)"),
        (t) => t.add("UNIFORM_SURFACE('',2,2,${grid(t, [-2, 2, 6])},$tail)"),
        (t) => t.add(
          '(BOUNDED_SURFACE()'
          'B_SPLINE_SURFACE(1,1,${grid(t, [0, 4])},$tail)'
          'B_SPLINE_SURFACE_WITH_KNOTS((2,2),(2,2),(0.,1.),(0.,1.),'
          '.UNSPECIFIED.)'
          'RATIONAL_B_SPLINE_SURFACE(((1.,2.),(1.,2.)))SURFACE())',
        ),
        (t) => t.add(
          '(BOUNDED_SURFACE()'
          'B_SPLINE_SURFACE(2,2,${grid(t, [-2, 2, 6])},$tail)'
          'UNIFORM_SURFACE()'
          'RATIONAL_B_SPLINE_SURFACE(((1.,1.,1.),(1.,1.,1.),(1.,1.,1.)))'
          'SURFACE())',
        ),
      ]) {
        expect(area(surface, square), closeTo(16, 1e-6));
      }
    });

    test('surfaces that make no sense are left out', () {
      for (final (kind, surface) in <(String, String Function(StepText))>[
        ('FANCY_THING', (t) => t.add("FANCY_THING('')")),
        ('PLANE', (t) => t.add(r"PLANE('',$)")),
        ('', (t) => '#9999'),
        (
          'BEZIER_SURFACE',
          (t) => t.add("BEZIER_SURFACE('',2,2,${grid(t, [0, 4])},$tail)"),
        ),
        (
          'BEZIER_SURFACE',
          (t) => t.add("BEZIER_SURFACE('',1,2,${grid(t, [0, 4])},$tail)"),
        ),
        (
          'B_SPLINE_SURFACE_WITH_KNOTS',
          (t) => t.add(
            "B_SPLINE_SURFACE_WITH_KNOTS('',1,1,${grid(t, [0, 4])},$tail,"
            '(2,1),(2,2),(0.,1.),(0.,1.),.UNSPECIFIED.)',
          ),
        ),
        (
          'B_SPLINE_SURFACE_WITH_KNOTS',
          (t) => t.add(
            "B_SPLINE_SURFACE_WITH_KNOTS('',1,1,${grid(t, [0, 4])},$tail,"
            '(2,2),(2,2),(1.,1.),(0.,1.),.UNSPECIFIED.)',
          ),
        ),
        ('OFFSET_SURFACE', (t) => t.add(r"OFFSET_SURFACE('',$,1.,.F.)")),
        (
          'SURFACE_OF_REVOLUTION',
          (t) => t.add(r"SURFACE_OF_REVOLUTION('',$,$)"),
        ),
        (
          'SURFACE_OF_LINEAR_EXTRUSION',
          (t) => t.add(r"SURFACE_OF_LINEAR_EXTRUSION('',$,$)"),
        ),
      ]) {
        expect(
          area(surface, square, says: ['1 x face on $kind left out']),
          0,
          reason: kind,
        );
      }
      // One that the outline isn't on.
      expect(
        area(
          (t) => t.add("CYLINDRICAL_SURFACE('',${t.axis()},0.)"),
          square,
          says: ['1 x face left out'],
        ),
        0,
      );
    });

    test('swept, turned, offset and trimmed surfaces', () {
      final low = [v(5, 0, 0), v(0, 5, 0)];
      final high = [v(5, 0, 3), v(0, 5, 3)];
      final side = <(CadVec3, CadVec3, String Function(StepText)?)>[
        (low[0], low[1], (t) => t.circle(5)),
        (low[1], high[1], null),
        (high[1], high[0], (t) => t.circle(5, v(0, 0, 3), v(0, 0, -1))),
        (high[0], low[0], null),
      ];
      String up(StepText t) =>
          t.add("VECTOR('',${t.direction(CadVec3.unitZ)},1.)");
      String about(StepText t) => t.add(
        "AXIS1_PLACEMENT('',${t.point(o)},${t.direction(CadVec3.unitZ)})",
      );
      for (final surface in <String Function(StepText)>[
        (t) => t.add("SURFACE_OF_LINEAR_EXTRUSION('',${t.circle(5)},${up(t)})"),
        (t) => t.add(
          "SURFACE_OF_REVOLUTION('',${t.line(low[0], high[0])},${about(t)})",
        ),
        (t) => t.add(
          "OFFSET_SURFACE('',"
          "${t.add("CYLINDRICAL_SURFACE('',${t.axis()},4.)")},1.,.F.)",
        ),
        (t) => t.add(
          "RECTANGULAR_TRIMMED_SURFACE('',"
          "${t.add("CYLINDRICAL_SURFACE('',${t.axis()},5.)")},"
          '0.,1.,0.,3.,.T.,.T.)',
        ),
      ]) {
        expect(area(surface, side), closeTo(7.5 * pi, 0.05));
      }
    });

    test('an edge over the ends of a closed spline', () {
      // A square of straight pieces that starts in the middle of a side.
      String ring(StepText t) => t.add(
        "B_SPLINE_CURVE_WITH_KNOTS('',1,${poleList(t, [v(2, 0, 0), v(4, 0, 0), v(4, 4, 0), v(0, 4, 0), v(0, 0, 0), v(2, 0, 0)])},"
        '.UNSPECIFIED.,.T.,.F.,(2,1,1,1,1,2),(0.,1.,2.,3.,4.,5.),'
        '.UNSPECIFIED.)',
      );
      expect(
        area(flat, [
          (v(0, 4, 0), v(4, 0, 0), ring),
          (v(4, 0, 0), v(0, 4, 0), null),
        ]),
        closeTo(8, 1e-6),
      );
      expect(
        area(flat, [
          (v(2, 0, 0), v(4, 4, 0), ring),
          (v(4, 4, 0), v(2, 0, 0), ring),
        ]),
        closeTo(16, 1e-6),
      );
    });
  });

  group('damaged files', () {
    test('never stop the rest from being read', () {
      final whole = encodeStep([
        (name: 'A', solid: cylinderSolid(5, 10)),
        (name: 'B', solid: boxSolid(1, 2, 3)),
      ]);
      for (var end = 40; end < whole.length; end += 211) {
        readStep(utf8.encode(whole.substring(0, end)));
      }
      final random = math.Random(7);
      final bytes = utf8.encode(whole);
      for (var i = 0; i < 60; i++) {
        final bad = Uint8List.fromList(bytes);
        for (var k = 0; k < 20; k++) {
          bad[100 + random.nextInt(bad.length - 100)] =
              0x20 + random.nextInt(95);
        }
        readStep(bad);
      }
    });

    test('odd ways of writing', () {
      final d = readStep(
        latin1.encode(
          'ISO-10303-21;\nDATA;\n'
          "/* a * comment */ #1 = PRODUCT ( 'x;y' , 'caf\xe9' , '' , ( ) ) ;\n"
          "#2=product_definition_formation('','',#1);#3=+5;\n"
          "#4=((;#5=();#6=THING(.5,-1.E+3,'open",
        ),
      );
      expect(d.diagnostics, hasLength(1));
    });
  });

  test('letters in names', () {
    String nameOf(String text, [List<int> Function(String)? encode]) {
      final t = StepText();
      t.product(t.shape([t.solid(t.box(1, 1, 1))]), text);
      final d = readStep(Uint8List.fromList((encode ?? utf8.encode)('$t')));
      return d.blocks.keys.single;
    }

    expect(
      nameOf(
        r'\X2\00D6004B\X0\ \X\E9 \S\d \P'
        r'A\end',
      ),
      'ÖK é ä end',
    );
    expect(nameOf(r'\X4\0001F527\X0\'), '🔧');
    expect(nameOf(r'\X4\7FFFFFFF\X0\'), '\ufffd');
    expect(nameOf('Größe 零件'), 'Größe 零件');
    expect(nameOf('Größe', latin1.encode), 'Größe');
    expect(nameOf(r'a\\b'), 'a_b');
  });

  group('as a part of a drawing', () {
    final bracket = SheetMetalPart(
      thickness: 2,
      outline: rectangleLoop(0, 0, 60, 40),
      radius: 2,
      flanges: [
        const SheetFlange(edge: 1, length: 25),
        const SheetFlange(edge: 3, length: 15, angle: math.pi / 3),
      ],
    );
    final file = utf8.encode(
      encodeStep([(name: 'Bracket', solid: solidOfSheetMetal(bracket))]),
    );

    test('sheet metal is recognised, in any units', () {
      for (final units in [CadUnits.millimeters, CadUnits.inches]) {
        final d = readStep(file, units: units);
        final block = d.block('Bracket')!;
        final (part, :squared) = recognizeBlock(block, units);
        expect(squared, isFalse);
        expect((part.name, part.units), ('Bracket', units));
        final sheet = part.sheetMetal!;
        expect(sheet.thickness, closeTo(2 * unitsPerMm(units), 1e-6));
        expect(sheet.flanges, hasLength(2));
        expect(lasercutParts(d, d.modelSpace).parts.single.name, 'Bracket');
      }
    });

    test('its faces are kept apart', () {
      final block = readStep(file).block('Bracket')!;
      final faces = surfacesOf(block);
      expect(identical(faces, surfacesOf(block)), isTrue);
      expect(meshOfBlock(block, (_) => null).faceCount, faces.length);
      // A block with a triangle gone is no part any more.
      final less = CadBlock(
        'Less',
        entities: [...block.entities.skip(1)],
        source: block.source,
      );
      expect(surfacesOf(less), isEmpty);
      expect(
        () => recognizeBlock(less, CadUnits.millimeters),
        throwsA(isA<SheetMetalException>()),
      );
      // Nor is a view, or lines.
      expect(surfacesOf(CadBlock('Lines')), isEmpty);
      expect(isForeignSolid(CadBlock('Odd', source: 'x')), isFalse);
      final bare = PartSource(
        id: '1',
        kind: PartSource.importedKind,
        units: CadUnits.millimeters,
        data: const {'faces': 3},
      );
      expect(bare.importedFaces, isEmpty);
      final none = PartSource.imported(from: 'step', faces: [0]);
      expect(surfacesOf(CadBlock('None', source: none.encode())), isEmpty);
    });

    test('other shapes say why they are no sheet metal', () {
      final ball = readStep(
        utf8.encode(encodeStep([(name: 'Ball', solid: sphereSolid(5))])),
      );
      expect(
        () => recognizeBlock(ball.block('Ball')!, CadUnits.millimeters),
        throwsA(isA<SheetMetalException>()),
      );
    });
  });
}
