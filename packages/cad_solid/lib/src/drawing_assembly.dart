import 'package:cad_model/cad_model.dart';

import 'assembly.dart';
import 'block_mesh.dart';
import 'frame.dart';
import 'mate.dart';
import 'part_features.dart';
import 'part_source.dart';

/// Puts an insert, which is at [from], at [to].
typedef InsertMover = CadInsert Function(
  CadInsert insert,
  Frame3 from,
  Frame3 to,
);

/// The parts in a drawing's model space that are fitted together or fixed in
/// place, with their mates.
///
/// Inserts have no name that lasts, so the drawing keeps this as an
/// [Assembly] in the source of a block nothing refers to, and its parts are
/// matched with the inserts by what they show and where.
class DrawingAssembly {
  const DrawingAssembly(this.assembly, this.inserts, [this._block]);

  static const kind = 'assembly';

  /// Of the block, when it is made.
  static const blockName = 'DARTCAD_ASSEMBLY';

  final Assembly assembly;

  /// The insert of each part of [assembly], by its id.
  final Map<int, CadInsert> inserts;

  /// What the drawing keeps it in now, if it does.
  final (CadBlock, PartSource)? _block;

  /// Reads that of [d]; empty when it has none. A part that something else
  /// moved is where its insert is now, whatever its mates say, and one whose
  /// insert is gone has gone with its mates.
  factory DrawingAssembly.of(CadDrawing d) {
    final kept = partsOf(d)
        .where((p) => p.$2.kind == kind && p.$1.entities.isEmpty)
        .firstOrNull;
    if (kept == null) return const DrawingAssembly(Assembly(), {});
    var a = const Assembly();
    try {
      a = Assembly.fromJson(kept.$2.data);
    } on FormatException {
      return DrawingAssembly(a, const {}, kept);
    }
    final ids = <String, String?>{};
    final free = <(CadInsert, Frame3)>[];
    for (final e in d.modelSpace) {
      if (e is! CadInsert || e.rows > 1 || e.columns > 1) continue;
      final block = d.block(e.block);
      if (block == null) continue;
      ids[e.block.toUpperCase()] ??= PartSource.decode(block.source)?.id;
      final place = placeOfInsert(e, block.basePoint);
      if (place != null) free.add((e, place));
    }
    // Known by its block too: a solid of another program becomes a part with
    // a source when it is first changed.
    bool shows(CadInsert e, AssemblyPart p) {
      final name = e.block.toUpperCase();
      return p.source != null && ids[name] == p.source ||
          p.block?.toUpperCase() == name;
    }

    final inserts = <int, CadInsert>{};
    final lost = <AssemblyPart>[];
    for (final p in a.parts) {
      final i = free.indexWhere((f) => _same(f.$2, p.place) && shows(f.$1, p));
      if (i < 0) {
        lost.add(p);
      } else {
        inserts[p.id] = free.removeAt(i).$1;
      }
    }
    // Moved, or gone. With fewer inserts than parts there is no telling
    // which ones are left, and mates on the wrong copy are worse than none.
    while (lost.isNotEmpty) {
      final some = [
        for (final p in lost)
          if (p.design == lost.first.design) p,
      ];
      lost.removeWhere(some.contains);
      final left = [
        for (final f in free)
          if (shows(f.$1, some.first)) f,
      ];
      if (left.length < some.length) {
        for (final p in some) {
          a = a.remove(p.id);
        }
        continue;
      }
      for (final p in some) {
        double far((CadInsert, Frame3) f) =>
            (f.$2.origin - p.place.origin).length;
        final near = left.reduce((x, y) => far(y) < far(x) ? y : x);
        left.remove(near);
        free.remove(near);
        inserts[p.id] = near.$1;
        a = a.replace(p.copyWith(place: near.$2));
      }
    }
    return DrawingAssembly(a, inserts, kept);
  }

  static bool _same(Frame3 a, Frame3 b) =>
      (a.origin - b.origin).length <= 1e-6 * (1 + a.origin.length) &&
      (a.x - b.x).length < 1e-6 &&
      (a.z - b.z).length < 1e-6;

  /// The part [insert] shows, or null when it isn't part of this.
  int? idOf(CadInsert insert) {
    for (final MapEntry(:key, :value) in inserts.entries) {
      if (identical(value, insert)) return key;
    }
    return null;
  }

  /// This with [insert] of [d] as a part, and that part's id.
  (DrawingAssembly, int) having(CadDrawing d, CadInsert insert) {
    if (idOf(insert) case final id?) return (this, id);
    final block = d.block(insert.block);
    final place = placeOfInsert(insert, block?.basePoint ?? CadVec3.zero);
    if (place == null) throw ArgumentError('Not a part');
    final id = assembly.nextId;
    return (
      DrawingAssembly(
        assembly.add(
          source: PartSource.decode(block?.source)?.id,
          block: insert.block,
          place: place,
          held: false,
        ),
        {...inserts, id: insert},
        _block,
      ),
      id,
    );
  }

  DrawingAssembly withAssembly(Assembly a) =>
      DrawingAssembly(a, inserts, _block);

  /// This after [swap] put other inserts in place of some.
  DrawingAssembly withInserts(Map<CadEntity, CadEntity> swap) =>
      DrawingAssembly(assembly, {
        for (final MapEntry(:key, :value) in inserts.entries)
          key: swap[value] as CadInsert? ?? value,
      }, _block);

  /// This after parts got another shape: [changed] gives the new block of
  /// those that did. Finds the mates on them again and moves what is fitted
  /// to them along. A mate on something a part no longer has is dropped.
  /// Null when none of these parts changed.
  PartRebuild? follow(
    CadDrawing d,
    CadBlock? Function(AssemblyPart part) changed,
    InsertMover move,
  ) {
    var a = assembly;
    final features = <int, PartFeatures>{};
    for (final p in assembly.parts) {
      final now = changed(p);
      if (now == null) continue;
      features[p.id] = PartFeatures.of(meshOfBlock(now, d.block));
      a = a.replace(
        AssemblyPart(
          id: p.id,
          source: PartSource.decode(now.source)?.id ?? p.source,
          block: now.name,
          name: p.name,
          place: p.place,
          held: p.held,
        ),
      );
    }
    if (features.isEmpty) return null;
    for (final m in assembly.mates) {
      MateEnd? again(MateEnd end) {
        final f = features[end.part];
        if (f == null) return end;
        final found = f.find(end.anchor);
        return found == null ? null : MateEnd(end.part, found);
      }

      final p = again(m.a), q = again(m.b);
      a = p == null || q == null
          ? a.removeMate(m.id)
          : a.replaceMate(m.copyWith(a: p, b: q));
    }
    a = a.solveAround(features.keys.toSet()).assembly;
    final swap = Map<CadEntity, CadEntity>.identity();
    for (final p in assembly.parts) {
      final to = a.part(p.id)!.place, insert = inserts[p.id]!;
      if (!identical(to, p.place)) swap[insert] = move(insert, p.place, to);
    }
    final block = withAssembly(a).withInserts(swap).block(d);
    return block == null
        ? null
        : PartRebuild(block, replace: Map.identity()..[d.modelSpace] = swap);
  }

  /// What happens when [to] says where inserts go: what is fitted to them
  /// stays if it can and otherwise goes along, as in [Assembly.carry]. Those
  /// that [to] has null for are no longer the parts they were, and lose their
  /// fits. Null when none of them is a part of this.
  FittedMove? moving(Map<CadInsert, Frame3?> to) {
    final ids = <int, Frame3>{};
    final gone = <int>{};
    var a = assembly;
    for (final MapEntry(key: insert, value: place) in to.entries) {
      final id = idOf(insert);
      if (id == null) continue;
      if (place != null) {
        ids[id] = place;
        continue;
      }
      if (a.mates.any((m) => m.a.part == id || m.b.part == id)) gone.add(id);
      a = a.remove(id);
    }
    if (ids.isEmpty && a.parts.length == assembly.parts.length) return null;
    var s = AssemblySolution(a, const {});
    if (ids.isNotEmpty) {
      Frame3 motion(int id) => ids[id]!.moveFrame(a.part(id)!.place.inverse);
      final first = motion(ids.keys.first);
      s = ids.keys.every((id) => _near(motion(id), first))
          ? a.carry(ids.keys.toSet(), first)
          : [
              for (final MapEntry(:key, :value) in ids.entries)
                a.part(key)!.copyWith(place: value),
            ].fold(a, (a, p) => a.replace(p)).solveAround(ids.keys.toSet());
    }
    final along = <CadInsert, Frame3>{};
    var short = false;
    if (s.solved) {
      for (final p in s.assembly.parts) {
        final asked = ids[p.id];
        if (_near(p.place, asked ?? a.part(p.id)!.place)) continue;
        along[inserts[p.id]!] = p.place;
        short = short || asked != null;
      }
    }
    return FittedMove._(
      withAssembly(s.assembly),
      along,
      solved: s.solved,
      short: short,
      lost: gone.length,
    );
  }

  /// Whether two places are the same but for rounding.
  static bool _near(Frame3 a, Frame3 b) =>
      (a.origin - b.origin).length <=
          1e-7 * (1 + a.origin.length + b.origin.length) &&
      (a.x - b.x).length < 1e-9 &&
      (a.z - b.z).length < 1e-9;

  /// The block that keeps this once the block [from] is called [to]. Null
  /// when it has nothing to do with that one.
  CadBlock? renaming(String from, String to) {
    final kept = _block;
    final old = [
      for (final p in assembly.parts)
        if (p.block?.toUpperCase() == from.toUpperCase()) p,
    ];
    if (kept == null || old.isEmpty) return null;
    final now = old.fold(
      assembly,
      (a, p) => a.replace(
        AssemblyPart(
          id: p.id,
          source: p.source,
          block: to,
          name: p.name,
          place: p.place,
          held: p.held,
        ),
      ),
    );
    return kept.$1.copyWith(
      source: kept.$2.copyWith(data: now.toJson()).encode(),
    );
  }

  /// The block that keeps this in [d], or null when there is nothing to keep
  /// and it keeps nothing. [d] can be as it was before the change this goes
  /// with.
  CadBlock? block(CadDrawing d) {
    final used = {
      for (final m in assembly.mates) ...[m.a.part, m.b.part],
      for (final p in assembly.parts)
        if (p.held) p.id,
    };
    if (used.isEmpty && _block == null) return null;
    // Loose copies of those too, or one could be taken for another.
    var all = this;
    final designs = {
      for (final p in assembly.parts)
        if (used.contains(p.id)) p.design,
    };
    final names = {
      for (final p in assembly.parts)
        if (used.contains(p.id)) p.block?.toUpperCase(),
    };
    for (final p in assembly.parts) {
      if (!designs.contains(p.design)) {
        all = all.withAssembly(all.assembly.remove(p.id));
      }
    }
    final known = Set<CadEntity>.identity()..addAll(inserts.values);
    for (final e in d.modelSpace) {
      if (e is! CadInsert || known.contains(e)) continue;
      if (!names.contains(e.block.toUpperCase())) continue;
      if (e.rows > 1 || e.columns > 1) continue;
      if (placeOfInsert(e, CadVec3.zero) == null) continue;
      all = all.having(d, e).$1;
    }
    var name = _block?.$1.name ?? blockName;
    for (var i = 2; _block == null && d.block(name) != null; i++) {
      name = '$blockName$i';
    }
    return CadBlock(
      name,
      source: PartSource(
        id: _block?.$2.id ?? PartSource.newId(),
        kind: kind,
        units: d.units,
        uses: {for (final p in all.assembly.parts) ?p.source}.toList(),
        data: all.assembly.toJson(),
      ).encode(),
    );
  }
}

/// What [DrawingAssembly.moving] found.
class FittedMove {
  const FittedMove._(
    this.assembly,
    this.along, {
    required this.solved,
    required this.short,
    required this.lost,
  });

  /// As it is afterwards, with the inserts of before.
  final DrawingAssembly assembly;

  /// Where inserts go that weren't asked to, or not to there.
  final Map<CadInsert, Frame3> along;

  /// False when the fits don't allow it, and nothing should move.
  final bool solved;

  /// Whether the fits kept what was moved from going where it was asked to.
  final bool short;

  /// How many parts lost their fits.
  final int lost;
}

/// For `changePart`: see [DrawingAssembly.follow]. Get it before the change.
Map<String, PartBuilder> assemblyBuilders(
  CadDrawing d, {
  required InsertMover move,
}) {
  final before = DrawingAssembly.of(d);
  return {
    DrawingAssembly.kind: (old, source, sourceOf, blockOf) {
      if (!identical(old, before._block?.$1)) return null;
      return before.follow(d, (p) {
        final now = p.source == null ? null : blockOf(p.source!);
        return now == null || identical(now, d.block(now.name)) ? null : now;
      }, move);
    },
  };
}
