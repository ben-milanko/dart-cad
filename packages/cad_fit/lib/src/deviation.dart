import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// How far the points of a scan are from a part.
class ScanDeviation {
  ScanDeviation(this.distances, this.limit) {
    final near = <double>[];
    // Enough to say how they are spread.
    final step = math.max(1, distances.length ~/ 200000);
    var beyond = 0, all = 0;
    for (var i = 0; i < distances.length; i += step) {
      final d = distances[i].abs();
      all++;
      if (d <= limit) {
        near.add(d);
      } else {
        beyond++;
      }
    }
    near.sort();
    _near = near;
    this.beyond = all == 0 ? 0 : beyond / all;
  }

  /// For each point, positive outside of the part. Those further away than
  /// [limit] are infinite.
  final Float32List distances;
  final double limit;

  late final List<double> _near;

  /// The share of points further away than [limit], such as those of the
  /// table the part was on.
  late final double beyond;

  /// How near the nearest [share] of the points within [limit] are.
  double within(double share) => _near.isEmpty
      ? double.infinity
      : _near[math.min(_near.length - 1, (share * _near.length).floor())];
}

/// How far each of [points] is from the surface made of triangles with
/// corners [corners], nine numbers each, that run counter-clockwise seen
/// from outside. Anything further than [limit] counts as infinitely far.
ScanDeviation deviationOf(
  Float32List points,
  Float64List corners, {
  required double limit,
}) => ScanDeviation(TriangleGrid(corners, limit).distances(points), limit);

/// Triangles by where they are, to find the nearest.
class TriangleGrid {
  TriangleGrid(this.t, this.limit) {
    final n = t.length ~/ 9;
    var minX = double.infinity, minY = double.infinity, minZ = double.infinity;
    var maxX = double.negativeInfinity,
        maxY = double.negativeInfinity,
        maxZ = double.negativeInfinity;
    for (var i = 0; i < t.length; i += 3) {
      final x = t[i], y = t[i + 1], z = t[i + 2];
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
      if (z < minZ) minZ = z;
      if (z > maxZ) maxZ = z;
    }
    if (n == 0) {
      minX = minY = minZ = maxX = maxY = maxZ = 0.0;
    }
    _lowX = minX - limit;
    _lowY = minY - limit;
    _lowZ = minZ - limit;
    final dx = maxX - minX + limit * 2;
    final dy = maxY - minY + limit * 2;
    final dz = maxZ - minZ + limit * 2;
    final longest = math.max(dx, math.max(dy, dz));
    _size = math.max(math.max(longest / 96, limit / 3), 1e-12);
    _invSize = 1.0 / _size;
    _nx = (dx / _size).ceil().clamp(1, 97);
    _ny = (dy / _size).ceil().clamp(1, 97);
    _nz = (dz / _size).ceil().clamp(1, 97);
    _cells = List.filled(_nx * _ny * _nz, null);
    _normals = Float64List(n * 3);
    final halfSize = _size * 0.5;
    for (var i = 0; i < n; i++) {
      final o = i * 9;
      final ax = t[o], ay = t[o + 1], az = t[o + 2];
      final bx = t[o + 3], by = t[o + 4], bz = t[o + 5];
      final cx = t[o + 6], cy = t[o + 7], cz = t[o + 8];
      final ux = bx - ax, uy = by - ay, uz = bz - az;
      final vx = cx - ax, vy = cy - ay, vz = cz - az;
      final mx = uy * vz - uz * vy;
      final my = uz * vx - ux * vz;
      final mz = ux * vy - uy * vx;
      final mLen = math.sqrt(mx * mx + my * my + mz * mz);
      if (mLen == 0) continue;
      final invM = 1.0 / mLen;
      final wx = mx * invM, wy = my * invM, wz = mz * invM;
      final no = i * 3;
      _normals[no] = wx;
      _normals[no + 1] = wy;
      _normals[no + 2] = wz;
      final half = halfSize * (wx.abs() + wy.abs() + wz.abs()) + limit;
      final x0 = _at(math.min(ax, math.min(bx, cx)) - limit, _lowX, _nx);
      final x1 = _at(math.max(ax, math.max(bx, cx)) + limit, _lowX, _nx);
      final y0 = _at(math.min(ay, math.min(by, cy)) - limit, _lowY, _ny);
      final y1 = _at(math.max(ay, math.max(by, cy)) + limit, _lowY, _ny);
      final z0 = _at(math.min(az, math.min(bz, cz)) - limit, _lowZ, _nz);
      final z1 = _at(math.max(az, math.max(bz, cz)) + limit, _lowZ, _nz);
      final absWz = wz.abs();
      final zSlab = absWz > 1e-9;
      final invWzSize = zSlab ? 1.0 / (wz * _size) : 0.0;
      final zBase = az - _lowZ - halfSize;
      for (var x = x0; x <= x1; x++) {
        final px = _lowX + (x + 0.5) * _size - ax;
        final dxw = px * wx;
        for (var y = y0; y <= y1; y++) {
          final py = _lowY + (y + 0.5) * _size - ay;
          final dxyw = dxw + py * wy;
          if (zSlab) {
            final tA = (-half - dxyw + zBase * wz) * invWzSize;
            final tB = (half - dxyw + zBase * wz) * invWzSize;
            final zs = math.max(z0, (tA < tB ? tA : tB).ceil());
            final ze = math.min(z1, (tA < tB ? tB : tA).floor());
            for (var z = zs; z <= ze; z++) {
              (_cells[(z * _ny + y) * _nx + x] ??= []).add(i);
            }
          } else {
            if (dxyw.abs() > half) continue;
            for (var z = z0; z <= z1; z++) {
              (_cells[(z * _ny + y) * _nx + x] ??= []).add(i);
            }
          }
        }
      }
    }
  }

  final Float64List t;
  final double limit;
  late final double _lowX, _lowY, _lowZ;
  late final double _size, _invSize;
  late final int _nx, _ny, _nz;
  late final List<List<int>?> _cells;
  late final Float64List _normals;

  int _at(double v, double low, int n) =>
      ((v - low) * _invSize).floor().clamp(0, n - 1);

  Float32List distances(Float32List p) {
    final count = p.length ~/ 3;
    final out = Float32List(count);
    final limit2 = limit * limit;
    final tris = t, normals = _normals, cells = _cells;
    final lowX = _lowX, lowY = _lowY, lowZ = _lowZ;
    final inv = _invSize;
    final nx = _nx, ny = _ny, nz = _nz;
    for (var idx = 0, po = 0; idx < count; idx++, po += 3) {
      final qx = p[po], qy = p[po + 1], qz = p[po + 2];
      final x = ((qx - lowX) * inv).floor();
      final y = ((qy - lowY) * inv).floor();
      final z = ((qz - lowZ) * inv).floor();
      if (x < 0 || y < 0 || z < 0 || x >= nx || y >= ny || z >= nz) {
        out[idx] = double.infinity;
        continue;
      }
      final cell = cells[(z * ny + y) * nx + x];
      if (cell == null) {
        out[idx] = double.infinity;
        continue;
      }
      var best = limit2, face = 0.0;
      var found = false;
      var bestDot = 0.0;
      for (var ci = 0; ci < cell.length; ci++) {
        final i = cell[ci];
        final no = i * 3;
        final wnx = normals[no], wny = normals[no + 1], wnz = normals[no + 2];
        final o = i * 9;
        final ax = tris[o], ay = tris[o + 1], az = tris[o + 2];
        final apx = qx - ax, apy = qy - ay, apz = qz - az;
        final planeDist = apx * wnx + apy * wny + apz * wnz;
        final cap = best * (1 + 1e-9) + 1e-18;
        if (planeDist * planeDist > cap) continue;
        final bx = tris[o + 3], by = tris[o + 4], bz = tris[o + 5];
        final cx = tris[o + 6], cy = tris[o + 7], cz = tris[o + 8];
        final abx = bx - ax, aby = by - ay, abz = bz - az;
        final acx = cx - ax, acy = cy - ay, acz = cz - az;
        double onx, ony, onz;
        final d1 = abx * apx + aby * apy + abz * apz;
        final d2 = acx * apx + acy * apy + acz * apz;
        if (d1 <= 0 && d2 <= 0) {
          onx = ax;
          ony = ay;
          onz = az;
        } else {
          final bpx = qx - bx, bpy = qy - by, bpz = qz - bz;
          final d3 = abx * bpx + aby * bpy + abz * bpz;
          final d4 = acx * bpx + acy * bpy + acz * bpz;
          if (d3 >= 0 && d4 <= d3) {
            onx = bx;
            ony = by;
            onz = bz;
          } else {
            final vc = d1 * d4 - d3 * d2;
            if (vc <= 0 && d1 >= 0 && d3 <= 0) {
              final s = d1 / (d1 - d3);
              onx = ax + abx * s;
              ony = ay + aby * s;
              onz = az + abz * s;
            } else {
              final cpx = qx - cx, cpy = qy - cy, cpz = qz - cz;
              final d5 = abx * cpx + aby * cpy + abz * cpz;
              final d6 = acx * cpx + acy * cpy + acz * cpz;
              if (d6 >= 0 && d5 <= d6) {
                onx = cx;
                ony = cy;
                onz = cz;
              } else {
                final vb = d5 * d2 - d1 * d6;
                if (vb <= 0 && d2 >= 0 && d6 <= 0) {
                  final s = d2 / (d2 - d6);
                  onx = ax + acx * s;
                  ony = ay + acy * s;
                  onz = az + acz * s;
                } else {
                  final va = d3 * d6 - d5 * d4;
                  if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) {
                    final s = (d4 - d3) / (d4 - d3 + d5 - d6);
                    onx = bx + (cx - bx) * s;
                    ony = by + (cy - by) * s;
                    onz = bz + (cz - bz) * s;
                  } else {
                    final k = 1.0 / (va + vb + vc);
                    final s = vb * k, u = vc * k;
                    onx = ax + abx * s + acx * u;
                    ony = ay + aby * s + acy * u;
                    onz = az + abz * s + acz * u;
                  }
                }
              }
            }
          }
        }
        final offX = qx - onx, offY = qy - ony, offZ = qz - onz;
        final far = offX * offX + offY * offY + offZ * offZ;
        if (far > cap) continue;
        final dot = offX * wnx + offY * wny + offZ * wnz;
        final facing = dot < 0 ? -dot : dot;
        if (found && far > best * (1 - 1e-9) && facing <= face) continue;
        best = far;
        face = facing;
        bestDot = dot;
        found = true;
      }
      out[idx] = found
          ? math.sqrt(best) * (bestDot < 0 ? -1.0 : 1.0)
          : double.infinity;
    }
    return out;
  }

  /// The nearest point of the surface to [q], which way the surface faces
  /// there and how far [q] is outside of it. Null when it is too far away.
  ({CadVec3 point, CadVec3 normal, double distance})? nearest(CadVec3 q) {
    final qx = q.x, qy = q.y, qz = q.z;
    final x = ((qx - _lowX) * _invSize).floor();
    final y = ((qy - _lowY) * _invSize).floor();
    final z = ((qz - _lowZ) * _invSize).floor();
    if (x < 0 || y < 0 || z < 0 || x >= _nx || y >= _ny || z >= _nz) {
      return null;
    }
    final cell = _cells[(z * _ny + y) * _nx + x];
    if (cell == null) return null;
    var best = limit * limit, face = 0.0;
    var found = false;
    var px = 0.0, py = 0.0, pz = 0.0;
    var bnx = 0.0, bny = 0.0, bnz = 0.0;
    var bestDot = 0.0;
    final tris = t, normals = _normals;
    for (var ci = 0; ci < cell.length; ci++) {
      final i = cell[ci];
      final no = i * 3;
      final wnx = normals[no], wny = normals[no + 1], wnz = normals[no + 2];
      final o = i * 9;
      final ax = tris[o], ay = tris[o + 1], az = tris[o + 2];
      final apx = qx - ax, apy = qy - ay, apz = qz - az;
      final planeDist = apx * wnx + apy * wny + apz * wnz;
      final cap = best * (1 + 1e-9) + 1e-18;
      if (planeDist * planeDist > cap) continue;
      final bx = tris[o + 3], by = tris[o + 4], bz = tris[o + 5];
      final cx = tris[o + 6], cy = tris[o + 7], cz = tris[o + 8];
      final abx = bx - ax, aby = by - ay, abz = bz - az;
      final acx = cx - ax, acy = cy - ay, acz = cz - az;
      double onx, ony, onz;
      final d1 = abx * apx + aby * apy + abz * apz;
      final d2 = acx * apx + acy * apy + acz * apz;
      if (d1 <= 0 && d2 <= 0) {
        onx = ax;
        ony = ay;
        onz = az;
      } else {
        final bpx = qx - bx, bpy = qy - by, bpz = qz - bz;
        final d3 = abx * bpx + aby * bpy + abz * bpz;
        final d4 = acx * bpx + acy * bpy + acz * bpz;
        if (d3 >= 0 && d4 <= d3) {
          onx = bx;
          ony = by;
          onz = bz;
        } else {
          final vc = d1 * d4 - d3 * d2;
          if (vc <= 0 && d1 >= 0 && d3 <= 0) {
            final s = d1 / (d1 - d3);
            onx = ax + abx * s;
            ony = ay + aby * s;
            onz = az + abz * s;
          } else {
            final cpx = qx - cx, cpy = qy - cy, cpz = qz - cz;
            final d5 = abx * cpx + aby * cpy + abz * cpz;
            final d6 = acx * cpx + acy * cpy + acz * cpz;
            if (d6 >= 0 && d5 <= d6) {
              onx = cx;
              ony = cy;
              onz = cz;
            } else {
              final vb = d5 * d2 - d1 * d6;
              if (vb <= 0 && d2 >= 0 && d6 <= 0) {
                final s = d2 / (d2 - d6);
                onx = ax + acx * s;
                ony = ay + acy * s;
                onz = az + acz * s;
              } else {
                final va = d3 * d6 - d5 * d4;
                if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) {
                  final s = (d4 - d3) / (d4 - d3 + d5 - d6);
                  onx = bx + (cx - bx) * s;
                  ony = by + (cy - by) * s;
                  onz = bz + (cz - bz) * s;
                } else {
                  final k = 1.0 / (va + vb + vc);
                  final s = vb * k, u = vc * k;
                  onx = ax + abx * s + acx * u;
                  ony = ay + aby * s + acy * u;
                  onz = az + abz * s + acz * u;
                }
              }
            }
          }
        }
      }
      final offX = qx - onx, offY = qy - ony, offZ = qz - onz;
      final far = offX * offX + offY * offY + offZ * offZ;
      if (far > cap) continue;
      final dot = offX * wnx + offY * wny + offZ * wnz;
      final facing = dot < 0 ? -dot : dot;
      if (found && far > best * (1 - 1e-9) && facing <= face) continue;
      best = far;
      face = facing;
      bestDot = dot;
      px = onx;
      py = ony;
      pz = onz;
      bnx = wnx;
      bny = wny;
      bnz = wnz;
      found = true;
    }
    if (!found) return null;
    final side = bestDot < 0 ? -1.0 : 1.0;
    return (
      point: CadVec3(px, py, pz),
      normal: CadVec3(bnx, bny, bnz),
      distance: math.sqrt(best) * side,
    );
  }
}
