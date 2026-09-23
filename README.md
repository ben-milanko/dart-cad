# dart-cad: Flutter DWG and DGN viewer

A pure-Dart reader and Flutter viewer for AutoCAD DWG and MicroStation DGN
drawings. No ODA SDK, no native libraries, no platform channels. It runs on
mobile, desktop and the web.

It uses the same approach as [dart-pdf](https://github.com/ben-milanko/dart-pdf):
lenient parsers written from the file-format specs, a format-neutral model,
a pure-Dart display list, and a thin Flutter layer on top. The first
consumer is Trax, which already lists DWG as a CAD file type but can't open
it.

> Status: scaffold. Nothing is parsed yet except format detection
> (`sniffCadFormat`).

## Packages

| Package | Role |
| --- | --- |
| `cad_model` | Format-neutral drawing model: entities, layers, blocks, line styles, colour tables, units. Also format detection. |
| `cad_dwg` | DWG reader (R13 to 2018+, `AC1012`–`AC1032`) into `cad_model`. |
| `cad_dgn` | DGN reader (V7 ISFF and V8 OLE) into `cad_model`. |
| `cad_graphics` | Drawing to display list: block/cell expansion, ByLayer/ByBlock resolution, linetypes, curve tessellation, extents. |
| `dart_cad_viewer` | Flutter widget: pan/zoom canvas, layer panel, model/layout spaces. The only package that imports Flutter. |

## Roadmap (viewer first)

1. Format detection and version headers for DWG and DGN.
2. DWG R2000 (`AC1015`) sections, classes, object map, and the core
   2D entities: line, polyline, arc, circle, text, insert.
3. DGN V7 elements (line, line string, shape, arc, ellipse, text, cell).
4. `cad_graphics` display list and `CadView` canvas with fit, pan and zoom.
5. DWG 2004+ (`AC1018`+): compressed and encrypted section pages.
6. DGN V8 (OLE container, model and element streams).
7. Layouts and paper space, xrefs, hatches, dimensions, SHX/TTF text.
8. Trax integration: open DWG/DGN files from the file tile.

## Clean-room note

LibreDWG (`~/repos/libredwg`) is **GPLv3**. This repo is Apache-2.0, so
don't copy code from it or port it. Work from published specs (ODA *Open
Design Specification for .dwg files*, the Bentley/ISFF V7 docs). Only use
LibreDWG as a black box, e.g. `dwgread` output as a comparison oracle in
tests.
