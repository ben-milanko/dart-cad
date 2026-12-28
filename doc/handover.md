# Handover

Where DartCAD stands on 28 December 2026, for whoever works on it next. The
rules are in [AGENTS.md](../AGENTS.md) and the workings of each part in
[notes/](notes/). Change this file when something here is done.

## State

- The launch branch started from `a39cff33`, on Flutter 3.50.4. Every pull request is merged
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
- The installed Mac app was left unchanged. The web build of `919a8faf`
  is at <https://app.dart-cad.com>. The marketing site and both films are at
  <https://dart-cad.com>. HTTPS works for both, and www redirects to the apex.
  Use [site/README.md](../site/README.md) for deployment.
- Keep this repository private. The public
  [SDK and app snapshot](https://github.com/ben-milanko/dart-cad-sdk)
  has separate history. Export reviewed changes with `tool/release/snapshot.py`
  into a fresh directory, review the differences and scan before publishing.
  Never push branches or tags from this repository to that remote.
- The twelve 0.1.0 packages are live on pub.dev. A separate consumer project
  resolved all twelve and analyzed the viewer example. The public v0.1.0
  release includes a notarized universal Mac ZIP, a Linux x64 archive, a
  standalone Flatpak and checksums. The
  [desktop jobs](https://github.com/ben-milanko/dart-cad-sdk/actions/runs/52231558786)
  and [Flatpak check](https://github.com/ben-milanko/dart-cad-sdk/actions/runs/52231888971)
  passed. They check startup, including visible windows under both Linux
  sandboxes. They do not exercise #333's installer or full drawing workflows.
  The standalone Flatpak bundles the verified release archive. Update the
  version and digest in `app/packaging/linux/flatpak.sh` for the next release.
- The Snap Store name is `dartcad`. Revision 1 requested an unnecessary D-Bus
  service. Revision 2 removes that slot and passed the confined window test.
  Ben asked to leave both revisions in the review queue. Check
  `snapcraft status dartcad` before advertising stable availability.
- The release ID is `dev.milanko.dartcad`. Store registrations are separate
  from a public listing. Microsoft Store submission 1
  for `9P7H4ZJNW8ZP` entered certification. Apple app `6852973813` is waiting
  for review on both iOS (build 1) and macOS (build 2). Apple processed
  300 screenshots in 20 locales. Both releases are free in 175 territories
  and set to publish automatically on approval.
  Use `DARTCAD_BUILD=install DARTCAD_STORE_ARCHIVE=YES` for Mac store archives.
  A global signing identity incorrectly signs privacy resource bundles (ITMS-90284).
- [Google Play](https://play.google.com/store/apps/details?id=dev.milanko.dartcad)
  published build 1. Verified the signed-out listing, publisher and Install
  action on 28 December. The website links to it from the Android card and
  Google Play badge. The publisher API could upload into an edit, but
  returned 403 on commit. The remaining translations are staged locally.
  Use `tool/release/store_assets.py` to prepare the next batch.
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
3. **The Windows installer, #333.** Hold it until GitHub runs jobs again. Its own
   workflow then builds, installs and opens drawings on Windows, which has never
   happened. Merge once that has passed. A tag `v0.1.0` then drafts a release;
   its notes and steps are in the pull request, under `app/release-notes/`.
   Look at the 3D view and at a PDF in the pictures it keeps: Flutter warns that
   a shader of `dart_pdf_editor` may fail on Windows. Publishing is Ben's step.

## Known gaps

Smaller work, ready to pick up. Limits of each part are in the notes.

- The DWG reader doesn't read DartCAD's own part record (`DARTCAD`), so a part
  survives a DXF but not a DWG that another program saved.
- 3DSOLIDs in DWGs show only edges, though there is an ACIS reader now.
- `PartEditing` should move onto `PartInPlace`, as `SolidEditing` did.
- A double-click on a part nested in a block opens the block editor.
- WBLOCK, GROUP, DRAWORDER, OSNAP, LTSCALE and QSELECT aren't known when typed.
- After an edit the pick index is built anew and the graphics card gets the
  whole scene again, which large drawings feel.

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
