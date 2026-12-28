import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mate.dart';
import 'mate_solver.dart';

/// A part in an assembly: which one, and where.
class AssemblyPart {
  const AssemblyPart({
    required this.id,
    this.source,
    this.block,
    this.name = '',
    this.place = Frame3.world,
    this.held = false,
  });

  /// Within the assembly. Never used again for another part.
  final int id;

  /// Id of the part's design, or null for a part that only has a drawing,
  /// such as one from another program.
  final String? source;

  /// Name of the block that draws it. Looked up only without a [source],
  /// as blocks can be renamed.
  final String? block;

  /// What to call it, when that isn't the name of the design.
  final String name;

  /// Takes the part's own coordinates to the assembly's.
  final Frame3 place;

  /// Whether it stays where it is when mates are solved.
  final bool held;

  /// What every placing of the same part has in common.
  String get design => source ?? 'block:$block';

  AssemblyPart copyWith({String? name, Frame3? place, bool? held}) =>
      AssemblyPart(
        id: id,
        source: source,
        block: block,
        name: name ?? this.name,
        place: place ?? this.place,
        held: held ?? this.held,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'source': ?source,
    'block': ?block,
    if (name.isNotEmpty) 'name': name,
    'place': placeToJson(place),
    if (held) 'held': true,
  };

  factory AssemblyPart.fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    return AssemblyPart(
      id: m['id'] as int,
      source: m['source'] as String?,
      block: m['block'] as String?,
      name: m['name'] as String? ?? '',
      place: placeFromJson(m['place']),
      held: m['held'] == true,
    );
  }
}

/// A place as its origin and its X and Z axes.
Map<String, Object?> placeToJson(Frame3 f) => {
  'origin': vectorToJson(f.origin),
  'x': vectorToJson(f.x),
  'z': vectorToJson(f.z),
};

Frame3 placeFromJson(Object? json) {
  final m = json as Map<String, Object?>;
  final x = vectorFromJson(m['x']), z = vectorFromJson(m['z']);
  if (x.cross(z).length < 1e-6) {
    throw const FormatException('Not a place for a part');
  }
  return frameAt(vectorFromJson(m['origin']), z, x);
}

/// Copies of parts at even steps, in a line, a grid or a circle. They follow
/// the parts they copy.
class AssemblyRepeat {
  /// [count] places [step] apart, including the first, and [rows] of those
  /// [rowStep] apart.
  const AssemblyRepeat.line({
    required this.id,
    required this.parts,
    required this.count,
    required this.step,
    this.rows = 1,
    this.rowStep = CadVec3.zero,
    this.left = const {},
  }) : center = CadVec3.zero,
       angle = 0,
       circular = false;

  /// [count] places, including the first, [angle] radians apart about the
  /// line through [center] along [axis].
  const AssemblyRepeat.circle({
    required this.id,
    required this.parts,
    required this.count,
    required this.center,
    required CadVec3 axis,
    required this.angle,
    this.left = const {},
  }) : step = axis,
       rows = 1,
       rowStep = CadVec3.zero,
       circular = true;

  final int id;

  /// Ids of the parts that are copied.
  final List<int> parts;
  final bool circular;
  final int count, rows;

  /// The step of a line, or the axis of a circle.
  final CadVec3 step;
  final CadVec3 rowStep, center;
  final double angle;

  /// Places left out, by number. 0 is the parts themselves and stays.
  final Set<int> left;

  /// Moves the parts to each other place, by its number.
  Map<int, Frame3> get moves => {
    for (var i = 1; i < count * rows; i++)
      if (!left.contains(i))
        i: circular
            ? turnAbout(center, step, angle * i)
            : Frame3(
                step * (i % count).toDouble() +
                    rowStep * (i ~/ count).toDouble(),
                Frame3.world.x,
                Frame3.world.y,
                Frame3.world.z,
              ),
  };

  AssemblyRepeat _without(int part) => AssemblyRepeat._(
    id,
    [
      for (final p in parts)
        if (p != part) p,
    ],
    circular,
    count,
    rows,
    step,
    rowStep,
    center,
    angle,
    left,
  );

  const AssemblyRepeat._(
    this.id,
    this.parts,
    this.circular,
    this.count,
    this.rows,
    this.step,
    this.rowStep,
    this.center,
    this.angle,
    this.left,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': circular ? 'circle' : 'line',
    'parts': parts,
    'count': count,
    if (circular) ...{
      'center': vectorToJson(center),
      'axis': vectorToJson(step),
      'angle': angle,
    } else ...{
      'step': vectorToJson(step),
      if (rows > 1) ...{'rows': rows, 'rowStep': vectorToJson(rowStep)},
    },
    if (left.isNotEmpty) 'left': [...left],
  };

  factory AssemblyRepeat.fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    final circular = m['kind'] == 'circle';
    if (!circular && m['kind'] != 'line') {
      throw const FormatException('Not a way to repeat parts');
    }
    final count = m['count'] as int, rows = m['rows'] as int? ?? 1;
    if (count < 1 || rows < 1 || count > maxCopies || rows > maxCopies) {
      throw const FormatException('Too many copies of a part');
    }
    return AssemblyRepeat._(
      m['id'] as int,
      [for (final p in m['parts'] as List) p as int],
      circular,
      count,
      rows,
      vectorFromJson(m[circular ? 'axis' : 'step']),
      rows > 1 ? vectorFromJson(m['rowStep']) : CadVec3.zero,
      circular ? vectorFromJson(m['center']) : CadVec3.zero,
      (m['angle'] as num? ?? 0).toDouble(),
      {for (final i in m['left'] as List? ?? const []) i as int},
    );
  }

  /// The most places along one direction of a repeat.
  static const maxCopies = 10000;
}

/// A part somewhere in an assembly: one of its [AssemblyPart]s or a copy of
/// one.
class PlacedPart {
  const PlacedPart(this.part, this.place, {this.repeat, this.copy = 0});

  final AssemblyPart part;
  final Frame3 place;

  /// Id of the repeat that made this copy, and its number there.
  final int? repeat;
  final int copy;
}

/// Parts put together. Immutable; the editing methods return new ones.
///
/// Where the parts are is what [AssemblyPart.place] says. Mates only decide
/// how parts move when [solve] is asked to obey them.
class Assembly {
  const Assembly({
    this.parts = const [],
    this.mates = const [],
    this.repeats = const [],
    this.nextId = 1,
  });

  final List<AssemblyPart> parts;
  final List<Mate> mates;
  final List<AssemblyRepeat> repeats;

  /// The id for the next part, mate or repeat.
  final int nextId;

  AssemblyPart? part(int id) => parts.where((p) => p.id == id).firstOrNull;

  /// Every part and every copy.
  List<PlacedPart> get placed {
    final byId = {for (final p in parts) p.id: p};
    return [
      for (final p in parts) PlacedPart(p, p.place),
      for (final r in repeats)
        for (final MapEntry(key: copy, value: move) in r.moves.entries)
          for (final id in r.parts)
            if (byId[id] case final p?)
              PlacedPart(p, move.moveFrame(p.place), repeat: r.id, copy: copy),
    ];
  }

  Assembly _with({
    List<AssemblyPart>? parts,
    List<Mate>? mates,
    List<AssemblyRepeat>? repeats,
    int? nextId,
  }) => Assembly(
    parts: parts ?? this.parts,
    mates: mates ?? this.mates,
    repeats: repeats ?? this.repeats,
    nextId: nextId ?? this.nextId,
  );

  /// Adds a part, which gets [nextId]. The first one is held in place.
  Assembly add({
    String? source,
    String? block,
    String name = '',
    Frame3 place = Frame3.world,
    bool? held,
  }) => _with(
    parts: [
      ...parts,
      AssemblyPart(
        id: nextId,
        source: source,
        block: block,
        name: name,
        place: place,
        held: held ?? parts.isEmpty,
      ),
    ],
    nextId: nextId + 1,
  );

  Assembly replace(AssemblyPart part) =>
      _with(parts: [for (final p in parts) p.id == part.id ? part : p]);

  /// Takes away a part with its mates and copies.
  Assembly remove(int part) => _with(
    parts: [
      for (final p in parts)
        if (p.id != part) p,
    ],
    mates: [
      for (final m in mates)
        if (m.a.part != part && m.b.part != part) m,
    ],
    repeats: [
      for (final r in repeats)
        if (!r.parts.contains(part))
          r
        else if (r.parts.length > 1)
          r._without(part),
    ],
  );

  /// Moves parts by [motion], in the assembly's coordinates.
  Assembly move(Set<int> ids, Frame3 motion) => _with(
    parts: [
      for (final p in parts)
        ids.contains(p.id) ? p.copyWith(place: motion.moveFrame(p.place)) : p,
    ],
  );

  /// Adds a mate, which gets [nextId]. Without [aligned], faces are set to
  /// face each other, and lines run whichever way they are nearest to now.
  Assembly addMate(
    MateKind kind,
    MateEnd a,
    MateEnd b, {
    double value = 0,
    bool? aligned,
  }) {
    final p = part(a.part), q = part(b.part);
    if (p == null || q == null || p.id == q.id) {
      throw ArgumentError('A mate needs two different parts');
    }
    if (!Mate.fits(kind, a.anchor, b.anchor)) {
      throw ArgumentError('A point has no direction');
    }
    final faces =
        a.anchor.kind == AnchorKind.plane && b.anchor.kind == AnchorKind.plane;
    final same =
        a.anchor
            .moved(p.place)
            .direction
            .dot(b.anchor.moved(q.place).direction) >
        0;
    return _with(
      mates: [
        ...mates,
        Mate(
          id: nextId,
          kind: kind,
          a: a,
          b: b,
          value: value,
          aligned: aligned ?? (faces && kind == MateKind.touch ? false : same),
        ),
      ],
      nextId: nextId + 1,
    );
  }

  Assembly replaceMate(Mate mate) =>
      _with(mates: [for (final m in mates) m.id == mate.id ? mate : m]);

  Assembly removeMate(int id) => _with(
    mates: [
      for (final m in mates)
        if (m.id != id) m,
    ],
  );

  Assembly repeatInLine(
    List<int> parts,
    int count,
    CadVec3 step, {
    int rows = 1,
    CadVec3 rowStep = CadVec3.zero,
  }) => _with(
    repeats: [
      ...repeats,
      AssemblyRepeat.line(
        id: nextId,
        parts: parts,
        count: count,
        step: step,
        rows: rows,
        rowStep: rowStep,
      ),
    ],
    nextId: nextId + 1,
  );

  /// [count] places [angle] apart about an axis; evenly round the whole
  /// circle without one.
  Assembly repeatInCircle(
    List<int> parts,
    int count,
    CadVec3 center,
    CadVec3 axis, {
    double? angle,
  }) => _with(
    repeats: [
      ...repeats,
      AssemblyRepeat.circle(
        id: nextId,
        parts: parts,
        count: count,
        center: center,
        axis: axis,
        angle: angle ?? 2 * math.pi / count,
      ),
    ],
    nextId: nextId + 1,
  );

  Assembly replaceRepeat(AssemblyRepeat repeat) =>
      _with(repeats: [for (final r in repeats) r.id == repeat.id ? repeat : r]);

  Assembly removeRepeat(int id) => _with(
    repeats: [
      for (final r in repeats)
        if (r.id != id) r,
    ],
  );

  /// Moves parts so that they obey the mates, as little as possible.
  /// [moving] says which should give way first, such as a part that was
  /// just added; [steady] which should stay, such as one that was just
  /// dragged into place. With [held], those stay instead of the ones whose
  /// [AssemblyPart.held] says so.
  AssemblySolution solve({
    Set<int>? held,
    Set<int> moving = const {},
    Set<int> steady = const {},
  }) {
    final s = solveMates(
      {for (final p in parts) p.id: p.place},
      mates,
      held:
          held ??
          {
            for (final p in parts)
              if (p.held) p.id,
          },
      moving: moving,
      steady: steady,
    );
    return AssemblySolution(
      s.broken.isEmpty
          ? _with(
              parts: [
                for (final p in parts)
                  identical(s.places[p.id], p.place)
                      ? p
                      : p.copyWith(place: s.places[p.id]),
              ],
            )
          : this,
      s.broken,
    );
  }

  /// Moves what is fitted to [ids] along with them. They only give way
  /// themselves when the mates can't be obeyed otherwise.
  AssemblySolution solveAround(Set<int> ids) {
    final fixed = {
      for (final p in parts)
        if (p.held) p.id,
    };
    final s = solve(held: {...fixed, ...ids});
    return s.solved || fixed.containsAll(ids)
        ? s
        : solve(held: fixed, steady: ids);
  }

  /// Moves [ids] by [motion], in the assembly's coordinates. What is fitted
  /// to them stays if it can, and otherwise goes along just as they do; only
  /// where something fixed is in the way does it find its own.
  AssemblySolution carry(Set<int> ids, Frame3 motion) {
    final moved = move(ids, motion);
    if (moved.solve(held: {for (final p in parts) p.id}).solved) {
      return AssemblySolution(moved, const {});
    }
    final fixed = {
      for (final p in parts)
        if (p.held && !ids.contains(p.id)) p.id,
    };
    final along = {...ids};
    for (var more = true; more;) {
      more = false;
      for (final m in mates) {
        for (final (a, b) in [(m.a.part, m.b.part), (m.b.part, m.a.part)]) {
          if (along.contains(a) && !fixed.contains(b)) {
            more = along.add(b) || more;
          }
        }
      }
    }
    final all = move(along, motion);
    if (all.solve(held: {for (final p in parts) p.id}).solved) {
      return AssemblySolution(all, const {});
    }
    return moved.solveAround(ids);
  }

  /// Moves only [ids] so that they obey the mates, or the rest too when
  /// that can't be otherwise.
  AssemblySolution solveMoving(Set<int> ids) {
    final fixed = {
      for (final p in parts)
        if (p.held) p.id,
    };
    final s = solve(
      held: {
        for (final p in parts)
          if (p.held || !ids.contains(p.id)) p.id,
      },
      moving: ids,
    );
    return s.solved ? s : solve(held: fixed, moving: ids);
  }

  /// How many ways each part can still move, 0 to 6, with the others giving
  /// way where they can. Spinning on the spot counts as one.
  Map<int, int> get freedom => mateFreedom(
    {for (final p in parts) p.id: p.place},
    mates,
    held: {
      for (final p in parts)
        if (p.held) p.id,
    },
  );

  Map<String, Object?> toJson() => {
    'parts': [for (final p in parts) p.toJson()],
    if (mates.isNotEmpty) 'mates': [for (final m in mates) m.toJson()],
    if (repeats.isNotEmpty) 'repeats': [for (final r in repeats) r.toJson()],
    'nextId': nextId,
  };

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything
  /// else.
  factory Assembly.fromJson(Object? json) {
    try {
      final m = json as Map<String, Object?>;
      List<Object?> list(String key) => m[key] as List? ?? const [];
      final parts = [for (final p in list('parts')) AssemblyPart.fromJson(p)];
      final ids = {for (final p in parts) p.id};
      final mates = [for (final v in list('mates')) Mate.fromJson(v)];
      final repeats = [
        for (final r in list('repeats')) AssemblyRepeat.fromJson(r),
      ];
      if (ids.length != parts.length ||
          mates.any(
            (v) =>
                v.a.part == v.b.part ||
                !ids.contains(v.a.part) ||
                !ids.contains(v.b.part),
          )) {
        throw const FormatException('An assembly whose parts don\'t add up');
      }
      var next = m['nextId'] as int? ?? 1;
      for (final id in [
        ...ids,
        for (final v in mates) v.id,
        for (final r in repeats) r.id,
      ]) {
        next = math.max(next, id + 1);
      }
      return Assembly(
        parts: parts,
        mates: mates,
        repeats: repeats,
        nextId: next,
      );
    } on TypeError {
      throw const FormatException('Not an assembly');
    } on ArgumentError {
      throw const FormatException('Not an assembly');
    }
  }
}

class AssemblySolution {
  const AssemblySolution(this.assembly, this.broken);

  /// With the parts moved, or as it was if [broken] isn't empty.
  final Assembly assembly;

  /// Ids of mates that can't be obeyed together with the others.
  final Set<int> broken;

  bool get solved => broken.isEmpty;
}

/// Where [insert] puts what is at [CadBlock.basePoint] of its block and
/// around it, or null when it stretches or mirrors the block.
Frame3? placeOfInsert(CadInsert insert, CadVec3 basePoint) {
  final s = insert.scale;
  if ((s.x - 1).abs() > 1e-9 ||
      (s.y - 1).abs() > 1e-9 ||
      (s.z - 1).abs() > 1e-9) {
    return null;
  }
  final (ax, ay, n) = ocsAxes(insert.normal);
  final c = math.cos(insert.rotation), k = math.sin(insert.rotation);
  final turn = Frame3(CadVec3.zero, ax * c + ay * k, ay * c - ax * k, n);
  final p = insert.position;
  final at = ax * p.x + ay * p.y + n * p.z;
  return Frame3(at - turn.moveVector(basePoint), turn.x, turn.y, turn.z);
}

/// The opposite: an insert of [block] at [place].
CadInsert insertAt(
  CadEntityProps props,
  String block,
  Frame3 place, [
  CadVec3 basePoint = CadVec3.zero,
]) {
  final z = place.z.normalized();
  final (ax, ay, n) = ocsAxes(z);
  final at = place.movePoint(basePoint);
  final turn = math.atan2(place.x.dot(ay), place.x.dot(ax));
  return CadInsert(
    props,
    block: block,
    position: CadVec3(at.dot(ax), at.dot(ay), at.dot(n)),
    // A hair below nothing would be shown as 360 degrees.
    rotation: turn.abs() < 1e-12 ? 0 : turn,
    normal: z,
  );
}
