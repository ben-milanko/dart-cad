part of 'sheet_metal.dart';

/// A solid joined to the folded part, such as a welded stud, boss or tube.
///
/// It goes along with the piece it is on when a bend changes. The flat
/// pattern is without it: it is put on after bending.
class SheetBody {
  const SheetBody(
    this.solid, {
    required this.at,
    this.path = const [],
    this.after = 0,
  });

  /// In the coordinates of the piece it is on.
  final SolidFeature solid;

  /// Where it touches that piece, which tells on which side of a bend across
  /// the piece it is.
  final CadPolylineVertex at;

  /// The piece it is on.
  final List<int> path;

  /// How many of the part's cuts were made before it was joined. The later
  /// ones cut it too.
  final int after;

  SheetBody copyWith({SolidFeature? solid, List<int>? path, int? after}) =>
      SheetBody(
        solid ?? this.solid,
        at: at,
        path: path ?? this.path,
        after: after ?? this.after,
      );

  /// The same on the opposite hand of a part this [thickness] thick.
  SheetBody mirrored(double thickness) => copyWith(
    solid: solid.mirrored(
      MirrorPlane(CadVec3(0, 0, thickness / 2), CadVec3.unitZ),
    ),
  );

  Map<String, Object?> toJson() => {
    'solid': solid.toJson(),
    'at': [at.x, at.y],
    if (path.isNotEmpty) 'path': path,
    if (after > 0) 'after': after,
  };

  factory SheetBody.fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    final at = m['at'] as List;
    return SheetBody(
      SolidFeature.fromJson(m['solid']),
      at: CadPolylineVertex(_number(at[0]), _number(at[1])),
      path: [for (final i in m['path'] as List? ?? const []) i as int],
      after: m['after'] as int? ?? 0,
    );
  }
}

/// The [SheetMetalPart.bodies] of a part.
extension JoinedSolids on SheetMetalPart {
  /// Where the coordinates that the solid of [body] is in are at [fold].
  Frame3 frameOfBody(SheetBody body, {double fold = 1}) =>
      this.frameAt(body.path, fold: fold, near: body.at);

  /// [solid], in the coordinates of the folded part, as a body on the piece
  /// that it touches most.
  SheetBody bodyFrom(SolidFeature solid) {
    final mesh = solid.build().isEmpty
        ? throw SheetMetalException('Nothing is left of the solid')
        : meshSolid(solid.build(), tolerance: thickness / 20);
    final points = _spread(mesh);
    final near = thickness / 100;
    var most = 0;
    List<int> on = const [];
    CadPolylineVertex? at;
    _visit(1, (piece, f, path, _) {
      final loop = flattenLoop(piece.region.loop);
      final hits = [
        for (final p in points)
          if (f.local(p) case final q
              when q.z > -near &&
                  q.z < thickness + near &&
                  loopContains(loop, q.x, q.y))
            q,
      ];
      if (hits.length <= most) return;
      most = hits.length;
      on = path;
      // One of them: their middle can be off a piece with a notch.
      final hit = hits[most ~/ 2];
      final q = piece.region.frame(f).local(f.at(hit.x, hit.y));
      at = CadPolylineVertex(q.x, q.y);
    });
    final body = SheetBody(
      solid,
      at: at ?? outline.first,
      path: on,
      after: cuts.length,
    );
    return body.copyWith(solid: solid.moved(frameOfBody(body).inverse));
  }

  /// The body [index] at [fold], with what later cuts left of it.
  Solid solidOfBody(int index, {double fold = 1}) => _bodies[index].moved(
    frameOfBody(
      bodies[index],
      fold: fold,
    ).moveFrame(frameOfBody(bodies[index]).inverse),
  );

  /// The threads in the holes and on the bodies of the folded part.
  List<PartThread> get threads => [
    ..._tapThreads,
    for (final (i, b) in bodies.indexed)
      if (frameOfBody(b) case final f)
        for (final t in b.solid.threads)
          if (t.moved(f) case final placed)
            // Cuts take a thread away as a whole.
            if (b.after >= cuts.length ||
                placed.lines
                    .expand((l) => l)
                    .every(
                      (p) =>
                          _bodies[i].locate(p, tolerance: thickness / 1000) ==
                          Containment.boundary,
                    ))
              placed,
  ];

  List<Solid> _placedBodies() {
    final tools = [for (final c in cuts) c.solid.build()];
    final met = {
      for (final (i, _) in cuts.indexed)
        if (_cut!.tools[i].any((r) => r.isNotEmpty)) i,
    };
    final out = <Solid>[];
    for (final b in bodies) {
      var solid = b.solid.build().moved(frameOfBody(b));
      for (final (i, tool) in tools.indexed.skip(b.after)) {
        if (intersectSolids(solid, tool).isEmpty) continue;
        met.add(i);
        solid = subtractSolids(solid, tool);
      }
      if (solid.isEmpty) {
        throw SheetMetalException('Nothing is left of a joined solid');
      }
      out.add(solid);
    }
    if (met.length < cuts.length) throw _missed;
    return out;
  }

  /// [sheet], this part folded without them, with the bodies.
  Solid _join(Solid sheet) {
    var out = sheet;
    for (final b in _bodies) {
      out = uniteSolids(out, b);
      if (out.lumps.length > sheet.lumps.length) {
        throw SheetMetalException('The solid doesn\'t touch the part');
      }
    }
    return out;
  }

  /// The mesh with the bodies, which [sheet] is without.
  TriMesh _withBodies(double tolerance, double fold, TriMesh Function() sheet) {
    if (fold >= 1) {
      if (_whole case final whole?) {
        return meshSolid(whole, tolerance: tolerance);
      }
    }
    return TriMesh.joined([
      sheet(),
      for (var i = 0; i < bodies.length; i++)
        meshSolid(solidOfBody(i, fold: fold), tolerance: tolerance),
    ]);
  }
}

final _missed = SheetMetalException('The solid does not go through the sheet');

/// Points all over [m], more on large triangles.
List<CadVec3> _spread(TriMesh m) {
  final areas = [
    for (var i = 0; i < m.triangleCount; i++)
      if (m.triangle(i) case (final a, final b, final c))
        (b - a).cross(c - a).length,
  ];
  final all = areas.fold(0.0, (s, a) => s + a);
  return [
    for (final (i, area) in areas.indexed)
      if (m.triangle(i) case (final a, final b, final c))
        if (math.max(1, math.sqrt(3000 * area / all).round()) case final n)
          for (var u = 0; u < n; u++)
            for (var v = 0; u + v < n; v++)
              a + (b - a) * ((u + 1 / 3) / n) + (c - a) * ((v + 1 / 3) / n),
  ];
}

/// Puts the bodies of [part] on [sheet], its exact solid without them.
Solid joinSheetBodies(SheetMetalPart part, Solid sheet) =>
    part.bodies.isEmpty ? sheet : part._join(sheet);
