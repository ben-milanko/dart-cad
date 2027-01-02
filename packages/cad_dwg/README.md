# cad_dwg

Read AutoCAD R13 through the 2018 file format (AC1012–AC1032). Inspect diagnostics before relying on a recovered drawing. Write AutoCAD 2000 copies (AC1015). Earlier input versions are unsupported.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_dwg
```

## Example

See the [full example](example/main.dart) for the Dart VM.

```dart
import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';

void main(List<String> args) {
  if (args.length != 1) {
    print('Pass the path to a DWG drawing.');
    return;
  }
  final bytes = File(args.single).readAsBytesSync();
  final drawing = readDwg(bytes);
  print(
    '${drawing.modelSpace.length} entities on ${drawing.layers.length} layers',
  );
  for (final diagnostic in drawing.diagnostics) {
    print(diagnostic);
  }
}
```

## Saving a copy

```dart
final copy = encodeDwg(drawing);
print(drawing.omitted);
print(drawing.simplified);
print(copy.unsaved);
print(copy.simplified);
// After reviewing the counts and drawing.diagnostics, save copy.bytes.
```

The drawing's counts cover known import losses, including skipped objects,
proxy pictures, solids represented by edges and discarded application data.
The result's counts cover this export, including blocks and sheets. They count
affected items by kind. One object can have several losses. Inspect diagnostics
too, particularly for damaged files. The reader cannot identify every
unsupported property of an otherwise readable object.

The encoder reopens the bytes and compares the planned spaces, entity kinds,
geometry, properties, table names, layers, block references and sheet sizes
and scales. A mismatch throws `StateError`. This check does not compare
rendered pages or guarantee another program will display them the same way.

### Kept

- LINE, POINT, CIRCLE, ARC, ELLIPSE, RAY, XLINE, LWPOLYLINE with bulges and
  widths, 3D polylines, SOLID, 3DFACE and SPLINE with control points or
  open chord-spaced fit points. Planar objects retain their normals.
  Zero-length lines, equal-angle arcs and single or coincident polyline
  vertices survive even when they have no visible length.
- TEXT, MTEXT, ATTDEF, ATTRIB, INSERT and MINSERT, nested and anonymous
  blocks, the DARTCAD part record on a block, MLINE, TOLERANCE and LEADER.
  Text outside Windows-1252 uses `\U+XXXX` escapes.
- Attached and overlaid external drawings retain their paths, block base
  points and insertions. Keep referenced files with the copy. Relative paths
  resolve from the copy's directory. Pass `xrefPaths` to `encodeDwg` to
  change paths by block name for the copy alone.
- Linear, aligned, angular (two lines or three points), diameter, radius
  and ordinate dimensions with picture blocks and styles. Solid and patterned
  hatches can have holes. Boundaries use polyline loops with bulges.
- Layers with visibility, freeze, lock, plotting, indexed colours, lineweights
  and linetypes. Simple dash patterns, text font files, R2000 dimension
  settings, units, global linetype scale and the model view.
- Sheets with page setup, scale and rectangular viewports, including frozen
  layers and view locks. A drawing with no sheets gets an empty Layout1.

### Simplified

- True colours use the nearest palette entry by RGB distance. Transparency
  reverts to the R2000 defaults. Typeface family and bold or italic metadata
  are dropped. Unsupported lineweights use the default.
- Illegal or duplicate names are changed. Missing layer, text style or
  linetype records get defaults. Invalid table settings, unsupported view
  styles, leader underlining and some plot settings can change. The copy
  opens in model space. Dimension overrides can become separate named styles.
- Splines with control and fit data keep the control representation. On
  import, complex linetypes lose embedded shapes and text, and some hatch
  edges are approximated. Extents use curve envelopes and text anchors.

### Left out

- Images, wipeouts, xrefs with unusable paths, dependent records, block and viewport
  clip boundaries, viewport names and layer overrides, and viewports outside
  sheets. An unclipped reference can show more of a block. Loaded xref
  geometry and layers stay in the external file. Host layer overrides
  on xrefs are counted as omissions.
- Associative links for dimensions, hatches and leaders, hatch seed points,
  model plot scale, scans, native solid surfaces and separate design history.
  Available edge geometry and an existing DARTCAD source record can survive.
- Invalid or unrepresentable geometry, missing or recursive block references,
  invalid pages, unsupported fit-only splines, untagged attributes and text
  fields longer than 32,766 encoded bytes. Coordinates with magnitude at least
  10²⁰ are rejected. Verification can reject a whole copy if recovery fails.

### Independent checks

From this package, run `fvm dart run tool/write_samples.dart OUT_DIR` for
synthetic drawings by family, two sheets, a combined drawing and 100,000
lines. Compare the files with `expected.json` in that directory. The counts
are per space and exclude generated bookkeeping and dimension pictures.
Keep `xrefs.dwg`, `Frame.dwg` and `Plan.dwg` together. The manifest lists
both xref modes, paths and insertion points.

All 14 samples opened in `dwgread`, ACadSharp 3.8.67 and GDAL 3.8.4
and 3.13.4 after adding the four trailing header fields. ACadSharp
confirmed both reference modes, paths and insertion points. GDAL's CAD driver shows only
supported geometry and text in model space. It skips dimensions and
hatches and can warn about unclosed rings on faces. These files have
not been opened in AutoCAD, nanoCAD or BricsCAD. Check the copy in its
intended application before relying on it and keep the original.

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
