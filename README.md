# dart-cad: Flutter DWG, DXF and DGN viewer and editor

A pure-Dart reader, editor and Flutter viewer for AutoCAD DWG and DXF and
MicroStation DGN drawings. No ODA SDK, no native libraries, no platform channels. It runs on
mobile, desktop and the web.

It uses the same approach as [dart-pdf](https://github.com/ben-milanko/dart-pdf):
lenient parsers written from the file-format specs, a format-neutral model,
a pure-Dart display list, and a thin Flutter layer on top. The first
consumer is Trax, which already lists DWG as a CAD file type but can't open
it.

> Status: viewer working. DWG R13 through R2018 (every release since
> 1994), DGN V7 and DGN V8 are read. Model space and paper-space layouts
> (with their viewports), xrefs, images, DGN sheet models with clipped
> reference attachments (including other files, when supplied), hatches, dashed and
> custom line styles, and lineweights render in the Flutter `CadView` and
> the DartCAD app (`app/`). Not yet: pre-R13 DWG, most DGN dimension
> kinds (wire-note arrows are drawn), multiline offset lines, point
> symbols in custom line styles, per-view level masks on DGN references,
> the exact shapes of SHX fonts the user doesn't have (stroked fonts of
> our own, after the Hershey fonts, stand in),
> images in formats the platform can't decode, mostly TIFF (their outline
> and file name are drawn), frames around multileader text.
> Leaders, multileaders, tables, multilines, tolerances, construction
> lines and wipeouts are drawn (the last four are untested on real DWGs). MTEXT formatting (fonts,
> colours, sizes, stacked fractions, indents and tabs) is drawn; columns
> are not.
>
> Editing: AutoCAD-style commands (draw, modify, trim/extend/fillet,
> arrays), selection, grips, object snaps and undo, saved as AutoCAD 2000
> DXF. DGN V8 files also save as DGN V8: the original file with the edited
> objects changed in it (not checked in MicroStation yet). DWG and DGN V7
> files open for editing and save as DXF; writing those is not done.
>
> Languages: the viewer and the app are translated into 21 languages
> plus English (Arabic right to left), with a Language picker in the
> app's File menu. See [doc/i18n.md](doc/i18n.md).

## Packages

| Package | Role |
| --- | --- |
| `cad_model` | Format-neutral drawing model: entities, layers, blocks, line styles, colour tables, units. Also format detection. |
| `cad_dwg` | DWG reader (R13 to 2018+, `AC1012`–`AC1032`) into `cad_model`. |
| `cad_dgn` | DGN reader (V7 ISFF and V8 OLE) into `cad_model`. |
| `cad_dxf` | DXF reader (ASCII R12 to 2018, binary) into `cad_model`, and an AutoCAD 2000 (`AC1015`) DXF writer from it. |
| `cad_graphics` | Drawing to display list: block/cell expansion, ByLayer/ByBlock resolution, linetypes, curve tessellation, extents. Primitives remember the entity they came from. |
| `cad_edit` | Editing: transforms for every entity type, grips, object snaps, picking and window/crossing selection, trim/extend/fillet/explode/array, xref attachment, and an undoable edit session. |
| `cad_pdf` | Vector PDF export: a page per layout at its paper size and plot scale, with lineweights, colours, JPEG and PNG images, and searchable text. PDF import: a page's lines, arcs, curves, text, fills and pictures as entities, on its layers, at a chosen scale. |
| `cad_scan` | 3D scans from scanners and phone apps: STL, OBJ, PLY, LAS and XYZ files of millions of points or triangles, with their colours, for the 3D view to show. Finds the flat surfaces in them, by all the points around a click, and how a scan lies, to put it level and square. Cuts them by a plane. |
| `cad_fit` | Editable sheet metal parts out of 3D scans of them: finds the flat sides, the thickness, the bends, the outlines and the holes, and measures how far the scan is from the part. So far only tried on scans made by computer. |
| `cad_solid` | 3D parts: sheet metal (plates, flanges, reliefs, hems, jogs, stamps, louvres, beads, stiffeners, holes) as a closed mesh and as a flat pattern with bend lines and a bend table, unfolded by a K-factor, DIN 6935 or a table of measured bends, plus files for a laser cutter and STL export, and a software renderer for the 3D view. Also exact solids: box, cylinder, cone, sphere, torus, wedge, extrude (straight, slanted or tapered), revolve, sweep (along lines, arcs, splines and helixes), loft (straight or smooth), union, subtract, intersect, fillet and chamfer, with STEP export. Reads STEP, IGES and ACIS (SAT) files from other programs, assemblies, colours and all, and recognises the sheet metal in them. Outlines may have splines and ellipses in them, though not yet for tapers and sheet metal; sheet metal parts turn into exact solids too. Either can be mirrored into its opposite hand, sketches and history included. The outlines of their round faces can be found for any direction of view. Workshop views of either: lines and arcs seen from any side, hidden lines and sections, and a whole workshop drawing on one sheet: views, sizes, flat pattern, bend table and title block, drawn again when the part changes. And 2D sketches: lines, arcs and circles held by constraints and driving dimensions, with their own solver, which shape a part, are folded into one, or sit on a face of a solid to add to it or cut from it, and assemblies: placed parts, copies in rows and circles, mates between faces, edges and holes, a clash check and a parts list. |
| `dart_cad_viewer` | Flutter widgets: `CadView` (pan/zoom, selection, grips, object snaps, command previews, measuring, keyboard control) and `CadLayerList` (filter, solo), driven by a `CadViewController` that runs the AutoCAD-style commands, and `CadPartView` (3D view of a part: orbit, zoom, edge and face picking). The only package that imports Flutter. |

The DartCAD app in `app/` puts these together for desktop, mobile and the
web; see [app/README.md](app/README.md) for its controls.

## Website

The DartCAD website (home, developers, support and privacy pages, in 20
languages) is a static site in [`site/`](site/README.md), with its SEO and
link checker and artwork generator in `tool/site/`.

## Roadmap (viewer first)

1. ~~Format detection and version headers for DWG and DGN.~~
2. ~~DWG R13-R2000 sections, classes, object map and the core entities.~~
3. ~~DGN V7 elements (line, line string, shape, arc, ellipse, text,
   complex chains/shapes, fills, colour tables, working units).~~
4. ~~`cad_graphics` display list and `CadView` canvas with fit, pan and
   zoom.~~
5. ~~DWG 2004+ paged containers, including R2007's Reed-Solomon pages.~~
6. ~~DGN V8 (OLE container, model and element streams, sheets and
   reference attachments).~~
7. ~~Layout viewports, hatches, linetypes~~; ~~TrueType fonts and MTEXT
   formatting; xrefs; SHX text~~.
8. ~~Trax integration: open DWG/DGN files from the file tile~~ (branch
   `feat/cad-viewer`, waiting on how Trax gets the packages).

## Verification

- DWG: entity-by-entity against LibreDWG's `dwgread -O JSON` (used only
  as an external oracle). All 130 R13-R2018 drawings in
  LibreDWG's test data read with no warnings.
- DGN V7: against GDAL's `ogrinfo` on GDAL's and dgnlib's sample files.
- DGN V8: there is no public spec. The format was worked out from 128
  real signalling drawings, 100 of them with the PDF plot made from the
  same file (`tool/compare_pdf.sh` renders them side by side), and from
  GDAL's reference output for its V8 test file. The notes in
  `packages/cad_dgn/lib/src/v8.dart` say what each offset was checked
  against.
- Rendering: `RENDER=a.dwg,b.dgn fvm flutter test
  test/render_corpus_test.dart` in `packages/dart_cad_viewer` writes PNGs
  to `corpus/_renders/`.

## Clean-room note

LibreDWG (`~/repos/libredwg`) is **GPLv3**. This repo is Apache-2.0, so
don't copy code from it or port it. Work from published specs (ODA *Open
Design Specification for .dwg files*, the Bentley/ISFF V7 docs). Only use
LibreDWG as a black box, e.g. `dwgread` output as a comparison oracle in
tests.
