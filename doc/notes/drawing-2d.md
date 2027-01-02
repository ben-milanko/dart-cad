# 2D drawing notes

Read before work on selection, dimensions, hatches, blocks, viewports, text or
PDF.

## Editing

- `isSelectable` in `cad_view_controller.dart` is the one test for locked and
  hidden layers. Use `entitiesInBox`, not the pick index directly, and
  `shownEntities` for what is on screen.
- Any new edit path that replaces entities must call `recordReplacement`
  (`cad_model`, `lineage.dart`), or a DGN save writes the object as new.
- `CadEditSession.change` does nothing when only `blocks` are given.
- `CadLayer.copyWith` drops `fromXref` on purpose: the DXF writer skips layers
  marked that way.
- `defineLayer` can change a layer definition, its name and the current layer
  in one step. Only the originating view follows the current-layer choice.
- Move inserts only through `transformSelection` and `replaceEntities`, which
  take fitted 3D parts along.
- A new `CadPrimitive` needs a case in `cad_pdf/lib/src/exporter.dart` and its
  `spatial` set, or it is drawn flat at height 0 in 3D.
- Paste follows the pointer until a click. A pasted part is a design of its
  own; COPY and arrays make linked copies.

## Dimensions and leaders

- `CadDimension` has points, typed text and a `CadDimStyle`; `picture` is what
  draws. Moving keeps the file's picture, any other edit redraws.
- `links` say what each point is on, and `followObjects` moves them. Saved as
  DIMASSOC. On a sheet, links through a viewport are private xdata
  (`DARTCAD_LINK`), which other programs don't follow.
- Over 3D parts nothing is stored: `followParts` looks up what a point is over
  at each edit. What can't be told is marked red with "?" rather than guessed.
- Limits: DWG radius, diameter, angular and ordinate dimensions are untested on
  real files; leaders don't follow a style edit; `$DIMSTYLE` isn't kept.

## Hatches and blocks

- Use `pointInHatch`, not `CadHatch.seed`: seeds in real files are often on a
  corner or far away. A hatch of several separate areas stops following its
  boundary at the first edit. Text isn't left clear.
- `insertableBlocks` is the one test for a drawing's own named block, and
  `wouldNest` stops a block getting into itself. Editing a block is a space,
  `CadBlockSpace`.
- Not there: inserting another file as a block, different scales in INSERT.

## Viewports and layouts

- A layout is known by its block, not its name. Its first viewport is the sheet
  itself: never entered, never measured through.
- While `CadViewController.activeViewport` is set, `entities`, `toWorld`,
  `scale`, `center` and `rotation` are the model's, seen through the viewport.
  `layout != null` only means that a layout is open.
- Everything drawn on the canvas must allow for `rotation`.
- A new `CadViewport` field goes in both `copyViewport` (`cad_edit`) and
  `CadViewport.withBoundary` (`cad_model`), or it gets lost.
- Layer overrides in a viewport are written to DXF. Check the loss report
  before saving a DWG copy.

## Text and fonts

- `CadTextRun.bounds` allows room for different fonts. For the measured
  single-line cap box use `CadPictureRecorder.textCorners(capBox: true)` on
  demand. Keep font layout out of the pick index.
- A text names a style, not a font. A new place that makes a `CadTextRun` from
  drawing text must pass `strokeFonts`, `bigFont` and `lineweight`, or it
  silently gets the stand-in font.
- What is recorded in a font must depend on `CadPictureRecorder.fontsVersion`.
- Missing SHX fonts are replaced by look-alikes made from the Hershey fonts.
  The SHX reader has never seen a real AutoCAD or nanoCAD font. Those are
  someone's property: never commit one.

## PDF

- Export and import are in `cad_pdf`, on the DartPDF packages. The app's
  viewer is `dart_pdf_editor`.
- Arabic, Hebrew and Indic text comes out as "?": nothing here shapes text yet.
- `import_fonts.dart` works around two faults in DartPDF 16.6.0: `/ToUnicode`
  given as the name `/Identity-H`, and single-letter glyph names in
  `/Differences`. The fix belongs in DartPDF, which is a separate
  repository.

## Names not known when typed

WBLOCK, GROUP, DRAWORDER, OSNAP, LTSCALE and QSELECT have no command yet.
