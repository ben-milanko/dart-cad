import 'package:cad_model/cad_model.dart';

import 'bit_reader.dart';
import 'dwg_file.dart';
import 'dwg_reader.dart';
import 'objects.dart';

/// Reads a DIMSTYLE table record after its name: its values by DXF group
/// code. Text styles and blocks are handles still.
Map<int, Object> readDimStyle(DwgObject o) {
  final r = o.data;
  final v = o.version;
  final out = <int, Object>{};
  void bits(List<int> codes) {
    for (final c in codes) {
      out[c] = r.readBit() ? 1 : 0;
    }
  }

  void bytes(List<int> codes) {
    for (final c in codes) {
      out[c] = r.readRC();
    }
  }

  void shorts(List<int> codes) {
    for (final c in codes) {
      out[c] = r.readBS().toSigned(16);
    }
  }

  void reals(List<int> codes) {
    for (final c in codes) {
      out[c] = r.readBD();
    }
  }

  // DIMSCALE ... DIMTM, and DIMCEN ... DIMGAP after DIMTXT.
  const sizes = [40, 41, 42, 43, 44, 45, 46, 47, 48];
  const more = [140, 141, 142, 143, 144, 145, 146, 147];

  if (v.isR13R14) {
    bits(const [71, 72, 73, 74, 75, 76, 170, 172, 173, 174, 175]);
    bytes(const [171, 78]);
    bits(const [281, 282]);
    bytes(const [283, 280, 289]); // DIMTOLJ, DIMJUST, DIMFIT
    bits(const [288]);
    bytes(const [284, 285, 286, 77]); // DIMTZIN ... DIMALTTZ, DIMTAD
    final units = r.readBS(); // DIMUNIT: also how fractions stack
    out[CadDimVar.lengthUnit] = switch (units) {
      6 => 4,
      7 => 5,
      8 => 6,
      _ => units,
    };
    shorts(const [275, 271, 272, 273, 274]);
    reals([...sizes, ...more]);
    try {
      for (final c in const [3, 4, 342, 343, 344]) {
        out[c] = o.readTV();
      }
      for (final c in const [176, 177, 178]) {
        out[c] = o.readCmc();
      }
    } on DwgFormatException {
      // Kept as far as it was read.
    }
    return out;
  }
  out[3] = o.readTV();
  out[4] = o.readTV();
  reals(sizes);
  if (v.isR2007Plus) {
    r.readBD(); // DIMFXL
    r.readBD(); // DIMJOGANG
    r.readBS(); // DIMTFILL
    o.readCmc(); // DIMTFILLCLR
  }
  bits(const [71, 72, 73, 74, 75, 76]);
  shorts(const [77, 78, 79]);
  if (v.isR2007Plus) r.readBS(); // DIMARCSYM
  reals([...more, 148]); // to DIMALTRND
  bits(const [170]);
  shorts(const [171]);
  bits(const [172, 173, 174, 175]);
  for (final c in const [176, 177, 178]) {
    out[c] = o.readCmc();
  }
  // Leaders need no more than this and the handles, so a record cut short
  // here still gives them their look.
  try {
    shorts(const [179, 271, 272, 273, 274, 275, 276, 277, 278, 279, 280]);
    bits(const [281, 282]);
    shorts(const [283, 284, 285, 286]);
    bits(const [288]);
    shorts(const [289]);
    if (v.isR2007Plus) r.readBit(); // DIMFXLON
    if (v.isR2010Plus) {
      r.readBit(); // DIMTXTDIRECTION
      r.readBD(); // DIMALTMZF
      o.readTV(); // DIMALTMZS
      r.readBD(); // DIMMZF
      o.readTV(); // DIMMZS
    }
    shorts(const [371, 372]);
  } on DwgFormatException {
    // Kept as far as it was read.
  }
  o.readHandle(); // xref block
  for (var c = CadDimVar.textStyle; c <= CadDimVar.block2; c++) {
    // DIMTXSTY, DIMLDRBLK, DIMBLK ... DIMBLK2
    if (o.handles.bitsRemaining >= 8) out[c] = o.readHandle();
  }
  return out;
}

/// Decodes a DIMENSION (spec 20.4.22 on) and the handle of the block that
/// holds what it looks like.
(CadDimension, int) readDimension(
  DwgDrawingBuilder b,
  DwgObject o,
  CadEntityProps p,
) {
  final r = o.data;
  final v = o.version;
  if (v.isR2010Plus) r.readRC(); // class version
  final normal = r.read3BD();
  final middle = r.read2RD();
  final elevation = r.readBD();
  final flags = r.readRC();
  final text = o.readTV();
  final textRotation = r.readBD();
  final horizontal = r.readBD();
  r.read3BD(); // block scale
  r.readBD(); // block rotation
  if (v.isR2000Plus) {
    r.readBS(); // attachment
    r.readBS(); // line spacing
    r.readBD();
    r.readBD(); // the measurement
  }
  if (v.isR2007Plus) {
    r.readBit();
    r.readBit(); // arrowheads turned round
    r.readBit();
  }
  r.read2RD(); // block position

  final kind = switch (o.type) {
    DwgType.dimOrdinate => CadDimensionKind.ordinate,
    DwgType.dimLinear => CadDimensionKind.linear,
    DwgType.dimAligned => CadDimensionKind.aligned,
    DwgType.dimAng3pt => CadDimensionKind.angularPoints,
    DwgType.dimAng2ln => CadDimensionKind.angularLines,
    DwgType.dimRadius => CadDimensionKind.radius,
    _ => CadDimensionKind.diameter,
  };
  var angle = 0.0, oblique = 0.0, leaderLength = 0.0;
  var alongX = false;
  final List<CadVec3> points;
  switch (kind) {
    case CadDimensionKind.linear || CadDimensionKind.aligned:
      points = [r.read3BD(), r.read3BD(), r.read3BD()];
      oblique = r.readBD();
      if (kind == CadDimensionKind.linear) angle = r.readBD();
    case CadDimensionKind.ordinate:
      points = [r.read3BD(), r.read3BD(), r.read3BD()];
      alongX = r.readRC() & 1 != 0;
    case CadDimensionKind.angularPoints:
      final arc = r.read3BD(), first = r.read3BD(), second = r.read3BD();
      points = [r.read3BD(), first, second, arc];
    case CadDimensionKind.angularLines:
      final arc = r.read2RD();
      points = [
        r.read3BD(),
        r.read3BD(),
        r.read3BD(),
        r.read3BD(),
        ocsToWcs(normal, CadVec3(arc.x, arc.y, elevation)),
      ];
    case CadDimensionKind.radius || CadDimensionKind.diameter:
      points = [r.read3BD(), r.read3BD()];
      leaderLength = r.readBD();
  }
  final style = o.readHandle();
  final block = o.readHandle();
  return (
    CadDimension(
      p,
      kind: kind,
      points: points,
      angle: angle,
      oblique: oblique,
      text: text,
      textPosition: ocsToWcs(normal, CadVec3(middle.x, middle.y, elevation)),
      // Bit 0 is the opposite of DXF's 128.
      textMoved: flags & 1 == 0,
      textRotation: textRotation,
      // Stored as the turn from the user's X axis to the object's.
      horizontal: -horizontal,
      alongX: alongX,
      leaderLength: leaderLength,
      style: b.ownDimStyle(o, style),
      normal: normal,
    ),
    block,
  );
}

/// Decodes a LEADER (spec 20.4.47).
CadLeader readLeader(DwgDrawingBuilder b, DwgObject o, CadEntityProps p) {
  final r = o.data;
  final v = o.version;
  r.readBit();
  final annotation = r.readBS();
  final splined = r.readBS() == 1;
  final points = [
    for (var i = 0, n = _count(r, r.readBL(), 6); i < n; i++) r.read3BD(),
  ];
  r.read3BD(); // origin
  final normal = r.read3BD();
  final xAxis = r.read3BD();
  r.read3BD(); // offset to the block insertion point
  if (v != DwgVersion.r13) r.read3BD(); // offset to the annotation
  if (v.isR13R14) r.readBD(); // DIMGAP
  var width = 0.0;
  if (!v.isR2010Plus) {
    r.readBD(); // annotation height
    width = r.readBD();
  }
  final backwards = r.readBit();
  final arrow = r.readBit();
  final note = o.readHandle();
  // Later releases leave the size to the note itself.
  if (v.isR2010Plus && annotation == 0) width = b.mtextWidth(note);
  final styleHandle = o.readHandle();
  final style = b.ownDimStyle(o, styleHandle);
  final scale = style.scale;
  final underlined =
      annotation == 0 &&
      style.flag(CadDimVar.textAbove) &&
      width > 0 &&
      !splined;
  final leader = CadLeader(
    CadMultiLeader.colored(p, style.color(CadDimVar.lineColor)),
    vertices: underlined
        ? CadLeader.underNote(
            points,
            xAxis,
            width + style.number(CadDimVar.gap) * scale,
            backwards: backwards,
          )
        : points,
    arrow: arrow,
    splined: splined,
    style: style.name,
    normal: normal,
    horizontal: xAxis,
    arrowSize: style.arrowSize * scale,
    arrowBlock: style.string(CadDimVar.leaderBlock),
    underlined: underlined && points.length > 1,
  );
  if (annotation < 3 && note != 0) b.leaderNotes[leader] = note;
  return leader;
}

/// The model's name for an arrowhead block handle.
String arrowName(DwgDrawingBuilder b, int handle) =>
    handle == 0 ? '' : b.blockName(handle) ?? '';

/// Checks a stored item count against the bits left, with each item at
/// least [minBits] long, so that a misread one can't run away.
int _count(BitReader r, int n, int minBits) {
  if (n < 0 || n * minBits > r.bitsRemaining) {
    throw DwgFormatException('count $n overruns the object');
  }
  return n;
}

/// Decodes an IMAGE (spec 20.4.61). The file name is in its IMAGEDEF.
CadImage readImage(DwgDrawingBuilder b, DwgObject o, CadEntityProps p) {
  final r = o.data;
  r.readBL(); // class version
  final position = r.read3BD();
  final u = r.read3BD(), v = r.read3BD();
  final size = r.read2RD();
  final flags = r.readBS();
  final clipped = r.readBit();
  final brightness = r.readRC(), contrast = r.readRC(), fade = r.readRC();
  if (o.version.isR2010Plus) r.readBit(); // clips the inside
  final corners = r.readBS() == 1 ? 2 : _count(r, r.readBL(), 128);
  return CadImage(
    p,
    path: b.imagePath(o.readHandle()),
    position: position,
    u: u,
    v: v,
    pixelWidth: size.x,
    pixelHeight: size.y,
    clip: [for (var i = 0; i < corners; i++) r.read2RD()],
    clipped: clipped,
    displayFlags: flags,
    brightness: brightness,
    contrast: contrast,
    fade: fade,
  );
}

/// Decodes a WIPEOUT, which is stored like an image clipped to the area
/// it hides.
CadWipeout readWipeout(DwgDrawingBuilder b, DwgObject o, CadEntityProps p) {
  final i = readImage(b, o, p);
  return CadWipeout(
    p,
    boundary: CadWipeout.imageBoundary(
      position: i.position,
      u: i.u,
      v: i.v,
      width: i.pixelWidth,
      height: i.pixelHeight,
      clip: i.clipped ? i.clip : const [],
    ),
    frame: b.wipeoutFrames,
  );
}

/// Decodes a MULTILEADER (spec 20.4.48) with its context data (20.4.86).
CadMultiLeader readMultiLeader(
  DwgDrawingBuilder b,
  DwgObject o,
  CadEntityProps p,
) {
  final r = o.data;
  final v = o.version;
  if (v.isR2010Plus) r.readBS(); // version

  final roots = <CadMultiLeaderBranch>[];
  for (var i = 0, n = _count(r, r.readBL(), 20); i < n; i++) {
    r.readBit(); // content is valid
    r.readBit();
    final end = r.read3BD();
    final direction = r.read3BD();
    for (var k = 0, m = _count(r, r.readBL(), 12); k < m; k++) {
      r.read3BD(); // break start
      r.read3BD(); // break end
    }
    r.readBL(); // branch index
    final landing = r.readBD();
    final lines = <(List<CadVec3>, CadColor?)>[];
    for (var k = 0, m = _count(r, r.readBL(), 6); k < m; k++) {
      final pts = [
        for (var j = 0, c = _count(r, r.readBL(), 6); j < c; j++) r.read3BD(),
      ];
      for (var j = 0, c = _count(r, r.readBL(), 4); j < c; j++) {
        r.readBL(); // segment index
        for (var q = 0, s = _count(r, r.readBL(), 12); q < s; q++) {
          r.read3BD();
          r.read3BD();
        }
      }
      r.readBL(); // line index
      CadColor? color;
      if (v.isR2010Plus) {
        r.readBS(); // type
        final c = o.readCmc();
        o.readHandle(); // linetype
        r.readBL(); // lineweight
        r.readBD(); // arrow size
        o.readHandle(); // arrowhead
        if (r.readBL() & 2 != 0) color = c;
      }
      lines.add((pts, color));
    }
    final vertical = v.isR2010Plus && r.readBS() == 1;
    roots.add(
      CadMultiLeaderBranch(
        end: end,
        direction: direction,
        landing: landing,
        vertical: vertical,
        lines: lines,
      ),
    );
  }

  final scale = r.readBD();
  r.read3BD(); // content base point
  final textHeight = r.readBD();
  final arrowSize = r.readBD();
  r.readBD(); // landing gap
  for (var i = 0; i < 4; i++) {
    r.readBS(); // attachment left and right, alignment, attachment type
  }
  CadEntity? content;
  ({
    int block,
    CadVec3 normal,
    CadVec3 position,
    CadVec3 scale,
    double rotation,
    CadColor color,
  })?
  block;
  if (r.readBit()) {
    final text = o.readTV();
    final normal = r.read3BD();
    final style = b.styleName(o.readHandle());
    final position = r.read3BD();
    final direction = r.read3BD();
    r.readBD(); // rotation, already in the direction
    final width = r.readBD();
    r.readBD(); // boundary height
    r.readBD(); // line spacing
    r.readBS();
    final color = o.readCmc();
    final align = r.readBS();
    r.readBS(); // flow direction
    o.readCmc(); // background
    r.readBD();
    r.readBL();
    r.readBit();
    r.readBit();
    r.readBS(); // columns
    r.readBit();
    r.readBD();
    r.readBD();
    r.readBit();
    for (var i = 0, n = _count(r, r.readBL(), 2); i < n; i++) {
      r.readBD();
    }
    r.readBit(); // word break
    r.readBit();
    content = CadMText(
      CadMultiLeader.colored(p, color),
      text: text,
      position: position,
      height: textHeight,
      xAxis: direction,
      width: width * scale,
      attachment: align.clamp(1, 3),
      style: style,
      normal: normal,
    );
  } else if (r.readBit()) {
    block = (
      block: o.readHandle(),
      normal: r.read3BD(),
      position: r.read3BD(),
      scale: r.read3BD(),
      rotation: r.readBD(),
      color: o.readCmc(),
    );
    for (var i = 0; i < 16; i++) {
      r.readBD(); // the same placement as a matrix
    }
  }
  r.read3BD(); // base point
  r.read3BD(); // base direction
  r.read3BD(); // base vertical
  r.readBit(); // normal reversed
  if (v.isR2010Plus) {
    r.readBS(); // attachment top
    r.readBS(); // attachment bottom
  }

  o.readHandle(); // multileader style
  r.readBL(); // overrides
  final type = r.readBS();
  final lineColor = o.readCmc();
  final linetype = o.readHandle();
  final lineweight = r.readBL().toSigned(32);
  r.readBit(); // landing on
  final dogleg = r.readBit();
  r.readBD(); // landing distance
  final arrow = o.readHandle();
  r.readBD(); // unscaled arrow size
  r.readBS(); // content type
  o.readHandle(); // text style
  for (var i = 0; i < 4; i++) {
    r.readBS(); // text attachments and angle
  }
  o.readCmc(); // text colour
  r.readBit(); // text frame
  o.readHandle(); // block
  o.readCmc(); // block colour
  r.read3BD(); // block scale
  r.readBD(); // block rotation
  r.readBS(); // block attachment
  r.readBit(); // annotative
  if (!v.isR2010Plus) {
    for (var i = 0, n = _count(r, r.readBL(), 1); i < n; i++) {
      r.readBit();
      o.readHandle(); // arrowheads of single lines
    }
  }
  final labels = <(int, String)>[
    for (var i = 0, n = _count(r, r.readBL(), 6); i < n; i++)
      () {
        final value = (o.readHandle(), o.readTV());
        r.readBS(); // index
        r.readBD(); // width
        return value;
      }(),
  ];

  if (block != null) {
    final name = b.blockName(block.block);
    if (name != null) {
      content = multiLeaderBlock(
        CadMultiLeader.colored(p, block.color),
        block: name,
        blockBase: b.blockBase(block.block),
        position: block.position,
        scale: block.scale,
        rotation: block.rotation,
        normal: block.normal,
        values: [
          for (final (handle, value) in labels)
            if (b.attributeDefinition(handle) case final def?) (def, value),
        ],
      );
    }
  }
  return CadMultiLeader(
    p,
    branches: roots,
    visibleLines: type != 0,
    splined: type == 2,
    landings: dogleg,
    lineColor: lineColor,
    linetype: b.linetypeRef(linetype),
    lineweight: lineweight,
    arrowSize: arrowSize,
    arrowBlock: arrowName(b, arrow),
    content: content,
  );
}
