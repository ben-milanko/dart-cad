# 3D part notes

Read before work on sheet metal, solids, sketches, assemblies or imports.
The aim is full 3D sheet metal design in DartCAD instead of nanoCAD,
including editing the history of parts made in nanoCAD.

## How a part is stored

- A part is a block. Placing it is an ordinary insert, so many inserts share
  one part. Its entities are drawn from the part, so other programs show it.
- `CadBlock.source` holds the design as JSON: `dartcad` (1), a random `id` that
  never changes, `kind`, `units`, `data`. `PartSource` in `cad_solid` reads and
  writes it. The source is the truth: to change a part, decode, change, build
  the entities again and replace the block in one undo step.
- Refer to a part by its source `id`, never by the block's name. An unknown
  kind or a newer version is shown and kept, but not offered for editing.
- Faces are `CadFace`s, with `hiddenEdges` where an edge isn't a real one.
- DXF keeps the source in an XRECORD named `DARTCAD` in the block record's
  extension dictionary. The DWG reader recovers it from R2000 and later
  files if the other program kept it. This still needs a test with a DWG
  saved in nanoCAD. DGN can't hold it.

## Sheet metal

- When converting a selection, `SheetMetalModel.fromDrawing` returns the
  placement and the objects that formed the outer loop and its holes.
  `keepPart` replaces just those objects in the same undo step that adds
  the block and its insert. DGN keeps the outline.

- `SheetHistory` has ordered steps; `build()` leaves out a step that no longer
  fits and says why. A new `SheetHistory` made from another must pass
  `parameters` on.
- A new kind of step or size: `sizesOf` (`sheet_sizes.dart`), its label in
  `part_sizes.dart`, its icon and name in `sheet_history_list.dart`, and a
  `size:` on its field in `sheet_metal_panel.dart`. Without them it takes no
  formulas and agents can't see it.
- A new flange option goes in `flangeOptions` only, which feeds panel and tree.
- `SheetFlange.radius` is as typed: read `insideRadius(thickness)`. `angle` is
  how far the sheet turns; `shownAngle` is what people see.
  `FlangePosition.tangent` is our reading of nanoCAD's option, not confirmed.
- New parts start at K-factor 0.4, which matched a real bracket.
- Change a part's sketch only through `withSketch`, which moves flanges to the
  right edges, and call `followProfile()` after changing sizes another way.
- `SMRULED` shells: change the history through `PartSource.withHistory`.
- UNION of sheet metal and solids keeps the part sheet metal; the joined solids
  are steps of type `body` and stay out of flat patterns on purpose.
- A hole inside a stamp makes stiffeners elsewhere on the part fail.

## The solid engine

- Our own, in Dart, with no native library. It was chosen over Open
  CASCADE. It throws `SolidException` rather than return a doubtful solid, and
  the app shows the message and keeps the originals.
- Faces span at most half a turn, so a full cylinder has two sides.
- A new field on `SolidFeature` must be passed on in `scaled`, `mirrored`,
  `_with`, `copyWith` and `withProblem`. New keys in a part's `data` are carried
  over in `PartTwin._as`.
- Never match edges by index: the order of `partEdges` changes with sizes. Use
  `EdgeFollower`. MCP picks only resolve against the snapshot that issued
  them. Re-list after an edit, even if the edge count stayed the same.
- Not there: taper with splines or a slant, smooth lofts to a tip, fillets
  along free sides or where pipes meet, splines in sheet metal and sketches,
  shells with walls of different thickness, PRESSPULL on curved faces or sheet
  metal.
- Outside check: `cadquery-ocp` (Open CASCADE) from PyPI in a venv outside the
  repository opens our STEP files. Read every solid in a file, and compare
  volumes with a fine mesh. It calls creased faces valid, so test for creases.

## Editing in the main view

- `PartEditing` (sheet metal) and `SolidEditing` (solids) are one per tab.
  Every change goes into the drawing at once as one undo step. `PartInPlace` is
  the shared base; `PartEditing` still has its own copy of it and should move.
- Selecting an object or starting a command ends the editing. While a part is
  edited, change it through `_edit` or `_editSolid`, never `keepPart`.
- After a change compare references by `CadPlace.path`, not by identity.
- The separate pages stay for DGN, narrow windows and parts the view doesn't
  show. A double-click on a part nested in a block opens the block editor.
- `Sketch` is stored solved, so a part builds without solving. Lines that only
  happen to meet come apart when sizes change.

## Assemblies and moving

- Fits (`Mate`) point at a plane, axis or point in the part's own coordinates,
  not a face number. When fits contradict each other nothing moves.
- A command in space sets `CadCommand.inSpace`; one that moves without copying
  sets `carries`, so that its preview shows what comes along.
- Sheet metal is not scaled, because its thickness would change.

## Files from other programs

- `readSolidFile` tells STEP, IGES and ACIS (SAT, SAB) apart by content.
- Only tried on files made with ezdxf and Open CASCADE, not on files from
  commercial programs with round faces.
- Not there: writing SAT or IGES, IGES primitives and boolean trees. 3DSOLIDs in
  DWGs still show only edges (`cad_dwg/lib/src/acis.dart`) and could use the
  ACIS reader in `cad_solid`, within the layering rules.
- Linked parts are ordinary xrefs. `LinkedFiles` reads only in the drawing's
  folder tree and in folders the person picked. Keep it so: a drawing from
  someone else must not open arbitrary places or network shares.
