import 'package:cad_model/cad_model.dart';

import 'bit_reader.dart';
import 'dwg_reader.dart';
import 'objects.dart';

/// Decodes a RAY or XLINE (spec 20.4.43 and 20.4.44).
CadRay readRay(DwgObject o, CadEntityProps p) => CadRay(
  p,
  start: o.data.read3BD(),
  direction: o.data.read3BD(),
  bothWays: o.type == DwgType.xline,
);

/// Decodes a TOLERANCE (spec 20.4.49).
CadTolerance readTolerance(DwgDrawingBuilder b, DwgObject o, CadEntityProps p) {
  final r = o.data;
  if (o.version.isR13R14) {
    r.readBS();
    r.readBD(); // DIMTXT and DIMGAP, which the style has too
    r.readBD();
  }
  final position = r.read3BD();
  final xAxis = r.read3BD();
  final normal = r.read3BD();
  final text = o.readTV();
  final handle = o.readHandle();
  final style = b.ownDimStyle(o, handle);
  return CadTolerance(
    p,
    text: text,
    position: position,
    xAxis: xAxis,
    normal: normal,
    style: style.name,
    textHeight: style.textHeight * style.scale,
    gap: style.gap * style.scale,
    textStyle: style.textStyle,
    lineColor: style.color(CadDimVar.lineColor),
    textColor: style.color(CadDimVar.textColor),
  );
}

/// Decodes an MLINE (spec 20.4.50).
CadMLine readMLine(DwgDrawingBuilder b, DwgObject o, CadEntityProps p) {
  final r = o.data;
  final scale = r.readBD();
  final justification = r.readRC();
  r.read3BD(); // first vertex again
  final normal = r.read3BD();
  final flags = r.readBS();
  final lines = r.readRC();
  final count = _count(r, r.readBS(), 18);
  final vertices = <CadMLineVertex>[];
  for (var i = 0; i < count; i++) {
    final point = r.read3BD();
    final direction = r.read3BD();
    final miter = r.read3BD();
    final params = <List<double>>[];
    for (var k = 0; k < lines; k++) {
      params.add([
        for (var n = _count(r, r.readBS(), 2); n > 0; n--) r.readBD(),
      ]);
      for (var n = _count(r, r.readBS(), 2); n > 0; n--) {
        r.readBD(); // where the fill is cut
      }
    }
    vertices.add(
      CadMLineVertex(point, direction: direction, miter: miter, params: params),
    );
  }
  return CadMLine(
    p,
    style: b.mlineStyle(o.readHandle()),
    vertices: vertices,
    scale: scale,
    justification: justification,
    // The spec gives 1 for open and 3 for closed: the bits DXF has.
    closed: flags & 2 != 0,
    startCap: flags & 4 == 0,
    endCap: flags & 8 == 0,
    normal: normal,
  );
}

/// Decodes an MLINESTYLE (spec 20.4.73).
CadMLineStyle readMLineStyle(DwgDrawingBuilder b, DwgObject o) {
  final r = o.data;
  final name = o.readTV();
  final description = o.readTV();
  final flags = r.readBS();
  final fill = o.readCmc();
  final start = r.readBD(), end = r.readBD();
  final elements = <CadMLineElement>[];
  for (var n = _count(r, r.readRC(), 4); n > 0; n--) {
    final offset = r.readBD();
    final color = o.readCmc();
    elements.add(
      CadMLineElement(
        offset: offset,
        color: color,
        linetype: o.version.isR2018Plus
            ? b.linetypeRef(o.readHandle())
            : b.linetypeAt(r.readBS()),
      ),
    );
  }
  return CadMLineStyle(
    name,
    description: description,
    // The same bits as in DXF, but for these pairs, which are swapped.
    flags: swapMLineFlags(flags),
    fillColor: fill,
    startAngle: start,
    endAngle: end,
    elements: elements,
  );
}

/// Its own inverse, for both reading and writing the DWG flag word.
int swapMLineFlags(int flags) =>
    _swapped(_swapped(_swapped(flags, 1, 2), 32, 64), 512, 1024);

int _swapped(int flags, int a, int b) =>
    flags & ~(a | b) | (flags & a != 0 ? b : 0) | (flags & b != 0 ? a : 0);

/// Reads a SORTENTSTABLE (spec 20.4.94): the block it is for, and the
/// handles that stand in for those of some entities when they are put in
/// drawing order. Null when it doesn't add up.
(int, Map<int, int>)? readDrawOrder(DwgObject o, bool Function(int) isEntity) {
  final r = o.data;
  final n = _count(r, r.readBL(), 8);
  final ranks = [for (var i = 0; i < n; i++) r.readHandle().value];
  final block = o.readHandle();
  final out = <int, int>{};
  for (final rank in ranks) {
    final entity = o.readHandle();
    // Erased entities can stay listed.
    if (isEntity(entity)) out[entity] = rank;
  }
  return n > 0 && out.isEmpty ? null : (block, out);
}

int _count(BitReader r, int n, int bits) {
  if (n < 0 || n * bits > r.bitsRemaining) {
    throw DwgFormatException('count $n overruns the object');
  }
  return n;
}
