# 2D views, workshop drawings and lasercut files

Making 2D views of 3D models is everyday work, so these matter.

## Views of the model

- `VIEWBASE`, `VIEWPROJ`, `VIEWSECTION`, `VIEWDETAIL`, `VIEWBREAK`, `VIEWEDIT`,
  `VIEWUPDATE` and `FLATSHOT`. Each view is a block with a source of kind
  `modelView` (`ModelView` in `cad_solid`), which holds the look, the parts and
  which lines show.
- `ViewKeeper` redraws views after each step, large ones in the background and
  outside undo. Wait for `controller.viewsDrawn` before writing or plotting.
- Dimensions on a view show the part's real size, or a red "?" where that can't
  be told.
- Limits: the marks of sections and details aren't moved or deleted with their
  views; turning a layer off leaves views as they are until `VIEWUPDATE`.

## nanoCAD's own views

- They are entities of class `MCSDRAWINGVIEW3DSOLID` in model space.
  `ForeignView` draws the view here and compares it line by line with nanoCAD's
  stored picture. Only those that come out the same become live views; the rest
  stay pictures. On the drawings tried, 93 of 109 did.
- Sizes typed as text are marked when a part changes, never rewritten.

## Workshop drawings

- `WorkshopSheet` lays out views, sizes, flat pattern, bend table and title
  strip: third angle, A3, blue dimensions, thick outlines.
- Views are blocks on the layout's paper, not viewports, and follow the part.
  New holes and flanges get no dimensions by themselves.
- Measure a part with `viewBounds`, not its mesh, which falls short on round
  sides.

## Lasercut files

Rules taken from files that go to real workshops:

- Only the flat outline: lines, arcs and circles in millimetres at full size,
  no text, dimensions or frame. Bend lines are dash-dot on layer BENDS.
- All parts of one thickness side by side in one file, repeated as often as
  needed. Every other thickness gets a file of its own.
- Named `<drawing>_Lasercut-2mm Stainless Steel.dxf`.
- Search only parts shown in model space. Unused blocks can hold old versions,
  which once gave a wrong blank.
- Threaded holes come as the drilled hole.
