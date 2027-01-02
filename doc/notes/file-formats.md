# File format notes

The code's comments are the full account. This is what to look for.

## DWG and nanoCAD

- Save defaults to DXF for an opened DWG. `_saveDwg` makes an R2000 copy.
  Check the [support list](../../packages/cad_dwg/README.md#saving-a-copy).
  Combine import and export loss counts and reader warnings before choosing
  a name. A copy never changes the source path. Check all windows, including
  tabs still loading, before writing.
- `cad_dwg/lib/src/part_record.dart` reads and encodes the design kept on a
  block. The DARTCAD XRECORD holds base64 UTF-8 in group 1 strings. R2007
  and later store these as inline UTF-16LE, even though dictionary keys
  move to the string stream. Check the owners before trusting the record.
- `dwg_writer.dart` assigns handles and names before writing references.
  `dwg_entities.dart` prepares entity data, including linked children.
  `dwg_tables.dart` supplies controls, dictionaries, layouts, block records
  and variables. `r2000_writer.dart` finishes checksums and the two headers.
  Keep the reader's test containers separate. `dwg_verify.dart` compares
  a fresh read against the plan before returning bytes.
- Run `tool/write_samples.dart OUT_DIR` in `packages/cad_dwg`. Compare
  `expected.json` with independent readers. Verbose `dwgread` can report
  the unused HANDSEED as unresolved. Check it equals the next free handle.
  `test/dwg_save_test.dart` also checks object links and section boundaries.
- nanoCAD's own object types start with `MCS`. They are drawn from the picture
  stored in each object (`cad_dwg/lib/src/proxy_graphics.dart`).
- `CadBlock.surfaces` has a part's faces and is lazy; `hasSurfaces` is cheap.
  `recognizeSheetMetal` turns them into an editable part. It refuses welded
  frames, solid blocks and cut-outs that touch a bend.
- `CadBlock.history` is nanoCAD's own list of steps, read from undocumented
  objects (`solid_history.dart`). `sheetHistoryFrom` matches those steps to what
  they made. How a suppressed step is stored is unknown: no sample had one.
- There is no way back into nanoCAD as an editable part. STEP gives it a plain
  solid.
- A drawing's preview picture, inside the DWG, is a quick check of the view.

## DGN

- V8 has no public spec. The facts are in the comments of
  `cad_dgn/lib/src/v8.dart` and at the head of `v8_writer.dart`.
- `encodeDgn` changes elements in a copy of the original, reads the result back
  and throws on a mismatch. The link from object to element doesn't survive an
  isolate, so encode on the main one.
- Saved DGN files have not been opened in MicroStation. Keep the app's warning
  until they have.
- Not saved, and listed for the person: new or changed sheets, references,
  block definitions, draw order. Simplified: MTEXT, splines, leaders.
- New DGN files and V7 can't be written.
- Line thickness isn't in a DGN, only a weight number. The table in
  `default_colors.dart` was chosen to match plots.
- Not drawn: radius and angle dimensions, cross-hatching, patterns of repeated
  cells, for want of a sample.

## Checking without the corpus

- `ezdxf` from PyPI, in a venv outside the repository, writes DXF files to read
  and audits ours.
- Test builders: `packages/cad_dwg/test/support`,
  `packages/cad_dgn/test/dgn_builders.dart`.
