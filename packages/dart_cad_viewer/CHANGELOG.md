## 0.1.2

- Batch straight strokes when painting and replace only the sketch entities used to make a sheet metal part.
- Add undoable layer definitions, face-based cuts and multiple shell openings. Export `CadPictureRecorder` for drawing captures.

## 0.1.1

- Cache 2D display lists when switching sheets and update only changed GPU buffers when selecting or editing 3D parts.
- Point the source and issue tracker links to the public DartCAD repository.

## 0.1.0

Initial public release of dart_cad_viewer for CAD in Flutter.

Display a drawing with pan, zoom and selection. For file input, await `openCadDrawing(bytes)` before creating the controller. Dispose the controller with its widget. Use `editable: false` for a read-only view.
