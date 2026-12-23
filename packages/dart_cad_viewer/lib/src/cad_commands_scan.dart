// SCANALIGN: puts a scan level, square and at zero.
// SCANSLICE: cuts it into lines, arcs and circles.
part of 'cad_commands.dart';

mixin _WorksOnScans on CadCommand {
  /// The scans that are shown.
  Iterable<(CadInsert, CadScan)> get _scans => c.entities
      .whereType<CadInsert>()
      .where((e) => c.isLayerVisible(e.props.layer))
      .map((e) => (e, c.drawing.block(e.block)?.scan))
      .where((e) => e.$2 != null)
      .map((e) => (e.$1, e.$2!));
}

/// Lines up a scan with the drawing: a click on its floor makes that level
/// and puts it at height 0, one on a wall turns it to run along X or Y, and
/// one more says what is at X 0, Y 0. Each can be left out.
class ScanAlignCommand extends CadCommand with _WorksOnScans {
  ScanAlignCommand(super.c);

  int _step = 0;

  /// Looking for the floor and walls.
  bool _looking = false;

  @override
  String get name => 'SCANALIGN';

  @override
  String get prompt => _looking
      ? s.promptScanLooking
      : [s.promptScanLevel, s.promptScanSquare, s.promptScanZero][_step];

  @override
  List<String> get keywords =>
      _looking || _step == 2 ? const [] : const ['Automatic'];

  @override
  bool get picksSurface => true;

  @override
  void started() {
    if (c.lens != null && _scans.isNotEmpty) return;
    c.note(s.noteNeedsScan);
    finish();
  }

  @override
  void surface(CadSceneHit hit) {
    if (_looking) return;
    final skin = hit.item.primitive;
    final insert = hit.place?.path.first ?? hit.item.source;
    if (skin is! CadScanSkin || insert is! CadInsert) {
      return c.note(s.noteNeedsScan);
    }
    if (_step == 2) {
      final p = hit.point;
      _move(insert, _shift(CadVec3(-p.x, -p.y)));
      return finish();
    }
    final found = surfaceOf(hit);
    if (found == null) return c.note(s.noteScanNotFlat);
    final (at, normal) = found;
    if (_step == 0) {
      _level(insert, at, normal);
    } else {
      if (normal.z.abs() > 0.7) return c.note(s.noteScanNotUpright);
      _square(insert, at, normal);
    }
    _step++;
  }

  /// Turns [insert] for [normal] to point up, and puts [at] at height 0.
  void _level(CadInsert insert, CadVec3 at, CadVec3 normal) {
    // A floor is seen from above, but a part can lie on any of its sides.
    final way = normal.z.abs() > 0.5
        ? CadVec3.unitZ
        : c.lens?.towardsViewer ?? CadVec3.unitZ;
    final up = normal * (normal.dot(way) < 0 ? -1 : 1);
    _move(insert, _shift(CadVec3(0, 0, -at.z)).moveFrame(_upright(at, up)));
  }

  /// Turns [insert] about [at] for a wall facing [normal] to run along the
  /// nearer axis.
  void _square(CadInsert insert, CadVec3 at, CadVec3 normal) {
    _move(insert, turnAbout(at, CadVec3.unitZ, _toAxis(normal)));
  }

  static Frame3 _shift(CadVec3 by) =>
      Frame3(by, Frame3.world.x, Frame3.world.y, Frame3.world.z);

  /// How far to turn what faces [way] for it to face along an axis.
  static double _toAxis(CadVec3 way) {
    final angle = math.atan2(way.y, way.x);
    return (angle / (math.pi / 2)).round() * math.pi / 2 - angle;
  }

  /// The shortest turn about [at] that takes [up] to straight up.
  static Frame3 _upright(CadVec3 at, CadVec3 up) {
    final axis = up.cross(CadVec3.unitZ);
    final angle = math.atan2(axis.length, up.z);
    if (axis.length < 1e-12) {
      return angle < 1
          ? _shift(CadVec3.zero)
          : turnAbout(at, const CadVec3(1, 0), math.pi);
    }
    return turnAbout(at, axis.normalized(), angle);
  }

  /// Puts [insert] where [motion] takes it.
  void _move(CadInsert insert, Frame3 motion) {
    final Frame3(:x, :y, :z, :origin) = motion;
    c.session.change(
      c.entities,
      replace: {
        insert: transformEntity(
          insert,
          CadMatrix(
            x.x,
            y.x,
            z.x,
            origin.x, //
            x.y,
            y.y,
            z.y,
            origin.y,
            x.z,
            y.z,
            z.z,
            origin.z,
          ),
        ),
      },
      label: commandLabel(name, s),
    );
  }

  @override
  bool keyword(String k) {
    if (k != 'A' || keywords.isEmpty) return false;
    _looking = true;
    unawaited(_automatic());
    return true;
  }

  Future<void> _automatic() async {
    var any = false;
    for (final (insert, scan) in _scans.toList()) {
      final found = scanPlace(insert);
      if (found == null) continue;
      final (place, scale) = found;
      final lie = await compute(lieOf, scan, debugLabel: 'lieOf');
      if (c.command != this) return;
      if (lie == null || !c.entities.contains(insert)) continue;
      any = true;
      final at = place.movePoint((lie.floor.point + scan.origin) * scale);
      var up = place.moveVector(lie.floor.normal);
      // As it stands now, which may be on its head in the file.
      if (up.z < 0) up = up * -1;
      final turn = _shift(CadVec3(0, 0, -at.z)).moveFrame(_upright(at, up));
      var motion = turn;
      if (lie.along case final along?) {
        final a = turn.moveVector(place.moveVector(along));
        motion = turnAbout(at, CadVec3.unitZ, _toAxis(a)).moveFrame(turn);
      }
      _move(insert, motion);
    }
    _looking = false;
    if (any) {
      _step = 2;
    } else {
      c.note(s.noteScanNotFlat);
    }
    c.settle();
  }

  @override
  void enter() {
    if (_looking) return;
    if (_step == 2) return finish();
    _step++;
  }
}

/// Cuts the scans, level at a height that is clicked or typed, or upright
/// along two points, and draws the lines, arcs and circles that they are cut
/// in, where the cut is.
class ScanSliceCommand extends CadCommand with _WorksOnScans {
  ScanSliceCommand(super.c);

  bool _upright = false;
  bool _askThickness = false;
  bool _cutting = false;

  /// The first point of an upright cut.
  CadVec3? _from;

  /// How thick a slice of points counts; null for what suits the scan.
  double? _thickness;

  @override
  String get name => 'SCANSLICE';

  /// The layer the cuts are drawn on.
  static const layer = 'Scan slice';

  @override
  String get prompt {
    if (_cutting) return s.promptScanCutting;
    if (_askThickness) return s.promptScanThickness;
    if (!_upright) return s.promptScanSlice;
    return _from == null ? s.promptScanSliceFrom : s.promptScanSliceTo;
  }

  @override
  List<String> get keywords => _cutting || _askThickness || _from != null
      ? const []
      : [
          if (_upright) 'Level' else 'Upright',
          // Triangles are cut exactly where the plane is.
          if (_scans.any((e) => e.$2.triangles == null)) 'Thickness',
        ];

  @override
  bool get picksSurface => !_askThickness;

  @override
  void started() {
    if (c.lens != null && _scans.isNotEmpty) return;
    c.note(s.noteNeedsScan);
    finish();
  }

  @override
  bool keyword(String k) {
    switch (k) {
      case 'U' when keywords.contains('Upright'):
        _upright = true;
      case 'L' when keywords.contains('Level'):
        _upright = false;
      case 'T' when keywords.contains('Thickness'):
        _askThickness = true;
      default:
        return false;
    }
    return true;
  }

  @override
  bool value(double v) {
    if (_cutting) return false;
    if (_askThickness) {
      if (v <= 0) return false;
      _thickness = v;
      _askThickness = false;
      return true;
    }
    if (_upright) return false;
    unawaited(_cut(CadVec3.unitZ, v));
    return true;
  }

  @override
  void enter() {
    if (_cutting) return;
    if (_askThickness) {
      _askThickness = false;
      _thickness = null;
    } else if (_from != null) {
      _from = null;
    } else {
      finish();
    }
  }

  @override
  void surface(CadSceneHit hit) {
    if (_cutting) return;
    final p = hit.point;
    if (!_upright) {
      unawaited(_cut(CadVec3.unitZ, p.z));
      return;
    }
    final from = _from;
    if (from == null) {
      _from = p;
      return;
    }
    final n = _across(from, p);
    if (n == null) return;
    _from = null;
    unawaited(_cut(n, from.dot(n)));
  }

  /// Square to the upright plane through [a] and [b]. Along X or Y when it is
  /// so within three degrees.
  static CadVec3? _across(CadVec3 a, CadVec3 b) {
    final d = CadVec3(b.x - a.x, b.y - a.y);
    if (d.length == 0) return null;
    var way = d.normalized();
    if (way.x.abs() < 0.05) way = const CadVec3(0, 1);
    if (way.y.abs() < 0.05) way = const CadVec3(1, 0);
    return CadVec3(way.y, -way.x);
  }

  Future<void> _cut(CadVec3 normal, double elevation) async {
    final (ax, ay, n) = ocsAxes(normal);
    _cutting = true;
    final props = CadEntityProps(layer: layer);
    final made = <CadEntity>[];
    for (final (insert, scan) in _scans.toList()) {
      final found = scanPlace(insert);
      if (found == null) continue;
      final (place, scale) = found;
      final back = place.inverse;
      final slice = sliceScan(
        scan,
        origin: back.movePoint(n * elevation) * (1 / scale) - scan.origin,
        x: back.moveVector(ax),
        y: back.moveVector(ay),
        thickness: (_thickness ?? 4 * scan.spacing * scale) / scale,
      );
      if (slice.isEmpty) continue;
      made.addAll(
        await compute(_shapesOf, (
          slice,
          scale,
          props,
          elevation,
          normal,
        ), debugLabel: 'sliceShapes'),
      );
      if (c.command != this) return;
    }
    _cutting = false;
    if (made.isEmpty) {
      c.note(s.noteScanNothingCut);
    } else {
      c.session.change(
        c.entities,
        add: made,
        define: CadDefinitions(
          layers: [
            if (!c.drawing.layers.containsKey(layer))
              const CadLayer(layer, color: CadIndexColor(1)),
          ],
        ),
        label: commandLabel(name, s),
      );
      c.note(s.noteScanCut(made.length));
    }
    c.settle();
  }

  static List<CadEntity> _shapesOf(
    (ScanSlice, double, CadEntityProps, double, CadVec3) of,
  ) => sliceShapes(of.$1, of.$3, scale: of.$2, elevation: of.$4, normal: of.$5);

  /// The box around the scans.
  late final (CadVec3, CadVec3)? _box = () {
    CadVec3? low, high;
    for (final (insert, scan) in _scans) {
      final found = scanPlace(insert);
      if (found == null) continue;
      final (place, scale) = found;
      final (a, b) = scan.box;
      for (var i = 0; i < 8; i++) {
        final p = place.movePoint(
          (CadVec3(
                    i & 1 == 0 ? a.x : b.x,
                    i & 2 == 0 ? a.y : b.y,
                    i & 4 == 0 ? a.z : b.z,
                  ) +
                  scan.origin) *
              scale,
        );
        final l = low ?? p, h = high ?? p;
        low = CadVec3(
          math.min(l.x, p.x),
          math.min(l.y, p.y),
          math.min(l.z, p.z),
        );
        high = CadVec3(
          math.max(h.x, p.x),
          math.max(h.y, p.y),
          math.max(h.z, p.z),
        );
      }
    }
    return low == null ? null : (low, high!);
  }();

  /// Where it would cut.
  @override
  List<CadEntity> preview(Offset cursor) {
    final p = c.pointer.value?.spot, box = _box;
    if (p == null || box == null || _cutting) return const [];
    final (a, b) = box;
    CadPolyline outline(List<CadVec3> corners) => CadPolyline(
      const CadEntityProps(),
      vertices: [for (final v in corners) CadPolylineVertex(v.x, v.y, z: v.z)],
      closed: true,
      is3d: true,
    );
    if (!_upright) {
      return [
        outline([
          CadVec3(a.x, a.y, p.z),
          CadVec3(b.x, a.y, p.z),
          CadVec3(b.x, b.y, p.z),
          CadVec3(a.x, b.y, p.z),
        ]),
      ];
    }
    final from = _from;
    final n = from == null ? null : _across(from, p);
    if (from == null || n == null) return const [];
    // From side to side of the box.
    final way = CadVec3(-n.y, n.x);
    final ends = [
      for (final x in [a.x, b.x])
        for (final y in [a.y, b.y]) way.x * (x - from.x) + way.y * (y - from.y),
    ];
    final s = from + way * ends.reduce(math.min);
    final e = from + way * ends.reduce(math.max);
    return [
      outline([
        CadVec3(s.x, s.y, a.z),
        CadVec3(e.x, e.y, a.z),
        CadVec3(e.x, e.y, b.z),
        CadVec3(s.x, s.y, b.z),
      ]),
    ];
  }
}
