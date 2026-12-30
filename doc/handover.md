# Handover

Where DartCAD stands on 30 December 2026, for whoever works on it next. The
rules are in [AGENTS.md](../AGENTS.md) and the workings of each part in
[notes/](notes/). Change this file when something here is done.

## State

- [0.1.2](https://github.com/ben-milanko/dart-cad/releases/tag/v0.1.2), build 4,
  is on GitHub for Windows (the first with the installer), Mac and Linux, and in
  the web app. It adds the phone tools (#392) and sheet metal in place of its
  sketch (#393). Nobody has tried it on a phone, or the installer on
  Windows 10 or 11.
- The stores are behind. Google Play has 0.1.1: the service account may upload
  but not release to production. The Microsoft Store has 0.1.0 and needs an upload in
  Partner Center. Snap holds 0.1.2 as revision 3 behind the review of revisions 1
  and 2. Apple rejected the Mac version 0.1.0 (the reason is only in App Store
  Connect), and the iPhone version 0.1.0 waits for review. Mac build 4 is taken by
  0.1.1, so 0.1.2 is build 5 there.
- The 0.1.1 release used Flutter 3.50.4 and build 3. It includes the
  performance changes from #381, #382, #383, #385, #386, #387 and #388. These speed up
  selection, snapping, 3D scenes, section cuts, switching sheets, DXF
  input and output, interface updates, meshing and STEP parsing.
- GitHub Actions is running again. The [checks before #387](https://github.com/ben-milanko/dart-cad/actions/runs/52417620852)
  passed on `510c5edc`. Follow AGENTS.md for the local checks.
- The installed Mac app was left unchanged. The web app is at <https://app.dart-cad.com>. The marketing site and both films are at
  <https://dart-cad.com>. HTTPS works for both, and www redirects to the apex.
  Use [site/README.md](../site/README.md) for deployment.
- This repository is the source for the app and all twelve packages.
  Keep campaign plans, growth reports, outreach and submission records in
  the separate private marketing repository. See [marketing](marketing/README.md)
  for public assets.
- The twelve packages first shipped as 0.1.0 on pub.dev. A separate consumer project
  resolved all twelve and analyzed the viewer example. The v0.1.0
  release includes a notarized universal Mac ZIP, a Linux x64 archive, a
  standalone Flatpak and checksums. Its tag identifies the original public
  source snapshot, which has an independent history. Start new work on main.
  The desktop and Flatpak jobs checked startup, including visible windows
  under both Linux sandboxes. They did not exercise #333's installer or full
  drawing workflows. To build the next Flatpak, first run Desktop packages.
  Pin the version and SHA-256 of its Linux archive in
  `app/packaging/linux/flatpak.sh`. Give Standalone Linux Flatpak the
  `desktop_run_id` to test that exact archive before publishing. Leave the
  input empty to rebuild from the published release.
- The release ID is `dev.milanko.dartcad`. Use
  `DARTCAD_BUILD=install DARTCAD_STORE_ARCHIVE=YES` for Mac store archives.
  A global signing identity incorrectly signs privacy resource bundles (ITMS-90284).
- [Google Play](https://play.google.com/store/apps/details?id=dev.milanko.dartcad)
  published build 1. Use `tool/release/store_assets.py` to prepare translations.
  The [Microsoft Store](https://apps.microsoft.com/detail/9p7h4zjnw8zp)
  offers DartCAD 0.1.0 for Windows x64. Both stores are linked on the site.
  Check `snapcraft status dartcad` before advertising Snap availability.
  Keep store badges hidden until the listing URLs work. The Android upload
  keystore and its properties are local only. Keep secure backups.
- The launch branch passed local format, analysis, translation, website,
  package tests, GPU checks and app tests (720 passed, 10 skipped).
  The Mac storefront screenshot test now completes.

What there is: reading DWG, DXF and DGN, 2D drafting, dimensions, layouts and
viewports, PDF in and out, sheet metal with history and flat patterns, exact
solids, sketches with constraints, assemblies, 2D views of 3D models, lasercut
files, scans and photo tracing, and agents over MCP. The list made to compare
DartCAD with nanoCAD's 3D and sheet metal tools is finished. What it lacks is
use on real work.

## Do first

1. **Whatever Ben runs into on a real part.** Ben was asked to take one part from
   sketch to lasercut file. What that shows goes before everything below.
2. **Agents in the installed Mac app.** New release builds include the
   server entitlement for the opt-in listener. Check a complete local client
   session in a signed build before relying on it.
3. **The Windows installer.** Published with 0.1.2. It is separate from the Microsoft
   Store package and unsigned. [GitHub's test](https://github.com/ben-milanko/dart-cad/actions/runs/52707299249)
   installs it, opens two drawings, a PDF and a STEP part, restarts and removes it.
   Try it by hand on Windows 10 or 11. The window opens wider than a
   1024 x 768 screen.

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

  This was not tried with Codex. The key belongs in no file of the repository.
