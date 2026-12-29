# Marketing assets

Public brand and storefront assets for **DartCAD** (the app in `app/`) and
**dart-cad** (the libraries). Everything here is generated from sources in
this repository, so it can be rebuilt after any change.

Keep approved screenshots, artwork, videos, public store copy and package
metadata here or at their existing paths in the product repository. Keep
campaign plans, growth reports, outreach drafts and store submission records
in a separate private repository. Keep credentials and signing material out
of both repositories.

## Brand

| File | Size | Used for |
|---|---|---|
| `doc/logo.svg` | 1024² | The mark and app icon source: a door-swing arc on blueprint paper with an amber CAD crosshair and pick box |
| `doc/icon-1024.png` | 1024² | Full-bleed, opaque icon (store uploads, icon generators) |
| `doc/feature-graphic.svg/.png` | 1024 × 500 | Google Play feature graphic (flattened, no alpha) |
| `doc/social-preview.svg/.png` | 1280 × 640 | GitHub social preview |
| `doc/banner.svg/.png` | 1280 × 400 (PNG 2x) | README banner |

Palette: blueprint blue `#2F6FDE` (the app's theme seed) to navy `#0B3784`
on the tile, deep navy `#0E2550`/`#081733` canvases, amber `#FFB020`
accent, white linework. Type is Helvetica Neue, so render on macOS.

`tool/make_icons.sh` renders all the PNGs above and regenerates every
launcher icon from `doc/logo.svg` at the sizes the Flutter templates use:
iOS `AppIcon.appiconset` (full bleed, no alpha), macOS `AppIcon.appiconset`
(rounded tile on the Big Sur grid with a shadow), Android `mipmap-*`, web
`icons/` (maskable ones full bleed) and `favicon.png`, and Windows
`app_icon.ico`. The Linux runner has no icon file; package one from
`icon-1024.png`. Needs `rsvg-convert` and ImageMagick 7.

```sh
tool/make_icons.sh
```

## Store screenshots

`app/<platform>/NN-name.png` are the framed store screenshots
(`ios`, `ipad`, `macos`, `android`), English at the platform folder and other
languages in `<locale>/` subfolders when generated. They are built from raw
captures of the real app by `tool/compose_marketing.dart`; see
[`../screenshots/README.md`](../screenshots/README.md) for the capture
harness, sizes, captions and how to regenerate.

## Store copy

The listing text for every store and language is in `app/store-listing.md`
(English source) and `app/fastlane/metadata/` (localized), checked by
`python3 tool/check_store_metadata.py`. The privacy policy the listings
link to is `app/PRIVACY.md`.

## Launch films

The [app film](https://dart-cad.com/assets/promo-app.mp4) and
[SDK film](https://dart-cad.com/assets/promo-sdk.mp4) each run for 21 seconds.
See [motion/README.md](motion/README.md) for the animation, score, captions and
rendering steps. Play's optional video field requires a public YouTube link.

No ratings, reviews, customer names, download counts or prices appear in any
asset; don't add them.
