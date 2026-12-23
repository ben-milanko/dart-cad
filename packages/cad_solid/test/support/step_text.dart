import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

/// Writes STEP files by hand, for what `encodeStep` never writes.
class StepText {
  final _lines = <String>[];

  /// Adds an entity and returns the reference to it.
  String add(String entity) {
    _lines.add(entity);
    return '#${_lines.length}';
  }

  static String _n(double v) => v == v.roundToDouble() ? '${v.round()}.' : '$v';
  static String _t(CadVec3 p) => '(${_n(p.x)},${_n(p.y)},${_n(p.z)})';

  String point(CadVec3 p) => add("CARTESIAN_POINT('',${_t(p)})");
  String direction(CadVec3 p) => add("DIRECTION('',${_t(p)})");
  String vertex(CadVec3 p) => add("VERTEX_POINT('',${point(p)})");
  String axis([
    CadVec3 at = CadVec3.zero,
    CadVec3 z = CadVec3.unitZ,
    CadVec3 x = const CadVec3(1, 0, 0),
  ]) => add(
    "AXIS2_PLACEMENT_3D('',${point(at)},${direction(z)},${direction(x)})",
  );

  String line(CadVec3 a, CadVec3 b) => add(
    "LINE('',${point(a)},"
    "${add("VECTOR('',${direction((b - a).normalized())},1.)")})",
  );
  String circle(
    double r, [
    CadVec3 at = CadVec3.zero,
    CadVec3 z = CadVec3.unitZ,
    CadVec3 x = const CadVec3(1, 0, 0),
  ]) => add("CIRCLE('',${axis(at, z, x)},${_n(r)})");

  String edge(String a, String b, String curve, [bool same = true]) =>
      add("EDGE_CURVE('',$a,$b,$curve,${same ? '.T.' : '.F.'})");

  /// A bound of [edges], each with whether it is used forwards.
  String loop(List<(String, bool)> edges, {String as = 'FACE_BOUND'}) {
    final uses = [
      for (final (e, forward) in edges)
        add("ORIENTED_EDGE('',*,*,$e,${forward ? '.T.' : '.F.'})"),
    ];
    final l = add("EDGE_LOOP('',(${uses.join(',')}))");
    return add("$as('',$l,.T.)");
  }

  String poly(List<CadVec3> points) {
    final l = add("POLY_LOOP('',(${points.map(point).join(',')}))");
    return add("FACE_OUTER_BOUND('',$l,.T.)");
  }

  String face(String surface, List<String> loops, [bool same = true]) => add(
    "ADVANCED_FACE('',(${loops.join(',')}),$surface,"
    "${same ? '.T.' : '.F.'})",
  );

  String shell(List<String> faces) =>
      add("CLOSED_SHELL('',(${faces.join(',')}))");
  String solid(List<String> faces) =>
      add("MANIFOLD_SOLID_BREP('',${shell(faces)})");

  static const millimetres =
      '(LENGTH_UNIT()NAMED_UNIT(*)SI_UNIT(.MILLI.,.METRE.))';

  /// A context with these units.
  String context([String length = millimetres, String? angle]) {
    final units = [
      add(length),
      add(angle ?? r'(NAMED_UNIT(*)PLANE_ANGLE_UNIT()SI_UNIT($,.RADIAN.))'),
    ];
    return add(
      '(GEOMETRIC_REPRESENTATION_CONTEXT(3)'
      'GLOBAL_UNIT_ASSIGNED_CONTEXT((${units.join(',')}))'
      "REPRESENTATION_CONTEXT('',''))",
    );
  }

  String shape(
    List<String> items, {
    String? context,
    String kind = 'ADVANCED_BREP_SHAPE_REPRESENTATION',
  }) => add("$kind('',(${items.join(',')}),${context ?? this.context()})");

  /// Makes [shape] the product [name], and returns its definition.
  String product(String shape, String name, {String id = ''}) {
    final p = add("PRODUCT('$id','$name','',())");
    final f = add("PRODUCT_DEFINITION_FORMATION('','',$p)");
    final d = add("PRODUCT_DEFINITION('design','',$f,\$)");
    final s = add("PRODUCT_DEFINITION_SHAPE('','',$d)");
    add('SHAPE_DEFINITION_REPRESENTATION($s,$shape)');
    return d;
  }

  /// A box as flat faces with corners of their own.
  List<String> box(double x, double y, double z, {bool inward = false}) {
    CadVec3 at(int i) =>
        CadVec3(i & 1 == 0 ? 0 : x, i & 2 == 0 ? 0 : y, i & 4 == 0 ? 0 : z);
    final corners = [for (var i = 0; i < 8; i++) vertex(at(i))];
    final edges = <(int, int), String>{};
    (String, bool) side(int a, int b) {
      if (edges[(b, a)] case final e?) return (e, false);
      return (
        edges[(a, b)] ??= edge(corners[a], corners[b], line(at(a), at(b))),
        true,
      );
    }

    return [
      for (final [a, b, c, d] in const [
        [0, 2, 3, 1],
        [4, 5, 7, 6],
        [0, 1, 5, 4],
        [2, 6, 7, 3],
        [0, 4, 6, 2],
        [1, 3, 7, 5],
      ])
        face(
          add(
            "PLANE('',${axis(at(a), (at(b) - at(a)).cross(at(d) - at(a)), at(b) - at(a))})",
          ),
          [
            loop([side(a, b), side(b, c), side(c, d), side(d, a)]),
          ],
        ),
    ];
  }

  Uint8List get bytes => utf8.encode(toString());

  @override
  String toString() => [
    'ISO-10303-21;',
    "HEADER;FILE_SCHEMA(('AUTOMOTIVE_DESIGN'));ENDSEC;",
    'DATA;',
    for (final (i, l) in _lines.indexed) '#${i + 1}=$l;',
    'ENDSEC;',
    'END-ISO-10303-21;',
  ].join('\n');

  CadDrawing read({String name = 'Part', CadUnits? units}) =>
      readStep(bytes, name: name, units: units ?? CadUnits.millimeters);
}

/// The mesh of the first block of [d] that is a part.
TriMesh partMesh(CadDrawing d, [String? name]) => meshOfBlock(
  name == null ? d.blocks.values.firstWhere(isForeignSolid) : d.block(name)!,
  d.block,
);

/// Names, for a surface or curve with poles in [p].
String poleList(StepText t, List<CadVec3> p) => '(${p.map(t.point).join(',')})';

const turn = 2 * math.pi;
