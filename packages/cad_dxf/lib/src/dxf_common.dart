import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// Escapes a string for an R2000 (code page) DXF file.
///
/// Everything outside printable ASCII becomes `\U+XXXX` (UTF-16 code units,
/// so characters beyond the BMP become a surrogate pair of escapes), which
/// is how AutoCAD writes characters its code page lacks. Control characters
/// are escaped the same way so a value never spans lines.
String escapeDxfString(String s) {
  var plain = !s.contains(r'\U+') && !s.toUpperCase().contains(r'\M+');
  for (var i = 0; plain && i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c < 0x20 || c > 0x7E) plain = false;
  }
  if (plain) return s;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    // A literal `\U+XXXX` or `\M+nXXXX` keeps its meaning by escaping the
    // backslash.
    if (c < 0x20 ||
        c > 0x7E ||
        (c == 0x5C && _anyEscape.matchAsPrefix(s, i) != null)) {
      b.write('\\U+${c.toRadixString(16).toUpperCase().padLeft(4, '0')}');
    } else {
      b.writeCharCode(c);
    }
  }
  return b.toString();
}

/// Length of [s] once escaped by [escapeDxfString], per code unit.
int escapedLength(int codeUnit) => codeUnit < 0x20 || codeUnit > 0x7E ? 7 : 1;

final _unicodeEscape = RegExp(r'\\U\+([0-9A-Fa-f]{4})');
final _anyEscape = RegExp(r'\\(?:U\+|[Mm]\+[1-5])[0-9A-Fa-f]{4}');

/// Decodes `\U+XXXX` escapes (pairs of surrogate escapes combine) and
/// `\M+nXXXX` ones.
String unescapeDxfString(String s) {
  if (!s.contains(r'\')) return s;
  return CadCodePage.expandMultibyteEscapes(s).replaceAllMapped(
    _unicodeEscape,
    (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
  );
}

/// Decodes the `^J`-style caret escapes some writers use for control
/// characters in TEXT values (`^ ` is a literal caret).
String uncaretDxfString(String s) {
  if (!s.contains('^')) return s;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '^' && i + 1 < s.length) {
      final n = s[i + 1];
      final mapped = switch (n) {
        ' ' => '^',
        'J' => '\n',
        'I' => '\t',
        'M' => '\r',
        _ => null,
      };
      if (mapped != null) {
        b.write(mapped);
        i++;
        continue;
      }
    }
    b.write(c);
  }
  return b.toString();
}

/// Protects carets that [uncaretDxfString] would otherwise decode.
String caretSafe(String s) {
  if (!s.contains('^')) return s;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '^' && i + 1 < s.length && ' JIM'.contains(s[i + 1])) {
      b.write(r'\U+005E');
    } else {
      b.write(c);
    }
  }
  return b.toString();
}

/// The value of `$DWGCODEPAGE` in [bytes] (text or binary DXF), or null.
///
/// Searches the raw bytes, since the text can't be decoded before the page
/// is known.
String? declaredCodePage(Uint8List bytes) =>
    _codePageVariable.firstMatch(_head(bytes))?[1];

/// Whether `$ACADVER` in [bytes] says R2007 or later, where text is UTF-8.
bool isR2007Dxf(Uint8List bytes) =>
    (_versionVariable.firstMatch(_head(bytes))?[1] ?? '').compareTo('AC1021') >=
    0;

String _head(Uint8List bytes) {
  // The variables are the first in the header; the limit only bounds the
  // search in files without them.
  return latin1.decode(
    Uint8List.sublistView(bytes, 0, math.min(bytes.length, 1 << 20)),
  );
}

// The value follows a group code (3 or 1): a line of its own in a text
// file, one or two bytes in a binary one.
final _codePageVariable = RegExp(
  r'\$DWGCODEPAGE(?:[ \t]*\r?\n[ \t]*3[ \t]*\r?\n[ \t]*|\x00\x03\x00?)'
  r'([A-Za-z0-9_-]+)',
);

final _versionVariable = RegExp(
  r'\$ACADVER(?:[ \t]*\r?\n[ \t]*1[ \t]*\r?\n[ \t]*|\x00\x01\x00?)'
  r'(AC[0-9]+)',
);

/// [bytes] as UTF-8 (always so for R2007+ files), or null when they aren't
/// valid UTF-8.
String? decodeUtf8(Uint8List bytes) {
  try {
    return const Utf8Decoder().convert(bytes);
  } on FormatException {
    return null;
  }
}

/// Formats a double so it reads back bit-for-bit.
String formatDxfDouble(double v) {
  if (!v.isFinite) return '0.0';
  if (v == v.truncateToDouble() && v.abs() < 1e15) {
    return v.toStringAsFixed(1);
  }
  return v.toString();
}

/// Lineweights AutoCAD accepts, in hundredths of a millimetre.
const validLineweights = [
  0, 5, 9, 13, 15, 18, 20, 25, 30, 35, 40, 50, //
  53, 60, 70, 80, 90, 100, 106, 120, 140, 158, 200, 211,
];

/// Snaps [lw] to a lineweight AutoCAD accepts (logical values pass).
int snapLineweight(int lw) {
  if (lw == CadLineweight.byLayer ||
      lw == CadLineweight.byBlock ||
      lw == CadLineweight.byDefault) {
    return lw;
  }
  if (lw < 0) return CadLineweight.byDefault;
  var best = validLineweights.first;
  for (final v in validLineweights) {
    if ((v - lw).abs() < (best - lw).abs()) best = v;
  }
  return best;
}

final _nearest = <int, int>{};

/// Nearest AutoCAD Color Index (1-255) to a 0xRRGGBB colour.
int nearestAci(int rgb) => _nearest.putIfAbsent(rgb, () {
  final r = (rgb >> 16) & 0xFF, g = (rgb >> 8) & 0xFF, b = rgb & 0xFF;
  var best = 7, bestD = 1 << 30;
  for (var i = 1; i < 256; i++) {
    final c = aciToRgb(i);
    final dr = ((c >> 16) & 0xFF) - r;
    final dg = ((c >> 8) & 0xFF) - g;
    final db = (c & 0xFF) - b;
    final d = dr * dr + dg * dg + db * db;
    if (d < bestD) {
      bestD = d;
      best = i;
    }
  }
  return best;
});

const radToDeg = 180 / math.pi;
const degToRad = math.pi / 180;

/// Bounds of the drawing's model space, for `$EXTMIN`/`$EXTMAX`.
(CadVec3, CadVec3)? modelExtents(Iterable<CadEntity> entities) {
  var minX = double.infinity, minY = double.infinity, minZ = double.infinity;
  var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
  var maxZ = double.negativeInfinity;
  void add(CadVec3 p, [double r = 0]) {
    if (!p.x.isFinite || !p.y.isFinite || !p.z.isFinite) return;
    minX = math.min(minX, p.x - r);
    minY = math.min(minY, p.y - r);
    minZ = math.min(minZ, p.z);
    maxX = math.max(maxX, p.x + r);
    maxY = math.max(maxY, p.y + r);
    maxZ = math.max(maxZ, p.z);
  }

  for (final e in entities) {
    switch (e) {
      case CadLine():
        add(e.start);
        add(e.end);
      case CadPoint():
        add(e.position);
      case CadCircle():
        add(e.center, e.radius);
      case CadArc():
        add(e.center, e.radius);
      case CadEllipse():
        add(e.center, e.majorAxis.length);
      case CadPolyline():
        for (final v in e.vertices) {
          add(CadVec3(v.x, v.y, e.is3d ? v.z : e.elevation));
        }
      case CadSolid():
        e.corners.forEach(add);
      case CadFace():
        e.corners.forEach(add);
      case CadSpline():
        e.controlPoints.forEach(add);
        e.fitPoints.forEach(add);
      case CadText():
        add(e.position);
      case CadMText():
        add(e.position);
      case CadInsert():
        add(e.position);
      case CadDimension():
        // Not the points: the datum of an ordinate can be far away.
        if (modelExtents(e.picture) case (final lo, final hi)?) {
          add(lo);
          add(hi);
        }
      case CadViewport():
        add(e.center);
      case CadLeader():
        e.vertices.forEach(add);
      case CadRay():
        break; // Endless.
      case CadWipeout():
        e.boundary.forEach(add);
      case CadMLine():
        for (final v in e.vertices) {
          add(v.point);
        }
      case CadTolerance():
        add(e.position);
      case CadImage():
        final w = e.u * e.pixelWidth, h = e.v * e.pixelHeight;
        add(e.position);
        add(e.position + w);
        add(e.position + h);
        add(e.position + w + h);
      case CadHatch():
        for (final l in e.loops) {
          for (final v in l) {
            add(CadVec3(v.x, v.y, e.elevation));
          }
        }
    }
  }
  if (minX > maxX) return null;
  return (CadVec3(minX, minY, minZ), CadVec3(maxX, maxY, maxZ));
}

/// Name of the record that keeps a block's [CadBlock.source], in the
/// extension dictionary of its BLOCK_RECORD. There it stays with the block
/// when another program renames or copies that.
const blockSourceKey = 'DARTCAD';

/// The render mode of a viewport (group 281) nearest to [style].
int renderModeOf(CadViewStyle style) => switch (style) {
  CadViewStyle.wireframe => 0,
  CadViewStyle.hidden || CadViewStyle.sketchy => 2,
  CadViewStyle.shaded || CadViewStyle.realistic => 4,
  CadViewStyle.shadedWithEdges ||
  CadViewStyle.conceptual ||
  CadViewStyle.shadesOfGray ||
  CadViewStyle.xRay => 6,
};

CadViewStyle viewStyleOfMode(int mode) => switch (mode) {
  2 => CadViewStyle.hidden,
  3 || 4 => CadViewStyle.shaded,
  5 || 6 => CadViewStyle.shadedWithEdges,
  _ => CadViewStyle.wireframe,
};

/// The application whose xdata names a style that group 281 can't tell.
const viewStyleApp = 'DARTCAD_STYLE';

/// Application whose xdata on a dimension of a sheet says what it measures
/// in the model: for each point its place in [CadDimension.points] (1070),
/// then the viewport it is seen through and the object there (1005). How
/// AutoCAD keeps that in a DIMASSOC isn't documented.
const sheetLinkApp = 'DARTCAD_LINK';
