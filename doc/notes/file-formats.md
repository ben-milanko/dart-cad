# File format notes

The code's comments are the full account. This is what to look for.

## DWG and nanoCAD

- DWG is read only. There is no DWG writer; drawings save as DXF (AC1015).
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
  until Ben says they have.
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
