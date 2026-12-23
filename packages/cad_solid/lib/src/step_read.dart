import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'assembly.dart';
import 'b_spline.dart';
import 'curve.dart';
import 'frame.dart';
import 'mesh.dart';
import 'part_source.dart';
import 'solid.dart';
import 'solid_mesh.dart';
import 'step_face.dart';
import 'step_file.dart';
import 'step_surface.dart';
import 'surface.dart';

/// Whether [bytes] are a STEP file.
bool isStep(Uint8List bytes) => StepFile.matches(bytes);

/// The parts in a STEP file (ISO 10303-21, any of AP203, AP214 and AP242), as
/// a drawing in [units].
///
/// Each part is a block of faces, and so is each assembly in the file, but for
/// the outermost: the drawing itself is that. [name] is for a part without
/// one.
///
/// What can't be read is left out, with a diagnostic. Throws a
/// [FormatException] when [bytes] are no STEP file.
CadDrawing readStep(
  Uint8List bytes, {
  String name = 'Part',
  CadUnits units = CadUnits.millimeters,
}) {
  if (!isStep(bytes)) throw const FormatException('Not a STEP file.');
  return _StepReader(StepFile(bytes), name, units).read();
}

/// Lengths in millimetres and angles in radians of one unit.
typedef _Units = ({double length, double angle});

/// Triangles, and how many each face of the solid has of them.
typedef _Faces = ({List<CadFace> faces, List<int> sizes});

/// One shape or assembly: representations that are the same thing.
class _Group {
  _Group(this.reps);

  final List<int> reps;
  String name = '';
  final children = <(_Group, Frame3)>[];
}

class _StepReader {
  _StepReader(this.file, this.fallback, CadUnits units)
    : _drawing = CadDrawing(units: units),
      _scale = unitsPerMm(units);

  final StepFile file;
  final String fallback;
  final CadDrawing _drawing;

  /// Everything is read in millimetres, and becomes the drawing's units in
  /// the end.
  final double _scale;
  final _blocks = <_Group, String?>{};
  final _taken = <String>{};
  final _missed = <String, int>{};

  late final Map<int, CadColor> _colors = _readColors();

  void _miss(String what) => _missed[what] = (_missed[what] ?? 0) + 1;

  CadDrawing read() {
    final groups = _readGroups();
    final inside = {for (final g in groups) ...g.children.map((c) => c.$1)};
    final tops = [
      for (final g in groups)
        if (!inside.contains(g)) g,
    ];
    for (final g in tops) {
      // An assembly is the drawing. A part goes in it.
      final own = _meshes(g);
      if (own.faces.isEmpty) {
        for (final (child, place) in g.children) {
          _insert(_drawing.modelSpace, child, place, {g});
        }
      } else {
        _insert(_drawing.modelSpace, g, Frame3.world, {});
      }
    }
    for (final MapEntry(key: what, value: n) in _missed.entries) {
      _drawing.diagnostics.add(
        CadDiagnostic(CadDiagnosticLevel.warning, '$n x $what left out'),
      );
    }
    if (_drawing.modelSpace.isEmpty) {
      _drawing.diagnostics.add(
        const CadDiagnostic(
          CadDiagnosticLevel.error,
          'There are no solids or surfaces in the file.',
        ),
      );
    }
    return _drawing;
  }

  void _insert(
    List<CadEntity> into,
    _Group g,
    Frame3 place,
    Set<_Group> around,
  ) {
    // One inside itself would never end.
    if (around.contains(g)) return;
    final block = _block(g, {...around, g});
    if (block == null) return;
    final at = Frame3(place.origin * _scale, place.x, place.y, place.z);
    into.add(insertAt(const CadEntityProps(), block, at));
  }

  /// The name of the block for [g], made the first time. Null when there is
  /// nothing in it.
  String? _block(_Group g, Set<_Group> around) {
    if (_blocks.containsKey(g)) return _blocks[g];
    final (:faces, :sizes) = _meshes(g);
    final entities = <CadEntity>[...faces];
    final isPart = entities.isNotEmpty;
    for (final (child, place) in g.children) {
      _insert(entities, child, place, around);
    }
    if (entities.isEmpty) return _blocks[g] = null;
    final name = _free(g.name.isEmpty ? fallback : g.name);
    _drawing.blocks[name] = CadBlock(
      name,
      entities: entities,
      source: isPart
          ? PartSource.imported(
              from: 'step',
              faces: sizes,
              name: name,
              units: _drawing.units,
            ).encode()
          : null,
    );
    return _blocks[g] = name;
  }

  /// [name] as a block can have it, and none has yet.
  String _free(String name) {
    var clean = name
        .replaceAll(RegExp(r'[<>/\\":;?*|,=`\x00-\x1f]'), '_')
        .trim();
    if (clean.isEmpty) clean = 'Part';
    if (clean.length > 200) clean = clean.substring(0, 200);
    var out = clean;
    for (var i = 2; !_taken.add(out.toUpperCase()); i++) {
      out = '$clean ($i)';
    }
    return out;
  }

  // What the file is made of.

  List<_Group> _readGroups() {
    // Representations of the same shape are joined by a relationship that
    // doesn't move one.
    final same = <int, int>{};
    int root(int i) {
      for (var up = same[i]; up != null && up != i; up = same[i]) {
        i = up;
      }
      return i;
    }

    final moves = <(int, int, int, int)>[];
    for (final id in {
      ...file.named('SHAPE_REPRESENTATION_RELATIONSHIP'),
      ...file.named('REPRESENTATION_RELATIONSHIP'),
      ...file.named('REPRESENTATION_RELATIONSHIP_WITH_TRANSFORMATION'),
    }) {
      final all = file.all(id);
      final pair = all.where((r) => r.values.length >= 4).firstOrNull;
      if (pair == null) continue;
      final (a, b) = (pair[2], pair[3]);
      if (a is! StepRef || b is! StepRef) continue;
      final move = file
          .part(id, 'REPRESENTATION_RELATIONSHIP_WITH_TRANSFORMATION')
          ?.values
          .whereType<StepRef>()
          .lastOrNull;
      if (move == null) {
        same[root(a.id)] = root(b.id);
      } else {
        moves.add((id, a.id, b.id, move.id));
      }
    }

    final groups = <int, _Group>{};
    final order = <_Group>[];
    _Group groupOf(int rep) => groups[root(rep)] ??= () {
      final g = _Group([]);
      order.add(g);
      return g;
    }();
    void add(int rep) {
      final g = groupOf(rep);
      if (!g.reps.contains(rep)) g.reps.add(rep);
    }

    // Which shape each product has, and its name.
    final reps = <int, List<int>>{};
    for (final id in file.named('SHAPE_DEFINITION_REPRESENTATION')) {
      final r = file.one(StepRef(id));
      final shape = file.one(r[0]);
      if (r[1] case StepRef(id: final rep)) {
        // Others are of a part of the shape, such as a dimension.
        if (shape.name != 'PRODUCT_DEFINITION_SHAPE') continue;
        final of = shape[2];
        if (of is! StepRef) continue;
        final definition = file.one(of);
        if (!definition.name.startsWith('PRODUCT_DEFINITION')) continue;
        (reps[of.id] ??= []).add(rep);
        add(rep);
        final product = file.one(file.one(definition[2])[2]);
        final name = product.text(1).trim();
        groupOf(rep).name = _translator.hasMatch(name)
            ? ''
            : name.isEmpty
            ? product.text(0).trim()
            : name;
      }
    }
    for (final id in file.ids) {
      if (_isShape(file.one(StepRef(id)).name)) add(id);
    }

    // Which of the two shapes of a move is inside the other.
    final inner = <int, int>{};
    for (final id in file.named('CONTEXT_DEPENDENT_SHAPE_REPRESENTATION')) {
      final r = file.one(StepRef(id));
      final use = file.one(file.one(r[1])[2]);
      if ((r[0], use[4]) case (StepRef(id: final move), StepRef(:final id))) {
        inner[move] = id;
      }
    }
    for (final (id, a, b, move) in moves) {
      final m = file.one(StepRef(move));
      final Frame3 from, to;
      if (m.name == 'ITEM_DEFINED_TRANSFORMATION') {
        from = _frame(m[2], _unitsOf(a));
        to = _frame(m[3], _unitsOf(b));
      } else {
        from = Frame3.world;
        to = _frame(StepRef(move), _unitsOf(b));
      }
      final child = inner[id];
      final flipped =
          child != null &&
          (reps[child] ?? const []).any((r) => root(r) == root(b)) &&
          root(a) != root(b);
      final (outside, inside) = flipped ? (a, b) : (b, a);
      final place = flipped
          ? from.moveFrame(to.inverse)
          : to.moveFrame(from.inverse);
      groupOf(outside).children.add((groupOf(inside), place));
    }

    // The older way to use a shape in another.
    for (final g in [...order]) {
      for (final rep in g.reps) {
        final units = _unitsOf(rep);
        for (final item in file.one(StepRef(rep)).list(1)) {
          final mapped = file.one(item);
          if (mapped.name != 'MAPPED_ITEM') continue;
          final map = file.one(mapped[1]);
          if (map[1] case StepRef(id: final used)) {
            final from = _frame(map[0], _unitsOf(used));
            final to = _frame(mapped[2], units);
            add(used);
            g.children.add((groupOf(used), to.moveFrame(from.inverse)));
          }
        }
      }
    }
    return order;
  }

  /// What some programs call a part without a name.
  static final _translator = RegExp('^Open CASCADE STEP translator');

  static bool _isShape(String name) =>
      name.endsWith('SHAPE_REPRESENTATION') &&
      name != 'CONTEXT_DEPENDENT_SHAPE_REPRESENTATION';

  final _units = <int, _Units>{};

  _Units _unitsOf(int rep) {
    final context = file.one(StepRef(rep))[2];
    if (context is! StepRef) return (length: 1, angle: 1);
    return _units[context.id] ??= () {
      var length = 1.0, angle = 1.0;
      final all = file.part(context.id, 'GLOBAL_UNIT_ASSIGNED_CONTEXT');
      for (final u in all?.list(0) ?? const []) {
        if (u is! StepRef) continue;
        if (file.part(u.id, 'LENGTH_UNIT') != null) {
          length = _sizeOf(u.id, 0) * 1000;
        } else if (file.part(u.id, 'PLANE_ANGLE_UNIT') != null) {
          angle = _sizeOf(u.id, 0);
        }
      }
      return (length: length, angle: angle);
    }();
  }

  /// A unit in metres or radians.
  double _sizeOf(int unit, int depth) {
    if (file.part(unit, 'SI_UNIT') case final si?) {
      return switch (si[0]) {
        StepWord(name: 'MICRO') => 1e-6,
        StepWord(name: 'MILLI') => 1e-3,
        StepWord(name: 'CENTI') => 1e-2,
        StepWord(name: 'DECI') => 0.1,
        StepWord(name: 'KILO') => 1e3,
        _ => 1,
      };
    }
    final own = file.part(unit, 'CONVERSION_BASED_UNIT');
    final measure = own?[1];
    if (measure is StepRef && depth < 5) {
      // Either all in one record or, for a complex one, in the part that has
      // the two.
      final r = file
          .all(measure.id)
          .where((r) => r.values.length >= 2)
          .firstOrNull;
      if (r?[1] case StepRef(:final id)) {
        return r!.number(0, 1) * _sizeOf(id, depth + 1);
      }
    }
    return switch (own?.text(0).toUpperCase()) {
      'INCH' => 0.0254,
      'FOOT' => 0.3048,
      'DEGREE' => math.pi / 180,
      _ => 1,
    };
  }

  // Colours.

  Map<int, CadColor> _readColors() {
    final out = <int, CadColor>{};
    for (final name in ['STYLED_ITEM', 'OVER_RIDING_STYLED_ITEM']) {
      for (final id in file.named(name)) {
        final r = file.one(StepRef(id));
        if (r[2] case StepRef(id: final item)) {
          if (_colorIn(r[1]) case final c?) out[item] = c;
        }
      }
    }
    return out;
  }

  static const _named = {
    'red': 0xff0000,
    'green': 0x00ff00,
    'blue': 0x0000ff,
    'yellow': 0xffff00,
    'magenta': 0xff00ff,
    'cyan': 0x00ffff,
    'black': 0x000000,
    'white': 0xffffff,
  };

  /// The first colour of a surface that [style] leads to, or else of a line.
  CadColor? _colorIn(Object? style) {
    CadColor? line;
    final seen = <int>{};
    CadColor? look(Object? v, bool onLine) {
      if (v is List<Object?>) {
        for (final e in v) {
          if (look(e, onLine) case final c?) return c;
        }
        return null;
      }
      if (v is! StepRef || !seen.add(v.id)) return null;
      final r = file.one(v);
      final int rgb;
      switch (r.name) {
        case 'COLOUR_RGB':
          int part(int i) => (r.number(i).clamp(0.0, 1.0) * 255).round();
          rgb = part(1) << 16 | part(2) << 8 | part(3);
        case 'DRAUGHTING_PRE_DEFINED_COLOUR':
          rgb = _named[r.text(0).toLowerCase()] ?? 0xffffff;
        case 'CURVE_STYLE' || 'POINT_STYLE':
          return look(r.values, true);
        default:
          return look(r.values, onLine);
      }
      final c = CadTrueColor(rgb);
      if (!onLine) return c;
      line ??= c;
      return null;
    }

    return look(style, false) ?? line;
  }

  // Shapes.

  final _faces = <_Group, _Faces>{};

  _Faces _meshes(_Group g) => _faces[g] ??= () {
    final faces = <CadFace>[], sizes = <int>[];
    for (final rep in g.reps) {
      for (final item in file.one(StepRef(rep)).list(1)) {
        if (item is! StepRef) continue;
        final m = _solid(item, _unitsOf(rep), _colors[rep]);
        if (m == null) continue;
        faces.addAll(m.faces);
        sizes.addAll(m.sizes);
      }
    }
    return (faces: faces, sizes: sizes);
  }();

  _Faces? _solid(StepRef item, _Units units, CadColor? color) {
    final shells = <(StepRef, bool)>[];
    void shell(Object? v, [bool out = true]) {
      if (v is! StepRef) return;
      final r = file.one(v);
      if (r.name == 'ORIENTED_CLOSED_SHELL' ||
          r.name == 'ORIENTED_OPEN_SHELL') {
        shell(r[2], r.flag(3) == out);
      } else {
        shells.add((v, out));
      }
    }

    final r = file.one(item);
    switch (r.name) {
      case 'MANIFOLD_SOLID_BREP' || 'FACETED_BREP':
        shell(r[1]);
      case 'BREP_WITH_VOIDS' when file.all(item.id).length > 1:
        // A complex entity in some files, where each has its own values.
        shell(file.part(item.id, 'MANIFOLD_SOLID_BREP')?[0]);
        r.list(0).forEach(shell);
      case 'BREP_WITH_VOIDS':
        shell(r[1]);
        r.list(2).forEach(shell);
      case 'SHELL_BASED_SURFACE_MODEL' || 'FACE_BASED_SURFACE_MODEL':
        r.list(1).forEach(shell);
      case 'CLOSED_SHELL' || 'OPEN_SHELL':
        shell(item);
      case 'AXIS2_PLACEMENT_3D' || 'MAPPED_ITEM' || '':
        return null;
      default:
        _miss(r.name);
        return null;
    }
    final own = _colors[item.id] ?? color;
    return _ShapeReader(
      this,
      units,
    ).mesh(shells, (id) => _colors[id] ?? own ?? CadColor.byLayer);
  }

  Frame3 _frame(Object? v, _Units units) =>
      _Geometry(file, units).frame(v) ?? Frame3.world;
}

/// Reads curves and surfaces, in millimetres and radians.
class _Geometry {
  _Geometry(this.file, this.units);

  final StepFile file;
  final _Units units;

  double _length(StepRecord r, int i) => r.number(i) * units.length;

  CadVec3 _triple(StepRecord r) {
    final c = r.list(1);
    double at(int i) => i < c.length ? StepRecord.numberIn(c[i]) : 0;
    return CadVec3(at(0), at(1), at(2));
  }

  CadVec3 point(Object? v) => _triple(file.one(v)) * units.length;

  CadVec3? direction(Object? v) {
    final r = file.one(v);
    if (r.name != 'DIRECTION') return null;
    final d = _triple(r);
    return d.length > 0 ? d.normalized() : null;
  }

  Frame3? frame(Object? v) {
    final r = file.one(v);
    switch (r.name) {
      case 'AXIS2_PLACEMENT_3D':
        return frameAt(
          point(r[1]),
          direction(r[2]) ?? CadVec3.unitZ,
          direction(r[3]) ?? const CadVec3(1, 0, 0),
        );
      case 'AXIS1_PLACEMENT':
        return frameAt(point(r[1]), direction(r[2]) ?? CadVec3.unitZ);
      case 'CARTESIAN_TRANSFORMATION_OPERATOR_3D':
        final n = r.values.length;
        // Axis 1, axis 2, origin, scale and axis 3, after the names.
        final x = direction(r[n - 5]), y = direction(r[n - 4]);
        final z =
            direction(r[n - 1]) ??
            (x != null && y != null ? x.cross(y) : CadVec3.unitZ);
        return frameAt(point(r[n - 3]), z, x);
    }
    return null;
  }

  /// The curve [v] and whether it runs the way it says.
  (Curve3, bool)? curve(Object? v, [int depth = 0]) {
    if (v is! StepRef || depth > 10) return null;
    final r = file.one(v);
    switch (r.name) {
      case 'LINE':
        final d = direction(file.one(r[2])[1]);
        return d == null ? null : (LineCurve(point(r[1]), d), true);
      case 'CIRCLE':
        final f = frame(r[1]), a = _length(r, 2);
        if (f == null || !(a > 0)) return null;
        return (EllipseCurve.circle(f.origin, f.x, f.y, a), true);
      case 'ELLIPSE':
        final f = frame(r[1]), a = _length(r, 2), b = _length(r, 3);
        if (f == null || !(a > 0 && b > 0)) return null;
        return (EllipseCurve(f.origin, f.x, f.y, a, b), true);
      case 'SURFACE_CURVE' || 'SEAM_CURVE' || 'INTERSECTION_CURVE':
        return curve(r[1], depth + 1);
      case 'TRIMMED_CURVE':
        final base = curve(r[1], depth + 1);
        return base == null ? null : (base.$1, base.$2 == r.flag(4));
    }
    final s = _spline(v.id);
    return s == null ? null : (SplineCurve(s), true);
  }

  static List<double> _knots(List<Object?> times, List<Object?> knots) => [
    for (final (i, k) in knots.indexed)
      for (
        var n = i < times.length ? StepRecord.numberIn(times[i]) : 0;
        n > 0;
        n--
      )
        StepRecord.numberIn(k),
  ];

  /// The knots of a curve of a kind that doesn't list them.
  static List<double>? _evenKnots(
    StepFile file,
    int id,
    int degree,
    int n,
    String what,
  ) {
    final spans = n - degree;
    if (file.part(id, 'BEZIER_$what') != null) {
      if ((n - 1) % degree != 0) return null;
      final pieces = (n - 1) ~/ degree;
      return [
        0,
        for (var i = 0; i <= pieces; i++)
          for (var k = 0; k < degree; k++) i.toDouble(),
        pieces.toDouble(),
      ];
    }
    if (file.part(id, 'QUASI_UNIFORM_$what') != null) {
      return [
        for (var i = 0; i < degree; i++) 0.0,
        for (var i = 0; i <= spans; i++) i.toDouble(),
        for (var i = 0; i < degree; i++) spans.toDouble(),
      ];
    }
    if (file.part(id, 'UNIFORM_$what') != null) {
      return [for (var i = 0; i < n + degree + 1; i++) (i - degree).toDouble()];
    }
    return null;
  }

  BSpline? _spline(int id) {
    final all = file.all(id);
    if (all.isEmpty) return null;
    // By itself each kind has the values of those it is based on first,
    // after its name. In a complex entity each has its own.
    final whole = all.length == 1;
    final base = whole ? all.single : file.part(id, 'B_SPLINE_CURVE');
    if (base == null ||
        whole &&
            !base.name.endsWith('_CURVE') &&
            base.name != 'B_SPLINE_CURVE_WITH_KNOTS') {
      return null;
    }
    final at = whole ? 1 : 0;
    final degree = base.number(at).round();
    final poles = [for (final p in base.list(at + 1)) point(p)];
    if (degree < 1 || poles.length <= degree) return null;
    final own = whole ? base : file.part(id, 'B_SPLINE_CURVE_WITH_KNOTS');
    final from = whole ? 6 : 0;
    final knots = own != null && own.name == 'B_SPLINE_CURVE_WITH_KNOTS'
        ? _knots(own.list(from), own.list(from + 1))
        : _evenKnots(file, id, degree, poles.length, 'CURVE');
    final heavy = whole
        ? const <Object?>[]
        : file.part(id, 'RATIONAL_B_SPLINE_CURVE')?.list(0) ?? const [];
    if (knots == null) return null;
    return BSpline.fromEntity(
      CadSpline(
        const CadEntityProps(),
        degree: degree,
        controlPoints: poles,
        knots: knots,
        weights: [for (final w in heavy) StepRecord.numberIn(w, 1)],
      ),
    );
  }

  StepSurface? surface(Object? v, [int depth = 0]) {
    if (v is! StepRef || depth > 10) return null;
    final r = file.one(v);
    switch (r.name) {
      case 'PLANE':
        final f = frame(r[1]);
        return f == null ? null : StepPlane(f);
      case 'CYLINDRICAL_SURFACE':
        final f = frame(r[1]);
        return f == null ? null : StepCone(f, _length(r, 2));
      case 'CONICAL_SURFACE':
        final f = frame(r[1]);
        final slope = math.tan(r.number(3) * units.angle);
        return f == null ? null : StepCone(f, _length(r, 2), slope);
      case 'SPHERICAL_SURFACE':
        final f = frame(r[1]);
        return f == null ? null : StepSphere(f, _length(r, 2));
      case 'TOROIDAL_SURFACE' || 'DEGENERATE_TOROIDAL_SURFACE':
        final f = frame(r[1]);
        return f == null ? null : StepTorus(f, _length(r, 2), _length(r, 3));
      case 'SURFACE_OF_LINEAR_EXTRUSION':
        final c = curve(r[1]), d = direction(file.one(r[2])[1]);
        return c == null || d == null ? null : StepExtrusion(c.$1, d);
      case 'SURFACE_OF_REVOLUTION':
        final c = curve(r[1]), axis = frame(r[2]);
        return c == null || axis == null ? null : StepRevolution(axis, c.$1);
      case 'OFFSET_SURFACE':
        final base = surface(r[1], depth + 1);
        return base == null ? null : StepOffset(base, _length(r, 2));
      case 'RECTANGULAR_TRIMMED_SURFACE' || 'CURVE_BOUNDED_SURFACE':
        return surface(r[1], depth + 1);
    }
    return _splineSurface(v.id);
  }

  StepSurface? _splineSurface(int id) {
    final all = file.all(id);
    if (all.isEmpty) return null;
    final whole = all.length == 1;
    final base = whole ? all.single : file.part(id, 'B_SPLINE_SURFACE');
    if (base == null || whole && !base.name.contains('SURFACE')) return null;
    final at = whole ? 1 : 0;
    final du = base.number(at).round(), dv = base.number(at + 1).round();
    final poles = [
      for (final row in base.list(at + 2))
        if (row is List<Object?>) [for (final p in row) point(p)],
    ];
    if (du < 1 || dv < 1 || poles.length <= du) return null;
    final n = poles.first.length;
    if (n <= dv || poles.any((r) => r.length != n)) return null;
    final own = whole ? base : file.part(id, 'B_SPLINE_SURFACE_WITH_KNOTS');
    final from = whole ? 8 : 0;
    final List<double>? ku, kv;
    if (own != null && own.name == 'B_SPLINE_SURFACE_WITH_KNOTS') {
      ku = _knots(own.list(from), own.list(from + 2));
      kv = _knots(own.list(from + 1), own.list(from + 3));
    } else {
      ku = _evenKnots(file, id, du, poles.length, 'SURFACE');
      kv = _evenKnots(file, id, dv, n, 'SURFACE');
    }
    if (ku == null ||
        kv == null ||
        ku.length != poles.length + du + 1 ||
        kv.length != n + dv + 1) {
      return null;
    }
    final heavy = whole
        ? const <Object?>[]
        : file.part(id, 'RATIONAL_B_SPLINE_SURFACE')?.list(0) ?? const [];
    final weights = [
      for (final row in heavy)
        if (row is List<Object?>)
          [for (final w in row) StepRecord.numberIn(w, 1)],
    ];
    final rational =
        weights.length == poles.length && weights.every((r) => r.length == n);
    return _clamped(du, ku, dv, kv, poles, rational ? weights : null);
  }

  /// The surface with its first and last knots as many times as
  /// [SplineSurface] wants them.
  static StepSurface? _clamped(
    int du,
    List<double> ku,
    int dv,
    List<double> kv,
    List<List<CadVec3>> poles,
    List<List<double>>? weights,
  ) {
    bool open(List<double> k, int d) =>
        k[0] != k[d] || k[k.length - 1] != k[k.length - 1 - d];
    if (open(kv, dv)) {
      final rows = [
        for (final (i, r) in poles.indexed)
          BSpline(dv, kv, r, weights?[i]).part(kv[dv], kv[r.length]),
      ];
      poles = [for (final r in rows) r.poles];
      if (weights != null) weights = [for (final r in rows) r.weights!];
      kv = rows.first.knots;
    }
    if (open(ku, du)) {
      final n = poles.first.length;
      final columns = [
        for (var j = 0; j < n; j++)
          BSpline(
            du,
            ku,
            [for (final r in poles) r[j]],
            [for (var i = 0; i < poles.length; i++) weights?[i][j] ?? 1],
          ).part(ku[du], ku[poles.length]),
      ];
      poles = [
        for (var i = 0; i < columns.first.poles.length; i++)
          [for (final c in columns) c.poles[i]],
      ];
      if (weights != null) {
        weights = [
          for (var i = 0; i < poles.length; i++)
            [for (final c in columns) c.weights![i]],
        ];
      }
      ku = columns.first.knots;
    }
    if (!(ku.first < ku.last && kv.first < kv.last)) return null;
    return StepSpline(SplineSurface(du, ku, dv, kv, poles, weights));
  }
}

/// Makes the faces of one solid, joined where they meet.
class _ShapeReader {
  _ShapeReader(this.reader, _Units units)
    : geometry = _Geometry(reader.file, units);

  final _StepReader reader;
  final _Geometry geometry;

  StepFile get file => reader.file;

  final _points = <CadVec3>[];
  final _corners = <int, int>{};
  final _edges = <int, List<int>>{};

  double _tolerance = 0.05;
  static const _angle = math.pi / 18;

  _Faces mesh(
    List<(StepRef, bool)> shells,
    CadColor Function(int face) colorOf,
  ) {
    final faces = <(StepRef, bool)>[];
    void face(Object? v, bool out) {
      if (v is! StepRef) return;
      final r = file.one(v);
      if (r.name == 'ORIENTED_FACE') {
        face(r[2], r.flag(3) == out);
      } else {
        faces.add((v, out));
      }
    }

    for (final (s, out) in shells) {
      for (final f in file.one(s).list(1)) {
        face(f, out);
      }
    }
    _tolerance = math.max(0.02, _sizeOf(faces) / 4000);
    final mesher = StepFaceMesher(
      _points,
      tolerance: _tolerance,
      angle: _angle,
    );
    final triangles = <int>[], owners = <int>[];
    final colors = <CadColor>[];
    final doubtful = _doubtful(faces);
    for (final (f, out) in faces) {
      final r = file.one(f);
      final surface = geometry.surface(r[2]);
      final same = r.flag(3);
      if (surface == null) {
        reader._miss('face on ${file.one(r[2]).name}');
        continue;
      }
      final loops = [
        for (final b in r.list(1))
          if (_loop(file.one(b)) case final l?) same ? l : l.reversed.toList(),
      ];
      List<int>? made;
      try {
        made = mesher.fill(surface, loops, doubtful: doubtful.contains(f.id));
      } on Error {
        // Numbers that no surface can have.
        made = null;
      }
      if (made == null) {
        reader._miss('face');
        continue;
      }
      for (var i = 0; i < made.length; i += 3) {
        final (a, b, c) = (made[i], made[i + 1], made[i + 2]);
        triangles.addAll(same == out ? [a, b, c] : [a, c, b]);
        owners.add(colors.length);
      }
      colors.add(colorOf(f.id));
    }
    final builder = MeshBuilder(weld: 1e-6 * (1 + _sizeOf(faces)));
    // Corners that the file gives twice become one, so that faces that meet
    // are known to.
    var last = -1;
    final kept = <int>[];
    for (var i = 0; i < owners.length; i++) {
      if (owners[i] != last) {
        builder.nextFace();
        last = owners[i];
        kept.add(last);
      }
      builder.triangle(
        _points[triangles[i * 3]],
        _points[triangles[i * 3 + 1]],
        _points[triangles[i * 3 + 2]],
      );
    }
    final m = builder.build();
    final scale = reader._scale;
    final points = scale == 1
        ? m.points
        : [for (final p in m.points) p * scale];
    final sizes = List.filled(kept.length, 0);
    for (final f in m.faces) {
      sizes[f]++;
    }
    return (
      faces: meshFaces(
        TriMesh(points, m.triangles, m.faces, smoothFaces: true),
        const CadEntityProps(),
        colorOf: (face) => colors[kept[face]],
      ),
      sizes: sizes,
    );
  }

  /// Faces whose outlines run the same way as those next to them. One of the
  /// two is wrong then: along every edge they should run opposite ways.
  Set<int> _doubtful(List<(StepRef, bool)> faces) {
    final uses = <int, List<(int, bool)>>{};
    for (final (f, out) in faces) {
      for (final v in file.one(f).list(1)) {
        final bound = file.one(v);
        for (final u in file.one(bound[1]).list(1)) {
          final use = file.one(u);
          if (use[3] case StepRef(:final id)) {
            (uses[id] ??= []).add((
              f.id,
              (use.flag(4) == bound.flag(2)) == out,
            ));
          }
        }
      }
    }
    return {
      for (final u in uses.values)
        if (u case [(final a, final x), (final b, final y)] when x == y) ...[
          a,
          b,
        ],
    };
  }

  double? _size;

  /// About how large the solid is, from its corners and round edges.
  double _sizeOf(List<(StepRef, bool)> faces) => _size ??= () {
    final box = Box3();
    for (final (f, _) in faces) {
      final r = file.one(f);
      for (final b in r.list(1)) {
        final loop = file.one(file.one(b)[1]);
        for (final e in loop.list(1)) {
          final part = file.one(e);
          if (part.name == 'CARTESIAN_POINT') box.add(geometry.point(e));
          final edge = file.one(part[3]);
          if (edge.name != 'EDGE_CURVE') continue;
          box
            ..add(geometry.point(file.one(edge[1])[1]))
            ..add(geometry.point(file.one(edge[2])[1]));
          if (geometry.curve(edge[3]) case (final EllipseCurve c, _)) {
            box.add(c.center, math.max(c.a, c.b));
          }
        }
      }
      switch (geometry.surface(r[2])) {
        case StepSphere(:final frame, :final radius):
          box.add(frame.origin, radius);
        case StepTorus(:final frame, :final radius, :final tube):
          box.add(frame.origin, radius + tube);
        default:
      }
    }
    return box.diagonal;
  }();

  /// The points along a bound of a face, as it runs.
  List<int>? _loop(StepRecord bound) {
    final loop = file.one(bound[1]);
    final List<int> out;
    switch (loop.name) {
      case 'EDGE_LOOP':
        out = [];
        for (final v in loop.list(1)) {
          final use = file.one(v);
          final e = use[3];
          if (e is! StepRef) continue;
          final points = _edge(e.id);
          final forward = use.flag(4) ? points : points.reversed.toList();
          out.addAll(forward.take(forward.length - 1));
        }
      case 'POLY_LOOP':
        out = [
          for (final v in loop.list(1))
            if (v is StepRef) _corners[v.id] ??= _add(geometry.point(v)),
        ];
      default:
        // A vertex, which bounds nothing.
        return null;
    }
    return bound.flag(2) ? out : out.reversed.toList();
  }

  int _add(CadVec3 p) {
    _points.add(p);
    return _points.length - 1;
  }

  int _corner(Object? v) => v is StepRef
      ? _corners[v.id] ??= _add(geometry.point(file.one(v)[1]))
      : _add(CadVec3.zero);

  List<int> _edge(int id) => _edges[id] ??= () {
    final r = file.one(StepRef(id));
    final a = _corner(r[1]), b = _corner(r[2]);
    final c = geometry.curve(r[3]);
    if (c == null) {
      reader._miss(file.one(r[3]).name);
      return [a, b];
    }
    final out = [a];
    for (final p in _between(
      c.$1,
      _points[a],
      _points[b],
      closed: a == b,
      forward: c.$2 == r.flag(4),
    )) {
      // A curve can start over right where the edge begins or ends.
      if ((p - _points[out.last]).length > 1e-3 * _tolerance &&
          (p - _points[b]).length > 1e-3 * _tolerance) {
        out.add(_add(p));
      }
    }
    return out..add(b);
  }();

  /// Points along [c] from [p] to [q], without those.
  List<CadVec3> _between(
    Curve3 c,
    CadVec3 p,
    CadVec3 q, {
    required bool closed,
    required bool forward,
  }) {
    if (c is LineCurve) return const [];
    var period = c.period;
    BSpline? spline;
    if (c is SplineCurve) {
      spline = c.spline;
      if ((spline.start - spline.end).length <= 1e-7 * spline.length) {
        period = spline.to - spline.from;
      }
    }
    // Always along the curve; the other way is turned round at the end.
    final from = c.nearest(forward ? p : q);
    var to = closed ? from : c.nearest(forward ? q : p);
    if (period != null) {
      if (spline != null && to == spline.from) to = spline.to;
      final near = 1e-9 * period;
      to -= period * ((to - from) / period).floorToDouble();
      if (to <= from + near) to += period;
    } else if (to < from) {
      return _between(c, p, q, closed: closed, forward: !forward);
    }
    if (!(to > from)) return const [];
    final out = <CadVec3>[];
    void run(double a, double b) {
      if (b - a <= 1e-9 * (b - a + a.abs())) return;
      final e = SolidEdge(c, a, b, SolidVertex(c.at(a)), SolidVertex(c.at(b)));
      for (final t in edgeStops(e, tolerance: _tolerance, angle: _angle)) {
        out.add(c.at(t));
      }
    }

    if (spline != null && period != null && to > spline.to + 1e-9 * period) {
      run(from, spline.to);
      out.add(spline.end);
      run(spline.from, to - period);
    } else {
      run(from, to);
    }
    return forward ? out : out.reversed.toList();
  }
}
