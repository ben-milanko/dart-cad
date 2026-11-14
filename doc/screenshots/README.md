# Store screenshots

Raw captures of the **DartCAD app** (`app/`) at the exact store sizes, and
the localized captions that frame them for the stores.

```
doc/screenshots/app/<platform>/NN-name.png            raw captures, English UI
doc/screenshots/app/<platform>/<locale>/NN-name.png   raw captures, localized UI (optional)
doc/screenshots/captions/<locale>.json                headline + subtitle per shot
doc/marketing/app/<platform>/NN-name.png              framed store shots, English
doc/marketing/app/<platform>/<locale>/NN-name.png     framed store shots, other locales
```

## Scenes

| Shot | What it shows |
|---|---|
| `01-drawing` | The plan on white paper; tool palette and properties panel (wide), bottom toolbar (phone) |
| `02-command` | `LINE` in progress: endpoint snap marker, rubber band, prompt and command line |
| `03-layers` | The layer list with a layer switched off; on wide screens on the A3 sheet layout |
| `04-edit` | A picked polyline with grips, and its properties (wide) |
| `05-measure` | Dark theme, a measured distance and angle |

The drawing is a **fictional** single-storey house built in code
(`app/test/screenshots/house_plan.dart`): walls, doors, windows, furniture
blocks, a tiled bathroom hatch, room labels, dimensions, a dashed roof line
and an A3 sheet with a title block and viewport. Nothing comes from
`corpus/` or any real project; keep it that way.

## Sizes

| Platform | Capture (px) | Logical size | Store slot |
|---|---|---|---|
| `ios` | 1320 × 2868 | 440 × 956 @3x | App Store iPhone 6.9" |
| `ipad` | 2064 × 2752 | 1032 × 1376 @2x | App Store iPad 13" |
| `macos` | 2880 × 1800 | 1440 × 900 @2x | Mac App Store |
| `android` | 1080 × 1920 | 432 × 768 @2.5x | Google Play phone |

The marketing canvases are the same sizes. Phones get the compact layout
(bottom toolbar, layer drawer); iPad and Mac the wide one. The Mac set also
serves the Microsoft Store and Snap/Flathub listings until native captures
exist (it has no Apple window chrome).

## Regenerating

```sh
# 1. Raw captures (from app/). Skipped unless SCREENSHOTS=1, so a normal
#    `flutter test` stays fast.
cd app
SCREENSHOTS=1 fvm flutter test test/screenshots_test.dart
SCREENSHOTS=1 SCREENSHOT_PLATFORMS=ios,macos fvm flutter test test/screenshots_test.dart

# 2. Framed store shots (from the repository root; needs rsvg-convert).
fvm dart tool/compose_marketing.dart                       # English, every platform
fvm dart tool/compose_marketing.dart --locales de,ja,ar    # some locales
fvm dart tool/compose_marketing.dart --locales all --platforms ios
```

`test/screenshots_test.dart` pumps the real app (`DartCadApp` from
`app/lib`) in the Flutter test engine, opens the house plan as a DXF from a
temp folder (as `CAD_FILE` would), drives it like a user (mouse clicks and
hover for snaps, the layer drawer, the measure tool), and saves each scene
with `RepaintBoundary.toImage` at the device pixel ratio. It sets the
target platform per device, so the adaptive bits (shortcuts, compact
layout) match.

Fonts: the test engine draws everything in a placeholder box font, so the
harness loads **Roboto** and the Material icon font from the Flutter SDK
cache (`bin/cache/artifacts/material_fonts`) and **Roboto Mono** (the
command line) from the Dart SDK, registered under every family name the
themes request. All platforms therefore use Roboto, which keeps captures
identical on any host. Text with no font family (the drawing's own text and
the canvas labels) cannot be re-mapped in the test engine, so the harness
sets `CadView.defaultFontFamily = 'Roboto'` (a static in
`dart_cad_viewer`, null in the app).

### Localized UI

The raw screens are currently in the **English** UI; the app's UI
localization is landing separately. Once it has, capture each language with:

```sh
cd app
SCREENSHOTS=1 SCREENSHOT_LOCALE=de fvm flutter test test/screenshots_test.dart
SCREENSHOTS=1 SCREENSHOT_LOCALE=ja \
  SCREENSHOT_FONTS=/path/NotoSansJP-Regular.otf \
  fvm flutter test test/screenshots_test.dart
```

`SCREENSHOT_LOCALE` (an app locale code: `de`, `pt`, `zh`, `zh_Hant`, …)
sets the platform locale before the app starts and writes to
`doc/screenshots/app/<platform>/<locale>/`. Roboto has no CJK, Arabic, Thai
or Devanagari glyphs, so for those locales pass font files covering the
script in `SCREENSHOT_FONTS` (comma-separated); they are added to every
family. The composer then prefers the localized capture for that locale and
falls back to the English capture where none exists. If the localized app
needs `localizationsDelegates` beyond what `DartCadApp` sets up itself,
nothing changes here: the harness only sets the locale.

## Captions

`captions/en.json` is the English source; every other file mirrors its
keys (`app/<shot name>`), with `headline` and `subtitle` (`\n` breaks the
subtitle). Files are named by the app locale code: `en_GB ar de es fr hi id
it ja ko nl pl pt ru th tr uk vi zh zh_Hant`. A missing key falls back to
English. The composer shrinks a line rather than let it overflow, but keep
headlines short anyway.

Captions follow the same App Store Guideline 2.3.10 rule as the listings:
no other platform named in any language. `python3
tool/check_store_metadata.py` checks every caption file for that, for
missing keys and for overlong headlines. The store listing copy itself is
under `app/fastlane/metadata/` (see its README).

## What is committed

The raw English captures for all four platforms and the framed English set.
Localized framed sets are about 7.5 MB per language across the four
platforms, so they are generated when needed (and for the store upload)
rather than committed; regenerate them after the UI localization lands so
the screens match the captions.
