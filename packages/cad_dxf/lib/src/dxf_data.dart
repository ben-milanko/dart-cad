import 'package:cad_model/cad_model.dart';

import 'dxf_common.dart';
import 'dxf_tags.dart';

/// What the DXF reader keeps in [CadDrawing.formatData] for the writer:
/// settings the model has no use for but a saved file should still have.
class DxfDrawingData {
  /// Header variables by name (`$PDMODE`), each a single number.
  final header = <String, DxfTag>{};
  final dimStyles = <DxfDimStyle>[];

  /// Plot settings by layout name (`Model` for model space).
  final plotSettings = <String, List<DxfTag>>{};
}

/// A dimension style: its plain values, and the names behind its handles.
class DxfDimStyle {
  DxfDimStyle(this.name, this.values);
  final String name;
  final List<DxfTag> values;

  /// Text style (group 340).
  String? textStyle;

  /// Arrowhead blocks by group code (341 to 344).
  final blocks = <int, String>{};
}

/// Size and block name of a leader's arrowhead from its dimension style's
/// DIMSCALE, DIMASZ and DIMLDRBLK. A scale of 0 (fit to the layout) is
/// taken as 1.
(double, String) leaderArrow({
  required double scale,
  required double size,
  String? block,
}) => (size * (scale == 0 ? 1 : scale), block ?? '');

/// A colour of a dimension style.
CadColor dimColor(double aci) => switch (aci.toInt()) {
  0 => CadColor.byBlock,
  final i when i >= 1 && i <= 255 => CadIndexColor(i),
  _ => CadColor.byLayer,
};

/// Header variables carried over: single numbers that R2000 has, change
/// how the drawing looks or measures, and refer to nothing else.
/// `$LTSCALE` is in the model instead.
const keptHeaderVariables = {
  r'$CELTSCALE': 40,
  r'$PSLTSCALE': 70,
  r'$PDMODE': 70,
  r'$PDSIZE': 40,
  r'$ATTMODE': 70,
  r'$FILLMODE': 70,
  r'$MIRRTEXT': 70,
  r'$TEXTSIZE': 40,
  r'$PLINEGEN': 70,
  r'$PLINEWID': 40,
  r'$SPLINETYPE': 70,
  r'$SPLINESEGS': 70,
  r'$LUNITS': 70,
  r'$LUPREC': 70,
  r'$AUNITS': 70,
  r'$AUPREC': 70,
  r'$ANGBASE': 50,
  r'$ANGDIR': 70,
  r'$LWDISPLAY': 290,
};

/// DIMSTYLE groups R2000 knows, without the ones holding handles.
bool _dimStyleCode(int c) =>
    c == 3 ||
    c == 4 ||
    (c >= 40 && c <= 48) ||
    (c >= 71 && c <= 79) ||
    (c >= 140 && c <= 148) ||
    (c >= 170 && c <= 179) ||
    (c >= 271 && c <= 289) ||
    c == 371 ||
    c == 372;

/// AcDbPlotSettings groups R2000 knows.
bool _plotCode(int c) =>
    const {1, 2, 4, 6, 7, 70, 72, 73, 74, 75}.contains(c) ||
    (c >= 40 && c <= 49) ||
    (c >= 140 && c <= 143) ||
    (c >= 147 && c <= 149);

List<DxfTag> keptDimStyleTags(Iterable<DxfTag> tags) =>
    _kept(tags, _dimStyleCode);
List<DxfTag> keptPlotTags(Iterable<DxfTag> tags) => _kept(tags, _plotCode);

List<DxfTag> _kept(Iterable<DxfTag> tags, bool Function(int) known) => [
  for (final t in tags)
    if (known(t.code)) ?normalizedTag(t),
];

/// [t] as the writer would write it: numbers reformatted, strings
/// escaped. Null when a number can't be read.
DxfTag? normalizedTag(DxfTag t) {
  final v = t.value.trim();
  if (t.code < 10) {
    return DxfTag(t.code, escapeDxfString(unescapeDxfString(t.value)));
  }
  final n = double.tryParse(v);
  if (n == null || !n.isFinite) return null;
  final real = t.code <= 59 || (t.code >= 140 && t.code <= 149);
  return DxfTag(t.code, real ? formatDxfDouble(n) : '${n.toInt()}');
}
