import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

/// Writes IGES files, as nothing in the library does.
class IgesText {
  IgesText({
    this.unit = 2,
    this.unitName = 'MM',
    this.comma = ',',
    this.end = ';',
    this.resolution = 1e-4,
    this.turned = false,
  });

  /// The unit's flag, null to leave it out, as the name can be.
  final int? unit;
  final String? unitName;
  final String comma, end;
  final double resolution;

  /// Whether round surfaces are written as a line turned about another.
  final bool turned;

  final _directory = StringBuffer();
  final _parameters = StringBuffer();
  int _entries = 0, _lines = 0;

  static String _line(String s, String section, int n) =>
      '${s.padRight(72)}$section${'$n'.padLeft(7)}\n';

  String _text(Object? v) => switch (v) {
    null => '',
    CadVec3(:final x, :final y, :final z) => [x, y, z].join(comma),
    final String s => '${s.length}H$s',
    final bool b => b ? '1' : '0',
    _ => '$v',
  };

  /// Adds an entity of [values], where points are three of them, and returns
  /// what others refer to it by.
  int add(
    int type,
    List<Object?> values, {
    int form = 0,
    int matrix = 0,
    int color = 0,
    String status = '00000000',
    String label = '',
    String number = '',
  }) {
    final id = _entries * 2 + 1;
    _entries++;
    final from = _lines + 1;
    var rest = '$type$comma${values.map(_text).join(comma)}$end';
    while (rest.isNotEmpty) {
      final n = math.min(64, rest.length);
      _lines++;
      _parameters.write(
        _line(
          '${rest.substring(0, n).padRight(65)}${'$id'.padLeft(7)}',
          'P',
          _lines,
        ),
      );
      rest = rest.substring(n);
    }
    String fields(List<Object> f) => f.map((v) => '$v'.padLeft(8)).join();
    _directory
      ..write(
        _line(fields([type, from, 0, 0, 0, 0, matrix, 0, status]), 'D', id),
      )
      ..write(
        _line(
          fields([
            type,
            0,
            color,
            _lines - from + 1,
            form,
            '',
            '',
            label,
            number,
          ]),
          'D',
          id + 1,
        ),
      );
    return id;
  }

  /// Something that only belongs to something else.
  int part(int type, List<Object?> values, {int form = 0, int matrix = 0}) =>
      add(type, values, form: form, matrix: matrix, status: '00010000');

  int matrix(Frame3 f, {int form = 0}) => part(124, [
    ...[f.x.x, f.y.x, f.z.x, f.origin.x],
    ...[f.x.y, f.y.y, f.z.y, f.origin.y],
    ...[f.x.z, f.y.z, f.z.z, f.origin.z],
  ], form: form);

  int line(CadVec3 a, CadVec3 b) => part(110, [a, b]);
  int point(CadVec3 p) => part(116, [p, 0]);
  int direction(CadVec3 d) => part(123, [d]);

  int spline(BSpline s, {bool used = true, List<double>? range}) => add(126, [
    ...[s.poles.length - 1, s.degree, 0, 0, s.weights == null, 0],
    ...s.knots,
    ...s.weights ?? [for (final _ in s.poles) 1.0],
    ...s.poles,
    ...range ?? [s.from, s.to],
    CadVec3.unitZ,
  ], status: used ? '00010000' : '00000000');

  int splineSurface(SplineSurface s, {List<double>? range}) => part(128, [
    ...[s.poles.length - 1, s.poles.first.length - 1, s.degreeU, s.degreeV],
    ...[0, 0, s.weights == null, 0, 0],
    ...s.knotsU,
    ...s.knotsV,
    for (var j = 0; j < s.poles.first.length; j++)
      for (var i = 0; i < s.poles.length; i++) s.weights?[i][j] ?? 1.0,
    for (var j = 0; j < s.poles.first.length; j++)
      for (var i = 0; i < s.poles.length; i++) s.poles[i][j],
    ...range ?? [s.fromU, s.toU, s.fromV, s.toV],
  ]);

  /// The curve of an edge of a solid.
  int curve(Curve3 c, double from, double to) => switch (c) {
    LineCurve() => line(c.at(from), c.at(to)),
    EllipseCurve(:final center, :final x, :final y, :final a, :final b) => () {
      final m = matrix(Frame3(center, x, y, x.cross(y)));
      final p = [a * math.cos(from), b * math.sin(from)];
      final q = to - from > 2 * math.pi - 1e-9
          ? p
          : [a * math.cos(to), b * math.sin(to)];
      return a == b
          ? part(100, [0, 0, 0, ...p, ...q], matrix: m)
          : part(
              104,
              [
                ...[1 / (a * a), 0, 1 / (b * b), 0, 0, -1, 0],
                ...[...p, ...q],
              ],
              form: 1,
              matrix: m,
            );
    }(),
    SplineCurve(:final spline) => this.spline(spline, range: [from, to]),
    CrossingCurve() => throw UnsupportedError('Not a spline'),
  };

  int surface(Surface s) {
    final Frame3(origin: o, :x, :z) = s.frame;
    if (turned) {
      // Downwards, so that the outside is where the normal points.
      final f = s.frame, axis = line(o, f.at(0, 0, -1));
      final to = switch (s) {
        CylinderSurface(:final radius) => (radius, radius),
        ConeSurface(:final radius, :final slope) => (
          radius,
          radius + math.tan(slope),
        ),
        _ => null,
      };
      if (to case (final a, final b)) {
        final along = line(f.at(a, 0), f.at(b, 0, 1));
        return part(120, [axis, along, 0, 2 * math.pi]);
      }
    }
    final at = point(o);
    final axis = direction(z), side = direction(x);
    return switch (s) {
      PlaneSurface() => part(190, [at, axis, side], form: 1),
      CylinderSurface(:final radius) => part(192, [
        at,
        axis,
        radius,
        side,
      ], form: 1),
      ConeSurface(:final radius, :final slope) => part(194, [
        ...[at, axis, radius, slope * 180 / math.pi, side],
      ], form: 1),
      SphereSurface(:final radius) => part(196, [
        ...[at, radius, axis, side],
      ], form: 1),
      TorusSurface(:final radius, :final tube) => part(198, [
        ...[at, axis, radius, tube, side],
      ], form: 1),
      final SplineSurface s => splineSurface(s),
      _ => throw UnsupportedError('No such surface'),
    };
  }

  /// The loops of [f] as its surface sees them.
  static List<EdgeLoop> _loopsOf(SolidFace f) => [
    for (final l in f.loops)
      f.reversed
          ? [for (final u in l.reversed) EdgeUse(u.edge, reversed: !u.reversed)]
          : l,
  ];

  /// All of [s], which knows what it is made of. [hollows] are inside it.
  int solid(
    Solid s, {
    List<Solid> hollows = const [],
    List<Object?> more = const [],
    int color = 0,
    int matrix = 0,
    bool used = false,
    String label = '',
    String number = '',
    bool shellOnly = false,
  }) {
    final shells = [
      for (final o in [s, ...hollows]) _shell(o, shellOnly),
    ];
    if (shellOnly) return shells.single;
    return add(
      186,
      [
        shells.first,
        1,
        hollows.length,
        for (final h in shells.skip(1)) ...[h, 0],
        ...more,
      ],
      color: color,
      matrix: matrix,
      label: label,
      number: number,
      status: used ? '00010000' : '00000000',
    );
  }

  int _shell(Solid s, bool alone) {
    final corners = <SolidVertex>[], edges = <SolidEdge>[];
    int index<T>(List<T> all, T one) {
      final i = all.indexOf(one);
      if (i >= 0) return i + 1;
      all.add(one);
      return all.length;
    }

    for (final e in s.faces.expand((f) => f.uses).map((u) => u.edge)) {
      index(edges, e);
      index(corners, e.start);
      index(corners, e.end);
    }
    final points = part(502, [
      corners.length,
      for (final c in corners) c.point,
    ], form: 1);
    final curves = [for (final e in edges) curve(e.curve, e.from, e.to)];
    final list = part(504, [
      edges.length,
      for (final (i, e) in edges.indexed) ...[
        ...[curves[i], points, index(corners, e.start)],
        ...[points, index(corners, e.end)],
      ],
    ], form: 1);
    final faces = [
      for (final f in s.faces)
        () {
          final on = surface(f.surface);
          final loops = [
            for (final l in _loopsOf(f))
              part(508, [
                l.length,
                for (final u in l) ...[
                  0,
                  list,
                  index(edges, u.edge),
                  !u.reversed,
                  0,
                ],
              ], form: 1),
          ];
          return (
            part(510, [on, loops.length, 1, ...loops], form: 1),
            !f.reversed,
          );
        }(),
    ];
    return add(
      514,
      [
        faces.length,
        for (final (f, out) in faces) ...[f, out],
      ],
      form: 1,
      status: alone ? '00000000' : '00010000',
    );
  }

  /// The faces of [s], none of which knows of another.
  void loose(Solid s, {int color = 0}) {
    for (final f in s.faces) {
      final on = surface(f.surface);
      trimmed(on, [for (final l in _loopsOf(f)) boundary(on, l)], color: color);
    }
  }

  /// The curve on [surface] along [l].
  int boundary(int surface, EdgeLoop l) {
    final parts = [
      for (final u in l)
        switch (u.edge) {
          SolidEdge(:final curve, :final from, :final to) =>
            u.reversed
                ? this.curve(_back(curve), -to, -from)
                : this.curve(curve, from, to),
        },
    ];
    return part(142, [
      0,
      surface,
      0,
      parts.length == 1 ? parts.single : part(102, [parts.length, ...parts]),
      2,
    ]);
  }

  static Curve3 _back(Curve3 c) => switch (c) {
    LineCurve(:final origin, :final direction) => LineCurve(
      origin,
      direction * -1,
    ),
    EllipseCurve(:final center, :final x, :final y, :final a, :final b) =>
      EllipseCurve(center, x, y * -1, a, b),
    SplineCurve(:final spline) => SplineCurve(
      BSpline(
        spline.degree,
        [for (final k in spline.knots.reversed) -k],
        spline.poles.reversed.toList(),
        spline.weights?.reversed.toList(),
      ),
    ),
    CrossingCurve() => throw UnsupportedError('Not a spline'),
  };

  /// [loops], or without any the outline that [surface] has.
  int trimmed(
    int surface,
    List<int> loops, {
    bool ownOutline = false,
    int color = 0,
    List<Object?> more = const [],
  }) => add(144, [
    surface,
    !ownOutline,
    loops.length - (ownOutline ? 0 : 1),
    if (ownOutline) 0,
    ...loops,
    ...more,
  ], color: color);

  Uint8List get bytes => utf8.encode(toString());

  @override
  String toString() {
    final o = StringBuffer()..write(_line('A file for tests', 'S', 1));
    var rest = [
      comma == ',' ? null : '1H$comma',
      end == ';' ? null : '1H$end',
      ...['1HA', '5Ha.igs', '1HB', '1HC', 32, 38, 6, 308, 15, '1HA', 1.0],
      ...[unit, unitName == null ? null : _text(unitName), 1, 0.01],
      ...['15H20261223.120000', resolution, 1000.0, null, null, 11, 0],
    ].map((v) => v == null ? '' : '$v').join(comma);
    rest += end;
    var n = 0;
    while (rest.isNotEmpty) {
      final k = math.min(72, rest.length);
      o.write(_line(rest.substring(0, k), 'G', ++n));
      rest = rest.substring(k);
    }
    o
      ..write(_directory)
      ..write(_parameters)
      ..write(_line('S      1G${'$n'.padLeft(7)}', 'T', 1));
    return o.toString();
  }

  CadDrawing read({String name = 'Part', CadUnits? units}) =>
      readIges(bytes, name: name, units: units ?? CadUnits.millimeters);
}
