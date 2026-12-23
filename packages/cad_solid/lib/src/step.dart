import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'solid.dart';
import 'surface.dart';

/// A named solid in a STEP file.
typedef StepPart = ({String name, Solid solid});

/// [parts] as a STEP file (ISO 10303-21, AP214), with exact faces, for other
/// CAD programs.
///
/// The file is in millimetres, so [scale] the parts when the drawing uses
/// something else: 25.4 for inches. [time] is the moment it says it was
/// written, now unless given.
String encodeStep(List<StepPart> parts, {double scale = 1, DateTime? time}) {
  if (parts.isEmpty || parts.any((p) => p.solid.isEmpty)) {
    throw const SolidException('There is no solid to write.');
  }
  return _StepWriter(scale).write(parts, time ?? DateTime.now());
}

class _StepWriter {
  _StepWriter(this.scale);

  final double scale;
  final _out = StringBuffer();
  int _count = 0;

  /// Writes an entity and returns its reference.
  String _add(String entity) {
    _out.writeln('#${++_count} = $entity;');
    return '#$_count';
  }

  String write(List<StepPart> parts, DateTime time) {
    var size = 0.0;
    for (final p in parts) {
      size = math.max(size, p.solid.bounds.diagonal * scale);
    }
    final stamp = time.toIso8601String().split('.').first;
    final app = _add("APPLICATION_CONTEXT('automotive design')");
    _add(
      "APPLICATION_PROTOCOL_DEFINITION('international standard',"
      "'automotive_design',2000,$app)",
    );
    final mm = _add('( LENGTH_UNIT() NAMED_UNIT(*) SI_UNIT(.MILLI.,.METRE.) )');
    final rad = _add(
      '( NAMED_UNIT(*) PLANE_ANGLE_UNIT() SI_UNIT(\$,.RADIAN.) )',
    );
    final sr = _add(
      '( NAMED_UNIT(*) SI_UNIT(\$,.STERADIAN.) SOLID_ANGLE_UNIT() )',
    );
    final accuracy = _add(
      'UNCERTAINTY_MEASURE_WITH_UNIT(LENGTH_MEASURE('
      "${_number(math.max(1e-6, 1e-7 * size))}),$mm,"
      "'distance_accuracy_value','')",
    );
    final space = _add(
      '( GEOMETRIC_REPRESENTATION_CONTEXT(3) '
      'GLOBAL_UNCERTAINTY_ASSIGNED_CONTEXT(($accuracy)) '
      'GLOBAL_UNIT_ASSIGNED_CONTEXT(($mm,$rad,$sr)) '
      "REPRESENTATION_CONTEXT('','') )",
    );
    final productSpace = _add("PRODUCT_CONTEXT('',$app,'mechanical')");
    final designSpace = _add(
      "PRODUCT_DEFINITION_CONTEXT('part definition',$app,'design')",
    );
    for (final (:name, :solid) in parts) {
      final title = _text(name);
      final product = _add('PRODUCT($title,$title,\'\',($productSpace))');
      _add("PRODUCT_RELATED_PRODUCT_CATEGORY('part',\$,($product))");
      final version = _add("PRODUCT_DEFINITION_FORMATION('','',$product)");
      final design = _add(
        "PRODUCT_DEFINITION('design','',$version,$designSpace)",
      );
      final shape = _add("PRODUCT_DEFINITION_SHAPE('','',$design)");
      final origin = _placement(
        CadVec3.zero,
        CadVec3.unitZ,
        const CadVec3(1, 0, 0),
      );
      final lumps = [for (final l in solid.lumps) _lump(l, title)];
      final model = _add(
        "ADVANCED_BREP_SHAPE_REPRESENTATION($title,"
        '(${[origin, ...lumps].join(',')}),$space)',
      );
      _add('SHAPE_DEFINITION_REPRESENTATION($shape,$model)');
    }
    return '''
ISO-10303-21;
HEADER;
FILE_DESCRIPTION((''),'2;1');
FILE_NAME(${_text(parts.first.name)},'$stamp',(''),(''),'DartCAD','DartCAD','');
FILE_SCHEMA(('AUTOMOTIVE_DESIGN { 1 0 10303 214 1 1 1 1 }'));
ENDSEC;
DATA;
${_out}ENDSEC;
END-ISO-10303-21;
''';
  }

  String _lump(SolidLump l, String title) {
    final edges = <SolidEdge, String>{};
    final corners = <SolidVertex, String>{};
    String corner(SolidVertex v) =>
        corners[v] ??= _add("VERTEX_POINT('',${_point(v.point)})");
    String edge(SolidEdge e) {
      final done = edges[e];
      if (done != null) return done;
      final a = corner(e.start), b = corner(e.end), c = _curve(e);
      return edges[e] = _add("EDGE_CURVE('',$a,$b,$c,.T.)");
    }

    String flag(bool v) => v ? '.T.' : '.F.';
    String shell(SolidShell s) {
      final faces = <String>[];
      for (final f in s.faces) {
        final bounds = <String>[];
        for (final (i, loop) in f.loops.indexed) {
          final uses = [
            for (final u in loop)
              _add(
                "ORIENTED_EDGE('',*,*,${edge(u.edge)},${flag(!u.reversed)})",
              ),
          ];
          final path = _add("EDGE_LOOP('',(${uses.join(',')}))");
          bounds.add(
            _add("${i == 0 ? 'FACE_OUTER_BOUND' : 'FACE_BOUND'}('',$path,.T.)"),
          );
        }
        final surface = _surface(f.surface);
        faces.add(
          _add(
            "ADVANCED_FACE('',(${bounds.join(',')}),$surface,"
            '${flag(!f.reversed)})',
          ),
        );
      }
      return _add("CLOSED_SHELL('',(${faces.join(',')}))");
    }

    final outer = shell(l.outer);
    if (l.voids.isEmpty) return _add('MANIFOLD_SOLID_BREP($title,$outer)');
    final voids = [
      for (final v in l.voids)
        // Seen as solids of their own, which are then turned inside out.
        _add(
          "ORIENTED_CLOSED_SHELL('',*,"
          '${shell(SolidShell([for (final f in v.faces) f.flipped()]))},.F.)',
        ),
    ];
    return _add('BREP_WITH_VOIDS($title,$outer,(${voids.join(',')}))');
  }

  String _curve(SolidEdge e) {
    switch (e.curve) {
      case LineCurve(:final origin, :final direction):
        final p = _point(origin);
        final d = _add("VECTOR('',${_direction(direction)},1.)");
        return _add("LINE('',$p,$d)");
      case final EllipseCurve c:
        final at = _placement(c.center, c.x.cross(c.y), c.x);
        final a = _number(c.a * scale), b = _number(c.b * scale);
        return _add(c.isCircle ? "CIRCLE('',$at,$a)" : "ELLIPSE('',$at,$a,$b)");
      case SplineCurve(:final spline):
        return _bSpline(spline);
      case CrossingCurve():
        return _spline(e);
    }
  }

  /// How often each knot is there, and the different ones.
  (String, String) _knots(List<double> all) {
    final times = <int>[], knots = <double>[];
    for (final k in all) {
      if (knots.isNotEmpty && knots.last == k) {
        times.last++;
      } else {
        knots.add(k);
        times.add(1);
      }
    }
    return ('(${times.join(',')})', '(${knots.map(_number).join(',')})');
  }

  String _splineSurface(SplineSurface s) {
    String grid<T>(List<List<T>> all, String Function(T) of) =>
        '(${all.map((l) => '(${l.map(of).join(',')})').join(',')})';
    final (timesU, knotsU) = _knots(s.knotsU);
    final (timesV, knotsV) = _knots(s.knotsV);
    final shape =
        '${s.degreeU},${s.degreeV},${grid(s.poles, _point)},'
        '.UNSPECIFIED.,.F.,.F.,.F.';
    final pace = '$timesU,$timesV,$knotsU,$knotsV,.UNSPECIFIED.';
    final w = s.weights;
    if (w == null) return _add("B_SPLINE_SURFACE_WITH_KNOTS('',$shape,$pace)");
    return _add(
      '( BOUNDED_SURFACE() B_SPLINE_SURFACE($shape) '
      'B_SPLINE_SURFACE_WITH_KNOTS($pace) '
      'GEOMETRIC_REPRESENTATION_ITEM() '
      'RATIONAL_B_SPLINE_SURFACE(${grid(w, _number)}) '
      "REPRESENTATION_ITEM('') SURFACE() )",
    );
  }

  /// [c] as it is.
  String _bSpline(BSpline c) {
    final poles = [for (final p in c.poles) _point(p)].join(',');
    final (times, knots) = _knots(c.knots);
    final shape = '${c.degree},($poles),.UNSPECIFIED.,.F.,.F.';
    final pace = '$times,$knots,.UNSPECIFIED.';
    final w = c.weights;
    if (w == null) return _add("B_SPLINE_CURVE_WITH_KNOTS('',$shape,$pace)");
    return _add(
      '( BOUNDED_CURVE() B_SPLINE_CURVE($shape) '
      'B_SPLINE_CURVE_WITH_KNOTS($pace) CURVE() '
      'GEOMETRIC_REPRESENTATION_ITEM() '
      'RATIONAL_B_SPLINE_CURVE((${w.map(_number).join(',')})) '
      "REPRESENTATION_ITEM('') )",
    );
  }

  /// A cubic spline through points of [e] with its directions, fine enough
  /// that the difference is far below what the file claims as its accuracy.
  String _spline(SolidEdge e) {
    late List<CadVec3> points;
    late List<double> knots;
    for (var n = 8; ; n *= 2) {
      final p = [for (var i = 0; i <= n; i++) e.at(i / n)];
      final d = [
        for (var i = 0; i <= n; i++)
          e.curve.derivative(e.from + (e.to - e.from) * i / n).normalized(),
      ];
      knots = [0];
      points = [p.first];
      var off = 0.0;
      for (var i = 0; i < n; i++) {
        final h = (p[i + 1] - p[i]).length;
        knots.add(knots.last + h);
        final a = p[i] + d[i] * (h / 3), b = p[i + 1] - d[i + 1] * (h / 3);
        points.addAll([a, b]);
        final m = (p[i] + p[i + 1] + (a + b) * 3) * 0.125;
        off = math.max(off, (e.curve.at(e.curve.nearest(m)) - m).length);
      }
      points.add(p.last);
      if (off <= 1e-8 * knots.last || n >= 1024) break;
    }
    final poles = [for (final p in points) _point(p)];
    final times = [
      for (var i = 0; i < knots.length; i++)
        i == 0 || i == knots.length - 1 ? 4 : 2,
    ];
    return _add(
      "B_SPLINE_CURVE_WITH_KNOTS('',3,(${poles.join(',')}),.UNSPECIFIED.,"
      '.F.,.F.,(${times.join(',')}),'
      '(${knots.map((k) => _number(k * scale)).join(',')}),.UNSPECIFIED.)',
    );
  }

  String _surface(Surface s) {
    final f = s.frame;
    // Angles start opposite the middle of the face, which keeps the face
    // clear of the place where they start over.
    final back = f.x * -1;
    switch (s) {
      case PlaneSurface():
        return _add("PLANE('',${_placement(f.origin, f.z, f.x)})");
      case CylinderSurface(:final radius):
        return _add(
          "CYLINDRICAL_SURFACE('',${_placement(f.origin, f.z, back)},"
          '${_number(radius * scale)})',
        );
      case ConeSurface(:final radius, :final slope):
        // The angle must be positive, so the axis points where it widens.
        final axis = f.z * slope.sign;
        return _add(
          "CONICAL_SURFACE('',${_placement(f.origin, axis, back)},"
          '${_number(radius * scale)},${_number(slope.abs())})',
        );
      case SphereSurface(:final radius):
        return _add(
          "SPHERICAL_SURFACE('',${_placement(f.origin, f.z, back)},"
          '${_number(radius * scale)})',
        );
      case TorusSurface(:final radius, :final tube) when tube >= radius:
        // The outer skin of a ring without a hole.
        return _add(
          "DEGENERATE_TOROIDAL_SURFACE('',"
          '${_placement(f.origin, f.z, back)},'
          '${_number(radius * scale)},${_number(tube * scale)},.T.)',
        );
      case TorusSurface(:final radius, :final tube):
        return _add(
          "TOROIDAL_SURFACE('',${_placement(f.origin, f.z, back)},"
          '${_number(radius * scale)},${_number(tube * scale)})',
        );
      case ExtrudedSurface(:final curve):
        final c = _bSpline(curve.map((p) => f.at(p.x, p.y)));
        final v = _add("VECTOR('',${_direction(f.z)},1.)");
        return _add("SURFACE_OF_LINEAR_EXTRUSION('',$c,$v)");
      case TurnedSurface(:final curve):
        final c = _bSpline(curve.map((p) => f.origin + back * p.x + f.z * p.y));
        final p = _point(f.origin), z = _direction(f.z);
        final axis = _add("AXIS1_PLACEMENT('',$p,$z)");
        return _add("SURFACE_OF_REVOLUTION('',$c,$axis)");
      case LoftSurface(:final height, :final low, :final high):
        // The same straight lines as a rational surface has.
        String pole(CadVec3 a, CadVec3 b) =>
            '(${_point(f.at(a.x, a.y))},${_point(f.at(b.x, b.y, height))})';
        final poles = [
          pole(low.a, high.a),
          pole(low.pole, high.pole),
          pole(low.b, high.b),
        ];
        final w = '(${_number(low.weight)},${_number(high.weight)})';
        return _add(
          '( BOUNDED_SURFACE() '
          "B_SPLINE_SURFACE(2,1,(${poles.join(',')}),.UNSPECIFIED.,"
          '.F.,.F.,.F.) '
          'B_SPLINE_SURFACE_WITH_KNOTS((3,3),(2,2),(0.,1.),(0.,1.),'
          '.UNSPECIFIED.) '
          'GEOMETRIC_REPRESENTATION_ITEM() '
          'RATIONAL_B_SPLINE_SURFACE(((1.,1.),$w,(1.,1.))) '
          "REPRESENTATION_ITEM('') SURFACE() )",
        );
      case final BendEndSurface b:
        return _bendEnd(b);
      case final SplineSurface s:
        return _splineSurface(s);
    }
  }

  /// Arcs around the axis inside and outside with straight lines between.
  /// Exact but for the flare, for which there are enough of them to come far
  /// closer than the file claims.
  String _bendEnd(BendEndSurface s) {
    late int n;
    late double w;
    late List<double> climbs;
    for (n = (s.angle * 3 / (2 * math.pi)).ceil(); ; n *= 2) {
      final part = s.angle / n;
      w = math.cos(part / 2);
      double at(double k) => s.climb(part * k - s.angle / 2).$1;
      climbs = [0];
      for (var i = 0; i < n; i++) {
        final a = at(i + 0.0), b = at(i + 1.0);
        climbs.addAll([((1 + w) * 2 * at(i + 0.5) - a - b) / (2 * w), b]);
      }
      // A quarter of the way along the first arc, where only the flare is
      // off.
      final turn = math.atan2(
        6 * math.sin(part / 2) + math.sin(part),
        9 + 6 * w + math.cos(part),
      );
      final up = (6 * w * climbs[1] + climbs[2]) / (10 + 6 * w);
      if ((up - at(turn / part)).abs() <= 1e-8 * s.outer || n >= 1024) break;
    }
    final poles = <String>[], weights = <String>[];
    for (final (i, z) in climbs.indexed) {
      final a = s.angle * i / (2 * n) - s.angle / 2;
      final k = i.isOdd ? w : 1.0;
      final ends = [
        for (final r in [s.outer, s.inner])
          _point(s.frame.at(r / k * math.cos(a), r / k * math.sin(a), z)),
      ];
      poles.add('(${ends.join(',')})');
      weights.add('(${_number(k)},${_number(k)})');
    }
    final times = [for (var i = 0; i <= n; i++) i == 0 || i == n ? 3 : 2];
    return _add(
      '( BOUNDED_SURFACE() '
      "B_SPLINE_SURFACE(2,1,(${poles.join(',')}),.UNSPECIFIED.,"
      '.F.,.F.,.F.) '
      'B_SPLINE_SURFACE_WITH_KNOTS((${times.join(',')}),(2,2),'
      '(${[for (var i = 0; i <= n; i++) '$i.'].join(',')}),(0.,1.),'
      '.UNSPECIFIED.) '
      'GEOMETRIC_REPRESENTATION_ITEM() '
      'RATIONAL_B_SPLINE_SURFACE((${weights.join(',')})) '
      "REPRESENTATION_ITEM('') SURFACE() )",
    );
  }

  String _placement(CadVec3 origin, CadVec3 z, CadVec3 x) {
    final p = _point(origin), a = _direction(z), b = _direction(x);
    return _add("AXIS2_PLACEMENT_3D('',$p,$a,$b)");
  }

  String _point(CadVec3 p) => _add("CARTESIAN_POINT('',${_triple(p * scale)})");

  String _direction(CadVec3 d) => _add("DIRECTION('',${_triple(d)})");

  String _triple(CadVec3 v) =>
      '(${_number(v.x)},${_number(v.y)},${_number(v.z)})';
}

/// STEP reals always have a decimal point.
String _number(double v) {
  final s = v.toString().toUpperCase();
  if (s.contains('.')) return s;
  final e = s.indexOf('E');
  return e < 0 ? '$s.' : '${s.substring(0, e)}.${s.substring(e)}';
}

/// A quoted STEP string, with anything beyond ASCII in its escaped form.
String _text(String s) {
  final out = StringBuffer("'");
  for (final c in s.codeUnits) {
    if (c == 0x27) {
      out.write("''");
    } else if (c == 0x5c) {
      out.write(r'\\');
    } else if (c >= 0x20 && c < 0x7f) {
      out.writeCharCode(c);
    } else {
      final hex = c.toRadixString(16).toUpperCase().padLeft(4, '0');
      out.write('\\X2\\$hex\\X0\\');
    }
  }
  return (out..write("'")).toString();
}
