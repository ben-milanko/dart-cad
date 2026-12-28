# DartCAD storefront listing copy

Accurate to what the app ships today (0.1.0). Character budgets noted per
field. Update this file whenever the live listings change: it is the source
of truth for submissions.

> **Localized listings.** The English copy below is translated into the
> storefront languages, laid out per store in a fastlane-compatible tree
> under [`fastlane/metadata/`](fastlane/metadata/) (`ios/<locale>/` and
> `android/<locale>/`, plus per-release "What's New"). Localized marketing
> screenshot captions live in `doc/screenshots/captions/<locale>.json`. When
> you change any field here, mirror it into `en-US` there (and the Play
> `en-GB` listing), re-translate the other locales, and run
> `python3 tool/check_store_metadata.py` (presence, character limits and the
> 2.3.10 rule for every locale). See
> [`fastlane/metadata/README.md`](fastlane/metadata/README.md).

> ⚠️ **Apple Guideline 2.3.10: do not mention other platforms.** The App
> Store name, subtitle, promotional text, keywords, description, release
> notes and screenshots must not reference Android, Windows, Linux or the
> web. The cross-platform sentence appears **only** in the Google Play
> description below. Never copy the Play description into App Store Connect.
> (The sibling DartPDF app's 1.1.0 was rejected for exactly this.)

---

## Apple App Store (iOS, iPadOS and macOS)

**App Name** (≤30): `DartCAD: DWG, DXF & DGN Viewer` _(30)_

**Subtitle** (≤30): `Open, measure & edit drawings` _(29)_

**Promotional text** (≤170, editable without review):
`A CAD viewer and editor that runs entirely on your device. Open DWG, DXF and DGN drawings, measure, edit with familiar commands, and save as DXF. No account, no uploads.` _(169)_

**Keywords** (≤100, comma-separated, no spaces after commas):
`cad,blueprint,floor plan,plans,layers,layout,engineering,architect,survey,dimension,draft,2d,site` _(97)_

Apple already indexes the words in the name and subtitle (DWG, DXF, DGN,
viewer, open, measure, edit, drawings), so the keywords don't repeat them.
No competitor or trademark names (Guideline 2.3.7).

**Description** (≤4000) _(1703)_:

```
DartCAD opens CAD drawings on your iPhone, iPad and Mac, and lets you edit them without uploading anything.

Open a DWG, DXF or DGN file to check a dimension, switch layers on and off, look through the sheet layouts, or make a quick change with the commands you already know. Your edits save as a DXF file.

Nothing is uploaded. There's no account, no sync and no ads.

Viewing:

• DWG (R13 to 2018), DXF (R12 to 2018) and DGN (V7 and V8)
• Model space and paper-space layouts with their viewports
• Hatches, dashed and custom linetypes, and lineweights
• Pan, pinch to zoom, zoom to extents or to a window
• Measure distances and angles, snapping to the geometry
• Layer list with search, show and hide, solo and lock
• Drawing info, including anything the reader couldn't open

Editing:

• A command line with the usual aliases: L, PL, C, A, REC, T, H, M, CO, RO, SC, MI, O, TR, EX, F, AR and more
• Draw lines, polylines, circles, arcs, rectangles, text, points, hatches and linear dimensions
• Move, copy, rotate, scale, mirror, offset, trim, extend, fillet, stretch, join, explode and arrays
• Object snaps, ortho, polar tracking and grid snap
• Type coordinates: absolute, relative (@dx,dy) or polar (@distance<angle)
• Window and crossing selection, grips and Match Properties
• A properties panel for layer, color, linetype, lineweight, geometry and text
• Undo and redo, copy and paste

Save a DXF (R2000) copy from any drawing. DWG is read-only. You can save supported edits back to DGN V8. Keep a backup, as these files have yet to be checked in MicroStation.

Opens drawings from the Files app, or by drag and drop on Mac. Built for touch on iPhone and iPad and for keyboard and mouse on Mac. Light and dark themes.
```

**What's New** (write per release, in user-benefit language; no engine
jargon). Current (0.1.0): see
[`release-notes/0.1.0-appstore.txt`](release-notes/0.1.0-appstore.txt).

---

## Google Play

**App name** (≤30): `DartCAD: DWG & DGN CAD Viewer` _(29)_

**Short description** (≤80):
`Open DWG, DXF and DGN drawings offline. Measure, check layers and make edits.` _(77)_

**Full description** (≤4000) _(1795)_:

```
DartCAD opens CAD drawings on your phone, tablet or computer, and lets you edit them without uploading anything.

Open a DWG, DXF or DGN file to check a dimension, switch layers on and off, look through the sheet layouts, or make a quick change with the commands you already know. Your edits save as a DXF file.

Nothing is uploaded. There's no account, no sync and no ads.

Viewing:

• DWG (R13 to 2018), DXF (R12 to 2018) and DGN (V7 and V8)
• Model space and paper-space layouts with their viewports
• Hatches, dashed and custom linetypes, and lineweights
• Pan, pinch to zoom, zoom to extents or to a window
• Measure distances and angles, snapping to the geometry
• Layer list with search, show and hide, solo and lock
• Drawing info, including anything the reader couldn't open

Editing:

• A command line with the usual aliases: L, PL, C, A, REC, T, H, M, CO, RO, SC, MI, O, TR, EX, F, AR and more
• Draw lines, polylines, circles, arcs, rectangles, text, points, hatches and linear dimensions
• Move, copy, rotate, scale, mirror, offset, trim, extend, fillet, stretch, join, explode and arrays
• Object snaps, ortho, polar tracking and grid snap
• Type coordinates: absolute, relative (@dx,dy) or polar (@distance<angle)
• Window and crossing selection, grips and Match Properties
• A properties panel for layer, color, linetype, lineweight, geometry and text
• Undo and redo, copy and paste

Save a DXF (R2000) copy from any drawing. DWG is read-only. You can save supported edits back to DGN V8. Keep a backup, as these files have yet to be checked in MicroStation.

Runs on Android, iPhone, iPad and Mac, plus Windows, Linux and the web. Opens drawings from your file manager, or by drag and drop on desktop. Built for touch on phones and tablets and for keyboard and mouse on desktop. Light and dark themes.
```

**What's New** (≤500): [`release-notes/0.1.0-stores.txt`](release-notes/0.1.0-stores.txt)
(version code 1).

The en-US copy uses American spelling ("color"); the Play `en-GB` listing
uses British spelling.

---

## Microsoft Store

- **Product name:** `DartCAD: DWG, DXF & DGN Viewer` (the App Store name). Reserve
  it in Partner Center first.
- **Short description:** `Open DWG, DXF and DGN drawings on your PC. Measure, check layers and edit, offline.` _(83)_
- **Description:** the shared text above (everything before the final
  platform paragraph), followed by: `Runs on Windows 10 and Windows 11. Opens
  drawings from File Explorer or by drag and drop, and reads DGN reference
  attachments from the drawing's folder. Light and dark themes.`
- **Product features:** the viewing and editing bullets above.
- **Keywords:** `DWG viewer`, `DXF editor`, `DGN viewer`, `CAD`,
  `floor plan`, `measure drawings`, `layers`.
- **What's new:** [`release-notes/0.1.0-stores.txt`](release-notes/0.1.0-stores.txt).
- **Screenshots:** the Mac-sized captures under `doc/marketing/app/macos/`
  show the desktop layout and carry no Apple chrome, so they can stand in
  until native Windows captures exist (see `doc/screenshots/README.md`).

## Snap Store and Flathub

- **Title:** `DartCAD: DWG, DXF & DGN Viewer`.
- **Summary** (Snap ≤78, AppStream `<summary>`): `View and edit DWG, DXF and DGN drawings offline` _(47)_
- **Description:** the shared text above with Markdown list bullets,
  followed by: `Runs on Linux. Opens drawings from your file manager, by drag and drop, or as a launch argument. Reads DGN reference attachments from the drawing's folder. Light and dark themes.`

---

## Notes for whoever fills the listing

- Formats: DWG R13 to 2018 (`AC1012`–`AC1032`), DXF R12 to 2018 (ASCII
  and binary), DGN V7 and V8. Pre-R13 DWG does not open; don't claim
  "every DWG". SHX fonts the user lacks are drawn in stroked fonts of
  our own that resemble them.
- Saving: DXF only, AutoCAD 2000 (`AC1015`) format. DWG and DGN open for
  editing and save as a DXF copy. Never claim DWG or DGN writing.
- DGN reference attachments are read from the drawing's folder on desktop
  only (phone and tablet pickers hand over a single file), so the App Store
  and Play copy don't mention them.
- Opening: the file picker (the Files app on iOS), and drag and drop on
  desktop and the web. The app does not register document types, so don't
  claim "open from the share sheet" or "open in" until it does.
- Trademarks: AutoCAD and MicroStation are not named in any store field
  (keywords especially, Guideline 2.3.7). "DWG", "DXF" and "DGN" are format
  names.
- Keep the privacy claims exact. They match [`PRIVACY.md`](PRIVACY.md): no
  network access, no account, nothing collected; the recent-files list stays
  on the device.
- No ratings, reviews, download counts or prices appear anywhere in this
  copy; don't add any.
