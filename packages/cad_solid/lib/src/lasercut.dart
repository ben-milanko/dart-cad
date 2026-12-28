import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'flat_pattern.dart';
import 'foreign_solid.dart';
import 'mesh.dart';
import 'part_source.dart';
import 'profile.dart';
import 'sheet_recognize.dart';

/// A blank for the laser cutter: a flat pattern in millimetres with its long
/// side across and its lower left corner at the origin.
class LasercutPart {
  const LasercutPart._({
    required this.outline,
    required this.holes,
    required this.bends,
    required this.forms,
    required this.thickness,
    required this.width,
    required this.height,
    required this.problems,
    required this.name,
    required this.material,
    required this.quantity,
  });

  /// [flat] made [scale] times as large, which takes it to millimetres.
  factory LasercutPart(
    FlatPattern flat, {
    double scale = 1,
    String name = '',
    String material = '',
    int quantity = 1,
  }) {
    final size = _size(flat.outline);
    final turn = size.height > size.width * (1 + 1e-9);
    (double, double) at(double x, double y) => turn
        ? ((size.maxY - y) * scale, (x - size.minX) * scale)
        : ((x - size.minX) * scale, (y - size.minY) * scale);
    Loop loop(Loop l) => [
      for (final v in l)
        if (at(v.x, v.y) case (final x, final y))
          CadPolylineVertex(x, y, bulge: v.bulge),
    ];
    CadVec3 point(CadVec3 p) {
      final (x, y) = at(p.x, p.y);
      return CadVec3(x, y);
    }

    final outline = loop(flat.outline);
    final edge = flattenLoop(outline, tolerance: 0.001);
    return LasercutPart._(
      outline: outline,
      holes: [for (final h in flat.holes) loop(h)],
      bends: [
        for (final b in flat.bends)
          _toEdges(
            point(b.start),
            point(b.end),
            edge,
            2 * (b.radius + flat.thickness) * scale,
          ),
      ],
      forms: [for (final f in flat.forms) loop(f.outline)],
      thickness: flat.thickness * scale,
      width: (turn ? size.height : size.width) * scale,
      height: (turn ? size.width : size.height) * scale,
      problems: flat.problems,
      name: name,
      material: material,
      quantity: quantity,
    );
  }

  /// See [FlatPattern].
  final Loop outline;
  final List<Loop> holes, forms;

  /// Centre lines, from edge to edge of the sheet.
  final List<(CadVec3, CadVec3)> bends;

  final double thickness, width, height;
  final List<FlatPatternProblem> problems;
  final String name, material;

  /// How many to cut.
  final int quantity;

  LasercutPart copyWith({String? material, int? quantity}) => LasercutPart._(
    outline: outline,
    holes: holes,
    bends: bends,
    forms: forms,
    thickness: thickness,
    width: width,
    height: height,
    problems: problems,
    name: name,
    material: material ?? this.material,
    quantity: quantity ?? this.quantity,
  );

  /// Whether [other] is the same blank, perhaps turned but not flipped: a
  /// left and a right hand part are kept apart, though they cut the same.
  bool sameBlank(LasercutPart other) {
    const near = 0.01;
    bool close(CadVec3 a, CadVec3 b) => (a - b).length < near;
    final n = outline.length;
    if (other.outline.length != n ||
        other.holes.length != holes.length ||
        other.bends.length != bends.length ||
        other.forms.length != forms.length ||
        (other.thickness - thickness).abs() > near ||
        (other.width - width).abs() > near ||
        (other.height - height).abs() > near) {
      return false;
    }
    CadVec3 corner(Loop l, int i) => CadVec3(l[i % n].x, l[i % n].y);
    final a0 = corner(outline, 0), a = corner(outline, 1) - a0;
    for (var k = 0; k < n; k++) {
      final b0 = corner(other.outline, k),
          b = corner(other.outline, k + 1) - b0;
      if ((a.length - b.length).abs() > near) continue;
      final turn = math.atan2(b.y, b.x) - math.atan2(a.y, a.x);
      final c = math.cos(turn), s = math.sin(turn);
      CadVec3 move(CadVec3 p) {
        final d = p - a0;
        return b0 + CadVec3(d.x * c - d.y * s, d.x * s + d.y * c);
      }

      bool sameLoops(List<Loop> from, List<Loop> to) {
        final left = [for (final l in to) (_middle(l), loopArea(l).abs())];
        return from.every((l) {
          final m = move(_middle(l)), area = loopArea(l).abs();
          final i = left.indexWhere(
            (o) => close(o.$1, m) && (o.$2 - area).abs() < near * (1 + area),
          );
          if (i < 0) return false;
          left.removeAt(i);
          return true;
        });
      }

      if ([
            for (var i = 0; i < n; i++)
              close(move(corner(outline, i)), corner(other.outline, k + i)) &&
                  (outline[i].bulge - other.outline[(k + i) % n].bulge).abs() <
                      1e-3,
          ].every((same) => same) &&
          sameLoops(holes, other.holes) &&
          sameLoops(forms, other.forms) &&
          bends.every((l) {
            final p = move(l.$1), q = move(l.$2);
            return other.bends.any(
              (o) =>
                  close(o.$1, p) && close(o.$2, q) ||
                  close(o.$1, q) && close(o.$2, p),
            );
          })) {
        return true;
      }
    }
    return false;
  }

  static CadBounds _size(Loop loop) {
    final b = CadBounds();
    for (final v in flattenLoop(loop, tolerance: 1e-4)) {
      b.add(v.x, v.y);
    }
    return b;
  }

  static CadVec3 _middle(Loop l) {
    final (x, y) = loopMoments(l);
    final area = loopArea(l);
    return CadVec3(x / area, y / area);
  }
}

/// The line from [a] to [b] with each end moved out to where it leaves
/// [edge], unless that is more than [reach] away. A flange is a little
/// narrower than the sheet it is bent from where corners are relieved, and
/// the line to bend along runs right across.
(CadVec3, CadVec3) _toEdges(CadVec3 a, CadVec3 b, Loop edge, double reach) {
  final length = (b - a).length;
  if (length < 1e-9) return (a, b);
  final along = (b - a) * (1 / length);
  var before = reach, after = reach;
  for (final (i, v) in edge.indexed) {
    final w = edge[(i + 1) % edge.length];
    final p = CadVec3(v.x, v.y) - a, q = CadVec3(w.x, w.y) - a;
    // Distances to the left of the line.
    final sp = along.x * p.y - along.y * p.x;
    final sq = along.x * q.y - along.y * q.x;
    if ((sp > 0) == (sq > 0)) continue;
    final at = p + (q - p) * (sp / (sp - sq));
    final t = at.dot(along);
    if (t < length / 2) {
      if (t > -before - 1e-6) before = math.max(0, -t);
    } else if (t < length + after + 1e-6) {
      after = math.max(0, t - length);
    }
  }
  return (
    before < reach ? a - along * before : a,
    after < reach ? b + along * after : b,
  );
}

/// The layer of everything to cut, and those of the lines to bend along and
/// of the shapes pressed afterwards.
const lasercutLayer = '0';
const lasercutBendLayer = 'BENDS';
const lasercutFormLayer = 'FORMS';

/// The file for the laser cutter, in millimetres at full size: each of
/// [parts] as often as its quantity, [gap] apart. There are only lines, arcs
/// and circles in it, and no writing, as everything drawn may be cut.
CadDrawing lasercutDrawing(List<LasercutPart> parts, {double gap = 50}) {
  final out = <CadEntity>[];
  final layers = {lasercutLayer};
  var left = 0.0;
  for (final p in parts) {
    if (p.quantity < 1) continue;
    // Copies on top of each other, in more columns when that gets tall.
    final rows = math.max(
      math.min(4, p.quantity),
      math.sqrt(p.quantity * (p.width + gap) / (p.height + gap)).ceil(),
    );
    for (var i = 0; i < p.quantity; i++) {
      final x = left + i ~/ rows * (p.width + gap);
      final y = i % rows * (p.height + gap);
      void add(Loop loop, String layer) {
        layers.add(layer);
        out.addAll(
          loopEntities([
            for (final v in loop)
              CadPolylineVertex(v.x + x, v.y + y, bulge: v.bulge),
          ], CadEntityProps(layer: layer)),
        );
      }

      add(p.outline, lasercutLayer);
      for (final h in p.holes) {
        add(h, lasercutLayer);
      }
      for (final f in p.forms) {
        add(f, lasercutFormLayer);
      }
      for (final (a, b) in p.bends) {
        layers.add(lasercutBendLayer);
        final by = CadVec3(x, y);
        out.add(
          CadLine(
            const CadEntityProps(layer: lasercutBendLayer),
            start: a + by,
            end: b + by,
          ),
        );
      }
    }
    left += ((p.quantity - 1) ~/ rows + 1) * (p.width + gap);
  }
  return CadDrawing(
    units: CadUnits.millimeters,
    layers: {
      for (final l in const [
        CadLayer(lasercutLayer),
        CadLayer(
          lasercutBendLayer,
          color: CadIndexColor(1),
          linetype: 'DASHDOT',
        ),
        CadLayer(
          lasercutFormLayer,
          color: CadIndexColor(5),
          linetype: 'DASHDOT',
        ),
      ])
        if (layers.contains(l.name)) l.name: l,
    },
    linetypes: {
      'Continuous': const CadLinetype('Continuous'),
      'DASHDOT': const CadLinetype(
        'DASHDOT',
        description: '__ . __ . __',
        pattern: [12.7, -6.35, 0, -6.35],
      ),
    },
    modelSpace: out,
  );
}

/// A thickness in millimetres, such as `1.6mm`.
String lasercutThickness(double mm) =>
    '${mm.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '')}mm';

/// What to call the file with the parts of [drawing] that are [thickness]
/// thick, as in `Bracket v2_Lasercut-2mm Stainless Steel.dxf`.
String lasercutFileName(String drawing, double thickness, String material) {
  // Without what a file name can't have.
  final of = material.replaceAll(RegExp(r'[<>/\\":;?*|\x00-\x1f]'), ' ').trim();
  return '${drawing}_Lasercut-${lasercutThickness(thickness)}'
      '${of.isEmpty ? '' : ' $of'}.dxf';
}

/// The blanks of the sheet metal parts among [entities] of [d], and how many
/// solids there are that can't be unfolded.
///
/// Finds parts drawn here and solids of other programs, also within blocks
/// and assemblies. Parts with the same blank are one with their number as
/// its quantity, in the order they come.
({List<LasercutPart> parts, int leftOut}) lasercutParts(
  CadDrawing d,
  Iterable<CadEntity> entities,
) {
  final toMm = 1 / unitsPerMm(d.units);
  final found = <LasercutPart>[];
  var leftOut = 0;
  // Null for a solid that is no sheet metal.
  final known = <CadBlock, (FlatPattern, PartSource?)?>{};
  // By block and size.
  final indexes = <(CadBlock, double), int>{};

  void solid(CadBlock b, double? scale, int times) {
    final flat = known.putIfAbsent(b, () => _flatOf(d, b));
    if (flat == null || scale == null) {
      leftOut += times;
      return;
    }
    final (pattern, source) = flat;
    // Rounded, so that turning a part doesn't make it another.
    final size = double.parse((scale * toMm).toStringAsPrecision(9));
    var i = indexes[(b, size)];
    if (i == null) {
      final part = LasercutPart(
        pattern,
        scale: size,
        name: source?.name ?? '',
        material: source?.material ?? '',
        quantity: 0,
      );
      i = found.indexWhere(
        (o) =>
            o.name == part.name &&
            o.material == part.material &&
            o.sameBlank(part),
      );
      if (i < 0) {
        i = found.length;
        found.add(part);
      }
      indexes[(b, size)] = i;
    }
    found[i] = found[i].copyWith(quantity: found[i].quantity + times);
  }

  void visit(Iterable<CadEntity> list, double? scale, int times, int depth) {
    for (final e in list) {
      if (e is! CadInsert || !e.props.visible) continue;
      if (!(d.layer(e.props.layer)?.visible ?? true)) continue;
      final b = d.block(e.block);
      if (b == null) continue;
      final s = [e.scale.x.abs(), e.scale.y.abs(), e.scale.z.abs()];
      final even = s.every((v) => (v - s[0]).abs() <= 1e-6 * s[0]) && s[0] > 0;
      final here = scale == null || !even ? null : scale * s[0];
      final n = times * math.max<int>(1, e.columns) * math.max<int>(1, e.rows);
      if (_isPart(b)) {
        solid(b, here, n);
        continue;
      }
      // Not into views and other things made from a part.
      final kind = PartSource.decode(b.source)?.kind;
      if ((kind == null || kind == 'assembly') && depth < 20) {
        visit(b.entities, here, n, depth + 1);
      }
    }
  }

  visit(entities, 1, 1, 0);
  return (parts: found, leftOut: leftOut);
}

/// Whether [b] draws one part.
bool _isPart(CadBlock b) => switch (PartSource.decode(b.source)?.kind) {
  PartSource.sheetMetalKind || PartSource.solidsKind => true,
  _ => isForeignSolid(b) && !_isFlat(surfacesOf(b)),
};

/// The flat pattern of the part [b] draws, and its design if it has one.
(FlatPattern, PartSource?)? _flatOf(CadDrawing d, CadBlock b) {
  final source = PartSource.decode(b.source);
  try {
    if (source?.sheetMetal case final part?) {
      return (part.flatPattern(), source);
    }
    final mesh = source?.mesh();
    final units = source?.units ?? d.units;
    final part = recognizeSheetMetal(
      mesh == null ? surfacesOf(b) : _facesOf(mesh),
      tolerance: 0.01 * unitsPerMm(units),
    ).part;
    return part == null ? null : (part.flatPattern(), source);
  } on Exception {
    // A design that can't be built.
    return null;
  }
}

/// Each face of [m] by itself.
List<CadSurface> _facesOf(TriMesh m) {
  final faces = <int, List<List<int>>>{};
  for (var i = 0; i < m.triangles.length; i += 3) {
    (faces[m.faces[i ~/ 3]] ??= []).add(m.triangles.sublist(i, i + 3));
  }
  return [
    for (final f in faces.values)
      CadSurface(const CadEntityProps(), points: m.points, faces: f),
  ];
}

/// Whether [surfaces] all lie in one plane, as the filled arrowheads of
/// other programs' symbols do. They are no solid.
bool _isFlat(List<CadSurface> surfaces) {
  final points = [
    for (final s in surfaces)
      for (final f in s.faces)
        for (final i in f) s.points[i],
  ];
  if (points.length < 4) return true;
  final o = points.first;
  final far = points.reduce((a, b) => (a - o).length > (b - o).length ? a : b);
  final size = (far - o).length;
  if (size == 0) return true;
  var normal = CadVec3.zero;
  for (final p in points) {
    final n = (far - o).cross(p - o);
    if (n.length > normal.length) normal = n;
  }
  if (normal.length < 1e-9 * size * size) return true;
  final up = normal.normalized();
  return points.every((p) => (p - o).dot(up).abs() < 1e-6 * size);
}
