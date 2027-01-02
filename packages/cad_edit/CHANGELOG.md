## 0.1.2

- Snap to endpoints, midpoints and intersections on batched part edges.
- Use `CadEditSession.defineLayer` to change a layer definition, rename it and make it current in one undoable edit.

## 0.1.1

- Update the pick index after edits and avoid repeated scans when snapping or editing several entities together.
- Point the source and issue tracker links to the public DartCAD repository.

## 0.1.0

Initial public release of cad_edit for editing and undo.

Group changes to a drawing into undoable steps. Use the same session for command handling and preview, and keep the drawing alive for the lifetime of the session.
