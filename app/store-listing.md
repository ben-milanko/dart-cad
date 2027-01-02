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
> web. Keep the separate platform descriptions when updating App Store
> Connect and Play Console.
> (The sibling DartPDF app's 1.1.0 was rejected for exactly this.)

---

## Apple App Store (iOS, iPadOS and macOS)

**App Name** (≤30): `DartCAD: DWG, DXF & DGN Viewer` _(30)_

**Subtitle** (≤30): `Open, measure & edit drawings` _(29)_

**Promotional text** (≤170, editable without review):
`Open DWG, DXF and DGN drawings, measure, edit with familiar commands, and save as DXF or DWG. No account, no drawing uploads.` _(125)_

**Keywords** (≤100, comma-separated, no spaces after commas):
`cad,blueprint,floor plan,plans,layers,layout,engineering,architect,survey,dimension,draft,2d,site` _(97)_

Apple already indexes the words in the name and subtitle (DWG, DXF, DGN,
viewer, open, measure, edit, drawings), so the keywords don't repeat them.
No competitor or trademark names (Guideline 2.3.7).

**Description** (≤4000) _(1710)_:

```
DartCAD opens CAD drawings on your iPhone, iPad and Mac, and lets you edit them on your device.

Open a DWG, DXF or DGN file to check a dimension, switch layers on and off, look through the sheet layouts, or make a quick change with the commands you already know.

Your drawings are never uploaded. There's no account, no sync and no ads.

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
• Type coordinates: absolute, relative (@dx,dy) or polar
• Window and crossing selection, grips and Match Properties
• A properties panel for layer, color, linetype, lineweight, geometry and text
• Undo and redo, copy and paste

Save a copy as DXF or DWG (AutoCAD 2000). Before saving a DWG, DartCAD lists what could be lost. Keep the original. You can save supported edits back to DGN V8. Keep a backup, as these files have yet to be checked in MicroStation.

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

**Full description** (≤4000) _(1663)_:

```
DartCAD opens CAD drawings on your phone, tablet or computer, and lets you edit them on your device.

Open a DWG, DXF or DGN file to check a dimension, switch layers on and off, look through the sheet layouts, or make a quick change with the commands you already know.

Your drawings are never uploaded. There's no account, no sync and no ads.

Viewing

• DWG (R13 to 2018), DXF (R12 to 2018) and DGN (V7 and V8)
• Model space and paper-space layouts with their viewports
• Hatches, dashed and custom linetypes, and lineweights
• Pan, pinch to zoom, zoom to extents or to a window
• Measure distances and angles, snapping to the geometry
• Layer list with search, show and hide, solo and lock
• Drawing info, including anything the reader couldn't open

Editing

• A command line with familiar aliases including L, PL, C, A, REC, T, H, M, CO, RO, SC, MI, O, TR, EX, F and AR
• Draw lines, polylines, circles, arcs, rectangles, text, points, hatches and linear dimensions
• Move, copy, rotate, scale, mirror, offset, trim, extend, fillet, stretch, join, explode and arrays
• Object snaps, ortho, polar tracking and grid snap
• Type absolute, relative (@dx,dy) or polar coordinates
• Window and crossing selection, grips and Match Properties
• A properties panel for layer, color, linetype, lineweight, geometry and text
• Undo and redo, copy and paste

Save a copy as DXF or DWG (AutoCAD 2000). Before saving a DWG, DartCAD lists what could be lost. Keep the original. You can save supported edits back to DGN V8. Keep a backup, as these files have yet to be checked in MicroStation.

Open drawings from your file manager. Built for touch on phones and tablets, with light and dark themes.
```

**What's New** (≤500): [`en-GB/changelogs/1.txt`](fastlane/metadata/android/en-GB/changelogs/1.txt)
(version code 1).

The en-US copy uses American spelling ("color"); the Play `en-GB` listing
uses British spelling.

---

## Microsoft Store

- **Product name** is `DartCAD`. Partner Center assigned Store ID `9P7H4ZJNW8ZP`.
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

## Snap Store

The [Snapcraft recipe](packaging/snap/snap/snapcraft.yaml) contains the
title, summary and description. Upload these and the icon from the checked
Snap using `snapcraft upload-metadata`. Keep the direct Linux archive and
standalone Flatpak separate from the Snap Store listing.

---

## Privacy answers

Before releasing the first build that can send crash notes, make sure the
server accepts DartCAD notes, publish the [privacy policy](PRIVACY.md),
then enter the answers by hand in each store. Release the build only after
those steps are complete.

- **App Store Connect (iPhone, iPad and Mac)** — Select **Diagnostics > Crash
  Data** for **App Functionality**. The data is not linked to identity or
  used for tracking.
- **Google Play Data safety** — Select **App info and performance > Crash
  logs**. Mark the data as collected, not shared, and not processed
  ephemerally. Collection is optional and the purpose is **App functionality**.
  Answer **Yes** to encryption in transit.
- **Microsoft Store** — Set the privacy policy address to
  <https://dart-cad.com/privacy>. To err on the side of disclosure, answer
  **Yes** to accessing, collecting or transmitting personal information.
- **Snap Store** — No privacy answers are required.

## Notes for whoever fills the listing

- Formats: DWG R13 to 2018 (`AC1012`–`AC1032`), DXF R12 to 2018 (ASCII
  and binary), DGN V7 and V8. Pre-R13 DWG does not open; don't claim
  "every DWG". SHX fonts the user lacks are drawn in stroked fonts of
  our own that resemble them.
- Save copies as DXF or DWG (AC1015), or supported edits to an existing DGN V8.
  Keep the DGN compatibility warning. List potential DWG losses before saving.
- DGN reference attachments are read from the drawing's folder on desktop
  only (phone and tablet pickers hand over a single file), so the App Store
  and Play copy don't mention them.
- Opening: the file picker (the Files app on iOS), and drag and drop on
  desktop and the web. Document associations depend on the platform.
- Keep trademarks out of keywords. The DGN warning refers to MicroStation
  only to explain the compatibility limitation.
- Keep the privacy claims consistent with [`PRIVACY.md`](PRIVACY.md).
  DartCAD processes drawings locally and never uploads them. It has no
  accounts or analytics. Desktop AI access is optional and disabled by default.
- No ratings, reviews, download counts or prices appear anywhere in this
  copy; don't add any.
