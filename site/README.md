# DartCAD website

The marketing site for the **DartCAD** app and the dart-cad packages. A
static site (HTML + one shared stylesheet and script, no build step), modelled
on the DartPDF site. Light and dark mode follow the visitor's system setting.

## Files

- `index.html`: home page (hero, features, file formats, commands, privacy
  band, download, developers, footer).
- `developers.html`: the Dart/Flutter packages at `/developers`, with install
  instructions and code samples that compile against the current public APIs.
  English-only body (`lang="en"` on `<main>`); its header and footer localize.
- `support.html`: FAQ plus every command, alias and shortcut (from
  `app/README.md`). Keep it in sync when commands or shortcuts change.
- `privacy.html`: the privacy policy. This is the URL for the App Store / Play
  Store "privacy policy" field: `https://dart-cad.com/privacy`.
- `404.html`: served by Hosting for unknown URLs at any path depth, so every
  link on it is root-absolute. `noindex`, and not in the sitemap.
- `site.css`, `site.js`: shared styles and behaviour (header, mobile menu,
  scroll reveal, store links).
- `assets/`: logo/favicon, icons, `og-image.{svg,png}` (1200×630), and the hero
  screenshots in WebP from the generated house plan. The [motion sources](../doc/marketing/motion/README.md)
  produce both films and posters. Keep client drawings out of these assets.
- `firebase.json`, `robots.txt`, `sitemap.xml`, `site.webmanifest`.

## Store links

The download section shows the detected platform first. Each card and badge
has a `data-platform` value. JavaScript moves the matching card and its live
badges above **Other platforms**. If the native app is pending, the panel also
offers the browser app. The full list starts open without JavaScript.

After changing downloads, run `node --test tool/site/test_downloads.cjs` from
the repository root with Playwright and Chromium installed. Set `CHROME_BIN`
to use an existing Chrome executable. The test uses local pages.

Only add public storefront URLs to `DARTCAD_STORE_URLS` in `site.js` once the
listing is live. Keep the card and badge in `index.html` in sync so they work
without JavaScript. When the iOS App Store listing is live, add iOS back to
the hero’s **Runs on** line and the JSON-LD `operatingSystem` list.

The Mac and Linux archive cards stay available separately. Check the public
page while signed out and confirm that its platform is available for download
before enabling each badge. Both Apple platforms use app ID `6852973813`.

| Platform | Listing |
| --- | --- |
| iOS and iPadOS | https://apps.apple.com/app/id6852973813 |
| macOS | https://apps.apple.com/app/id6852973813?platform=mac |
| Google Play | https://play.google.com/store/apps/details?id=dev.milanko.dartcad |
| Microsoft Store | https://apps.microsoft.com/detail/9p7h4zjnw8zp |
| Snap Store | https://snapcraft.io/dartcad |

## Localization (i18n)

Same client-side system as the DartPDF site: English lives in the HTML, and
the 19 other locales (ar, de, es, fr, hi, id, it, ja, ko, nl, pl, pt, ru, th,
tr, uk, vi, zh, zh-Hant) are applied over the DOM by `i18n.js`.

- `i18n/en.json` is the source of truth (flat key → English string) and the
  runtime fallback. `i18n/<locale>.json` has the same keys.
- Locale choice: `?lang=` override (remembered) → saved choice →
  `navigator.languages` → English. Arabic sets `dir="rtl"`. The language
  `<select>` is injected into `[data-i18n-switcher]`.

| Attribute | Effect |
|---|---|
| `data-i18n="key"` | sets `textContent` |
| `data-i18n-html="key"` | sets `innerHTML` (values with inline `<a>`/`<strong>`/`<kbd>`) |
| `data-i18n-attr="content:key;alt:key2"` | sets the named attribute(s) |

To add or change a string: edit the HTML and the same key in `i18n/en.json`,
add it to every locale, then run

```sh
python3 site/i18n/_validate.py
```

It checks key parity, that HTML values keep the same tags as English, and that
every `data-i18n*` key in the pages exists in `en.json` (and no key is unused).
AutoCAD command names, key names, format names and versions stay in English
in every locale.

## Search and links

Canonical URLs are extensionless on `https://dart-cad.com` (Hosting has
`cleanUrls`). `tool/site/seo.py` checks canonicals, titles, descriptions,
H1s, internal links and `#fragments`, local assets, reachability from the home
page, robots.txt and the sitemap, and regenerates `sitemap.xml` (lastmod from
each page's last Git commit):

```sh
python3 tool/site/seo.py                  # check
python3 tool/site/seo.py --write-sitemap  # after committing page edits
```

## Local preview

```sh
cd site && python3 -m http.server 8000   # http://localhost:8000
```

The plain server has no clean URLs: open `/support.html` etc. locally.

## Deploy

The marketing site is `dartcad-site` in the `dartcad-preview` Firebase project.
Its custom domain is `dart-cad.com` with `www` redirected to the apex. The separate
`dartcad-app` hosting site serves the app on `app.dart-cad.com`.

```sh
python3 site/i18n/_validate.py
python3 tool/site/seo.py --write-sitemap
cd site && firebase deploy --only hosting:dartcad-site --project dartcad-preview
```

## The web app

The Flutter web build of `app/` is live at https://app.dart-cad.com on
Hosting site `dartcad-app` in the Firebase project `dartcad-preview`, set up in
`app/firebase.json`. Nothing publishes it by itself. To publish a new version,
from a commit that passed every test:

```sh
cd app
fvm flutter build web --release --no-web-resources-cdn
firebase deploy --only hosting:dartcad-app --project dartcad-preview
```

Open the build locally and load a drawing first, because no check opens the
web version. `--no-web-resources-cdn` serves CanvasKit from the site itself.
