# Known limits

What DartCAD doesn't do yet, and what was never tried outside tests. Limits of
one part are in its [note](notes/). Change this page when something here is
done or tried.

## Gaps

- [DWG copies](../packages/cad_dwg/README.md#saving-a-copy) use R2000.
  True colours and opacity change. Images, wipeouts, xref layer overrides,
  clipping, associations, scans and native solid history can be lost.
  Before saving, DartCAD lists known losses with counts. Keep the original
  and check the copy in the receiving program.
  In the Linux app, **File → Save as DWG** saved a copy. An AI agent also
  started the command and had to wait for the user to confirm the save.
  Synthetic samples opened in `dwgread`, ACadSharp and GDAL (after fixing
  the end of the header variables). GDAL only exposes a subset of model
  geometry and text. These files have not been opened or
  resaved in AutoCAD, nanoCAD or BricsCAD. Check the DARTCAD part record
  after an external save, including a DXF to DWG conversion in nanoCAD.
- 3DSOLIDs in DWGs show only edges, though there is an ACIS reader now.
- `PartEditing` should move onto `PartInPlace`, as `SolidEditing` did.
- A double-click on a part nested in a block opens the block editor.
- WBLOCK, GROUP, DRAWORDER, OSNAP, LTSCALE and QSELECT aren't known when typed.

## Never checked

- **Crash notes** after a real crash on a Mac, iPhone, iPad, Android device
  or in an installed Store package. They also haven't been tried in a signed
  or sandboxed Mac app.
- **On a Mac:** most of the interface and the 3D tools were only tried in tests,
  on Linux or in the web build. Cmd+` between two windows failed with simulated
  key presses. Phones, tablets, Safari and Firefox weren't tried at all.
- **In nanoCAD:** opening our DXF files (dimensions, hatches that follow, blocks,
  splines), whether it keeps the part record on saving, unbending our STEP
  brackets, a SAT file it wrote, and how its tangent bend placement works.
- **In MicroStation:** any DGN we saved.
- **At a workshop:** a lasercut file in the cutter's software.
- **Measured in the real world:** photo tracing, paper tracing and scans.
- **By native speakers:** the translations.

## Ben's to decide

- Whether Codex works alone here or beside Claude. If both, agree on who has
  which area: `viewer_page.dart` and the translation files conflict at once.
- "Default" lineweight at 0.25 mm, as AutoCAD plots it, instead of a hairline.
- Whether COPY should make linked copies of a 3D part, as now, or separate ones.
- Whether to fix two text faults in DartPDF ([notes](notes/drawing-2d.md#pdf)).

## Working on it

- Codex may merge its own pull requests without asking (Ben, 28 December 2026),
  under the rules in AGENTS.md.
- Use merge commits. Two branches that both add translated text always conflict:
  keep both sets of keys and run gen-l10n again. Put the strings in one commit,
  added last.
- After pulling, run `fvm flutter pub get` at the root first. A new package
  otherwise looks like broken code.
- The corpus of real drawings is only on Ben's Mac, git-ignored. Without it the
  tests that need it skip themselves.
- To see the app without a Mac: `fvm flutter build web --release
  --no-web-resources-cdn` in `app`, serve `build/web` and drive it with
  Playwright; or build for Linux and run it under Xvfb.
- To draw with the running desktop app over MCP, turn on AI agents (MCP) in its
  File menu, put the key from the command it shows in an environment variable,
  and add this to `~/.codex/config.toml`:

  ```toml
  [mcp_servers.dartcad]
  url = "http://127.0.0.1:47823/mcp"
  bearer_token_env_var = "DARTCAD_MCP_KEY"
  ```

  The key belongs in no file of the repository. Window routing has been
  tested with two HTTP clients and widget windows. Native focus changes and
  a live Codex session with these [MCP tools](notes/agent-tools.md) remain
  unchecked. Face and edge ids require a placed DartCAD part. A mesh alone
  has no editable history.
