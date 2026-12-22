import 'package:cad_model/cad_model.dart';

import 'bit_reader.dart';
import 'dwg_file.dart';
import 'dwg_reader.dart';
import 'objects.dart';

/// The fields of a dimension style that leaders draw with.
class DwgDimStyle {
  const DwgDimStyle({
    this.scale = 1,
    this.arrowSize = CadLeader.defaultArrowSize,
    this.textAbove = false,
    this.gap = 0.09,
    this.color = CadColor.byBlock,
    this.leaderBlock = 0,
    this.textHeight = 0.18,
    this.textStyle = 0,
    this.textColor = CadColor.byBlock,
  });

  /// DIMSCALE; 0 (scale to the layout) is taken as 1.
  final double scale;

  /// DIMASZ, before [scale].
  final double arrowSize;

  /// DIMTAD is set: notes sit on a line rather than beside its end.
  final bool textAbove;

  /// DIMGAP, before [scale].
  final double gap;

  /// DIMCLRD.
  final CadColor color;

  /// DIMLDRBLK as a block header handle, 0 for the filled arrowhead.
  final int leaderBlock;

  /// DIMTXT, before [scale].
  final double textHeight;

  /// DIMTXSTY as a STYLE handle, 0 if not read.
  final int textStyle;

  /// DIMCLRT.
  final CadColor textColor;

  /// This style with an entity's overrides, keyed by DXF group code.
  DwgDimStyle override(Map<int, num> o) => DwgDimStyle(
    scale: o[40]?.toDouble() ?? scale,
    arrowSize: o[41]?.toDouble() ?? arrowSize,
    textAbove: o[77] == null ? textAbove : o[77] != 0,
    gap: o[147]?.toDouble() ?? gap,
    color: o[176] == null ? color : colorFrom(o[176]!.toInt(), null),
    leaderBlock: o[341]?.toInt() ?? leaderBlock,
    textHeight: o[140]?.toDouble() ?? textHeight,
    textStyle: o[340]?.toInt() ?? textStyle,
    textColor: o[178] == null ? textColor : colorFrom(o[178]!.toInt(), null),
  );
}

/// Reads a DIMSTYLE table record, after its name, up to the last field
/// leaders need.
DwgDimStyle readDimStyle(DwgObject o) {
  final r = o.data;
  final v = o.version;
  double scale, size, gap, text;
  bool above;
  if (v.isR13R14) {
    for (var i = 0; i < 11; i++) {
      r.readBit(); // DIMTOL ... DIMSOXD
    }
    r.readRC(); // DIMALTD
    r.readRC(); // DIMZIN
    r.readBit(); // DIMSD1
    r.readBit(); // DIMSD2
    r.readRC(); // DIMTOLJ
    r.readRC(); // DIMJUST
    r.readRC(); // DIMFIT
    r.readBit(); // DIMUPT
    r.readRC(); // DIMTZIN
    r.readRC(); // DIMALTZ
    r.readRC(); // DIMALTTZ
    above = r.readRC() != 0; // DIMTAD
    for (var i = 0; i < 6; i++) {
      r.readBS(); // DIMUNIT ... DIMALTTD
    }
    scale = r.readBD();
    size = r.readBD();
    for (var i = 0; i < 7; i++) {
      r.readBD(); // DIMEXO ... DIMTM
    }
    text = r.readBD(); // DIMTXT
    for (var i = 0; i < 6; i++) {
      r.readBD(); // DIMCEN ... DIMTFAC
    }
    gap = r.readBD();
    return DwgDimStyle(
      scale: scale,
      arrowSize: size,
      textAbove: above,
      gap: gap,
      textHeight: text,
    );
  }
  o.readTV(); // DIMPOST
  o.readTV(); // DIMAPOST
  scale = r.readBD();
  size = r.readBD();
  for (var i = 0; i < 7; i++) {
    r.readBD(); // DIMEXO ... DIMTM
  }
  if (v.isR2007Plus) {
    r.readBD(); // DIMFXL
    r.readBD(); // DIMJOGANG
    r.readBS(); // DIMTFILL
    o.readCmc(); // DIMTFILLCLR
  }
  for (var i = 0; i < 6; i++) {
    r.readBit(); // DIMTOL ... DIMSE2
  }
  above = r.readBS() != 0; // DIMTAD
  r.readBS(); // DIMZIN
  r.readBS(); // DIMAZIN
  if (v.isR2007Plus) r.readBS(); // DIMARCSYM
  text = r.readBD(); // DIMTXT
  for (var i = 0; i < 6; i++) {
    r.readBD(); // DIMCEN ... DIMTFAC
  }
  gap = r.readBD();
  r.readBD(); // DIMALTRND
  r.readBit(); // DIMALT
  r.readBS(); // DIMALTD
  for (var i = 0; i < 4; i++) {
    r.readBit(); // DIMTOFL, DIMSAH, DIMTIX, DIMSOXD
  }
  final color = o.readCmc();
  o.readCmc(); // DIMCLRE
  final textColor = o.readCmc();
  o.readHandle(); // xref block
  final textStyle = o.readHandle(); // DIMTXSTY
  final block = o.readHandle(); // DIMLDRBLK
  return DwgDimStyle(
    scale: scale,
    arrowSize: size,
    textAbove: above,
    gap: gap,
    color: color,
    leaderBlock: block,
    textHeight: text,
    textStyle: textStyle,
    textColor: textColor,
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
  final style = b.dimStyle(styleHandle).override(o.dimOverrides);
  final scale = style.scale == 0 ? 1.0 : style.scale;
  final underlined =
      annotation == 0 && style.textAbove && width > 0 && !splined;
  return CadLeader(
    CadMultiLeader.colored(p, style.color),
    vertices: underlined
        ? CadLeader.underNote(
            points,
            xAxis,
            width + style.gap * scale,
            backwards: backwards,
          )
        : points,
    arrow: arrow,
    splined: splined,
    style: b.dimStyleName(styleHandle),
    normal: normal,
    horizontal: xAxis,
    arrowSize: style.arrowSize * scale,
    arrowBlock: arrowName(b, style.leaderBlock),
  );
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
