# Handover

Where DartCAD stands on 28 December 2026, for whoever works on it next. The
rules are in [AGENTS.md](../AGENTS.md) and the workings of each part in
[notes/](notes/). Change this file when something here is done.

## State

- `main` is at `1556c259`, on Flutter 3.50.4. Every pull request is merged
  except [#333](https://github.com/ben-milanko/dart-cad/pull/333). The many
  `claude/...` branches left on GitHub belong to merged pull requests.
- Everything `checks.yml` runs passed on that commit in a Linux container on
  28 December: formatting, analyzer, translations, store and website checks, and
  the tests of all packages, the viewer, the graphics card and the app. Tests
  that need the corpus or an outside program skip themselves.
- **GitHub starts no checks.** Since 23 December every run ends after a few
  seconds with "recent account payments have failed or your spending limit needs
  to be increased". A red check without steps means that and not a fault. Ben
  has to fix it at <https://github.com/settings/billing>. Until then run the
  checks yourself (see AGENTS.md) and say so in the pull request.
- The installed app on Ben's Mac was built from `1556c259`. The web version,
  <https://dartcad-app.web.app>, is older: `8fcb5cda`, without what came
  later, such as cutting the 3D view open, SHELL, PRESSPULL, SAT and IGES files,
  materials and light. It is published by
  hand ([site/README.md](../site/README.md)).
- There is no GitHub release and no tag yet.

What there is: reading DWG, DXF and DGN, 2D drafting, dimensions, layouts and
viewports, PDF in and out, sheet metal with history and flat patterns, exact
solids, sketches with constraints, assemblies, 2D views of 3D models, lasercut
files, scans and photo tracing, and agents over MCP. The list made to compare
DartCAD with nanoCAD's 3D and sheet metal tools is finished. What it lacks is
use on real work.

## Do first

1. **Whatever Ben runs into on a real part.** Ben was asked to take one part from
   sketch to lasercut file. What that shows goes before everything below.
2. **Agents in the installed Mac app.** `app/macos/Runner/Release.entitlements`
   has no `com.apple.security.network.server`, which `DebugProfile.entitlements`
   does have. The sandbox should therefore refuse the MCP server in release
   builds. Found by reading, not tried. Fix it and try it on a Mac.
3. **The Windows installer, #333.** Hold it until GitHub runs jobs again. Its own
   workflow then builds, installs and opens drawings on Windows, which has never
   happened. Merge once that has passed. A tag `v0.1.0` then drafts a release;
   its notes and steps are in the pull request, under `app/release-notes/`.
   Look at the 3D view and at a PDF in the pictures it keeps: Flutter warns that
   a shader of `dart_pdf_editor` may fail on Windows. Publishing is Ben's step.

## Known gaps

Smaller work, ready to pick up. Limits of each part are in the notes.

- The DWG reader now reads the DARTCAD part record in synthetic R2000 and
  later files. Check that nanoCAD keeps it on a DXF to DWG save. Native DWG
  output is still at the level of individual records (see the file format notes).
  Keep DXF as the default until whole drawings round-trip safely.
- 3DSOLIDs in DWGs show only edges, though there is an ACIS reader now.
- `PartEditing` should move onto `PartInPlace`, as `SolidEditing` did.
- A double-click on a part nested in a block opens the block editor.
- WBLOCK, GROUP, DRAWORDER, OSNAP, LTSCALE and QSELECT aren't known when typed.
- After an edit the pick index is built anew and the graphics card gets the
  whole scene again, which large drawings feel.
- Macs have no proper download: that takes an Apple Developer ID, the hardened
  runtime and notarisation.
- `app/test/screenshots_test.dart` times out for macOS store pictures.
- The website isn't published. Before it is, its privacy page has to mention
  reading and keeping fonts and the temporary copy during a save, as
  `app/PRIVACY.md` does, and Ben sets its date.

## Never checked

Say so when it matters, and take a line out once it was tried.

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
  under the rules in AGENTS.md. #333 still waits for its check on Windows.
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

  This was not tried with Codex. The key belongs in no file of the repository.
