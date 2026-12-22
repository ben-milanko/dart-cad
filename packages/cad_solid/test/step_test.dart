import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

void main() {
  final time = DateTime(2026, 12, 23, 8, 30);
  String step(Solid s, {double scale = 1, String name = 'part'}) =>
      encodeStep([(name: name, solid: s)], scale: scale, time: time);
  int count(String file, String entity) =>
      RegExp(' = $entity\\(').allMatches(file).length;

  test('writes every reference before it is used', () {
    final file = step(coneSolid(3, 4, topRadius: 1));
    expect(file, startsWith('ISO-10303-21;\nHEADER;'));
    expect(file, endsWith('ENDSEC;\nEND-ISO-10303-21;\n'));
    expect(file, contains("'2026-12-23T08:30:00'"));
    var last = 0;
    for (final m in RegExp(
      r'^#(\d+) = (.*);$',
      multiLine: true,
    ).allMatches(file)) {
      expect(int.parse(m[1]!), last + 1);
      for (final r in RegExp(r'#(\d+)').allMatches(m[2]!)) {
        expect(int.parse(r[1]!), lessThanOrEqualTo(last));
      }
      last++;
    }
    expect(last, greaterThan(50));
  });

  test('shares edges and corners between faces', () {
    final file = step(boxSolid(1, 2, 3));
    expect(count(file, 'ADVANCED_FACE'), 6);
    expect(count(file, 'EDGE_CURVE'), 12);
    expect(count(file, 'VERTEX_POINT'), 8);
    expect(count(file, 'ORIENTED_EDGE'), 24);
    expect(count(file, 'MANIFOLD_SOLID_BREP'), 1);
  });

  test('keeps exact surfaces, scaled to millimetres', () {
    expect(
      step(cylinderSolid(2, 5), scale: 25.4),
      matches(RegExp(r"CYLINDRICAL_SURFACE\('',#\d+,50\.8\)")),
    );
    expect(
      step(sphereSolid(2)),
      matches(RegExp(r"SPHERICAL_SURFACE\('',#\d+,2\.0\)")),
    );
    expect(
      step(torusSolid(5, 2)),
      matches(RegExp(r"TOROIDAL_SURFACE\('',#\d+,5\.0,2\.0\)")),
    );
    // Narrowing upwards, but STEP wants a positive angle.
    expect(
      step(coneSolid(4, 4)),
      matches(RegExp(r"CONICAL_SURFACE\('',#\d+,4\.0,0\.785398163397448\d\)")),
    );
  });

  test('several parts, awkward names and awkward numbers', () {
    final file = encodeStep([
      (name: "Bob's \\ Ø5", solid: boxSolid(1e-7, 1e-7, 1e22)),
      (name: 'two', solid: boxSolid(1, 1, 1)),
    ]);
    expect(count(file, 'PRODUCT'), 2);
    expect(file, contains(r"PRODUCT('Bob''s \\ \X2\00D8\X0\5',"));
    expect(file, contains('1.E-7'));
    expect(file, contains('1.E+22'));
  });

  test('writes voids', () {
    final outer = boxSolid(10, 10, 10).lumps.single.outer;
    final hollow = sphereSolid(
      2,
      frame: frameAt(const CadVec3(5, 5, 5), CadVec3.unitZ),
    ).lumps.single.outer;
    final s = Solid([
      SolidLump(outer, [
        SolidShell([for (final f in hollow.faces) f.flipped()]),
      ]),
    ]);
    final file = step(s);
    expect(count(file, 'BREP_WITH_VOIDS'), 1);
    expect(count(file, 'ORIENTED_CLOSED_SHELL'), 1);
  });

  test('refuses nothing', () {
    expect(() => encodeStep([]), throwsA(isA<SolidException>()));
    expect(() => step(Solid.empty), throwsA(isA<SolidException>()));
  });
}
