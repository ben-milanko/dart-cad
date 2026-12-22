import 'dart:math' as math;

import 'color.dart';
import 'entities.dart';
import 'geometry.dart';

/// What a multiline looks like, as plain entities.
extension CadMLineParts on CadMLine {
  /// Its fill, lines, joints and caps, bottom one first.
  List<CadEntity> toEntities() {
    if (vertices.length < 2 || style.elements.isEmpty) return const [];
    final out = <CadEntity>[];
    final n = vertices.length;
    // Every element at every vertex.
    final at = [
      for (final v in vertices)
        [
          for (var k = 0; k < style.elements.length; k++)
            v.point + v.miter * _param(v, k, 0),
        ],
    ];
    // Elements from one side to the other.
    final order = [for (var k = 0; k < style.elements.length; k++) k]
      ..sort(
        (a, b) => style.elements[a].offset.compareTo(style.elements[b].offset),
      );
    final low = order.first, high = order.last;
    final segments = closed ? n : n - 1;

    CadEntityProps look(CadColor color, CadLinetypeRef linetype) =>
        props.copyWith(
          color: _own(color) ? color : null,
          linetype: linetype.isByLayer || linetype.isByBlock ? null : linetype,
        );
    CadEntityProps element(int k) =>
        look(style.elements[k].color, style.elements[k].linetype);

    if (style.flags & CadMLineStyle.filled != 0 && low != high) {
      final p = look(style.fillColor, CadLinetypeRef.byLayer);
      for (var i = 0; i < segments; i++) {
        final j = (i + 1) % n;
        out.add(
          CadSolid(
            p,
            corners: [
              for (final c in [
                at[i][low],
                at[j][low],
                at[i][high],
                at[j][high],
              ])
                wcsToOcs(normal, c),
            ],
            normal: normal,
          ),
        );
      }
    }

    for (var k = 0; k < style.elements.length; k++) {
      final p = element(k);
      for (var i = 0; i < segments; i++) {
        final a = at[i][k], b = at[(i + 1) % n][k];
        final length = (b - a).length;
        if (length == 0) continue;
        final along = (b - a) * (1 / length);
        final params = k < vertices[i].params.length
            ? vertices[i].params[k]
            : const <double>[];
        var from = _param(vertices[i], k, 1);
        for (var c = 2; c < params.length; c += 2) {
          if (params[c] > from) {
            out.add(
              CadLine(p, start: a + along * from, end: a + along * params[c]),
            );
          }
          from = c + 1 < params.length ? params[c + 1] : length;
        }
        if (from < length) {
          out.add(CadLine(p, start: a + along * from, end: b));
        }
      }
    }

    if (low == high) return out;
    if (style.flags & CadMLineStyle.joints != 0) {
      for (var i = closed ? 0 : 1; i < (closed ? n : n - 1); i++) {
        out.add(CadLine(element(high), start: at[i][low], end: at[i][high]));
      }
    }
    if (closed) return out;
    void cap(int i, CadVec3 outward, int line, int inner, int arc) {
      final ends = at[i];
      if (style.flags & line != 0) {
        out.add(CadLine(element(high), start: ends[low], end: ends[high]));
      }
      if (style.flags & arc != 0) {
        out.add(_halfCircle(element(high), ends[low], ends[high], outward));
      }
      if (style.flags & inner != 0) {
        for (var a = 1, b = order.length - 2; a < b; a++, b--) {
          out.add(
            _halfCircle(
              element(order[b]),
              ends[order[a]],
              ends[order[b]],
              outward,
            ),
          );
        }
      }
    }

    if (startCap) {
      cap(
        0,
        vertices.first.direction * -1,
        CadMLineStyle.startLine,
        CadMLineStyle.startInnerArcs,
        CadMLineStyle.startArc,
      );
    }
    if (endCap) {
      cap(
        n - 1,
        vertices[n - 1].point - vertices[n - 2].point,
        CadMLineStyle.endLine,
        CadMLineStyle.endInnerArcs,
        CadMLineStyle.endArc,
      );
    }
    return out;
  }

  /// Whether a style's colour says more than the multiline's own.
  static bool _own(CadColor c) => c is CadIndexColor || c is CadTrueColor;

  static double _param(CadMLineVertex v, int element, int i) {
    if (element >= v.params.length) return 0;
    final p = v.params[element];
    return i < p.length ? p[i] : 0;
  }

  /// Half a circle from [a] to [b], on the [outward] side.
  CadArc _halfCircle(CadEntityProps p, CadVec3 a, CadVec3 b, CadVec3 outward) {
    final from = wcsToOcs(normal, a), to = wcsToOcs(normal, b);
    final center = (from + to) * 0.5;
    final r = from - center, out = wcsToOcs(normal, outward);
    final start = math.atan2(r.y, r.x);
    // Counter-clockwise from [a] passes a quarter turn from it first.
    final ccw = -r.y * out.x + r.x * out.y > 0;
    return CadArc(
      p,
      center: center,
      radius: r.length,
      startAngle: ccw ? start : start + math.pi,
      endAngle: ccw ? start + math.pi : start + 2 * math.pi,
      normal: normal,
    );
  }
}
