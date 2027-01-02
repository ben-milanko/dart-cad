# Interface notes

Read before changing a panel, bar, dialog, menu, list, button or shortcut.
DartCAD is a professional desktop CAD tool, dense first; nanoCAD is the
yardstick.

## Sizes, colours, controls

- `CadDensity.of(context)` is dense on macOS, Windows and Linux and roomy on
  phones and tablets. Widget tests run as Android, so they see touch sizes;
  use a desktop `TargetPlatformVariant` (Linux for pictures, since macOS shows
  boxes for text). Opening a start-up file under a desktop override hangs in
  tests: start a new drawing instead.
- Every dropdown filters as you type: `FilterDropdown`, never `DropdownButton`.
  No `Switch` on the desktop: `OnOff` or `PanelToggle`, whose label toggles too.
- A list to pick from is `askChoice` (`part_widgets.dart`). Text that may be
  cut off is `CutText`.
- Anything drawn over a drawing must read on white and on dark paper: go by
  `CadViewController.darkBackground`. Special colours in display lists are
  negative, so test `c >= 0` before `c & translucentBit`.

## Under the pointer

- Nothing may move or take room on hover or when picked: no bold for what is
  picked, use colour. `app/test/steady_test.dart` guards tabs and switches.
- Never put `onDoubleTap` around something a single click acts on: it holds
  each click back 0.3 s. `SecondClick` and `history_tree.dart` do without.
- `CadView` hides the system pointer only while it draws the crosshair. A new
  use of `SystemMouseCursors.none` must put the pointer back itself.
- A quick right-click during a command means Enter; holding it opens the
  command's menu. Keep that.

## Lists act on the drawing

Pointing at a row lights its objects up, a click selects, a second click zooms,
and the menu renames and the rest. `CadHighlightRegion` goes round a row, with
`CadHighlight.objects` for a few and `matching` for what may be much of the
drawing. A highlight doesn't notify the controller's listeners.

## Tools, ribbon and menus

- A tool is a command name, listed in `tools.dart` and `commandHelp`, placed in
  `ribbon_layout.dart`, drawn in `cad_icon_art.dart`. Names starting with `_`
  are window buttons, run by `_ribbonActions` in `viewer_page.dart`.
- Tab, group and panel ids are saved with the person's arrangement. Never
  rename one.
- One more large button on the View tab takes the label off another at common
  widths (`zoom_extents_test.dart` notices). Add small ones.
- Right-click menus: `drawing_menu.dart` (objects and empty space),
  `command_menu.dart` (during a command), `CadContextMenu` for anything else.
- Command options are translated by their name alone (`keywordLabel` in
  `cad_l10n.dart`), so an option whose name exists with another meaning needs
  another name.

## Keys and the command line

- A shortcut must not take a letter that starts a command. nanoCAD's and
  AutoCAD's names and keys come first. Every shortcut works with Cmd and Ctrl:
  `onShortcut` and `tipWithShortcut` in `shortcuts.dart`.
- A view's own key handler must ignore keys held with Cmd, Ctrl or Alt, and a
  page hears no shortcuts unless something on it has the focus.
- A compact window uses the same `CommandLine` and tab key below the drawing
  as the command dock. Keep the input keyed when options or history appear
  above it, or the software keyboard loses focus. The keyboard stays up for
  successive answers until the command finishes or the drawing takes focus.
  The pencil lists `ribbonTabs`, including split buttons and contextual tabs,
  with the same `_ribbonActions` as the desktop.
- ZOOM and DIST are tools (`CadTool`), so `controller.command` is null while
  they run. For what is being asked, use `commandName`, `commandPrompt` and
  `commandOptions` of the controller.
- Zoom through the controller, not the scene's `fit`, or ZOOM Previous doesn't
  know the view before.

## Panels, tabs and windows

- A panel is a `DockPanel` in `_panelsOf` (`viewer_page.dart`), with its first
  place in the `DockLayout` defaults and an entry in the ribbon's Panels menu.
  Use `_openPanel` to show a panel in the drawer on a phone and in its dock
  on a wide screen.
- A setting is kept with `Preferences.of(context)`. Listen to
  `Preferences.changesOf(key)`, never to all of them. Snaps, grid, ortho and
  the like are one value, `CadAids`.
- State of one view is a field on `DocumentTab`, disposed there. What belongs
  to the file is on `tab.file` (`OpenFile`), shared by its views. What all
  windows share is `SharedTools`.
- After an await use the tab you started with, not `_tab`. Anything on a tab
  that calls back into the page is set anew in `receive`, or it keeps talking
  to the old window.
- `_saveTab`, `_writeTo` and `_saved` return true only when all of the drawing
  is in the file. Whatever a save can newly leave out must make `_saved` false,
  and new unsaved work of a tab is put into the drawing in `_saveToClose`.
- Several windows are macOS only (`windows.dart`, `Windows.swift`,
  `FileAccess.swift`), in one isolate. The engine aborts if it shuts down while
  a call of Dart's is running, so exit is asked for after `destroy()` returns.
  Calls from the system's window into Dart run outside its event loop: start
  such work with a `Timer`.

## Agents over MCP

- `app/lib/src/agent/`, off by default, on 127.0.0.1:47823 with a key. The
  tools are general (run a command, list objects), not one for each command.
- Every step of a command must be answerable by typing. Pick objects with the
  shared `selecting` mode, so that they can be named by id. Results and
  refusals go to `note()`.
- Something drawn by hand that takes clicks needs `Semantics` or a command that
  does the same. A question only the person may answer goes through
  `PersonOnly.ask`.
- HTTP calls can be stateless. `list_windows` gives ids for the life of each
  window. Pass `window` on each call. The async zone carries it through file
  prompts. A closed target must fail even if another window has focus.
- Agent tests use a fresh loopback port. Call `useFreePort()` on the test
  instance before the first window can start the server.
- See [MCP tool calls](agent-tools.md) for picks, edits and off-screen reads.

## Speed

- What shows a drawing's state listens to `CadViewController.changes` or
  `CadSceneController.settings`. A `CadWhenChanged` must have everything it
  shows in its record, or it goes stale.
- Edits in 2D keep the picture in pieces (`CadPicturePieces`); pieces without
  text, bands or weighted lines are reused across zoom steps, and layer toggles
  only re-record pieces touching changed layers. `CadViewController` caches
  per-space display lists (feeding model space into layout viewports) and
  `CadView` keeps recent spaces' recorded pictures across space switches. Edits
  in 3D gather only changed blocks (`CadSceneKeeper`), batch face edges of each
  block into `CadSegments`, and upload only changed chunks to the graphics card
  (`scene_gpu_flutter.dart`).
- Edits in 2D update `CadPickIndex` incrementally for small edits (`apply`),
  falling back to a full rebuild after large changes.
- F12 opens the developer tools. `CadDiagnostics.time('Name', () => ...)` times
  work and logs it above 100 ms.

## Crash notes

- Release builds enable crash notes by default. To disable them, build with
  `--dart-define=CRASH_NOTES_URL=`. An HTTPS address after the equals sign
  replaces the [release endpoint](../../app/lib/src/crash_note.dart).
  Debug builds, profile builds and tests never ask, even with an override.
- `CrashPrompt` starts after DevTools so the web hooks can forward every
  error. Only the first window waits for the active tab and an uncovered
  route. Keep the dialog inside `PersonOnly.ask`, including retries.
- All sources pass through `CrashNote.parse`. Delete malformed notes.
  Send the very same text the person selects and reads. Never add the
  developer log, exception messages, absolute addresses or drawing data.
  Escape leaves the note for another launch. Remember the last 50 answers
  by version, build, stop reason and first five frames. On the web wait
  seven days between prompts, even after Escape.
- Windows can miss fail-fast exits. Look for event 1000 on a worker only
  when there is no file. Linux leaves VM signal handlers alone. Android
  needs the previous launch's header for native exits. MetricKit can arrive
  hours late. Save a late note for next launch without deleting it when
  the person answers an older one.
- For source lines, feed the `Where` lines to DartPDF's
  `tool/crash_note_lines.py` with the exact build's Windows binaries and
  matching PDBs, or its dSYMs with `--apple-arch arm64` or `x86_64`.
  It matches module names and offsets directly. Keep symbols for each
  build separately. The Windows release workflow doesn't archive PDBs.
  Linux and Android need matching unstripped ELF files and an ELF
  symbolizer, and web builds need their source maps.
