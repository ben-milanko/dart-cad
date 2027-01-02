# MCP tool calls

A call works in the front window, or the newest when another app is in
front. To stay in one window, call `list_windows({})` and include its
`window` id on every call, including answers to prompts. For example,
`get_state({"window":2})` reports the tabs and drawing of window 2.
A closed id fails. List again after restarting DartCAD. Without a window
id, `choose_file` answers the outstanding request even if focus has moved.

## Drawing and editing

- `get_state` lists layer definitions, linetypes, text and dimension styles,
  the selection and any open command. `run_command` reports `selection`,
  `running.wants` and, where needed, `running.finish`. The selection preview
  shows the first 20 ids. Use `selection_count` for the total and
  `list_objects({"selected":true})` for the rest.
- `run_command({"command":"_saveDwg"})` starts **File → Save as DWG**.
  Only the user can confirm the save. Wait for their decision.
- ARRAY keeps the originals selected. SCALE can then start at the base
  point. To start over, cancel the command and call
  `select_objects({"ids":[]})`. At a selection prompt use `"#12"` for
  object 12 and `""` for Enter. TEXT waits for another line until Enter.
- BOX, WEDGE, CYLINDER, CONE, SPHERE and TORUS add a feature immediately.
  See `list_commands` for their dimensions. Use `change_part` for sizes.
- `change_layer({"name":"Cut","create":true,"color":1})` creates a red
  current layer. Give `current:false` to leave the current layer alone.
  `change_layer({"name":"Cut","rename":"Outline","lineweight":25})`
  moves the objects along and sets a 0.25 mm line weight. Layer 0 and
  reference layers keep their names. Reference overrides are local.
  As in the panels, a reference layer can be current or receive objects.
  Missing layer fields mean colour 7, Continuous, default line weight,
  opaque, on, thawed, unlocked, plotted and not current. On an object an
  omitted line weight means ByLayer.
- `set_properties({"ids":[1,2],"properties":{"height":6,"color":"#006633"}})`
  changes two labels together. Every field must suit every object. Give
  `font` alone. Material, density and finish apply to the part definition
  shared by its inserts. Use U or REDO once for each successful edit.

## Inspecting the drawing

- `list_objects({"block":"Bracket"})` reports definition coordinates before
  insertion. Use `space` for Model or a layout. Inactive spaces return
  read-only negative ids. Open the space and list again to edit.
- `bounds` stays [minX,minY,maxX,maxY]. `z_range` gives the low and high Z
  of the displayed geometry after placement in that space. `text_bounds`
  uses the measured width and baseline-to-cap height for TEXT, the whole
  layout for MTEXT. Individual glyphs such as descenders can extend outside
  the cap box.
- `get_picture({"box":[0,0,60,40],"z_range":[0,15],"direction":"seiso"})`
  frames the volume from the southeast. The box frames the camera and
  does not cut the model. Without a direction, a box uses the current
  3D direction or the plan. In 3D the projection is parallel. Omit the
  box and camera options for the actual screen, including overlays.
  A boxed window picture leaves the view alone, so its drawing coordinates
  in pixels are unsafe for clicks. Run ZOOM, then take a plain
  `get_picture({"of":"window"})` before using `use_pointer`.

## Picking parts

Use `list_geometry({"object":12,"type":"edge","limit":20})` with the id
of a placed part. Continue with `offset` set to `next_offset`. Positions
are in drawing coordinates. A face has a point on it, a normal there and
an area. Mesh estimates are marked `approximate`. Edges exclude seams.
Sheet edges are straight stretches the sheet tools can use. Clipped,
repeated, mirrored or unevenly scaled inserts need an ordinary placement.

Pass the returned strings unchanged in `run_command.geometry`. Use one
body at a time except when fitting two parts. List again after each edit. A stale id is
refused. Editing a part can change all its linked copies.

- FILLETEDGE, CHAMFEREDGE and THREAD take solid edges. Use `change_part`
  to adjust the resulting feature.
- For a flat face use
  `run_command({"command":"PRESSPULL","geometry":["<face id>"],"inputs":["2"]})`.
  SHELL takes opening faces and a thickness, or a face to identify the
  solid and `["Closed","2"]` to keep it closed.
- Open ASSEMBLY with `run_command({"command":"ASSEMBLY"})`, then call it
  again with `geometry` holding one id from each of two unscaled parts.
  The first fits to the second. Choose planes, cylindrical faces, straight
  edges or circular edges.
- In a 3D view, 3DCLIP, DVIEW and SECTIONPLANE take one face and an
  optional offset. They cut the view only.
- SMFLANGE, SMHEM, SMJOG and SMBEND take one edge. SMADDEDGE also takes
  the existing flange step from `get_part` in `inputs`. A sheet face
  selects the owning step for tools such as SMHOLE or SMSTAMP. THREAD
  on a sheet needs the face of a round hole.
