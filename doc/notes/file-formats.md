# File format notes

The code's comments are the full account. This is what to look for.

## DWG and nanoCAD

- Save defaults to DXF for an opened DWG. `_saveDwg` makes an R2000 copy.
  Check the [support list](../../packages/cad_dwg/README.md#saving-a-copy).
  Combine import and export loss counts and reader warnings before choosing
  a name. A copy never changes the source path. Check all windows, including
  tabs still loading, before writing. If the file is open, show its name
  and wait for a retry or cancel. A native chooser covers app notices.
- `cad_dwg/lib/src/part_record.dart` reads and encodes the design kept on a
  block. The DARTCAD XRECORD holds base64 UTF-8 in group 1 strings. R2007
  and later store these as inline UTF-16LE, even though dictionary keys
  move to the string stream. Check the owners before trusting the record.
- `dwg_writer.dart` assigns handles and names before writing references.
  `dwg_entities.dart` prepares entity data, including linked children.
  `dwg_tables.dart` supplies controls, dictionaries, layouts, block records
  and variables. `r2000_writer.dart` finishes the checksums, primary header,
  auxiliary header and second header.
  Keep the reader's test containers separate. `dwg_verify.dart` compares
  a fresh read against the plan before returning bytes.
- Run `tool/write_samples.dart OUT_DIR` in `packages/cad_dwg`. Compare
  `expected.json` with independent readers. Verbose `dwgread` can report
  the unused HANDSEED as unresolved. Check it equals the next free handle.
  `test/dwg_save_test.dart` also checks object links and section boundaries.
- R2000 comparison against 24 files, using the ODA specification and
  inspecting file data. All have six locators and a 123-byte auxiliary
  header at byte 97. Three have maintenance byte 6, 512 bytes of padding
  after the classes and the 53-byte free-space record. We use this layout.
  The other 21 have maintenance byte 15, four padding bytes and a null
  free-space locator. A new copy has one save and zero timestamps.
  Its empty preview takes 37 bytes. A real thumbnail moves the next section.
- Four trailing BS fields after Continuous are described as optional in
  chapter 9. All 24 drawings have them. Their values vary. The writer uses
  four -1 values as seen in one file. GDAL expects to read them before
  the checksum. Compare the parsed end with the CRC position in tests.
- The second header repeats the version and maintenance bytes, code page,
  six section slots and 14 handles. As in the comparison files, slot 4
  has no address there. The primary header locates the four-byte template
  after the second header. It has an empty description and MEASUREMENT.
  Handle values and encoded sizes vary with the drawing.
- The class table declares LAYOUT, ACDBDICTIONARYWDFLT and ACDBPLACEHOLDER.
  Layers point to the Normal placeholder in the plot style dictionary.
  The root also has group, layout, multiline style and plot settings
  dictionaries. Other programs can add classes, objects and dictionaries
  for materials, colour books, visual styles, scales, history or private
  data. Only write records for supported data. Never copy a class table
  or object handles from another file.
- An attached or overlaid xref stores its path and flags in BLOCK_HEADER.
  Omit both links to the first and last entity (ODA 20.4.52). Keep BLOCK,
  ENDBLK and the list of INSERT handles. Never embed loaded geometry, layers
  or cached part data. Check `xrefs.dwg` alongside its references. GDAL
  only exposes host geometry. Use `dwgread` to check modes and paths.
  Desktop DWG copies use `DrawingLinks.pathsForCopy` after the chooser.
  Re-encode with path overrides only when needed. Keep the source drawing
  and undo history untouched. DXF's `moveTo` changes both.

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
