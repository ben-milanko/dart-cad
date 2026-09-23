import 'package:cad_model/cad_model.dart';

import 'dwg_reader.dart';
import 'objects.dart';

/// A decoded entity waiting for its children (vertices, attributes) before
/// it can become model entities.
class DwgEntityRecord {
  DwgEntityRecord(
      this.handle, this.type, this.typeName, this.header, this.finish);

  final int handle;
  final int type;
  final String typeName;
  final DwgEntityHeader header;
  final List<DwgEntityRecord> children = [];

  /// Produces the model entities once children are attached.
  final List<CadEntity> Function(DwgEntityRecord self) finish;

  /// Set on vertex/attribute records so parents can read them.
  Object? payload;
}

class _Vertex {
  _Vertex(this.flags, this.point,
      {this.bulge = 0, this.startWidth = 0, this.endWidth = 0});
  final int flags;
  final CadVec3 point;
  final double bulge, startWidth, endWidth;
}

class _Attrib {
  _Attrib(this.text, this.invisible);
  final CadText text;
  final bool invisible;
}

/// Decodes entity objects (spec 20.4) into [DwgEntityRecord]s.
class DwgEntityDecoder {
  DwgEntityDecoder(this.b);

  final DwgDrawingBuilder b;

  CadEntityProps _props(DwgEntityHeader h) => CadEntityProps(
        layer: b.layerName(h.layer),
        color: h.color,
        linetype: switch (h.ltypeFlags) {
          0 => CadLinetypeRef.byLayer,
          1 => CadLinetypeRef.byBlock,
          2 => const CadLinetypeRef.named('Continuous'),
          _ => b.ltypeName(h.ltype) == null
              ? CadLinetypeRef.byLayer
              : CadLinetypeRef.named(b.ltypeName(h.ltype)!),
        },
        linetypeScale: h.ltypeScale,
        lineweight: h.lineweight,
        visible: !h.invisible,
      );

  /// Returns null for entity types that aren't drawn.
  DwgEntityRecord? decode(int handle) {
    final opened = b.open(handle);
    if (opened == null) return null;
    final (o, h) = opened;
    if (h == null) return null;
    final p = _props(h);
    DwgEntityRecord rec(List<CadEntity> Function(DwgEntityRecord) f) =>
        DwgEntityRecord(o.handle, o.type, o.typeName, h, f);
    DwgEntityRecord single(CadEntity e) => rec((_) => [e]);

    switch (o.type) {
      case DwgType.line:
        return single(_line(o, p));
      case DwgType.circle:
        final c = o.data.read3BD();
        final radius = o.data.readBD();
        o.readBT();
        final n = o.readBE();
        return single(CadCircle(p, center: c, radius: radius, normal: n));
      case DwgType.arc:
        final c = o.data.read3BD();
        final radius = o.data.readBD();
        o.readBT();
        final n = o.readBE();
        final a0 = o.data.readBD();
        final a1 = o.data.readBD();
        return single(CadArc(p,
            center: c,
            radius: radius,
            startAngle: a0,
            endAngle: a1,
            normal: n));
      case DwgType.point:
        return single(CadPoint(p, position: o.data.read3BD()));
      case DwgType.ellipse:
        final c = o.data.read3BD();
        final major = o.data.read3BD();
        final n = o.data.read3BD();
        final ratio = o.data.readBD();
        final s = o.data.readBD();
        final e = o.data.readBD();
        return single(CadEllipse(p,
            center: c,
            majorAxis: major,
            ratio: ratio,
            startParam: s,
            endParam: e,
            normal: n));
      case DwgType.solid:
      case DwgType.trace:
        o.readBT();
        final z = o.data.readBD();
        final pts = [
          for (var i = 0; i < 4; i++)
            () {
              final q = o.data.read2RD();
              return CadVec3(q.x, q.y, z);
            }()
        ];
        return single(CadSolid(p, corners: pts, normal: o.readBE()));
      case DwgType.face3d:
        return single(_face3d(o, p));
      case DwgType.text:
        return single(_text(o, p));
      case DwgType.attrib:
        final t = _text(o, p);
        final invisible = _attribTail(o);
        return rec((_) => const [])..payload = _Attrib(t, invisible);
      case DwgType.mtext:
        return single(_mtext(o, p));
      case DwgType.lwpolyline:
        return single(_lwpolyline(o, p));
      case DwgType.spline:
        return single(_spline(o, p));
      case DwgType.insert:
      case DwgType.minsert:
        return _insert(o, h, p);
      case DwgType.vertex2d:
        final flags = o.data.readRC();
        final pt = o.data.read3BD();
        var sw = o.data.readBD();
        double ew;
        if (sw < 0) {
          sw = -sw;
          ew = sw;
        } else {
          ew = o.data.readBD();
        }
        final bulge = o.data.readBD();
        return rec((_) => const [])
          ..payload =
              _Vertex(flags, pt, bulge: bulge, startWidth: sw, endWidth: ew);
      case DwgType.vertex3d:
      case DwgType.vertexMesh:
      case DwgType.vertexPface:
        final flags = o.data.readRC();
        return rec((_) => const [])..payload = _Vertex(flags, o.data.read3BD());
      case DwgType.vertexPfaceFace:
        final idx = [for (var i = 0; i < 4; i++) o.data.readBS().toSigned(16)];
        return rec((_) => const [])..payload = idx;
      case DwgType.polyline2d:
        return _polyline2d(o, h, p);
      case DwgType.polyline3d:
        final splineFlags = o.data.readRC();
        final closed = o.data.readRC() & 1 != 0;
        return rec((self) => [
              CadPolyline(p,
                  vertices: [
                    for (final v in _vertices(self, splined: splineFlags != 0))
                      CadPolylineVertex(v.point.x, v.point.y, z: v.point.z)
                  ],
                  closed: closed,
                  is3d: true)
            ]);
      case DwgType.polylinePface:
        return rec((self) => _pface(self, p));
      case DwgType.polylineMesh:
        final flags = o.data.readBS();
        o.data.readBS();
        final m = o.data.readBS();
        final n = o.data.readBS();
        return rec((self) => _mesh(self, p, flags, m, n));
      case DwgType.seqend:
      case DwgType.block:
      case DwgType.endblk:
      case DwgType.attdef:
        return rec((_) => const []);
    }
    if (DwgType.isDimension(o.type)) {
      // The anonymous *D block holds the rendered dimension in WCS.
      o.readHandle(); // dimstyle
      final block = b.blockName(o.readHandle());
      if (block == null) return null;
      return single(CadInsert(p, block: block, position: CadVec3.zero));
    }
    return null;
  }

  CadLine _line(DwgObject o, CadEntityProps p) {
    final r = o.data;
    if (o.version.isR13R14) {
      return CadLine(p, start: r.read3BD(), end: r.read3BD());
    }
    final zZero = r.readBit();
    final x1 = r.readRD();
    final x2 = r.readDD(x1);
    final y1 = r.readRD();
    final y2 = r.readDD(y1);
    var z1 = 0.0, z2 = 0.0;
    if (!zZero) {
      z1 = r.readRD();
      z2 = r.readDD(z1);
    }
    return CadLine(p, start: CadVec3(x1, y1, z1), end: CadVec3(x2, y2, z2));
  }

  CadFace _face3d(DwgObject o, CadEntityProps p) {
    final r = o.data;
    if (o.version.isR13R14) {
      final c = [for (var i = 0; i < 4; i++) r.read3BD()];
      return CadFace(p, corners: c, hiddenEdges: r.readBS());
    }
    final noFlags = r.readBit();
    final zZero = r.readBit();
    final x = r.readRD(), y = r.readRD();
    final z = zZero ? 0.0 : r.readRD();
    final c = [CadVec3(x, y, z)];
    for (var i = 1; i < 4; i++) {
      final prev = c[i - 1];
      c.add(CadVec3(r.readDD(prev.x), r.readDD(prev.y), r.readDD(prev.z)));
    }
    return CadFace(p, corners: c, hiddenEdges: noFlags ? 0 : r.readBS());
  }

  CadText _text(DwgObject o, CadEntityProps p) {
    final r = o.data;
    double elevation = 0, oblique = 0, rotation = 0, width = 1;
    CadVec3 ins, align;
    CadVec3 normal;
    double height;
    String text;
    int h = 0, v = 0;
    if (o.version.isR13R14) {
      elevation = r.readBD();
      ins = r.read2RD();
      align = r.read2RD();
      normal = r.read3BD();
      r.readBD();
      oblique = r.readBD();
      rotation = r.readBD();
      height = r.readBD();
      width = r.readBD();
      text = o.readTV();
      r.readBS();
      h = r.readBS();
      v = r.readBS();
    } else {
      final f = r.readRC();
      if (f & 0x01 == 0) elevation = r.readRD();
      ins = r.read2RD();
      align = ins;
      if (f & 0x02 == 0) {
        align = CadVec3(r.readDD(ins.x), r.readDD(ins.y));
      }
      normal = r.readBE();
      r.readBT();
      if (f & 0x04 == 0) oblique = r.readRD();
      if (f & 0x08 == 0) rotation = r.readRD();
      height = r.readRD();
      if (f & 0x10 == 0) width = r.readRD();
      text = o.readTV();
      if (f & 0x20 == 0) r.readBS();
      if (f & 0x40 == 0) h = r.readBS();
      if (f & 0x80 == 0) v = r.readBS();
    }
    final style = b.styleName(o.readHandle());
    return CadText(p,
        text: text,
        position: CadVec3(ins.x, ins.y, elevation),
        alignPoint: CadVec3(align.x, align.y, elevation),
        height: height,
        rotation: rotation,
        widthFactor: width == 0 ? 1 : width,
        oblique: oblique,
        hAlign: CadTextHAlign.values[h.clamp(0, 5)],
        vAlign: CadTextVAlign.values[v.clamp(0, 3)],
        style: style,
        normal: normal);
  }

  /// Reads the ATTRIB fields after the text; returns the invisible flag.
  bool _attribTail(DwgObject o) {
    final r = o.data;
    if (o.version.isR2010Plus) r.readRC();
    if (o.version.isR2018Plus) {
      final type = r.readRC();
      // Multi-line attributes embed an MTEXT; draw the single-line text only.
      if (type == 2 || type == 4) return false;
    }
    o.readTV(); // tag
    r.readBS();
    return r.readRC() & 1 != 0;
  }

  CadMText _mtext(DwgObject o, CadEntityProps p) {
    final r = o.data;
    final ins = r.read3BD();
    final normal = r.read3BD();
    final xAxis = r.read3BD();
    final width = r.readBD();
    if (o.version.isR2007Plus) r.readBD();
    final height = r.readBD();
    final attach = r.readBS();
    r.readBS(); // drawing direction
    r.readBD();
    r.readBD();
    final text = o.readTV();
    final style = b.styleName(o.readHandle());
    return CadMText(p,
        text: text,
        position: ins,
        height: height,
        xAxis: xAxis,
        width: width,
        attachment: attach.clamp(1, 9),
        style: style,
        normal: normal);
  }

  CadPolyline _lwpolyline(DwgObject o, CadEntityProps p) {
    final r = o.data;
    final flag = r.readBS();
    var constWidth = 0.0, elevation = 0.0;
    var normal = CadVec3.unitZ;
    if (flag & 4 != 0) constWidth = r.readBD();
    if (flag & 8 != 0) elevation = r.readBD();
    if (flag & 2 != 0) r.readBD();
    if (flag & 1 != 0) normal = r.read3BD();
    final n = r.readBL();
    final nBulges = flag & 16 != 0 ? r.readBL() : 0;
    final nIds = o.version.isR2010Plus && flag & 1024 != 0 ? r.readBL() : 0;
    final nWidths = flag & 32 != 0 ? r.readBL() : 0;
    final xs = List<double>.filled(n, 0), ys = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      if (o.version.isR13R14 || i == 0) {
        xs[i] = r.readRD();
        ys[i] = r.readRD();
      } else {
        xs[i] = r.readDD(xs[i - 1]);
        ys[i] = r.readDD(ys[i - 1]);
      }
    }
    final bulges = [for (var i = 0; i < nBulges; i++) r.readBD()];
    for (var i = 0; i < nIds; i++) {
      r.readBL();
    }
    final widths = [for (var i = 0; i < nWidths; i++) (r.readBD(), r.readBD())];
    return CadPolyline(p,
        vertices: [
          for (var i = 0; i < n; i++)
            CadPolylineVertex(xs[i], ys[i],
                bulge: i < bulges.length ? bulges[i] : 0,
                startWidth: i < widths.length ? widths[i].$1 : constWidth,
                endWidth: i < widths.length ? widths[i].$2 : constWidth)
        ],
        closed: flag & 512 != 0,
        elevation: elevation,
        constantWidth: constWidth,
        normal: normal);
  }

  CadSpline _spline(DwgObject o, CadEntityProps p) {
    final r = o.data;
    var scenario = r.readBL();
    if (o.version.isR2013Plus) {
      // From R2013 the stored scenario is stale; the "method: fit points"
      // flag decides whether fit data or control points follow.
      final flags1 = r.readBL();
      final knotParam = r.readBL();
      scenario = (flags1 & 1) != 0 && knotParam != 15 ? 2 : 1;
    }
    final degree = r.readBL();
    var closed = false;
    var weighted = false;
    var nKnots = 0, nCtrl = 0, nFit = 0;
    if (scenario == 2) {
      r.readBD();
      r.read3BD();
      r.read3BD();
      nFit = r.readBL();
    } else {
      r.readBit(); // rational
      closed = r.readBit();
      r.readBit(); // periodic
      r.readBD();
      r.readBD();
      nKnots = r.readBL();
      nCtrl = r.readBL();
      weighted = r.readBit();
    }
    final knots = [for (var i = 0; i < nKnots; i++) r.readBD()];
    final ctrl = <CadVec3>[];
    final weights = <double>[];
    for (var i = 0; i < nCtrl; i++) {
      ctrl.add(r.read3BD());
      if (weighted) weights.add(r.readBD());
    }
    final fit = [for (var i = 0; i < nFit; i++) r.read3BD()];
    return CadSpline(p,
        degree: degree,
        knots: knots,
        controlPoints: ctrl,
        weights: weights,
        fitPoints: fit,
        closed: closed);
  }

  DwgEntityRecord _insert(DwgObject o, DwgEntityHeader h, CadEntityProps p) {
    final r = o.data;
    final pos = r.read3BD();
    CadVec3 scale;
    if (o.version.isR13R14) {
      scale = r.read3BD();
    } else {
      switch (r.readBB()) {
        case 3:
          scale = const CadVec3(1, 1, 1);
        case 1:
          scale = CadVec3(1, r.readDD(1), r.readDD(1));
        case 2:
          final x = r.readRD();
          scale = CadVec3(x, x, x);
        default:
          final x = r.readRD();
          scale = CadVec3(x, r.readDD(x), r.readDD(x));
      }
    }
    final rotation = r.readBD();
    final normal = r.read3BD();
    final hasAttribs = r.readBit();
    if (o.version.isR2004Plus && hasAttribs) r.readBL();
    var cols = 1, rows = 1;
    var colSp = 0.0, rowSp = 0.0;
    if (o.type == DwgType.minsert) {
      cols = r.readBS();
      rows = r.readBS();
      colSp = r.readBD();
      rowSp = r.readBD();
    }
    final block = b.blockName(o.readHandle()) ?? '';
    return DwgEntityRecord(o.handle, o.type, o.typeName, h, (self) {
      if (block.isEmpty) return const [];
      return [
        CadInsert(p,
            block: block,
            position: pos,
            scale: scale,
            rotation: rotation,
            columns: cols,
            rows: rows,
            columnSpacing: colSp,
            rowSpacing: rowSp,
            normal: normal,
            attributes: [
              for (final c in self.children)
                if (c.payload case _Attrib a when !a.invisible) a.text
            ])
      ];
    });
  }

  DwgEntityRecord _polyline2d(
      DwgObject o, DwgEntityHeader h, CadEntityProps p) {
    final r = o.data;
    final flags = r.readBS();
    r.readBS(); // curve type
    final sw = r.readBD();
    final ew = r.readBD();
    o.readBT();
    final elevation = r.readBD();
    final normal = o.readBE();
    return DwgEntityRecord(o.handle, o.type, o.typeName, h, (self) {
      final verts = _vertices(self, splined: flags & 4 != 0);
      return [
        CadPolyline(p,
            vertices: [
              for (final v in verts)
                CadPolylineVertex(v.point.x, v.point.y,
                    bulge: v.bulge,
                    startWidth: v.startWidth == 0 ? sw : v.startWidth,
                    endWidth: v.endWidth == 0 ? ew : v.endWidth)
            ],
            closed: flags & 1 != 0,
            elevation: elevation,
            normal: normal)
      ];
    });
  }

  /// Vertices of an old-style polyline, skipping spline frame points (and,
  /// for splined polylines, the original control vertices).
  List<_Vertex> _vertices(DwgEntityRecord self, {required bool splined}) => [
        for (final c in self.children)
          if (c.payload case _Vertex v
              when v.flags & 16 == 0 && (!splined || v.flags & 8 != 0))
            v
      ];

  List<CadEntity> _pface(DwgEntityRecord self, CadEntityProps p) {
    final verts = <CadVec3>[];
    final faces = <List<int>>[];
    for (final c in self.children) {
      switch (c.payload) {
        case _Vertex v:
          verts.add(v.point);
        case List<int> f:
          faces.add(f);
      }
    }
    final out = <CadEntity>[];
    for (final f in faces) {
      final idx = f.where((i) => i != 0).toList();
      if (idx.length < 3) continue;
      CadVec3? at(int i) {
        final k = i.abs() - 1;
        return k >= 0 && k < verts.length ? verts[k] : null;
      }

      final pts = [for (final i in idx) at(i)];
      if (pts.contains(null)) continue;
      final corners = pts.cast<CadVec3>().toList();
      while (corners.length < 4) {
        corners.add(corners.last);
      }
      var hidden = 0;
      for (var e = 0; e < idx.length; e++) {
        if (idx[e] < 0) hidden |= 1 << e;
      }
      out.add(CadFace(p, corners: corners, hiddenEdges: hidden));
    }
    return out;
  }

  List<CadEntity> _mesh(
      DwgEntityRecord self, CadEntityProps p, int flags, int m, int n) {
    final pts = [
      for (final c in self.children)
        if (c.payload case _Vertex v) v.point
    ];
    if (m <= 0 || n <= 0 || pts.length < m * n) return const [];
    CadPolylineVertex vx(CadVec3 q) => CadPolylineVertex(q.x, q.y, z: q.z);
    return [
      for (var i = 0; i < m; i++)
        CadPolyline(p,
            vertices: [for (var j = 0; j < n; j++) vx(pts[i * n + j])],
            closed: flags & 32 != 0,
            is3d: true),
      for (var j = 0; j < n; j++)
        CadPolyline(p,
            vertices: [for (var i = 0; i < m; i++) vx(pts[i * n + j])],
            closed: flags & 1 != 0,
            is3d: true),
    ];
  }
}
