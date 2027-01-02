## 0.1.2

- Batch part edges in 2D views and index their vertices for snapping. CadSegments.ofPart distinguishes them from hatch lines.

## 0.1.1

- Speed up CPU rendering, point picking, section cuts and shaded 2D views.
- Reuse geometry across sheet changes, speed up snap queries and batch face edges in 3D scenes.
- Point the source and issue tracker links to the public DartCAD repository.

## 0.1.0

Initial public release of cad_graphics for display lists.

Resolve layers, blocks, line styles and curves to drawing primitives. Render the list with your own backend or use dart_cad_viewer in Flutter. Rebuild after changing the drawing.
