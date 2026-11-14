# DartCAD

The viewer app for dart-cad: opens AutoCAD DWG (R13–2018) and MicroStation
DGN (V7 and V8) drawings on macOS, Windows, Linux, iOS, Android and the web.

## Using it

Open a drawing with the button, Cmd/Ctrl+O, or by dropping a file on the
window (desktop and web). Recent files are listed on the start screen
(not on the web, where files have no path to reopen). On desktop, DGN
reference attachments are read from the drawing's folder.

| Action | Mouse / touch | Keys |
| --- | --- | --- |
| Pan | Drag, or middle/right drag | Arrows |
| Zoom | Wheel, pinch, toolbar | `+` / `-` |
| Zoom extents | Double-click, toolbar | `F` or Home |
| Zoom to a box | Box tool, then drag | `Z` |
| Measure | Ruler tool, then two clicks (snaps to vertices) | `M`, Esc to clear |
| Layers panel | Toolbar (a drawer on phones) | Cmd/Ctrl+L |
| Drawing info and reader messages | ⓘ in the toolbar | Cmd/Ctrl+I |

In the layer panel, click a row to toggle it and long-press it (or use its
target button) to show only that layer. The filter box appears once a
space has more than eight layers. Zoom extents fits the visible layers.

## Development

```sh
fvm flutter run -d macos --dart-define=CAD_FILE=/path/to/drawing.dwg
fvm flutter test
```

`CAD_FILE` opens a drawing on launch (desktop).
