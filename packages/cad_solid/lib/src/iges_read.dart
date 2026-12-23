import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'assembly.dart';
import 'brep_mesh.dart';
import 'curve.dart';
import 'frame.dart';
import 'iges_file.dart';
import 'iges_geometry.dart';
import 'imported_parts.dart';
import 'part_source.dart';
import 'solid.dart';
import 'step_surface.dart';

/// Whether [bytes] are an IGES file.
bool isIges(Uint8List bytes) => IgesFile.matches(bytes);

/// What is in an IGES file, as a drawing in [units].
///
/// Each solid is a block of faces, and so is each group that the file uses as
/// one. Most programs write only surfaces: where these meet they are joined,
/// and those that then close become solids. Lines and curves that are there
/// for themselves become lines and curves. [name] is for a part without one.
///
/// What can't be read is left out, with a diagnostic. Throws a
/// [FormatException] when [bytes] are no IGES file.
CadDrawing readIges(
  Uint8List bytes, {
  String name = 'Part',
  CadUnits units = CadUnits.millimeters,
}) {
  if (!isIges(bytes)) throw const FormatException('Not an IGES file.');
  return _IgesReader(IgesFile(bytes), name, units).read();
}

/// A face before it becomes triangles. The [loops] are on its left seen
/// against the normal of [surface], and [out] is whether that points out.
typedef _Face = ({
  StepSurface surface,
  List<List<IgesPiece>> loops,
  bool out,
  CadColor color,
});

class _IgesReader {
  _IgesReader(this.file, this.fallback, CadUnits units)
    : _parts = ImportedParts('iges', units),
      _scale = unitsPerMm(units);

  final IgesFile file;
  final String fallback;
  final ImportedParts _parts;
  final double _scale;

  late final _geometry = IgesGeometry(file, _miss);
  late final _own = IgesPlace.scaled(file.unit);

  static const _names = {
    104: 'conic',
    106: 'copious data',
    118: 'ruled surface',
    130: 'offset curve',
    142: 'curve on a surface',
    150: 'block',
    152: 'wedge',
    154: 'cylinder',
    156: 'cone',
    158: 'sphere',
    160: 'torus',
    162: 'solid of revolution',
    164: 'solid of linear extrusion',
    168: 'ellipsoid',
    180: 'boolean tree',
  };

  void _miss(IgesEntity e) => _parts.miss(switch (_names[e.type]) {
    _ when e.type == 0 => 'IGES entity that is not in the file',
    final n? => 'IGES entity ${e.type} ($n)',
    _ => 'IGES entity ${e.type}',
  });

  CadDrawing read() {
    final inside = <int>{};
    void use(Object? v) {
      final e = file.one(v);
      if (e.id != 0) inside.add(e.id);
    }

    for (final e in file.entities.values) {
      _partsOf(e).forEach(use);
    }
    final all = [
      for (final e in file.entities.values)
        if (!inside.contains(e.id) && !e.isHidden && e.isGeometry) e,
    ];
    _parts.drawing.modelSpace.addAll(_contents(all, const {}));
    return _parts.finish();
  }

  /// What [e] is made of, which isn't there for itself. A group (402) isn't
  /// here, as its members are.
  static Iterable<Object?> _partsOf(IgesEntity e) {
    Iterable<Object?> list(int count, int from, [int each = 1]) => [
      for (var i = 0; i < e.count(count, from, each); i++) e[from + i * each],
    ];
    return switch (e.type) {
      102 => list(0, 1),
      108 => [e[4]],
      118 || 120 => [e[0], e[1]],
      122 || 130 || 408 || 430 => [e[0]],
      140 => [e[4]],
      141 => [e[2], ...list(3, 4, 3)],
      142 => [e[1], e[2], e[3]],
      143 => [e[1], ...list(2, 3)],
      144 => [e[0], e[3], ...list(2, 4)],
      184 => list(0, 1),
      186 => [e[0], ...list(2, 3, 2)],
      190 || 192 || 194 || 196 || 198 => e.values,
      308 => list(2, 3),
      504 => list(0, 1, 5),
      508 => _edgesOf(e).map((u) => u.edges),
      510 => [e[0], ...list(1, 3)],
      514 => list(0, 1, 2),
      _ => const [],
    };
  }

  static const _solids = {186, 514};
  static const _surfaces = {
    ...{108, 114, 118, 120, 122, 128, 140, 143, 144},
    ...{190, 192, 194, 196, 198},
  };
  static const _curves = {100, 102, 104, 106, 110, 112, 126, 130};

  /// Whether [e] is a shape. Points, directions and what a calculation needs
  /// aren't missed, nor are notes and settings.
  static bool _isShape(IgesEntity e) =>
      e.type >= 100 &&
      e.type < 200 &&
      !const {116, 123, 124, 125, 132, 134, 136}.contains(e.type);

  /// The entities that [all] become, inside the definitions [around].
  List<CadEntity> _contents(List<IgesEntity> all, Set<int> around) {
    final out = <CadEntity>[];
    final loose = <_Face>[];
    void place(String? block, IgesPlace p, CadColor color, [double k = 1]) {
      if (block == null) return;
      final f = p.frame;
      final insert = insertAt(
        CadEntityProps(color: color),
        block,
        // Blocks have the units of the drawing already.
        Frame3(f.origin * _scale, f.x, f.y, f.z),
      );
      out.add(
        CadInsert(
          insert.props,
          block: insert.block,
          position: insert.position,
          rotation: insert.rotation,
          normal: insert.normal,
          scale: CadVec3(k, k, k),
        ),
      );
    }

    for (final e in all) {
      switch (e.type) {
        case final t when _solids.contains(t):
          final block = _solid(e);
          if (block != null) {
            out.add(insertAt(const CadEntityProps(), block, Frame3.world));
          }
        case 184 || 408 || 430:
          final of = e.type == 184 ? e : file.one(e[0]);
          final p = _geometry.placeOf(e, _own);
          if (p.isMirrored) {
            _miss(e);
            continue;
          }
          final block = e.type == 430 && _solids.contains(of.type)
              ? _solid(of)
              : _group(of, around);
          if (e.type != 408) {
            place(block, p, _colorOf(e));
            continue;
          }
          final at = p.point(CadVec3(e.number(1), e.number(2), e.number(3)));
          place(
            block,
            IgesPlace(p.x, p.y, p.z, at),
            _colorOf(e),
            e.number(4, 1),
          );
        case final t when _surfaces.contains(t):
          final f = _loose(e);
          if (f != null) loose.add(f);
        case final t when _curves.contains(t):
          final props = CadEntityProps(color: _colorOf(e));
          for (final p in _geometry.curve(e, _own)) {
            if (_entity(p, props) case final c?) out.add(c);
          }
        default:
          if (_isShape(e)) _miss(e);
      }
    }
    if (loose.isNotEmpty) {
      final named = all.where((e) => _surfaces.contains(e.type)).toList();
      final name = named.length == 1 ? _nameOf(named.single) : '';
      for (final m in _sewn(loose)) {
        if (m.faces.isEmpty) continue;
        final block = _parts.block(
          name.isEmpty ? fallback : name,
          m.faces,
          sizes: m.sizes,
        );
        out.add(insertAt(const CadEntityProps(), block, Frame3.world));
      }
    }
    return out;
  }

  final _groups = <int, String?>{};

  /// The block for a definition (308) or an assembly of solids (184).
  String? _group(IgesEntity e, Set<int> around) {
    if (e.type != 308 && e.type != 184) return null;
    // One inside itself would never end.
    if (around.contains(e.id)) return null;
    if (_groups.containsKey(e.id)) return _groups[e.id];
    final from = e.type == 308 ? 3 : 1;
    final n = e.count(from - 1, from);
    final within = {...around, e.id};
    final entities = <CadEntity>[];
    if (e.type == 308) {
      entities.addAll(
        _contents([for (var i = 0; i < n; i++) file.one(e[from + i])], within),
      );
    } else {
      for (var i = 0; i < n; i++) {
        // Each is moved by a matrix of its own.
        final p = _geometry.placeBy(file.one(e[1 + n + i]), _own);
        if (p.isMirrored) {
          _miss(e);
          continue;
        }
        final f = p.frame;
        for (final c in _contents([file.one(e[1 + i])], within)) {
          final own = c is CadInsert ? placeOfInsert(c, CadVec3.zero) : null;
          if (c is! CadInsert || own == null) continue;
          entities.add(
            insertAt(
              c.props,
              c.block,
              Frame3(f.origin * _scale, f.x, f.y, f.z).moveFrame(own),
            ),
          );
        }
      }
    }
    if (entities.isEmpty) return _groups[e.id] = null;
    final own = e.type == 308 && e[1] is String ? '${e[1]}'.trim() : _nameOf(e);
    return _groups[e.id] = _parts.block(own.isEmpty ? fallback : own, entities);
  }

  /// The name that a property gives [e], or else its label.
  String _nameOf(IgesEntity e) {
    // After its own values are how many notes it has and which, then the same
    // for its properties.
    final own = switch (e.type) {
      143 => 3 + e.count(2, 3),
      144 => 4 + e.count(2, 4),
      184 => 1 + 2 * e.count(0, 1, 2),
      186 => 3 + 2 * e.count(2, 3, 2),
      514 => 1 + 2 * e.count(0, 1, 2),
      _ => e.values.length,
    };
    final from = own + 1 + e.count(own, own + 1);
    for (var i = 0; i < e.count(from, from + 1); i++) {
      final p = file.one(e[from + 1 + i]);
      if (p.type == 406 && p.form == 15) {
        if (p[1] case final String s when s.trim().isNotEmpty) return s.trim();
      }
    }
    return e.label;
  }

  static const _palette = {
    2: 0xff0000,
    3: 0x00ff00,
    4: 0x0000ff,
    5: 0xffff00,
    6: 0xff00ff,
    7: 0x00ffff,
    8: 0xffffff,
  };

  CadColor? _ownColor(IgesEntity e) {
    if (e.color >= 0) {
      // Black is what is drawn on paper without a colour.
      final rgb = _palette[e.color];
      return rgb == null ? null : CadTrueColor(rgb);
    }
    final c = file.one(e.color);
    if (c.type != 314) return null;
    int part(int i) => (c.number(i) * 255 / 100).round().clamp(0, 255);
    return CadTrueColor(part(0) << 16 | part(1) << 8 | part(2));
  }

  CadColor _colorOf(IgesEntity e, [CadColor? or]) =>
      _ownColor(e) ?? or ?? CadColor.byLayer;

  // Solids that say what they are made of.

  final _solidBlocks = <int, String?>{};

  String? _solid(IgesEntity e) {
    if (_solidBlocks.containsKey(e.id)) return _solidBlocks[e.id];
    final m = _brep(e);
    if (m == null || m.faces.isEmpty) return _solidBlocks[e.id] = null;
    final name = _nameOf(e);
    return _solidBlocks[e.id] = _parts.block(
      name.isEmpty ? fallback : name,
      m.faces,
      sizes: m.sizes,
    );
  }

  /// How the edges are used that a loop (508) lists: which list they are in,
  /// their number there, and the way round.
  static List<({Object? edges, int at, bool forward, bool isVertex})> _edgesOf(
    IgesEntity e,
  ) {
    final out = <({Object? edges, int at, bool forward, bool isVertex})>[];
    var i = 1;
    for (var n = 0; n < e.whole(0) && i < e.values.length; n++) {
      out.add((
        edges: e[i + 1],
        at: e.whole(i + 2),
        forward: e.whole(i + 3, 1) != 0,
        isVertex: e.whole(i) == 1,
      ));
      // What follows are curves on the surface.
      i += 5 + 2 * math.max(0, e.whole(i + 4));
    }
    return out;
  }

  MeshedFaces? _brep(IgesEntity solid) {
    final place = _geometry.placeOf(solid, _own);
    final shells = <(IgesEntity, bool)>[];
    if (solid.type == 514) {
      shells.add((solid, true));
    } else {
      shells.add((file.one(solid[0]), solid.whole(1, 1) != 0));
      for (var i = 0; i < solid.count(2, 3, 2); i++) {
        shells.add((
          file.one(solid[3 + 2 * i]),
          solid.whole(4 + 2 * i, 1) != 0,
        ));
      }
    }
    final edges =
        <(int, int), ({(int, int) a, (int, int) b, List<IgesPiece> c})>{};
    CadVec3 corner((int, int) v) {
      final list = file.one(v.$1), at = 3 * v.$2 - 2;
      return place.point(
        CadVec3(list.number(at), list.number(at + 1), list.number(at + 2)),
      );
    }

    final faces = <(_Face, List<List<((int, int), bool)>>)>[];
    final box = Box3();
    for (final (shell, out) in shells) {
      for (var i = 0; i < shell.count(0, 1, 2); i++) {
        final f = file.one(shell[1 + 2 * i]);
        if (f.type != 510) continue;
        final s = _geometry.surface(file.one(f[0]), place);
        if (s == null) {
          _miss(file.one(f[0]));
          continue;
        }
        final loops = <List<((int, int), bool)>>[];
        for (var k = 0; k < f.count(1, 3); k++) {
          final loop = <((int, int), bool)>[];
          for (final u in _edgesOf(file.one(f[3 + k]))) {
            final list = file.one(u.edges);
            if (u.isVertex || list.type != 504) continue;
            final id = (list.id, u.at), at = 5 * u.at - 4;
            if (at < 1 || at + 4 >= list.values.length) continue;
            final e = edges[id] ??= (
              a: (file.one(list[at + 1]).id, list.whole(at + 2)),
              b: (file.one(list[at + 3]).id, list.whole(at + 4)),
              c: _geometry.curve(file.one(list[at]), place),
            );
            box
              ..add(corner(e.a))
              ..add(corner(e.b));
            e.c.forEach(_into(box));
            loop.add((id, u.forward));
          }
          loops.add(loop);
        }
        _around(box, s.surface);
        faces.add((
          (
            surface: s.surface,
            loops: const [],
            out: ((shell.whole(2 + 2 * i, 1) != 0) == out) != s.flipped,
            color: _colorOf(f, _colorOf(file.one(f[0]), _ownColor(solid))),
          ),
          s.flipped ? [for (final l in loops) _turned(l)] : loops,
        ));
      }
    }
    if (faces.isEmpty) return null;
    final mesher = BrepMesher(box.diagonal);
    List<int> along((int, int) id) => mesher.line(id, () {
      final e = edges[id]!;
      final a = mesher.corner(e.a, () => corner(e.a));
      final b = mesher.corner(e.b, () => corner(e.b));
      return (a, _through(mesher, e.c), b);
    });
    for (final (f, loops) in faces) {
      final made = mesher.face(
        f.surface,
        [
          for (final l in loops)
            [
              for (final (id, forward) in l)
                ...switch (forward ? along(id) : along(id).reversed.toList()) {
                  final p => p.take(p.length - 1),
                },
            ],
        ],
        same: true,
        out: f.out,
        color: f.color,
      );
      if (!made) _parts.miss('face');
    }
    return mesher.finish(scale: _scale);
  }

  static List<(T, bool)> _turned<T>(List<(T, bool)> loop) => [
    for (final (id, forward) in loop.reversed) (id, !forward),
  ];

  /// The points along [chain] between its ends.
  static List<CadVec3> _through(BrepMesher mesher, List<IgesPiece> chain) => [
    for (final (i, p) in chain.indexed) ...[
      if (i > 0) p.start,
      ...switch (mesher.between(p.curve, p.from, p.to)) {
        final m => p.backwards ? m.reversed : m,
      },
    ],
  ];

  static void Function(IgesPiece) _into(Box3 box) => (p) {
    for (var i = 0; i <= 4; i++) {
      box.add(p.curve.at(p.from + (p.to - p.from) * i / 4));
    }
  };

  static void _around(Box3 box, StepSurface s) {
    switch (s) {
      case StepSphere(:final frame, :final radius):
        box.add(frame.origin, radius);
      case StepTorus(:final frame, :final radius, :final tube):
        box.add(frame.origin, radius + tube);
      default:
    }
  }

  // Surfaces by themselves.

  _Face? _loose(IgesEntity e) {
    final trimmed = e.type == 144 || e.type == 143;
    final place = trimmed ? _geometry.placeOf(e, _own) : _own;
    final base = trimmed ? file.one(e[e.type == 144 ? 0 : 1]) : e;
    final s = _geometry.surface(base, place);
    if (s == null) {
      _miss(base);
      return null;
    }
    final loops = <List<IgesPiece>>[];
    // As the file has them, seen against its own normal.
    void loop(List<IgesPiece> l) => loops.add(s.flipped ? oppositeOf(l) : l);
    switch (e.type) {
      case 143:
        for (var i = 0; i < e.count(2, 3); i++) {
          loop(_boundary(file.one(e[3 + i]), s, place));
        }
      case 144:
        // Zero for the outline that the surface has by itself.
        if (e.whole(1) == 1) {
          loop(_trim(file.one(e[3]), s, place));
        } else if (s.edge case final own?) {
          loops.add(own);
        }
        for (var i = 0; i < e.count(2, 4); i++) {
          loop(_trim(file.one(e[4 + i]), s, place));
        }
      default:
        // A plane without an outline goes on forever.
        if (s.edge == null &&
            s.surface is! StepSphere &&
            s.surface is! StepTorus) {
          return null;
        }
        if (s.edge case final own?) loops.add(own);
    }
    loops.removeWhere((l) => l.isEmpty);
    return (
      surface: s.surface,
      loops: loops,
      out: !s.flipped,
      color: _colorOf(e, _ownColor(base)),
    );
  }

  /// The curve on a surface [e] (142): in space, or else by the surface's
  /// parameters.
  List<IgesPiece> _trim(IgesEntity e, IgesSurface s, IgesPlace place) {
    if (e.type != 142) {
      // Some name the curve itself.
      return _geometry.curve(e, place);
    }
    final own = _geometry.placeOf(e, place);
    final space = file.one(e[3]);
    if (space.id != 0) {
      final c = _geometry.curve(space, own);
      if (c.isNotEmpty) return c;
    }
    final flat = file.one(e[2]);
    final c = flat.id == 0
        ? const <IgesPiece>[]
        : _geometry.onto(s, _geometry.curve(flat, IgesPlace.scaled(1)));
    if (c.isEmpty) _miss(e);
    return c;
  }

  /// The outline [e] (141) of a bounded surface.
  List<IgesPiece> _boundary(IgesEntity e, IgesSurface s, IgesPlace place) {
    final own = _geometry.placeOf(e, place);
    final out = <IgesPiece>[];
    var i = 4;
    for (var n = 0; n < e.whole(3) && i < e.values.length; n++) {
      final c = _geometry.curve(file.one(e[i]), own);
      out.addAll(e.whole(i + 1, 1) == 2 ? oppositeOf(c) : c);
      i += 3 + math.max(0, e.whole(i + 2));
    }
    return out;
  }

  /// Faces that don't know of each other, joined where they meet.
  List<MeshedFaces> _sewn(List<_Face> faces) {
    final box = Box3();
    for (final f in faces) {
      f.loops.expand((l) => l).forEach(_into(box));
      if (f.loops.isEmpty) _around(box, f.surface);
    }
    final size = box.diagonal;
    final mesher = BrepMesher(size)
      ..gap = math.max(
        1e-9 + 1e-5 * size,
        math.min(file.resolution, 1e-4 * size),
      );
    for (final f in faces) {
      final loops = <List<int>>[];
      for (final l in f.loops) {
        final loop = <int>[];
        for (final p in l) {
          final m = mesher.between(p.curve, p.from, p.to);
          final edge = mesher.sewn([
            p.start,
            ...p.backwards ? m.reversed : m,
            p.end,
          ]);
          loop.addAll(edge.take(edge.length - 1));
        }
        loops.add(loop);
      }
      final made = mesher.face(
        f.surface,
        loops,
        same: true,
        out: f.out,
        color: f.color,
      );
      if (!made) _parts.miss('face');
    }
    return mesher.finishLoose(scale: _scale);
  }

  // Curves by themselves.

  CadEntity? _entity(IgesPiece p, CadEntityProps props) {
    switch (p.curve) {
      case LineCurve():
        return CadLine(props, start: p.start * _scale, end: p.end * _scale);
      case EllipseCurve(:final center, :final x, :final y, :final a, :final b):
        final normal = x.cross(y);
        final whole = p.to - p.from >= 2 * math.pi - 1e-9;
        if (a == b) {
          final (ax, ay, n) = ocsAxes(normal);
          final c = center * _scale;
          final o = CadVec3(c.dot(ax), c.dot(ay), c.dot(n));
          if (whole) {
            return CadCircle(props, center: o, radius: a * _scale, normal: n);
          }
          final turn = math.atan2(x.dot(ay), x.dot(ax));
          return CadArc(
            props,
            center: o,
            radius: a * _scale,
            startAngle: turn + p.from,
            endAngle: turn + p.to,
            normal: n,
          );
        }
        // Its longer half axis is the one that counts.
        final wide = a >= b;
        final off = wide ? 0.0 : -math.pi / 2;
        return CadEllipse(
          props,
          center: center * _scale,
          majorAxis: (wide ? x * a : y * b) * _scale,
          ratio: wide ? b / a : a / b,
          startParam: whole ? 0 : p.from + off,
          endParam: whole ? 2 * math.pi : p.to + off,
          normal: normal,
        );
      case SplineCurve(:final spline):
        final s = spline.part(p.from, p.to);
        return CadSpline(
          props,
          degree: s.degree,
          knots: s.knots,
          controlPoints: [for (final q in s.poles) q * _scale],
          weights: s.weights ?? const [],
        );
      case CrossingCurve():
        return null;
    }
  }
}
