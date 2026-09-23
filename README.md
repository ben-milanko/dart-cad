# dart-cad: Flutter DWG and DGN viewer

A pure-Dart reader and Flutter viewer for AutoCAD DWG and MicroStation DGN
drawings. No ODA SDK, no native libraries, no platform channels. It runs on
mobile, desktop and the web.

It uses the same approach as [dart-pdf](https://github.com/ben-milanko/dart-pdf):
lenient parsers written from the file-format specs, a format-neutral model,
a pure-Dart display list, and a thin Flutter layer on top. The first
consumer is Trax, which already lists DWG as a CAD file type but can't open
it.

> Status: viewer working. DWG R13 through R2018 (every release since
> 1994) and DGN V7 are read. Model space and paper-space layouts (with
> their viewports) render in the Flutter `CadView` and the DartCAD app
> (`app/`), including hatches. Not yet: DGN V8, pre-R13 DWG, linetype
> dashes, SHX fonts, leaders/tables/images.

## Packages

| Package | Role |
| --- | --- |
| `cad_model` | Format-neutral drawing model: entities, layers, blocks, line styles, colour tables, units. Also format detection. |
| `cad_dwg` | DWG reader (R13 to 2018+, `AC1012`–`AC1032`) into `cad_model`. |
| `cad_dgn` | DGN reader (V7 ISFF and V8 OLE) into `cad_model`. |
| `cad_graphics` | Drawing to display list: block/cell expansion, ByLayer/ByBlock resolution, linetypes, curve tessellation, extents. |
| `dart_cad_viewer` | Flutter widget: pan/zoom canvas, layer panel, model/layout spaces. The only package that imports Flutter. |

## Roadmap (viewer first)

1. ~~Format detection and version headers for DWG and DGN.~~
2. ~~DWG R13-R2000 sections, classes, object map and the core entities.~~
3. ~~DGN V7 elements (line, line string, shape, arc, ellipse, text,
   complex chains/shapes, fills, colour tables, working units).~~
4. ~~`cad_graphics` display list and `CadView` canvas with fit, pan and
   zoom.~~
5. ~~DWG 2004+ paged containers, including R2007's Reed-Solomon pages.~~
6. DGN V8 (OLE container, model and element streams).
7. ~~Layout viewports, hatches~~; xrefs, linetypes, SHX/TTF text.
8. Trax integration: open DWG/DGN files from the file tile.

## Verification

- DWG: entity-by-entity against LibreDWG's `dwgread -O JSON` (used only
  as an external oracle). All 130 R13-R2018 drawings in
  LibreDWG's test data read with no warnings.
- DGN V7: against GDAL's `ogrinfo` on GDAL's and dgnlib's sample files.
- Rendering: `RENDER=a.dwg,b.dgn fvm flutter test
  test/render_corpus_test.dart` in `packages/dart_cad_viewer` writes PNGs
  to `corpus/_renders/`.

## Clean-room note

LibreDWG (`~/repos/libredwg`) is **GPLv3**. This repo is Apache-2.0, so
don't copy code from it or port it. Work from published specs (ODA *Open
Design Specification for .dwg files*, the Bentley/ISFF V7 docs). Only use
LibreDWG as a black box, e.g. `dwgread` output as a comparison oracle in
tests.
