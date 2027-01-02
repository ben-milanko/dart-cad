import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'acis.dart';
import 'bit_reader.dart';
import 'dwg_reader.dart';
import 'leaders.dart';
import 'multilines.dart';
import 'objects.dart';
import 'proxy_graphics.dart';
import 'solid_history.dart';

/// A decoded entity waiting for its children (vertices, attributes) before
/// it can become model entities.
class DwgEntityRecord {
  DwgEntityRecord(
    this.handle,
    this.type,
    this.typeName,
    this.header,
    this.finish,
  );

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
  _Vertex(
    this.flags,
    this.point, {
    this.bulge = 0,
    this.startWidth = 0,
    this.endWidth = 0,
  });
  final int flags;
  final CadVec3 point;
  final double bulge, startWidth, endWidth;
}

/// Decodes entity objects (spec 20.4) into [DwgEntityRecord]s.
class DwgEntityDecoder {
  DwgEntityDecoder(this.b);

  final DwgDrawingBuilder b;

  /// The handles of the objects that each associative hatch follows, for
  /// each of its loops.
  final hatchSources = Map<CadHatch, List<List<int>>>.identity();

  /// For each viewport cut to a shape, the handle of the object with it.
  final viewportShapes = Map<CadViewport, int>.identity();

  CadEntityProps _props(DwgEntityHeader h) => CadEntityProps(
    layer: b.layerName(h.layer),
    color: h.bookColor == 0 ? h.color : b.bookColor(h.bookColor),
    linetype: switch (h.ltypeFlags) {
      0 => CadLinetypeRef.byLayer,
      1 => CadLinetypeRef.byBlock,
      2 => const CadLinetypeRef.named('Continuous'),
      _ =>
        b.ltypeName(h.ltype) == null
            ? CadLinetypeRef.byLayer
            : CadLinetypeRef.named(b.ltypeName(h.ltype)!),
    },
    linetypeScale: h.ltypeScale,
    lineweight: h.lineweight,
    opacity: h.opacity,
    visible: !h.invisible,
  );

  /// Returns null for entity types that aren't drawn.
  DwgEntityRecord? decode(int handle) {
    final opened = b.open(handle);
    if (opened == null) return null;
    final (o, h) = opened;
    if (h == null) return null;
    // We can use some overrides, but cannot reproduce the original
    // application data on export.
    if (o.hasExtendedData) b.omit('XDATA');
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
        if (o.readBT() != 0) b.simplify(o.typeName);
        final n = o.readBE();
        return single(CadCircle(p, center: c, radius: radius, normal: n));
      case DwgType.arc:
        final c = o.data.read3BD();
        final radius = o.data.readBD();
        if (o.readBT() != 0) b.simplify(o.typeName);
        final n = o.readBE();
        final a0 = o.data.readBD();
        final a1 = o.data.readBD();
        return single(
          CadArc(
            p,
            center: c,
            radius: radius,
            startAngle: a0,
            endAngle: a1,
            normal: n,
          ),
        );
      case DwgType.point:
        return single(CadPoint(p, position: o.data.read3BD()));
      case DwgType.ellipse:
        final c = o.data.read3BD();
        final major = o.data.read3BD();
        final n = o.data.read3BD();
        final ratio = o.data.readBD();
        final s = o.data.readBD();
        final e = o.data.readBD();
        return single(
          CadEllipse(
            p,
            center: c,
            majorAxis: major,
            ratio: ratio,
            startParam: s,
            endParam: e,
            normal: n,
          ),
        );
      case DwgType.solid:
      case DwgType.trace:
        if (o.readBT() != 0) b.simplify(o.typeName);
        final z = o.data.readBD();
        final pts = [
          for (var i = 0; i < 4; i++)
            () {
              final q = o.data.read2RD();
              return CadVec3(q.x, q.y, z);
            }(),
        ];
        return single(CadSolid(p, corners: pts, normal: o.readBE()));
      case DwgType.face3d:
        return single(_face3d(o, p));
      case DwgType.text:
        return single(_text(o, p));
      case DwgType.attrib:
        final t = _text(o, p);
        return rec((_) => const [])..payload = _attribute(t, o);
      case DwgType.mtext:
        return single(_mtext(o, p));
      case DwgType.lwpolyline:
        return single(_lwpolyline(o, p));
      case DwgType.spline:
        return single(_spline(o, p));
      case DwgType.hatch:
        return single(_hatch(o, p));
      case DwgType.viewport:
        return single(_viewport(o, p));
      case DwgType.insert:
      case DwgType.minsert:
      // A table is a reference to the anonymous block (*T) that holds what
      // it looks like, with its cells as data after the INSERT fields.
      case DwgType.table:
        if (o.type == DwgType.table) b.simplify(o.typeName);
        return _insert(o, h, p);
      case DwgType.leader:
        return single(readLeader(b, o, p));
      case DwgType.multileader:
        final leader = readMultiLeader(b, o, p);
        b.simplify(o.typeName);
        return rec((_) => leader.toEntities());
      case DwgType.image:
        return single(readImage(b, o, p));
      case DwgType.wipeout:
        return single(readWipeout(b, o, p));
      case DwgType.ray:
      case DwgType.xline:
        return single(readRay(o, p));
      case DwgType.mline:
        return single(readMLine(b, o, p));
      case DwgType.tolerance:
        return single(readTolerance(b, o, p));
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
          ..payload = _Vertex(
            flags,
            pt,
            bulge: bulge,
            startWidth: sw,
            endWidth: ew,
          );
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
        return rec(
          (self) => [
            CadPolyline(
              p,
              vertices: [
                for (final v in _vertices(self, splined: splineFlags != 0))
                  CadPolylineVertex(v.point.x, v.point.y, z: v.point.z),
              ],
              closed: closed,
              is3d: true,
            ),
          ],
        );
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
        return rec((_) => const []);
      case DwgType.attdef:
        return single(_definition(_text(o, p), o));
    }
    if (DwgType.isDimension(o.type)) {
      // The anonymous *D block holds the rendered dimension in WCS.
      CadDimension e;
      int handle;
      try {
        (e, handle) = readDimension(b, o, p);
      } on DwgFormatException {
        b.simplify(o.typeName);
        // Damaged, but its block may still show it.
        o.readHandle(); // dimstyle
        handle = o.readHandle();
        e = CadDimension(p, kind: CadDimensionKind.linear, points: const []);
      }
      final block = b.blockName(handle);
      if (block == null && e.measurement == null) return null;
      if (block != null) b.dimensionBlocks[e] = block;
      return single(e);
    }
    return _picture(o, h, p) ?? _edges(o, h, p);
  }

  /// An object of a type this reader doesn't know, by the picture stored
  /// with it: a reference to a block of what it draws, so that it is still
  /// one object. Null when it has none.
  DwgEntityRecord? _picture(DwgObject o, DwgEntityHeader h, CadEntityProps p) {
    final bytes = o.picture;
    if (bytes == null) return null;
    // Hidden ones are left out unread: parts keep every sketch they were
    // made from, often many times as many as there are parts.
    if (h.invisible) {
      return DwgEntityRecord(o.handle, o.type, o.typeName, h, (_) => const []);
    }
    final drawn = readProxyGraphics(
      bytes,
      linetype: b.linetypeAt,
      textStyle: b.styleForFont,
      codePage: b.file.textCodePage,
    );
    if (drawn.isEmpty) return null;
    final held = o.typeName == solidWithHistory || o.typeName == solidView
        ? o.data.readBytes(o.data.bitsRemaining ~/ 8)
        : null;
    final view = o.typeName == solidView ? SolidViewPlace.read(held!) : null;
    final block = b.addPicture(
      o.typeName,
      drawn,
      bytes,
      design: o.typeName == solidWithHistory ? held : null,
      view: view,
    );
    return DwgEntityRecord(
      o.handle,
      o.type,
      o.typeName,
      h,
      (_) => [CadInsert(p, block: block, position: view?.at ?? CadVec3.zero)],
    );
  }

  /// The edges of a solid, surface or region, as one object. Null when its
  /// shape isn't in the file, or in a way this doesn't read.
  DwgEntityRecord? _edges(DwgObject o, DwgEntityHeader h, CadEntityProps p) {
    final sab = b.solids[o.handle];
    if (sab == null) return null;
    final edges = h.invisible
        ? const <CadEntity>[]
        : readAcisEdges(
            sab,
            const CadEntityProps(
              color: CadColor.byBlock,
              linetype: CadLinetypeRef.byBlock,
              lineweight: CadLineweight.byBlock,
              opacity: CadOpacity.byBlock,
            ),
          );
    if (edges.isEmpty && !h.invisible) return null;
    return DwgEntityRecord(
      o.handle,
      o.type,
      o.typeName,
      h,
      (_) => [
        if (edges.isNotEmpty)
          CadInsert(
            p,
            block: b.addEdges(o.typeName, edges),
            position: CadVec3.zero,
          ),
      ],
    );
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
      if (r.readBT() != 0) b.simplify(o.typeName);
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
    return CadText(
      p,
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
      normal: normal,
    );
  }

  /// The ATTDEF at [handle] as the attribute it makes, or null.
  CadAttribute? attributeDefinition(int handle) {
    final (o, h) = b.open(handle) ?? (null, null);
    if (o == null || h == null || o.type != DwgType.attdef) return null;
    return _attribute(_text(o, _props(h)), o);
  }

  CadAttributeDefinition _definition(CadText t, DwgObject o) {
    final a = _attribute(t, o);
    // Definitions of several lines embed an MTEXT before the prompt.
    if (a.tag.isEmpty) return CadAttributeDefinition.of(a);
    if (o.version.isR2007Plus) o.data.readBit(); // locked in place
    if (o.version.isR2010Plus) o.data.readRC();
    return CadAttributeDefinition.of(a, prompt: o.readTV());
  }

  /// Reads the ATTRIB fields after the text [t].
  CadAttribute _attribute(CadText t, DwgObject o) {
    final (tag, flags) = _attribTail(o);
    return CadAttribute(
      t.props,
      tag: tag,
      hidden: flags & 1 != 0,
      constant: flags & 2 != 0,
      verify: flags & 4 != 0,
      preset: flags & 8 != 0,
      text: t.text,
      position: t.position,
      alignPoint: t.alignPoint,
      height: t.height,
      rotation: t.rotation,
      widthFactor: t.widthFactor,
      oblique: t.oblique,
      hAlign: t.hAlign,
      vAlign: t.vAlign,
      style: t.style,
      normal: t.normal,
    );
  }

  /// The tag and flags of an ATTRIB.
  (String, int) _attribTail(DwgObject o) {
    final r = o.data;
    if (o.version.isR2010Plus) r.readRC();
    if (o.version.isR2018Plus) {
      final type = r.readRC();
      // Multi-line attributes embed an MTEXT; draw the single-line text only.
      if (type == 2 || type == 4) return ('', 0);
    }
    final tag = o.readTV();
    r.readBS();
    return (tag, r.readRC());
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
    return CadMText(
      p,
      text: text,
      position: ins,
      height: height,
      xAxis: xAxis,
      width: width,
      attachment: attach.clamp(1, 9),
      style: style,
      normal: normal,
    );
  }

  /// The width of an MTEXT's text, which is stored after its layout.
  double mtextExtents(DwgObject o) {
    final r = o.data;
    r.read3BD();
    r.read3BD();
    r.read3BD();
    r.readBD();
    if (o.version.isR2007Plus) r.readBD();
    r.readBD();
    r.readBS();
    r.readBS();
    r.readBD(); // height
    return r.readBD();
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
    // Each vertex takes at least four bits.
    if (n < 0 || n * 4 > r.bitsRemaining) {
      throw DwgFormatException('polyline of $n vertices overruns its object');
    }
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
    return CadPolyline(
      p,
      vertices: [
        for (var i = 0; i < n; i++)
          CadPolylineVertex(
            xs[i],
            ys[i],
            bulge: i < bulges.length ? bulges[i] : 0,
            startWidth: i < widths.length ? widths[i].$1 : constWidth,
            endWidth: i < widths.length ? widths[i].$2 : constWidth,
          ),
      ],
      closed: flag & 512 != 0,
      elevation: elevation,
      constantWidth: constWidth,
      normal: normal,
    );
  }

  CadSpline _spline(DwgObject o, CadEntityProps p) {
    final r = o.data;
    var scenario = r.readBL();
    var closed = false;
    var spacing = CadSplineSpacing.chord;
    if (o.version.isR2013Plus) {
      // From R2013 the stored scenario is stale; the "method: fit points"
      // flag decides whether fit data or control points follow.
      final flags1 = r.readBL();
      final knotParam = r.readBL();
      scenario = (flags1 & 1) != 0 && knotParam != 15 ? 2 : 1;
      closed = flags1 & 4 != 0;
      spacing = switch (knotParam) {
        1 => CadSplineSpacing.squareRoot,
        2 => CadSplineSpacing.uniform,
        _ => CadSplineSpacing.chord,
      };
    }
    final degree = r.readBL();
    CadVec3? startTangent, endTangent;
    var weighted = false;
    var nKnots = 0, nCtrl = 0, nFit = 0;
    if (scenario == 2) {
      r.readBD();
      // Zero when they weren't set.
      startTangent = r.read3BD();
      endTangent = r.read3BD();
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
    return CadSpline(
      p,
      degree: degree,
      knots: knots,
      controlPoints: ctrl,
      weights: weights,
      fitPoints: fit,
      startTangent: startTangent == CadVec3.zero ? null : startTangent,
      endTangent: endTangent == CadVec3.zero ? null : endTangent,
      spacing: spacing,
      closed: closed,
    );
  }

  CadViewport _viewport(DwgObject o, CadEntityProps p) {
    final r = o.data;
    final center = r.read3BD();
    final width = r.readBD();
    final height = r.readBD();
    var target = CadVec3.zero, direction = CadVec3.unitZ, viewCenter = center;
    var twist = 0.0, viewHeight = height;
    // As in DXF group 90: 0x4000 is a locked view, 0x20000 switched off.
    var frozen = 0, status = 0;
    if (o.version.isR2000Plus) {
      target = r.read3BD();
      direction = r.read3BD();
      twist = r.readBD();
      viewHeight = r.readBD();
      r.readBD(); // lens length
      r.readBD(); // front clip
      r.readBD(); // back clip
      r.readBD(); // snap angle
      viewCenter = r.read2RD();
      r.read2RD(); // snap base
      r.read2RD(); // snap spacing
      r.read2RD(); // grid spacing
      r.readBS(); // circle zoom
      if (o.version.isR2007Plus) r.readBS();
      frozen = r.readBL();
      status = r.readBL();
    }
    final frozenLayers = [
      for (var i = 0; i < frozen; i++) b.layerName(o.readHandle()),
    ];
    // The object with the shape the viewport is cut to comes next, a null
    // handle when there is none, and then more from R2007 on.
    final cut = status & 0x10000 != 0;
    final more = o.version.isR2007Plus && o.handles.bitsRemaining >= 5 * 8;
    final shape = cut || more ? o.readHandle() : 0;
    var style = CadViewStyle.wireframe;
    if (more) {
      o.readHandle(); // named and base coordinate systems
      o.readHandle();
      o.readHandle(); // background
      style = b.viewStyle(o.readHandle());
    }
    final viewport = CadViewport(
      p,
      center: center,
      width: width,
      height: height,
      viewCenter: viewCenter,
      viewHeight: viewHeight,
      viewTarget: target,
      viewDirection: direction.length == 0 ? CadVec3.unitZ : direction,
      twist: twist,
      frozenLayers: frozenLayers,
      layerLooks: b.layerLooks[o.handle] ?? const {},
      on: status & 0x20000 == 0,
      locked: status & 0x4000 != 0,
      style: style,
    );
    if (cut) viewportShapes[viewport] = shape;
    return viewport;
  }

  CadHatch _hatch(DwgObject o, CadEntityProps p) {
    final r = o.data;
    var simplified = false;
    if (o.version.isR2004Plus) {
      simplified = r.readBL() != 0; // gradient flag
      r.readBL();
      r.readBD();
      r.readBD();
      r.readBL();
      r.readBD();
      final n = r.readBL();
      for (var i = 0; i < n; i++) {
        r.readBD();
        r.readBS();
        r.readBL();
        r.readRC();
      }
      o.readTV();
    }
    final z = r.readBD();
    final normal = r.read3BD();
    final name = o.readTV();
    final solid = r.readBit();
    final associative = r.readBit();
    final numPaths = r.readBL();
    final loops = <List<CadPolylineVertex>>[];
    final counts = <int>[];
    var pixelSize = false;
    for (var i = 0; i < numPaths; i++) {
      final flag = r.readBL();
      if (flag & 4 != 0) pixelSize = true;
      if (flag & 2 == 0) {
        simplified = true;
        loops.add(_hatchEdges(o));
      } else {
        final bulges = r.readBit();
        r.readBit(); // closed
        final n = r.readBL();
        final loop = <CadPolylineVertex>[];
        for (var k = 0; k < n; k++) {
          final pt = r.read2RD();
          loop.add(
            CadPolylineVertex(pt.x, pt.y, bulge: bulges ? r.readBD() : 0),
          );
        }
        loops.add(loop);
      }
      counts.add(r.readBL());
    }
    r.readBS(); // style
    r.readBS(); // pattern type
    final lines = <CadHatchLine>[];
    if (!solid) {
      r.readBD(); // angle
      r.readBD(); // scale
      r.readBit(); // double
      final n = r.readBS();
      for (var i = 0; i < n; i++) {
        final angle = r.readBD();
        final base = r.read2BD();
        final offset = r.read2BD();
        final nd = r.readBS();
        lines.add(
          CadHatchLine(
            angle: angle,
            base: base,
            offset: offset,
            dashes: [for (var k = 0; k < nd; k++) r.readBD()],
          ),
        );
      }
    }
    if (pixelSize) r.readBD();
    final (sources, seed) = associative && normal.isUnitZ
        ? _hatchLink(o, counts)
        : (null, null);
    if (simplified) b.simplify('HATCH');
    final hatch = CadHatch(
      p,
      loops: loops,
      solid: solid,
      pattern: name,
      patternLines: lines,
      elevation: z,
      normal: normal,
      seed: seed,
    );
    if (sources != null) hatchSources[hatch] = sources;
    return hatch;
  }

  /// The end of a hatch: the points picked to make it, and in the handle
  /// stream the objects around it, [counts] of them for each loop. Nothing
  /// if that is damaged, as the hatch can be drawn without.
  (List<List<int>>?, CadVec3?) _hatchLink(DwgObject o, List<int> counts) {
    try {
      CadVec3? seed;
      final n = o.data.readBL();
      // Often on a corner in real files, or where the hatch was before it
      // was moved, so not to be relied on.
      for (var i = 0; i < n; i++) {
        final at = o.data.read2RD();
        seed ??= at;
      }
      return (
        [
          for (final c in counts) [for (var i = 0; i < c; i++) o.readHandle()],
        ],
        seed,
      );
    } on DwgFormatException {
      return (null, null);
    }
  }

  /// An edge-defined hatch boundary, as one loop.
  List<CadPolylineVertex> _hatchEdges(DwgObject o) {
    final r = o.data;
    final out = CadHatchPath();
    final add = out.add;
    void arc(CadVec3 c, double rx, double ry, double turn) {
      final a0 = r.readBD(), a1 = r.readBD();
      if (!(a1 - a0).isFinite) throw DwgFormatException('hatch arc angle');
      out.addArc(c.x, c.y, rx, ry, turn, a0, a1, ccw: r.readBit());
    }

    final n = r.readBL();
    for (var i = 0; i < n; i++) {
      switch (r.readRC()) {
        case 1:
          final a = r.read2RD(), b = r.read2RD();
          add(a.x, a.y);
          add(b.x, b.y);
        case 2:
          final c = r.read2RD();
          final radius = r.readBD();
          arc(c, radius, radius, 0);
        case 3:
          final c = r.read2RD();
          final major = r.read2RD();
          final ratio = r.readBD();
          arc(
            c,
            major.length,
            major.length * ratio,
            math.atan2(major.y, major.x),
          );
        case 4:
          final degree = r.readBL();
          final rational = r.readBit();
          r.readBit(); // periodic
          final nk = r.readBL();
          final nc = r.readBL();
          final knots = [for (var k = 0; k < nk; k++) r.readBD()];
          final ctrl = <CadVec3>[];
          final weights = <double>[];
          for (var k = 0; k < nc; k++) {
            ctrl.add(r.read2RD());
            if (rational) weights.add(r.readBD());
          }
          var fit = <CadVec3>[];
          if (o.version.isR2010Plus) {
            final nf = r.readBL();
            fit = [for (var k = 0; k < nf; k++) r.read2RD()];
            if (nf > 0) {
              r.read2RD();
              r.read2RD();
            }
          }
          for (final pt in _evalSpline(degree, knots, ctrl, weights, fit)) {
            add(pt.x, pt.y);
          }
        default:
          throw DwgFormatException('unknown hatch edge type');
      }
    }
    return out.vertices;
  }

  /// Samples a spline edge (de Boor); falls back to its control polygon.
  static List<CadVec3> _evalSpline(
    int p,
    List<double> knots,
    List<CadVec3> ctrl,
    List<double> w,
    List<CadVec3> fit,
  ) {
    final n = ctrl.length;
    if (n < 2 || knots.length != n + p + 1 || p < 1) {
      return fit.isNotEmpty ? fit : ctrl;
    }
    final t0 = knots[p], t1 = knots[n];
    final samples = (n * 8).clamp(8, 400);
    final out = <CadVec3>[];
    for (var s = 0; s <= samples; s++) {
      final t = t0 + (t1 - t0) * s / samples;
      var k = p;
      while (k < n - 1 && t >= knots[k + 1]) {
        k++;
      }
      final dx = <double>[], dy = <double>[], dw = <double>[];
      for (var j = 0; j <= p; j++) {
        final idx = j + k - p;
        final wt = w.length == n ? w[idx] : 1.0;
        dx.add(ctrl[idx].x * wt);
        dy.add(ctrl[idx].y * wt);
        dw.add(wt);
      }
      for (var rr = 1; rr <= p; rr++) {
        for (var j = p; j >= rr; j--) {
          final i = j + k - p;
          final den = knots[i + p - rr + 1] - knots[i];
          final a = den.abs() < 1e-12 ? 0.0 : (t - knots[i]) / den;
          dx[j] = (1 - a) * dx[j - 1] + a * dx[j];
          dy[j] = (1 - a) * dy[j - 1] + a * dy[j];
          dw[j] = (1 - a) * dw[j - 1] + a * dw[j];
        }
      }
      final ww = dw[p] == 0 ? 1.0 : dw[p];
      out.add(CadVec3(dx[p] / ww, dy[p] / ww));
    }
    return out;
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
        CadInsert(
          p,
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
              if (c.payload case final CadAttribute a) a,
          ],
        ),
      ];
    });
  }

  DwgEntityRecord _polyline2d(
    DwgObject o,
    DwgEntityHeader h,
    CadEntityProps p,
  ) {
    final r = o.data;
    final flags = r.readBS();
    r.readBS(); // curve type
    final sw = r.readBD();
    final ew = r.readBD();
    if (o.readBT() != 0) b.simplify(o.typeName);
    final elevation = r.readBD();
    final normal = o.readBE();
    return DwgEntityRecord(o.handle, o.type, o.typeName, h, (self) {
      final verts = _vertices(self, splined: flags & 4 != 0);
      return [
        CadPolyline(
          p,
          vertices: [
            for (final v in verts)
              CadPolylineVertex(
                v.point.x,
                v.point.y,
                bulge: v.bulge,
                startWidth: v.startWidth == 0 ? sw : v.startWidth,
                endWidth: v.endWidth == 0 ? ew : v.endWidth,
              ),
          ],
          closed: flags & 1 != 0,
          elevation: elevation,
          normal: normal,
        ),
      ];
    });
  }

  /// Vertices of an old-style polyline, skipping spline frame points (and,
  /// for splined polylines, the original control vertices).
  List<_Vertex> _vertices(DwgEntityRecord self, {required bool splined}) => [
    for (final c in self.children)
      if (c.payload case _Vertex v
          when v.flags & 16 == 0 && (!splined || v.flags & 8 != 0))
        v,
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
    DwgEntityRecord self,
    CadEntityProps p,
    int flags,
    int m,
    int n,
  ) {
    final pts = [
      for (final c in self.children)
        if (c.payload case _Vertex v) v.point,
    ];
    if (m <= 0 || n <= 0 || pts.length < m * n) return const [];
    CadPolylineVertex vx(CadVec3 q) => CadPolylineVertex(q.x, q.y, z: q.z);
    return [
      for (var i = 0; i < m; i++)
        CadPolyline(
          p,
          vertices: [for (var j = 0; j < n; j++) vx(pts[i * n + j])],
          closed: flags & 32 != 0,
          is3d: true,
        ),
      for (var j = 0; j < n; j++)
        CadPolyline(
          p,
          vertices: [for (var i = 0; i < m; i++) vx(pts[i * n + j])],
          closed: flags & 1 != 0,
          is3d: true,
        ),
    ];
  }
}
