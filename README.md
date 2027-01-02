![DartCAD](doc/banner.png)

# DartCAD

Open DWG, DXF and DGN drawings, edit geometry with snaps and undo, or design a sheet metal part and export its flat pattern. Processing happens on your device.

[Open the web app](https://app.dart-cad.com) · [Downloads](https://dart-cad.com/#download) · [Developer guide](https://dart-cad.com/developers) · [Support](https://dart-cad.com/support)

## Getting started

The readers, drawing model, layout engine, PDF tools and solid modelling packages run in Dart without a native CAD SDK. The Flutter viewer adds pan, zoom, picking, editing and 3D controls.

```sh
flutter pub add dart_cad_viewer
dart pub add cad_dwg cad_dxf
```

Use the first command in a Flutter project or the second in a Dart project for file conversion. Each package includes a runnable example under `example/`.

To build this checkout, use the Flutter version in `.fvmrc`. Run `fvm flutter pub get` at the repository root, then `cd app` and `fvm flutter run -d chrome`. Run `fvm dart test` in a Dart package or `fvm flutter test` in the viewer or app. Optional local drawing collections are excluded.

## File support

DWG opens from R13 through the 2018 format, DXF from R12 through 2018, and DGN from V7 and V8. Save a copy as DXF or DWG (AutoCAD 2000). Before saving a DWG, DartCAD lists what could be lost. Keep the original. An edited V8 drawing can also be saved in its original format. Check the app's warnings and keep the original, as V8 output has not been verified in MicroStation. Review the [DWG limits](packages/cad_dwg/README.md#saving-a-copy) and check it in the receiving CAD program. DGN V7 output is unsupported. Missing fonts, images, references and unsupported objects can affect the result.

## Packages

| Package | Role |
| --- | --- |
| [`cad_model`](packages/cad_model/) | Format-neutral drawing model: entities, layers, blocks, line styles, colour tables, units. Also format detection. |
| [`cad_dwg`](packages/cad_dwg/) | Read R13 to 2018+ DWG (`AC1012`–`AC1032`) and write R2000 copies (`AC1015`). |
| [`cad_dgn`](packages/cad_dgn/) | DGN reader (V7 ISFF and V8 OLE) into `cad_model`. |
| [`cad_dxf`](packages/cad_dxf/) | DXF reader (ASCII R12 to 2018, binary) into `cad_model`, and an AutoCAD 2000 (`AC1015`) DXF writer from it. |
| [`cad_graphics`](packages/cad_graphics/) | Drawing to display list: block/cell expansion, ByLayer/ByBlock resolution, linetypes, curve tessellation, extents. Primitives remember the entity they came from. |
| [`cad_edit`](packages/cad_edit/) | Editing: transforms for every entity type, grips, object snaps, picking and window/crossing selection, trim/extend/fillet/explode/array, xref attachment, and an undoable edit session. |
| [`cad_pdf`](packages/cad_pdf/) | Vector PDF export: a page per layout at its paper size and plot scale, with lineweights, colours, JPEG and PNG images, and searchable text. PDF import: a page's lines, arcs, curves, text, fills and pictures as entities, on its layers, at a chosen scale. |
| [`cad_scan`](packages/cad_scan/) | 3D scans from scanners and phone apps: STL, OBJ, PLY, LAS and XYZ files of millions of points or triangles, with their colours, for the 3D view to show. Finds the flat surfaces in them, by all the points around a click, and how a scan lies, to put it level and square. Cuts them by a plane. |
| [`cad_trace`](packages/cad_trace/) | Fits geometry to measured points and traces outlines from photos of flat parts on a marker sheet. |
| [`cad_fit`](packages/cad_fit/) | Editable sheet metal parts out of 3D scans of them: finds the flat sides, the thickness, the bends, the outlines and the holes, and measures how far the scan is from the part. So far only tried on scans made by computer. |
| [`cad_solid`](packages/cad_solid/) | 3D parts: sheet metal (plates, flanges, reliefs, hems, jogs, stamps, louvres, beads, stiffeners, holes) as a closed mesh and as a flat pattern with bend lines and a bend table, unfolded by a K-factor, DIN 6935 or a table of measured bends, plus files for a laser cutter and STL export, and a software renderer for the 3D view. Also exact solids: box, cylinder, cone, sphere, torus, wedge, extrude (straight, slanted or tapered), revolve, sweep (along lines, arcs, splines and helixes), loft (straight or smooth), union, subtract, intersect, fillet and chamfer, with STEP export. Reads STEP, IGES and ACIS (SAT) files from other programs, assemblies, colours and all, and recognises the sheet metal in them. Outlines may have splines and ellipses in them, though not yet for tapers and sheet metal; sheet metal parts turn into exact solids too. Either can be mirrored into its opposite hand, sketches and history included. The outlines of their round faces can be found for any direction of view. Workshop views of either: lines and arcs seen from any side, hidden lines and sections, and a whole workshop drawing on one sheet: views, sizes, flat pattern, bend table and title block, drawn again when the part changes. And 2D sketches: lines, arcs and circles held by constraints and driving dimensions, with their own solver, which shape a part, are folded into one, or sit on a face of a solid to add to it or cut from it, and assemblies: placed parts, copies in rows and circles, mates between faces, edges and holes, a clash check and a parts list. |
| [`dart_cad_viewer`](packages/dart_cad_viewer/) | Flutter widgets: `CadView` (pan/zoom, selection, grips, object snaps, command previews, measuring, keyboard control) and `CadLayerList` (filter, solo), driven by a `CadViewController` that runs the AutoCAD-style commands, and `CadPartView` (3D view of a part: orbit, zoom, edge and face picking). The only package that imports Flutter. |

The DartCAD app in `app/` puts these together for desktop, mobile and the
web; see [app/README.md](app/README.md) for its controls.

## License

Apache-2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE) for third-party attributions. Readers are implemented independently. LibreDWG is used only as an external comparison tool.
