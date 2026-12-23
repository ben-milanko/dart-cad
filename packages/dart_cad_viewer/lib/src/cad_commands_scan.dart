// SCANALIGN: puts a scan level, square and at zero.
part of 'cad_commands.dart';

/// Lines up a scan with the drawing: a click on its floor makes that level
/// and puts it at height 0, one on a wall turns it to run along X or Y, and
/// one more says what is at X 0, Y 0. Each can be left out.
class ScanAlignCommand extends CadCommand {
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

  /// The scans that are shown.
  Iterable<(CadInsert, CadScan)> get _scans => c.entities
      .whereType<CadInsert>()
      .where((e) => c.isLayerVisible(e.props.layer))
      .map((e) => (e, c.drawing.block(e.block)?.scan))
      .where((e) => e.$2 != null)
      .map((e) => (e.$1, e.$2!));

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
      final base = c.drawing.block(insert.block)?.basePoint ?? CadVec3.zero;
      final place = placeOfInsert(insert, base);
      if (place == null) continue;
      final lie = await compute(lieOf, scan, debugLabel: 'lieOf');
      if (c.command != this) return;
      if (lie == null || !c.entities.contains(insert)) continue;
      any = true;
      final at = place.movePoint(lie.floor.point + scan.origin);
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
