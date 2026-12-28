import 'package:cad_model/cad_model.dart';

import 'dxf_common.dart';
import 'dxf_tags.dart';

/// What the DXF reader keeps in [CadDrawing.formatData] for the writer:
/// settings the model has no use for but a saved file should still have.
class DxfDrawingData {
  /// Header variables by name (`$PDMODE`), each a single number.
  final header = <String, DxfTag>{};

  /// Plot settings of model space.
  List<DxfTag> modelPlot = const [];

  /// Plot settings of the layouts, with what was read from them: they only
  /// hold for a layout that still has that paper and scale.
  final layoutPlots =
      <
        ({
          String block,
          CadPageSetup? page,
          double? unitsPerMm,
          List<DxfTag> tags,
        })
      >[];
}

/// A colour of a dimension style.
CadColor dimColor(double aci) => switch (aci.toInt()) {
  0 => CadColor.byBlock,
  final i when i >= 1 && i <= 255 => CadIndexColor(i),
  _ => CadColor.byLayer,
};

/// [c] as a colour number of a dimension style.
int dimColorIndex(CadColor c) => switch (c) {
  CadByBlock() => 0,
  CadByLayer() => 256,
  CadIndexColor(:final index) => index,
  CadTrueColor(:final rgb) => nearestAci(rgb),
};

bool _dimColorCode(int c) => c >= 176 && c <= 178;

/// The values of a dimension style, or a dimension's overrides of it, from
/// [tags]. Those naming other records by handle are left to the caller.
Map<int, Object> dimValues(Iterable<DxfTag> tags) {
  final out = <int, Object>{};
  int? units;
  for (final t in tags) {
    if (t.code == 270) units = int.tryParse(t.value.trim());
    if (!_dimStyleCode(t.code)) continue;
    if (t.code < 10) {
      out[t.code] = unescapeDxfString(t.value);
      continue;
    }
    final n = double.tryParse(t.value.trim());
    if (n == null || !n.isFinite) continue;
    out[t.code] = _dimColorCode(t.code)
        ? dimColor(n)
        : dimRealCode(t.code)
        ? n
        : n.toInt();
  }
  // Before R2000 one number held the unit and how fractions stack.
  if (units != null && !out.containsKey(CadDimVar.lengthUnit)) {
    out[CadDimVar.lengthUnit] = switch (units) {
      6 => 4,
      7 => 5,
      8 => 6,
      _ => units,
    };
  }
  return out;
}

/// Whether [code] of a dimension style holds a real number.
bool dimRealCode(int code) => code <= 59 || (code >= 140 && code <= 149);

/// The tags for [values], again without the ones naming other records.
List<DxfTag> dimTags(Map<int, Object> values) => [
  for (final MapEntry(key: code, :value) in values.entries)
    if (_dimStyleCode(code))
      DxfTag(code, switch (value) {
        final CadColor c => '${dimColorIndex(c)}',
        final num n when dimRealCode(code) => formatDxfDouble(n.toDouble()),
        final num n => '${n.toInt()}',
        _ => escapeDxfString('$value'),
      }),
];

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
