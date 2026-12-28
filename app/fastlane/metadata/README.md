# Localized store metadata

The full **DartCAD** app-store presence (every listing field and the
per-release "What's New") for both stores, in every storefront language.
The English source of truth for the copy is
[`../../store-listing.md`](../../store-listing.md); the files here are its
localization, one folder per store language.

The layout follows the **fastlane** `supply` (Play) / `deliver` (App Store)
convention, so the trees upload as-is with `fastlane supply` /
`fastlane deliver`, or can be read field by field by other release tooling
(App Store Connect `appStoreVersionLocalizations`, Play `listings` /
`releaseNotes`).

```
metadata/
  ios/<apple-locale>/            App Store Connect (iOS, iPadOS, macOS)
    name.txt              (≤30)  app name
    subtitle.txt          (≤30)
    promotional_text.txt  (≤170) editable without review
    keywords.txt          (≤100) comma-separated, no spaces after commas
    description.txt       (≤4000)
    release_notes.txt     (≤4000) "What's New" for the current version
  android/<play-locale>/         Play Console
    title.txt             (≤30)
    short_description.txt  (≤80)
    full_description.txt   (≤4000)
    changelogs/
      <versionCode>.txt    (≤500) "What's New" (1 = 0.1.0+1)
```

The [app film](../../../site/assets/promo-app.mp4) is hosted on the website.
Only add a Play `video.txt` when there is a public YouTube link.

## Checking

```sh
python3 tool/check_store_metadata.py
```

from the repository root checks every locale below: each file is present
and non-empty, within its store's limit (counted in characters), single-line
fields have no line break, keywords have no space after a comma, and the
App Store files, release notes and screenshot captions name no other
platform (Guideline 2.3.10, including transliterations such as 安卓 or
веб). Run it after any change here.

## Languages and store locale codes

The language → the code each store expects. Apple and Play spell several
locales differently; the folder names below are what each console accepts.
The caption column is the file under `doc/screenshots/captions/`, named by
the app's (Flutter) locale code.

| Caption file | Language | App Store (`ios/`) | Play (`android/`) |
|---|---|---|---|
| en       | English (source)      | en-US   | en-US |
| en_GB    | British English       | —       | en-GB |
| ar       | Arabic                | ar-SA   | ar    |
| de       | German                | de-DE   | de-DE |
| es       | Spanish               | es-ES   | es-ES |
| fr       | French                | fr-FR   | fr-FR |
| hi       | Hindi                 | hi      | hi-IN |
| id       | Indonesian            | id      | id    |
| it       | Italian               | it      | it-IT |
| ja       | Japanese              | ja      | ja-JP |
| ko       | Korean                | ko      | ko-KR |
| nl       | Dutch                 | nl-NL   | nl-NL |
| pl       | Polish                | pl      | pl-PL |
| pt       | Portuguese (Brazil)   | pt-BR   | pt-BR |
| ru       | Russian               | ru      | ru-RU |
| th       | Thai                  | th      | th    |
| tr       | Turkish               | tr      | tr-TR |
| uk       | Ukrainian             | uk      | uk    |
| vi       | Vietnamese            | vi      | vi    |
| zh       | Chinese (Simplified)  | zh-Hans | zh-CN |
| zh_Hant  | Chinese (Traditional) | zh-Hant | zh-TW |

Google Play has a separate British English listing, so its 21 locale folders
cover 20 languages. `en-GB` carries the listing text as well as changelogs:
Play translations don't inherit later `en-US` changes.

## Rules that shaped the copy

- **Apple Guideline 2.3.10: no other-platform names.** The App Store
  `name`/`subtitle`/`promotional_text`/`keywords`/`description`/
  `release_notes` never mention Android, Windows, Linux or the web. The
  cross-platform sentence lives **only** in the Play `full_description`.
  This holds in every language.
- **Keywords** omit third-party product names. Descriptions mention
  MicroStation only for the compatibility warning. Format names stay literal:
  DWG, DXF, DGN, R13, R2000, V7, V8. `DartCAD` is never translated, and
  neither are the command aliases (L, PL, TR…) or the coordinate syntax.
- **CAD terminology** follows each language's localized AutoCAD edition
  (e.g. de Layer/Objektfang/Stutzen, fr calque/accrochage aux objets,
  ja 画層/オブジェクトスナップ, zh-Hans 图层/对象捕捉, zh-Hant 圖層/物件鎖點).
  When the app UI is localized, align these with its ARB translations.
- **Claims are exact.** Only what the English says: formats and versions,
  DXF export, limited DGN V8 write-back, local processing and no account. No ratings, reviews, prices
  or download counts.
- **Localized names and subtitles may use shorter wording** to fit their
  limits. Keywords use commas without following spaces; spaces within a
  keyword phrase are allowed.

## Keeping it current

1. Edit the English source in [`../../store-listing.md`](../../store-listing.md)
   and the matching `en-US` files here, plus the Play `en-GB` listing text.
2. For a new release, write `../../release-notes/<version>-stores.txt`
   (≤500) and `<version>-appstore.txt`, then add
   `android/<locale>/changelogs/<versionCode>.txt` and refresh each
   `ios/<locale>/release_notes.txt`. Version code = the `+build` in
   `app/pubspec.yaml`. Update `VERSION`/`VERSION_CODE` in
   `tool/check_store_metadata.py`.
3. Re-translate the changed fields across the locale folders and run the
   check.

The screenshot captions are localized separately; see
[`doc/screenshots/README.md`](../../../doc/screenshots/README.md).


## Staging screenshots

From the repository root run

```sh
fvm dart tool/compose_marketing.dart --locales all --output output/launch/shots
python3 tool/release/store_assets.py
```

This stages the text, Apple screenshots by platform, and Play graphics under
`output/launch/store-assets/`. Captions use the store language. The pictured
app uses English unless a localized capture is present. No credentials are
stored with the assets. The scripts do not upload anything.
