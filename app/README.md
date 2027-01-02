# DartCAD

The app for dart-cad: opens and edits AutoCAD DWG (R13–2018) and DXF
(R12–2018) and MicroStation DGN (V7 and V8) drawings, and imports PDFs, on macOS, Windows,
Linux, iOS, Android and the web. Save a copy as DXF or DWG (AutoCAD 2000).
Before saving a DWG, DartCAD lists what could be lost. Keep the original.
You can also save supported edits to DGN V8.

## Parts from other programs

STEP files (.step and .stp), IGES files (.igs and .iges) and ACIS files (.sat,
.sab, .smt and .smb) open like a drawing, in the 3D view and in millimetres:
each part is a block, and assemblies keep their structure, names and colours.
IGES files often have only surfaces, which are joined where they meet and
become a solid if they close. Import > Add a STEP, IGES or SAT file
(`STEPIMPORT`, `IGESIMPORT`, `ACISIN`) puts them in the open drawing instead,
in its units. Parts that are sheet metal can be changed with a double-click.
Of others there is only the shape. What can't be read is left out, and the
command line says so.

## Opening and saving

Open a drawing with the button, Cmd/Ctrl+O, or by dropping a file on the
window (desktop and web), or start a new one (Cmd/Ctrl+N). Recent files
are listed on the start screen (not on the web, where files have no path
to reopen). On desktop, xrefs and images (DWG and DXF) and DGN reference
attachments are read from the drawing's folder, and so are the SHX fonts
its text styles name.

Fonts from elsewhere are added with Add fonts in the File menu: pick
.shx, .ttf, .otf or .ttc files, all at once if you like. The app keeps its own copies (in a
browser, until the page closes) and uses them for every drawing. Text whose
SHX font is missing is drawn in one of DartCAD's own stroked fonts, which
resemble the usual ones (txt, simplex, romans, isocp and so on); text in
letters these lack, such as Cyrillic, is drawn in an ordinary font.

Text can be put in any font of the computer, in the added ones and in the
stroked CAD fonts: with Font in the Properties palette, for the selected text
or for new text, or with `STYLE` (`ST`), which edits the drawing's text styles.
`TEXT` and `MTEXT` have a Style option. A text names a style and not a font,
so a font no style has makes a new one. The web version brings the Liberation
fonts, which are as wide as Arial, Times New Roman and Courier New; Chrome and
Edge can also offer the computer's fonts, once you allow it. A DGN can only
keep the fonts it has, and saving one says so.

Save (Cmd/Ctrl+S) writes back over a DXF or DGN V8 file you opened, first
listing anything that would be lost or simplified; anything else, and
Save as DXF, asks where: a save dialog on desktop, a download on the web,
the share sheet on phones. A dot after the file name means there are unsaved
changes, and closing the drawing, the window or the browser tab asks first,
as does Back on Android. Swiping the app away on a phone can't ask.

**File → Save as DWG…** (`_saveDwg`) makes an AutoCAD 2000 copy. It uses
the same picker, download or share sheet as DXF. It leaves the tab and its
path alone. Save still defaults to DXF for a drawing opened from DWG.
On desktop, an AI agent can start **Save as DWG**, but only you can confirm
the save. If you pick a DWG that is open, DartCAD shows its name.
Choose another name or cancel to leave the file untouched.

The first time, check the reminder to open the copy in the CAD program
that will use it. The same dialog lists known losses from opening and
saving, with counts, before you choose a destination. Cancel stops the save.
A copy with losses leaves unsaved edits marked. For example, true colours
become indexed colours and images are left out. On desktop, the copy points
to linked files from its new folder. Check the paths named in any warning
after saving. Downloads and phone shares keep the original paths. Send the
linked files too and keep the same relative folder layout.
See [DWG support and checks](../packages/cad_dwg/README.md#saving-a-copy).

A drawing opened from a DGN V8 file also has Save as DGN, which has the
Cmd/Ctrl+Shift+S shortcut there. The saved file is the original with the
edited objects changed in it, so everything DartCAD doesn't read stays.
What can't be saved this way (new or changed sheets, references and block
definitions, and the draw order) is listed, and the drawing keeps its dot.
The files have not been checked in MicroStation yet, so the first time you
save over a DGN the app says so.

A save that is cut short doesn't cost you the file it was replacing: the new
version is written beside it and then swapped in. Where only the file itself
can be written (the macOS sandbox, read-only folders), the new version is
kept in the app's folder until it is in place, and opening the drawing again
finishes the save.

On Windows and Linux, files named when the app is started open in it. On
Windows a drawing that is double-clicked goes to the DartCAD that is running,
and the installer (`windows/installer/dartcad.iss`) offers DartCAD for DWG, DXF
and DGN files.

## Tabs

Every file opens in a tab of its own, drawings and PDFs side by side, each
with its own undo, view and running command. Opening or dropping several
files gives each a tab. A dot marks unsaved changes, and closing asks about
them once.

- Ctrl+Tab and Ctrl+Shift+Tab (or Ctrl+PageDown and PageUp) step through
  them; Cmd/Ctrl+W or a middle click closes one.
- Drag a tab to move it. Resting on one shows a picture of it.
- Right-click a tab to close the others or those to its right, sort by name,
  or show the file in its folder.
- New view of this drawing in that menu (or `NEWVIEW`) shows it a second time,
  for its model and a sheet side by side. Views share edits and undo.
- The button at the end of the row shows them all, to search, select, close
  or save copies of. On phones the button at the top left does.
- On macOS, New window in the File menu (or `NEWWINDOW`) opens another window.
  Drag a tab out of its row, or choose Move to new window, for a window of its
  own, and drop it on another window's row to move it there. It goes as it is,
  with its undo and running command.
- On desktop, the files open last time open again, on macOS in the same
  windows, places and panel layouts. The macOS sandbox lets it: opening a file
  keeps leave to read and save it.

## PDFs

Opening a PDF (or dropping one on the window) shows it, with search,
thumbnails and printing, over the drawing you have open, which stays as it is.
Import as drawing turns the page, or all pages, into lines, arcs, curves, text,
filled areas and pictures on the PDF's layers, in a new drawing or the open
one. Give it the scale printed on the sheet and lengths come out at their real
size; when the PDF says its scale, that is filled in. Import PDF in the File
menu (or `PDFIMPORT`) goes straight to it for the open drawing.

A scan has only a picture to import. Transparency comes in as paler colours,
and text whose letters the PDF doesn't name comes in as shapes. Saving as DXF
writes the PDF's pictures beside the file on desktop; where only the file
itself can be written (the macOS sandbox, phones, the web), a message lists the
pictures it is without.

## Export as PDF and printing

Export as PDF and Print (Cmd/Ctrl+P), in the file menu, ask which sheets to
include, the paper and the colours. Sheets come out at the paper size and
scale they are set up for, and hidden layers stay out. The model fits the paper
or comes out at the scale you give, all of it or only what the window shows.
`PLOT` and `EXPORTPDF` do the same from the command line. Print then shows a
preview with the printer's own options.

Text uses the drawing's fonts when the device has them, and other fonts of the
device for characters those lack. That isn't done in a browser yet, so on
the web only Western European, Greek and common symbols come out. Arabic,
Hebrew and Indic text isn't supported yet, and shows as `?` with a message
saying so.

## Viewing

| Action | Mouse / touch | Keys |
| --- | --- | --- |
| Pan | Middle or right drag; one-finger drag on touch; hand tool | Arrows |
| Zoom | Wheel, pinch, toolbar | `+` / `-` |
| Zoom extents | Double-click the middle button, toolbar | Home, `ZE` |
| Zoom to a box | Box tool, then drag | `Z` |
| Measure | Ruler tool, then two clicks (snaps) | `DI`, Esc to clear |
| Measure an area | Ruler tool, Area, then the corners and Enter; its Object option measures closed objects and adds them up | `AA` |
| Find text | Page icon in the toolbar, or the file menu | Cmd/Ctrl+F, `FIND` |
| Properties and layers | Side panel (a drawer on phones) | Cmd/Ctrl+L |
| Drawing info and reader messages | ⓘ in the toolbar | Cmd/Ctrl+I |

Find marks every visible text in the current space (model or layout) that
contains what you type, in any case, including text inside blocks. Enter
goes to the next match and Shift+Enter to the previous one.

## Editing (AutoCAD style)

Type a command anywhere over the drawing. It appears on the command line.
Enter or Space runs it, and on an empty line repeats the last command.
Right-click is Enter while a command runs, else a context menu. Esc
cancels. The ribbon at the top starts the same commands.

On a phone, tap the command line below the drawing. Type a command or
tap a suggestion. For example, enter `LINE`, tap a start point on the drawing,
enter `@30,10` to draw 30 units to the right and 10 up, then tap Enter on the
empty line to finish. Drag a point or grip to place it above your fingertip.
The keyboard button hides the keyboard without ending the command. Tap the
history button to see earlier prompts and results.

The pencil opens the ribbon tools by tab. Search by name or alias, or tap a
drafting aid such as ORTHO. Hold OSNAP or POLAR to change its settings.
The bottom right button opens Layers, or Properties when objects are selected.
Tap the panel title to switch to another panel, such as Blocks or Viewports
on a layout.

The ribbon can be arranged: right-click a button to remove it or change its
size, or a tab to hide it. Customize the ribbon, in the same menu and beside the
tabs, adds tools, sections and tabs, moves them, renames them, and puts the
standard ribbon back. A double-click on a tab folds the ribbon away.

| Draw | | Modify | |
| --- | --- | --- | --- |
| `L` LINE | `REC` RECTANG | `M` MOVE | `O` OFFSET |
| `PL` PLINE | `T` TEXT | `CO` COPY | `TR` TRIM |
| `C` CIRCLE | `PO` POINT | `RO` ROTATE | `EX` EXTEND |
| `A` ARC (3 points) | `DLI` DIMLINEAR | `SC` SCALE | `F` FILLET |
| `EL` ELLIPSE | `DAL` DIMALIGNED | `MI` MIRROR | `AR` ARRAY, `ARRAYPOLAR` |
| `POL` POLYGON | `MT` MTEXT | `E` ERASE | `X` EXPLODE |
| `H` HATCH | | `S` STRETCH | `MA` MATCHPROP |
| | | `J` JOIN | `CHA` CHAMFER |
| | | `BR` BREAK | |

Points can be clicked or typed: `x,y`, `@dx,dy` (relative), `d<angle` and
`@d<angle` (polar), or a bare distance along the cursor direction.

- **DGN sheets:** what a sheet shows of the design model is one reference,
  so clicking it selects the whole view. Double-click something in it to go
  to that object in its own model and edit it there; every sheet showing it
  follows. Saving as DXF turns these views into viewports, which stay
  cropped and keep following the model.
- **Viewports:** double-click inside one to go to that place in the model.
- **Selecting:** click objects to add them, Shift+click to remove. Drag
  left to right for a window (objects wholly inside) or right to left for
  a crossing (anything touched); what the box would select highlights as
  you drag. Cmd/Ctrl+A selects all, Esc clears,
  Delete erases. Modify commands use the selection, or ask for one.
- **Grips:** selected objects show grips; drag one to stretch a line end,
  polyline vertex or arc end, change a radius, or move the object.
- **Snaps:** endpoint, midpoint, centre, quadrant, node, insertion,
  intersection (F3 or OSNAP toggles them), plus perpendicular and nearest
  as fallbacks. F8 or ORTHO constrains to horizontal and vertical; F10 or
  POLAR locks onto 45° rays from the last point. F7 shows the adaptive
  grid and F9 snaps to it.
- **Layers:** + adds a layer and makes it current; each layer's menu makes
  it current, locks it (still drawn and snapped, not selectable), freezes
  it (hidden, with everything in the blocks placed on it), sets its
  colour, renames it, or deletes it when nothing is on it. All of these,
  and showing or hiding layers, can be undone and are saved with the
  drawing. The bottom-left tabs switch between model and layouts.
- **Properties:** the Properties tab edits layer, colour, linetype and
  lineweight of the selection, the geometry of a single object, and text
  contents. Double-click text to edit it. With nothing selected it sets
  the layer new objects go on.
- **Undo** Cmd/Ctrl+Z, **redo** Cmd+Shift+Z / Ctrl+Y, **cut, copy
  and paste** Cmd/Ctrl+X, C and V (what is
  pasted follows the cursor until a click places it; a 3D part becomes a
  part of its own), **copy with a base point** Cmd/Ctrl+Shift+C. While a text
  field has focus these keys edit its text instead.

## Solids

- Type `BOX`, `WEDGE`, `CYLINDER` (`CYL`), `CONE`, `SPHERE` or `TORUS`, or
  open Solids on the ribbon's 3D tab (`3D`). Each new solid is placed beside the
  others.
- Or make a solid from closed outlines, right in the drawing. They can have
  lines, arcs, splines and arcs of ellipses that meet end to end. Outlines inside
  another are holes, each outline makes a part of its own, and what was drawn
  stays:
  - `EXTRUDE` (`EXT`) raises them. Taper leans the sides inwards, or outwards
    with a negative angle. Direction asks for two points that show how far
    sideways the far end goes, and Path follows a sloping line, or sweeps
    along a curve.
  - `REVOLVE` (`REV`) turns them about an axis, given by two points or by a
    line (Object).
  - `SWEEP` takes them along a line, arc, circle, ellipse, polyline, spline or
    helix, upright and with their middle on the path, or with another point
    (Base).
  - `HELIX` draws the line of a spring or a thread to sweep along: its middle,
    the radius at the bottom and at the top, and its height. Turns or Pitch
    says how often it goes round, Left winds it the other way. After the sweep
    its radii, height and turns are sizes of the solid.
  - `LOFT` goes from one outline to the next, picked from the bottom up. In a
    flat drawing it asks how far apart they are. Point ends it in a tip.
    Smooth curves the sides through all outlines, and Square ends starts and
    ends them at a right angle.

  Select the part and type `3D` to change its sizes. In a
  DGN drawing, which can't hold parts, select the outlines first and `EXTRUDE`
  and `REVOLVE` open the page.
- Click a solid in the view or in the list to change its sizes, position and
  rotation, or to delete it. The panel shows its volume.
- The list is the solid's history. Right-click a row to name it, to leave it
  out (Suppress) and put it back, or to roll the solid back to it: what is
  added then goes in at that place. A step that no longer fits after a change
  stays in the list with the reason, and is left out of the solid until it
  fits again.
- Save the solids as a `.dcsolid` file, or export STEP (exact faces, for
  other CAD programs) or STL (triangles, for 3D printing), in millimetres.
- With a solid selected, choose Union, Subtraction or Intersection, then click
  the other solid. The originals stay in the list under the result, where
  their sizes can still be changed, and Separate takes them apart again.
- Solids in separate parts are combined in the drawing: `UNION` (`UNI`) joins
  them, `SUBTRACT` (`SU`) asks what to cut from and then what to cut away, and
  `INTERSECT` (`IN`) keeps what they have in common. The first part takes the
  result, in its place and with its name, and the others go. If the first part
  is placed more than once, only the one that was picked changes. Mirrored
  or stretched parts can't be combined. Sheet metal can only be cut from.
- With a solid selected, click some of its edges, then Fillet to round them or
  Chamfer to cut them off. One edge of a smooth outline stands for all of it.
  The radius or distance can be changed later, and Restore edges removes it.
- Sketch draws the outlines for a new extrusion with constraints and
  dimensions, and Edit sketch opens those of any extrusion or revolution. A
  revolution turns about the first construction line in its sketch.
- Click a flat face of a solid, then Add on face or Cut from face, to sketch
  on it. What is added is 10 mm high to start with. A cut goes through all,
  whatever the thickness, until that is switched off. Both stay in the list. It follows the face when the solid under it
  changes, and dimensions from the face's edges keep their size. When the face
  is gone, it stays where it was and the panel says so.
- Solids are changed where they stand in the drawing, in the 3D view: the panel
  has the list and the sizes, each change is one step to undo in the drawing,
  and there is nothing to save apart. Escape lets go of what is picked and then
  ends it, as Finish and any command that works on the drawing do. A
  double-click on another part goes on with that one. The menu beside Finish
  has the files and the workshop drawing. Several solids made together are one
  part (see below).
- Small windows and DGN drawings have a page for them instead. Leaving that puts
  the solids in the drawing, where it can hold them.

## Parts in the drawing

A part made with the solid or the sheet metal tools is kept in the drawing as a
block, `PART1` and so on, which can be copied, moved and turned like any other.
Double-click one, or select it and type `SM` or `3D`, to change it: every copy
follows. Both are changed where they stand. A sheet metal part made in nanoCAD works too: `SM` opens it
with its thickness, bends and holes, found from its shape, under the names and
in the order of nanoCAD's own history, and once you change it, it takes the
place of the nanoCAD part. Steps that are only part of the outline, such as
rounded corners, are listed but can't be changed as steps. A part that was saved
unfolded opens flat with all its bends; leave out its Flatten step to fold it.
Other programs show the block's faces. DXF files keep the design with them; DGN files can't, so
there a part is saved to a file of its own.

## Moving and turning in space

In the 3D view the selection has handles: arrows move it along an axis, squares
between them in a plane, arcs turn it and the square on its own scales it. Drag
one, or click it and type how far, the angle or the factor.

The commands work on any object, over the plan or with the drawing turned. Points snap
at their own height, and typed ones can have a height: `10,20,5`, or `@0,0,5`
for straight up.

- `3DMOVE` moves; choose X, Y or Z to keep to an axis, then click or type how
  far. `MOVE` and `COPY` also go up and down between points they snap to.
- `3DROTATE` turns about an axis through a point, `ROTATE3D` about any line: two
  points, X, Y or Z, the view, or a line, circle or arc.
- `3DSCALE` scales evenly about a point.
- `MIRROR3D` mirrors in a plane: three points, XY, YZ or ZX, the view, or
  something flat.
- `3DARRAY` copies in rows, columns and levels, or round an axis.
- `ALIGN` puts up to three points of an object onto three others.

## Assemblies

Assembly, over the 3D view, opens a panel for putting the 3D parts of a drawing
together. It works on any solid part placed in model space, also those made in
nanoCAD.

- Drag slides a part along the face it is taken by.
- Fit (`ASSEMBLY`) brings two parts together: click a face, hole or edge on the
  part to move, then where it goes on another.
- Fits stay in the drawing. Moving or turning a part takes what is fitted to it
  along, also with `MOVE`, the handles or any other command, and so does
  changing its shape. Mirrored or scaled parts lose their fits. The list under Fits shows them: click one to
  flip it or set the distance between the two, or remove it.
- Fixed in place keeps the selected parts where they are when others are fitted
  to them or moved.
- Move, turn and copy the selected parts by typed amounts.
- Check for clashes (`INTERFERE`) lists the parts that overlap by more than
  0.1 mm. Parts that only touch don't count.
- Parts list counts parts of the same shape, and copies the table as text.

Fits are saved in DXF, not in DGN. PURGE keeps them.

## Materials

`MATERIAL` says what the selected parts are made of: one of ten usual ones, or
one of your own with its density. The Properties panel has it too, with the
weight, from the volume of the part. Parts keep it in the drawing, and it goes
into the parts list and the title block of workshop drawings. The Realistic
style shows parts in the colour of their material, with a finish: plain, matte,
glossy, brushed or polished.

`LIGHT` chooses where the light in the 3D view comes from: point at the place,
or type angles. It moves with you, or stays with the model, and its brightness
can be set. The drawing itself doesn't change.

## Parts and history

A drawing with 3D parts has a tree of them on the left: every part, the steps it
was made in, and under those their sketches and sizes. A block with parts in
it, such as an assembly, has them under it. The tree is a panel like
the others: drag its title to put it elsewhere. `3DHISTORY` hides it and shows
it again, and so does its button on the ribbon's 3D and Sheet metal tabs, and in
the menu for panels on View.

- The field at the top finds parts, steps and sizes by name.
- Choosing a row selects the part and outlines what the step made. Clicking a
  part in the drawing chooses it in the tree, or the step that was clicked
  where the part is open.
- Type a size or a formula to change it. Drag a step to put it earlier or later.
- Right-click a step to rename, suppress or delete it, or to roll the part back
  to it; a line marks the last step that is left. Right-click a part to
  edit, rename, hide or delete it. The eye hides a part too.
- Solids list what was added, taken away and rounded, one step after another,
  and take the same changes. Position, below the steps, is where the whole is.
- Every change can be undone like any other. One that can't be made says why
  and leaves the part as it was.
- Sheet metal parts made in nanoCAD work the same. The first change makes them
  parts of DartCAD. Its other solids list their steps to read only.

## Named sizes and formulas

Type a formula in any size of a sheet metal part, a solid or a sketch, such as
`width / 2 - 1.5`. The size follows when one of its names changes, and ƒ marks
it. Typing a plain number takes the formula away.

- Named sizes, at the top of the panel, is the table of names. Change, rename,
  add or delete them there. A name in use can't be deleted.
- `flange = width / 2` typed in a size makes the name and uses it at once.
- Formulas take `+ - * / ^`, brackets, `pi` and `sqrt`, `abs`, `sin`, `cos`,
  `tan`, `asin`, `acos`, `atan`, `round`, `floor`, `ceil`, `min` and `max`.
  Angles are in degrees. Names can't have spaces and are case-sensitive.
- The names belong to the part and are saved with it. Sketches use those of
  their part. Solids that are combined share theirs; when the same name has
  another size in each, the ones brought in keep plain numbers.

## Sheet metal

Select a closed outline (closed shapes inside it become holes) and choose
Sheet metal on the ribbon's Sheet metal tab, or type `SM`. In a drawing
that can store parts, the new part replaces the outline and its holes in
Model, on the outline's layer and at the same elevation. Other selected
objects stay where they are. Undo the conversion to restore the sketch.
The part opens in 3D.

- Click an edge or a face of the part to select what made it. Its sizes are in
  the panel on the right, with the history of the part. The other parts are grey
  meanwhile; double-click one to go on with that.
- Every change is in the drawing at once, as one step to undo, and is saved with
  it. Finish, or Escape with nothing selected, ends the work on the part.
- A tool that goes on an edge, such as Flange, takes the selected edge or the
  next one clicked. Delete removes the selected feature.
- Sketches open in the same view, which turns square to the piece, with the part
  grey behind them. A new part is drawn beside what there is, and stays there.
  The commands that draw, trim, fillet and dimension are the sketch's tools
  meanwhile, and undo is its own. Finish, saving, or any other command puts it in
  the part as one step to undo; Cancel drops it.
- In a DGN drawing, which can't keep parts, and in a narrow window, a page of its
  own opens instead, with the same tools.

What the tools do:

- `SKETCH`, or `SM` with nothing selected the first time, opens an empty sketch. Finish a closed outline for
  a plate, or the open side view of a part to fold it: each line becomes a flat
  piece, the longest one the base, and each corner a bend. Edit profile changes
  the side view later, along with the width and the side of the line the sheet
  is on. In a sketch, Trim cuts a line, arc or circle back to what crosses it.
- Edit sketch opens the selected piece, the base or a flange, with its outline to
  notch, cut or round. A flange's outline keeps to its length and the edge it
  is on, and has to run along its bend.
- The ribbon's Sheet metal tab has every tool, and so has the toolbar of the
  page. Each is also a command (`SMNEW`, `SMFLANGE`, `SMHOLE`, `SMFLAT`,
  `SMEXPORT` and so on).
- A flange's options are where its length is measured from, whether its angle is
  the bend angle or the one between the faces, whether its radius is the inside
  or the outside one, a K-factor of its own, its direction, position and offset,
  insets, extensions, corners, miters and bend relief. A negative inset takes
  the bend past the end of the edge; an extension makes only the flange beyond
  the bend wider. A step that bends several edges, such as nanoCAD's Bend by edge, has them for all of its
  edges at once; an option they differ in shows `*VARIES*`. In the tree of parts
  and history they are under Edge options. Bend another edge (`SMADDEDGE`) has
  the selected flange bend each edge clicked next with the same options.
- History lists the features in the order they were made. Select one to
  highlight it and change its sizes; drag it to reorder; its menu renames,
  suppresses, deletes or rolls the part back to it. A feature that no longer
  fits says why and is left out until it does. The order is saved with the part.
  Several flanges or holes made by one step are one row, such as
  "Cutout (7) ×2": select it to change the sizes they share together, or open
  it to change one.
- Click an edge of the part, then Add flange. Each flange has its own length,
  angle, bend radius, direction, insets, miters and relief, and can carry more
  flanges. Add hem folds the edge back over the sheet instead.
- Add jog steps the sheet up or down along the edge, so that the part beyond is
  parallel to the rest. It keeps the overall size, taking the holes it lifts
  with it, or adds to it. The part beyond can carry flanges of its own.
- Add bend (`SMBEND`) bends the piece along a line, set by its distance from the
  edge and its rotation. The holes, stamps and flanges past the line go up with
  it, and the flat pattern keeps its size.
- Close corners joins every pair of flanges that meet at a corner. Each corner
  can then be set to meet at the edges or to have one flange cover the other,
  with a gap; it follows when a flange changes.
- Holes go in the piece selected in the list, the base or a flange, by the
  position of their middle and their size. In a flange, X runs along the bend
  and Y away from it.
- Stamps press a round or rectangular dish into the selected piece, with sloped
  walls and an open or closed bottom; Make it a stamp does so with a hole of
  any shape. A louvre is a slot cut along one side and pressed out. The flat
  pattern marks them on a layer of their own, FORMS, and doesn't allow for
  the sheet stretching.
- `SUBTRACT` (`SU`) in the drawing cuts solids out of a sheet metal part: pick
  the part, then the solids, which go. It stays sheet metal, so it still
  unfolds, with the cut in its flat pattern and lasercut file. A cut goes
  square through the sheet, as a laser makes it, also across bends, along the
  line where the solid meets the middle of the sheet. It is a step in the
  history, where the solid's size and place can be changed.
- Thickness, bend radius and K-factor set how far each bend stretches. The
  flat size and the bend table follow every change, with a warning when the
  flat pattern overlaps itself or a hole, stamp or louvre sits too close to a bend.
- The slider unfolds the part, only to look at it. Drag orbits the view, and on
  the page the 3D, Top, Front and Right buttons set it.
- On the page, Finish, or the back arrow, puts the part in the drawing. Cmd+S or Ctrl+S does
  so too and saves the drawing, without leaving the page. A DGN drawing can't
  keep parts, so there it saves a part file.
- The page's menu saves the part as a `.dcpart` file, puts the flat pattern in the
  drawing with its bend lines dashed, makes the file to lasercut it from, or
  exports the folded part as STL in millimetres.

`SM` with nothing selected returns to the part you last worked on.

## Lasercut files

`LASERCUT` (`LC`), also on the ribbon's Sheet metal tab, unfolds the selected sheet metal
parts, or all those in model space, and saves them as DXF for the laser cutter.
Parts made in nanoCAD work too. A window shows each part's blank with the number
of times it is in the drawing, which you can change; 0 leaves it out. Type
the material, and it becomes part of the file's name:
`Bracket v2_Lasercut-2mm Stainless Steel.dxf`. Each thickness gets a file of its
own.

The file is in millimetres at full size and holds only lines, arcs and circles,
each once, with the copies side by side. Cuts are on layer `0` and bend lines
on `BENDS`, dash-dotted. Stamps and louvres are on `FORMS`. There is no
writing in it, as a cutter may cut whatever is drawn.

## Workshop drawings

Make workshop drawing, on the ribbon for sheet metal and in the menu beside
Finish for solids, adds a layout with the part's front, top, right and isometric views, and a
section if you want one. Overall sizes, the sizes and positions of holes and
bend radii are put on it. A sheet metal part also gets its flat pattern with
numbered bends and a bend table. You choose the paper and fill in the title
block; the scale is the largest that fits. The views are blocks and the sizes
are ordinary dimensions, so all of it can be edited. One undo removes it.

The drawing follows the part. Change the part, and its views, flat pattern,
bend table and thickness are drawn again, and dimensions on the views move with
the edges and holes they measure, your own included. The views keep their
place and scale, so a part that grows a lot can need its views moved apart.
A new hole or flange shows but gets no dimensions by itself. In a DGN file,
which can't hold parts, the drawing stays as it is.

## Developer tools

For finding out why something is slow or went wrong. Press F12, or choose
Developer tools in the File menu.

- **Speed** shows the frame rate of the last movement, how long each frame took
  to build and to draw, memory, how long the parts of the viewer take, whether
  the 3D view is drawn by the graphics card, and facts on the drawing.
  Show over the window keeps the frame rate in sight on every page.
- **Log** has errors, slow work, files opened and the lines of the command line.
- Copy report and Save report put all of it in one text. It can hold file names
  and what was typed, and stays on the computer until you share it.

## Crash notes

Release builds show the full note the next time you open DartCAD after a
crash and send it only if you choose Send.
It lists the app version, where you got the app, system and graphics details,
the type of failure and where it happened in the code. It never includes
drawing names or contents, file paths, account or device IDs, error messages
or memory contents.

Debug and profile builds never ask. To build a release without crash notes,
add `--dart-define=CRASH_NOTES_URL=` to the Flutter build command.

## AI agents

An AI agent on the same computer, such as Claude Code, can draw with you over
MCP. Choose AI agents (MCP) in the File menu and turn it on, then run the
command it shows once in a terminal to tell Claude Code about the app. On
desktop only.

- An agent can list and run every command, answering its prompts as you would
  by typing, and gets back what was added, changed or refused. It can read the
  objects of the drawing with their sizes, and look at the drawing or the whole
  window.
- It can choose a window for each call, read a block or layout without opening
  it and take a picture of an area in plan or 3D without moving your view.
- It can edit layers and set properties on several objects in one undo step.
  It can also list the faces and edges of a part and use them by id in
  commands such as FILLETEDGE, PRESSPULL and SMFLANGE. See the
  [MCP tool calls](../doc/notes/agent-tools.md).
- It can also use dialogs, panels, menus and pages, and click and drag in the
  view. Questions such as whether to discard changes are left to you.
- What it does shows in the window as it happens, and is undone as usual.
- It can read the developer tools: times, errors and the log.
- It can read a 3D part as steps with their sizes and named sizes, and change
  them. A step that would no longer fit is refused.
- It opens, saves and exports files by their path, in place of the file dialog.
- It is off until you turn it on, takes connections from this computer only,
  and needs the key in that command. New key shuts out whoever had the old one.
- Before an agent replaces a file, the app asks you. An agent can't answer that.

## Languages

The app follows the device language, or the one picked under File →
Language (remembered between runs): English (US, UK, Australia), Arabic,
Chinese (Simplified and Traditional), Dutch, French, German, Hindi,
Indonesian, Italian, Japanese, Korean, Polish, Portuguese (Brazil),
Russian, Spanish, Thai, Turkish, Ukrainian and Vietnamese. Command names
and option letters stay English, as in AutoCAD's international editions;
prompts, menus and messages are translated. See
[../doc/i18n.md](../doc/i18n.md) for adding strings and languages.

## Development

```sh
fvm flutter run -d macos --dart-define=CAD_FILE=/path/to/drawing.dwg
fvm flutter test
```

`CAD_FILE` opens a drawing on launch (desktop).

On macOS these builds are called DartCAD Dev and have settings of their own, so
that Finder keeps opening drawings in the installed app. To build the app that
is to be installed:

```sh
FLUTTER_XCODE_DARTCAD_BUILD=install fvm flutter build macos --release
codesign -v --deep --strict build/macos/Build/Products/Release/DartCAD.app
```

Copy it out of there: the next DartCAD Dev build removes it.
