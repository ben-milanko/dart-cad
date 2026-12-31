# dart-cad - pure-Dart DWG/DXF/DGN reader, editor & Flutter viewer

Monorepo using **pub workspaces** (root `pubspec.yaml` lists members under
`packages/`). Flutter is managed with **fvm** (see `.fvmrc`, currently 3.50.4); use
`fvm flutter` / `fvm dart`.

This file is for every coding agent. Codex reads it as `AGENTS.md`, and Claude
Code through `CLAUDE.md`, which only imports it: put new rules here.

- **What it can't do yet, and what was never checked:**
  [doc/known-limits.md](doc/known-limits.md). Read it before picking up work.
- **How each part works, with its traps:** [doc/notes/](doc/notes/). Read the
  note of an area before changing it:
  [interface](doc/notes/interface.md), [2D drawing](doc/notes/drawing-2d.md),
  [3D parts](doc/notes/parts-3d.md), [3D view](doc/notes/view-3d.md),
  [2D views and files for making](doc/notes/views-and-files-for-making.md),
  [file formats](doc/notes/file-formats.md), [scans](doc/notes/scans.md).
  Correct a note in the pull request that makes it out of date.
- What the app does for people is in [app/README.md](app/README.md), and
  strings and languages in [doc/i18n.md](doc/i18n.md).

## This repository is public

Write pull requests, issues, commits, comments, code and docs for a stranger.
Leave out anything a stranger has no use for or that is not ours to publish:

- business matters: growth and download numbers, store review status, billing,
  launch and marketing plans;
- other people's drawings: their files, names, contents and pictures, and the
  companies they came from. Describe the shape instead ("a drawing with 40,000
  lines") and use made-up ones in tests. Keep them out of online services too;
- private set-up: machine names, accounts, local paths, session links, and
  other products of the maintainer;
- what the maintainer said, was asked or has to decide. State the decision and
  its reason, not the conversation.

Put those in your report to the maintainer instead.

## What the project is for

- The aim is full 3D sheet metal design, from sketch to lasercut file,
  including editing the history of parts made in other CAD programs. Use the
  command names, keys and behaviour people know from desktop CAD.
- It is a professional desktop CAD tool, and the interface is dense first.
- Every tool works for an AI agent too (see Design conventions).
- The solid engine is our own, in Dart, with no native libraries.
- Several separate pull requests rather than one large one.
- Nothing should lag, move under the pointer or lose work.

## Working rules

- Work on a branch and open a pull request. You may merge your own without
  asking, once every check passes on it together with the present `main`. While
  GitHub starts no checks, run them yourself first and say so in the pull request.
- Publishing the web version, making a release and replacing the installed app
  each need the maintainer's word for that piece of work.
- Say what was tested and how. "Not tried on a Mac" or "not opened in nanoCAD"
  belongs in the pull request, not left for others to find out.
- Mac code that was never compiled must not reach main: no check builds it.
- When a result can't be told for certain (a dimension, a solid, a scan), refuse
  or mark it. Never show a guess as a size.

## Commands

Without fvm (a cloud container), unpack
`https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_<version>-stable.tar.xz`
with the version in `.fvmrc`, put its `bin` on the path and drop the `fvm`.
Another version leaves stray changes in the generated translations.

Before a pull request, run what `.github/workflows/checks.yml` runs:

```sh
fvm flutter pub get --enforce-lockfile
fvm dart format --output=none --set-exit-if-changed packages app tool
fvm flutter analyze
fvm dart run tool/check_arb_coverage.dart
fvm dart run tool/sync_english_locales.dart
python3 tool/check_store_metadata.py && python3 tool/site/seo.py
# then the tests of every package, dart_cad_viewer and app, and:
cd packages/dart_cad_viewer && NEEDS_GPU=true fvm flutter test \
  --enable-impeller --enable-flutter-gpu \
  test/gpu_scene_test.dart test/scene_view_test.dart
```

- `fvm flutter pub get` (at repo root - resolves every workspace package)
- `fvm dart analyze` (at root)
- `cd packages/<pkg> && fvm dart test` (pure-Dart packages)
- `cd packages/dart_cad_viewer && fvm flutter test`
- Coverage: `fvm dart test --coverage=coverage` then
  `fvm dart run coverage:format_coverage --lcov --in=coverage
  --out=coverage/lcov.info --report-on=lib`. The pure-Dart packages are
  at ~100% line coverage without the corpus; keep it there.
- Performance: `PERF=a.dgn,b.dwg fvm flutter test
  test/perf_bench_test.dart` (viewer: build, record, pick, snap, edit)
  and `packages/cad_graphics/tool/bench.dart` (load times). `EVERYDAY=1 fvm
  flutter test test/everyday_bench_test.dart` in `app` times what people do
  all day (pan, select, move, undo, tabs) and counts the widgets built.

## Layering rules (strict)

`cad_model` ← `cad_dwg`, `cad_dgn`, `cad_dxf` ← `cad_graphics` ←
`cad_edit` ← `dart_cad_viewer`, with `cad_pdf` beside `cad_edit`

(`cad_graphics` depends only on `cad_model`; the readers never depend on
each other or on `cad_graphics`; `cad_edit` depends on `cad_model` and
`cad_graphics` only, and so does `cad_pdf`, plus the `pdf_document`,
`pdf_graphics` and `pdf_cos` packages from dart-pdf; `cad_solid`, the 3D parts, depends on
`cad_model` only, is used by `dart_cad_viewer`, and is written without any
native modelling library; `cad_trace`, photos of flat parts and loose
points into lines and arcs, depends on `cad_model` only and is used by
`dart_cad_viewer`; `cad_scan`, which reads 3D scan files and finds what is flat in them, depends
on `cad_model` only and is used by `dart_cad_viewer`; `cad_fit`, which fits sheet
metal parts to scans, depends on `cad_model`, `cad_scan`, `cad_solid` and
`cad_trace` and is used by `dart_cad_viewer`.)

- `dart:ui` and Flutter imports are **only** allowed in `dart_cad_viewer`.
  Everything else must run on the Dart VM (server/CLI/tests) and on the web.
- Sizes in the interface (rows, text, icons, buttons, padding) come from
  `CadDensity.of(context)` in `dart_cad_viewer`: dense for a mouse, roomy on
  phones and tablets. The app theme already applies them to Material's
  buttons, menus, fields and lists, so give those no sizes of their own.
  Dropdowns are `FilterDropdown` and dialogs `CadAlertDialog`.
- Colours come from `appTheme` (`app/lib/src/app_theme.dart`), whose comment
  says which surface is for what. Settings in a panel are `PropertyRow`s
  under a `PropertyHeading` or `PropertySection` (`property_grid.dart`), with
  `OnOff` for a yes or no, and bars over a drawing are `FloatingBar`.
- What shows a drawing's state listens to `CadViewController.changes`, not to
  the controller, which tells of every frame while panning and zooming. In
  3D that is `CadSceneController.settings`. Bars that show little of it use
  `CadWhenChanged`.
- Never use Flutter's snack bars. `notify` (`app/lib/src/notices.dart`) shows
  a small notice over the drawing, and a page of its own needs a
  `NoticeLayer` for them. What a command needs or found goes to the command
  line: `_say` in `viewer_page.dart`, or `CadViewController.note`.
- `dart:io` is not allowed anywhere in `lib/` (web support).
- `cad_model` is format-neutral: no DWG handles or DGN element types leak
  into it. Keep format-specific data as an opaque extension on the entity
  if the viewer needs it later.

## Design conventions

- Parsers are lenient on input (real drawings are broken: bad CRCs,
  truncated sections, unknown object classes) and never throw on an unknown
  entity. Skip it and record a diagnostic.
- Bytes stay as `Uint8List.sublistView` views until decoded. DWG bit
  streams read through one `BitReader`, never ad-hoc shifts.
- Test fixtures are built programmatically where possible so offsets and
  CRCs are always correct. Real drawings go in `corpus/` (git-ignored).

- A tool of the app is a command name (`runCommand`, or `hostCommands`
  for what the window does). List it in `app/lib/src/tools.dart`, place
  it in `app/lib/src/ribbon_layout.dart`, and draw its icon in
  `app/lib/src/cad_icon_art.dart`. `ICONS=dir` and `RIBBON=dir` make
  `icons_test.dart` and `ribbon_test.dart` write pictures.

- Every tool must also work for an AI agent over MCP (`app/lib/src/agent/`).
  A command listed in `tools.dart` or `commandHelp` does by itself, provided
  each of its steps can be answered by typing. Write files through
  `SafeSaver.write` or `exportFile`, or call `SafeSaver.checkReplace` first,
  so that the person is asked when an agent would replace one.

- The 3D view draws with Flutter GPU (`dart_cad_viewer/lib/src/gpu/`) where
  the app has it, else with `CadSceneRenderer` in `cad_graphics`. Both must
  look the same, so change both. After changing a shader run
  `packages/dart_cad_viewer/tool/shaders.sh <flutter>`, then `flutter test
  --enable-impeller --enable-flutter-gpu test/gpu_scene_test.dart`, which
  compares the two (without the flags it is skipped).

## Clean room

LibreDWG is GPLv3 and this repo is Apache-2.0. Never copy or port its
code. Work from the ODA DWG spec and the DGN docs. LibreDWG may be used
only as an external oracle in tests.

## Verification tooling

- Corpus: `corpus/` is git-ignored. `corpus/libredwg-test-data` is a
  symlink to LibreDWG's test data (141 DWGs, R1.4-R2018);
  `corpus/dgn/` holds GDAL/dgnlib DGN samples; `corpus/spec/` the ODA DWG
  spec and the ISFF (DGN V7) notes.
- Oracles (external, black-box only): `dwgread -O JSON` (LibreDWG) and
  `ogrinfo -al` (GDAL). Compare entity by entity, don't read their code.
- Speed of the 3D view on a real machine: `flutter run --release -d macos
  -t tool/view_speed.dart` in `app` prints frames a second and times.
- `packages/cad_dwg/tool/`: `probe.dart` (summary + diagnostics),
  `sweep.dart <dir>` (whole-corpus health), `dump.dart` (JSON lines for
  oracle diffs), `bits.dart`/`sections.dart` (low-level debugging).
- Photo tracing: `packages/cad_trace/tool/accuracy.dart [pixels wide]`
  prints traced sizes of a 120 x 80 plate in photos made by computer.
- Paper drawings: `packages/cad_trace/tool/strokes.dart` prints what is
  read from a drawing made by computer, with three widths of pen.
- PDF import: `packages/cad_pdf/tool/import_pdf.dart in.pdf out.dxf
  [units per mm] [page]` prints counts, layers and the page's own scale.
- STEP, IGES and SAT files: `packages/cad_solid/tool/read_step.dart a.step` prints
  the parts read, with volume, area, whether each is closed, and what was left out.
- 3D scans: `packages/cad_scan/tool/probe.dart room.las part.stl` prints
  points, triangles, size and how long each took to read.
- Parts from scans: `packages/cad_fit/tool/accuracy.dart [name] [round to]`
  fits parts to scans made by computer and prints how far sizes are off.
- The model that opens on the first run, DART CAD: `dart run
  tool/sample_model.dart` in `app` makes `app/assets/sample.dxf.gz` again.
- PDF export: `packages/cad_pdf/tool/export_pdf.dart in.dwg out.pdf
  [fonts...]` prints each page's paper and scale.
- Renders: `RENDER=a.dwg,b.dgn fvm flutter test
  test/render_corpus_test.dart` in `packages/dart_cad_viewer` writes PNGs
  to `corpus/_renders/` (`LIGHT=1` for white paper). Look at them after
  rendering changes.
- DGN V8 (no spec; reverse engineered): `corpus/dgn/v8/` holds real
  drawings, most with the PDF plotted from them. `tool/compare_pdf.sh
  NAME...` renders ours above the PDF. `packages/cad_dgn/tool/`:
  `v8dump.dart` (inflate every stream), `v8el.dart` (split an element
  stream, dump headers and bodies; `@text` finds the element holding a
  string), `levels.dart`, `probe.dart`, `texts.dart`. These drawings
  belong to a client project: never commit them, and keep tests to
  structural facts (no people's names or project details beyond a
  drawing number).
- Where real files contradict the ODA spec, the code says so in a comment
  at that spot; keep doing that.
