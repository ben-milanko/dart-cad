import 'package:cad_model/cad_model.dart';

import 'bit_writer.dart';
import 'objects.dart';

/// The geometry after the common entity header for R2000 and later (ODA
/// spec 20.4). Layer, colour, ownership and other properties belong to the
/// header and handle stream. No unsupported entity may silently disappear.
({int type, BitWriter data}) encodeDwgGeometry(CadEntity entity) {
  final w = BitWriter();

  void check(CadVec3 p) {
    if (!p.x.isFinite || !p.y.isFinite || !p.z.isFinite) {
      throw ArgumentError.value(p, 'point');
    }
  }

  void round(CadVec3 center, double radius, CadVec3 normal) {
    check(center);
    check(normal);
    if (normal == CadVec3.zero) throw ArgumentError.value(normal, 'normal');
    if (!radius.isFinite || radius <= 0) {
      throw ArgumentError.value(radius, 'radius');
    }
    w
      ..bd3(center)
      ..bd(radius)
      ..bt(0)
      ..be(normal);
  }

  switch (entity) {
    case CadLine(:final start, :final end):
      check(start);
      check(end);
      final flat = start.z == 0 && end.z == 0;
      w
        ..bit(flat)
        ..rd(start.x)
        ..dd(end.x, start.x)
        ..rd(start.y)
        ..dd(end.y, start.y);
      if (!flat) {
        w
          ..rd(start.z)
          ..dd(end.z, start.z);
      }
      w
        ..bt(0)
        ..be(CadVec3.unitZ);
      return (type: DwgType.line, data: w);
    case CadCircle(:final center, :final radius, :final normal):
      round(center, radius, normal);
      return (type: DwgType.circle, data: w);
    case CadArc():
      round(entity.center, entity.radius, entity.normal);
      if (!entity.startAngle.isFinite || !entity.endAngle.isFinite) {
        throw ArgumentError('Non-finite arc angle');
      }
      w
        ..bd(entity.startAngle)
        ..bd(entity.endAngle);
      return (type: DwgType.arc, data: w);
    case CadFace(:final corners, :final hiddenEdges):
      if (corners.length != 4) throw ArgumentError('Expected four corners');
      RangeError.checkValueInInterval(hiddenEdges, 0, 15, 'hiddenEdges');
      corners.forEach(check);
      var previous = corners.first;
      w
        ..bit(hiddenEdges == 0)
        ..bit(previous.z == 0)
        ..rd2(previous);
      if (previous.z != 0) w.rd(previous.z);
      for (var i = 1; i < 4; i++) {
        final p = corners[i];
        w
          ..dd(p.x, previous.x)
          ..dd(p.y, previous.y)
          ..dd(p.z, previous.z);
        previous = p;
      }
      if (hiddenEdges != 0) w.bs(hiddenEdges);
      return (type: DwgType.face3d, data: w);
    default:
      throw UnsupportedError('DWG geometry for ${entity.runtimeType}');
  }
}
