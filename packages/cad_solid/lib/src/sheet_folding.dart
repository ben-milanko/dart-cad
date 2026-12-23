part of 'sheet_metal.dart';

/// The mesh of a part at any stage of folding. What takes the time, cutting
/// it into triangles and finding its edges, is done once: folding only moves
/// the points. See [SheetMetalPart.folding].
class SheetFolding {
  SheetFolding._(this._part, this._tolerance) {
    final (_, places) = _placesAt(_stage);
    final b = _FoldingBuilder(places, weld: _part._cut == null ? 1e-6 : 1e-9);
    if (_part._cut != null) {
      _part._cutMeshInto(b, _tolerance, _stage);
    } else {
      _part._meshPiece(b, _part._solved, Frame3.world, _tolerance, _stage);
    }
    for (var i = 0; i < _part.bodies.length; i++) {
      b.nextPlace();
      final m = meshSolid(
        _part.solidOfBody(i, fold: _stage),
        tolerance: _tolerance,
      );
      for (var t = 0, face = -1; t < m.triangleCount; t++) {
        if (m.faces[t] != face) b.nextFace();
        face = m.faces[t];
        final (p, q, r) = m.triangle(t);
        b.triangle(p, q, r);
      }
    }
    _mesh = b.build();
    _points = b.own;
    _placeOfPoint = b.placeOfPoint;
    _findNormals(places, b.placeOfFace);
    edges = Int32List.fromList([
      for (final (a, b) in _mesh.sharpEdges) ...[a, b],
    ]);
  }

  /// How far it is folded to be cut up: every bend is round then, and it is
  /// no angle at which pieces of a real part touch.
  static const _stage = 0.6180339887;

  final SheetMetalPart _part;
  final double _tolerance;
  late final TriMesh _mesh;

  /// Each point in the coordinates of the flat piece or bend it is on.
  late final List<CadVec3> _points;
  late final List<int> _placeOfPoint;

  /// The directions the surface faces at corners, likewise.
  final _normals = <CadVec3>[];
  final _placeOfNormal = <int>[];

  /// How far round its bend each of them is.
  final _turnOfNormal = <double>[];

  /// Three numbers of points for each triangle.
  late final Int32List triangles = Int32List.fromList(_mesh.triangles);

  /// Which of the normals each corner of [triangles] has.
  late final Int32List normalOf;

  /// The edges worth drawing, as pairs of numbers of points.
  late final Int32List edges;

  int get pointCount => _points.length;

  /// Each flat piece and bend with where it is at [fold].
  (List<_Cell>, List<_FoldPlace>) _placesAt(double fold) {
    final (cells, _, frames) = _part._cells(
      fold.clamp(0, 1),
      tolerance: _tolerance,
    );
    return (
      cells,
      [
        for (final (i, c) in cells.indexed)
          _FoldPlace(frames[i], switch (c.bend) {
            null => null,
            final b => _BendCurve(
              b,
              frames[i],
              _part.thickness,
              b.flange.unbent ? 0 : b.flange.angle * fold.clamp(0, 1),
            ),
          }),
        for (final b in _part.bodies)
          _FoldPlace(_part.frameOfBody(b, fold: fold.clamp(0, 1)), null),
      ],
    );
  }

  /// Where the points are at [fold] (see [SheetMetalPart.mesh]) and the
  /// directions that [normalOf] has the numbers of, each as x, y, z.
  ({Float64List points, Float64List normals}) at(double fold) {
    final (_, places) = _placesAt(fold);
    final points = Float64List(_points.length * 3);
    for (var i = 0, to = 0; i < _points.length; i++) {
      final p = places[_placeOfPoint[i]].point(_points[i]);
      points[to++] = p.x;
      points[to++] = p.y;
      points[to++] = p.z;
    }
    final normals = Float64List(_normals.length * 3);
    for (var i = 0, to = 0; i < _normals.length; i++) {
      final n = places[_placeOfNormal[i]]
          .axes(_turnOfNormal[i])
          .moveVector(_normals[i]);
      normals[to++] = n.x;
      normals[to++] = n.y;
      normals[to++] = n.z;
    }
    return (points: points, normals: normals);
  }

  /// The same as a mesh.
  TriMesh mesh(double fold) {
    final p = at(fold).points;
    return TriMesh(
      [for (var i = 0; i < p.length; i += 3) CadVec3(p[i], p[i + 1], p[i + 2])],
      _mesh.triangles,
      _mesh.faces,
    );
  }

  /// Triangles that meet at less than this look like one curve.
  static final _smooth = math.cos(math.pi / 6);

  void _findNormals(List<_FoldPlace> places, List<int> placeOfFace) {
    final tris = _mesh.triangles, unit = _mesh.normals;
    final around = List.generate(_points.length, (_) => <int>[]);
    for (var i = 0; i < tris.length; i++) {
      around[tris[i]].add(i ~/ 3);
    }
    final weights = [
      for (var t = 0; t < _mesh.triangleCount; t++)
        () {
          final (a, b, c) = _mesh.triangle(t);
          return (b - a).cross(c - a).length;
        }(),
    ];
    final own = Int32List(tris.length);
    // The corners at one point that face the same way share their normal.
    final known = List<List<(int, CadVec3, int)>?>.filled(_points.length, null);
    for (var i = 0; i < tris.length; i++) {
      final p = tris[i], me = unit[i ~/ 3];
      final place = placeOfFace[_mesh.faces[i ~/ 3]];
      final all = known[p] ??= [];
      final same = all
          .where((k) => k.$1 == place && k.$2.dot(me) > 1 - 1e-12)
          .firstOrNull;
      if (same != null) {
        own[i] = same.$3;
        continue;
      }
      var n = CadVec3.zero;
      for (final t in around[p]) {
        if (unit[t].dot(me) >= _smooth) n += unit[t] * weights[t];
      }
      n = n.length > 0 ? n.normalized() : me;
      final at = places[place];
      final turn = at.turnOf(at.local(_mesh.points[p]));
      own[i] = _normals.length;
      all.add((place, me, own[i]));
      _normals.add(at.axes(turn).inverse.moveVector(n));
      _placeOfNormal.add(place);
      _turnOfNormal.add(turn);
    }
    normalOf = own;
  }
}

/// Where a flat piece is at some stage of folding, or with a [curve] a bend.
class _FoldPlace {
  _FoldPlace(this.frame, this.curve);

  final Frame3 frame;
  final _BendCurve? curve;

  /// The point that is [p] in the coordinates of this: for a bend how far
  /// along it, how far round and how high above the underside.
  CadVec3 point(CadVec3 p) =>
      curve?.at(p.x, p.y, p.z) ?? frame.at(p.x, p.y, p.z);

  /// The opposite of [point].
  CadVec3 local(CadVec3 p) {
    final q = frame.local(p), c = curve;
    if (c == null) return q;
    if (c.flat) return CadVec3(q.x, q.y / c.bend.allowance, q.z);
    final down = c.bend.flange.down;
    final up = down ? q.z + c.radius : c.radius + c.thickness - q.z;
    final r = math.sqrt(q.y * q.y + up * up);
    return CadVec3(
      q.x,
      math.atan2(q.y, up) / c.angle,
      down ? r - c.radius : c.radius + c.thickness - r,
    );
  }

  /// How far round a bend its own point [p] is.
  double turnOf(CadVec3 p) => curve == null ? 0 : p.y;

  /// The directions of the sheet that far round.
  Frame3 axes(double turn) {
    final c = curve;
    if (c == null || c.flat) return frame;
    final a = c.bend.flange.down ? -c.angle * turn : c.angle * turn;
    final cos = math.cos(a), sin = math.sin(a);
    return Frame3(
      CadVec3.zero,
      frame.x,
      frame.y * cos + frame.z * sin,
      frame.y * -sin + frame.z * cos,
    );
  }
}

/// Notes what each point is on.
class _FoldingBuilder extends MeshBuilder {
  _FoldingBuilder(this._places, {super.weld});

  final List<_FoldPlace> _places;
  final own = <CadVec3>[];
  final placeOfPoint = <int>[], placeOfFace = <int>[];
  int _place = -1;

  @override
  void nextPlace() => _place++;

  @override
  int nextFace() {
    placeOfFace.add(_place);
    return super.nextFace();
  }

  @override
  int point(CadVec3 p) {
    final i = super.point(p);
    if (i == own.length) {
      own.add(_places[_place].local(p));
      placeOfPoint.add(_place);
    }
    return i;
  }
}
