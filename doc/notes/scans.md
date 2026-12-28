# Photo and scan notes

- **Accuracy is unproven.** Tracing and fitting have only been tried on photos
  and scans made by computer. The app says so for fitted parts. Take that out
  only after a real scan was checked against caliper sizes.
- `cad_trace`: `PHOTOTRACE` for a flat part photographed on a printed marker
  sheet, `PAPERTRACE` for a drawing on paper. The marker ids of each paper size
  must never change, because printed sheets stay in use.
- `cad_scan` reads STL, OBJ, PLY, LAS and XYZ. A scan is a block with
  `CadBlock.scan` (run time only) and a source of kind `scan` that names its
  file; a saved DXF finds it only in its own folder. No LAZ, E57 or GLB.
- `SCANALIGN`, `SCANSLICE`, `SCANFIT`, `SCANCOMPARE` in
  `cad_commands_scan.dart`. `cad_fit` finds plates, bends, outlines and holes,
  but no hems or beads, and details about 3 mm wide come out misshapen.
- Hovering must not fit surfaces: it is slow.
- Photos are of client work, so nothing is sent to an online service.
- `scan_tools_test.dart`, "a scan is lined up by three clicks", fails now and
  then on a busy machine. The cause isn't known.
