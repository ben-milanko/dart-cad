# Store release notes

The "What's New" text shipped to the stores, one pair of files per release.

| File | Goes to | Limit |
|---|---|---|
| `<version>-stores.txt` | Play Console release notes, Microsoft Store "What's new" | **500 chars** |
| `<version>-github.md` | The GitHub release, with how to install it | none |
| `<version>-appstore.txt` | App Store Connect `whatsNew`, iOS **and** macOS | 4000 chars |

Two files for the stores because Play's 500-character cap is far tighter than the App
Store's. The short text is a summary of the long one, so they never disagree
about what shipped. The localized copies are
`../fastlane/metadata/ios/<locale>/release_notes.txt` (from the App Store
file) and `../fastlane/metadata/android/<locale>/changelogs/<versionCode>.txt`
(from the stores file).

## Rules for the text

- **Never name another platform** (Apple Guideline 2.3.10). Keep Play notes platform-neutral.
  The shared Apple notes can label Mac-only features. Leave desktop-only
  features out of the localized Play copies.
- **User-facing, not commit-facing.** Engineering detail belongs in the
  package changelogs; this text says only what someone using the app would
  notice.
- Keep the short file under 500 characters; Play rejects longer.
- `python3 tool/check_store_metadata.py` checks both limits and the
  platform rule.

## Releasing on GitHub

Write `<version>-github.md` with the download names and update the links in
`site/index.html`. Follow [the release instructions](../../doc/releasing.md).
The manual workflow tests the installer and publishes the five downloads and
their checksums. Pushing a tag does nothing.

## Releases

| Version | Build (version code) | Files |
|---|---|---|
| 0.2.0 | 6 | [`0.2.0-stores.txt`](0.2.0-stores.txt), [`0.2.0-appstore.txt`](0.2.0-appstore.txt), [`0.2.0-github.md`](0.2.0-github.md) |
| 0.1.2 | 4 | [`0.1.2-stores.txt`](0.1.2-stores.txt), [`0.1.2-appstore.txt`](0.1.2-appstore.txt), [`0.1.2-github.md`](0.1.2-github.md) |
| 0.1.1 | 3 | [`0.1.1-stores.txt`](0.1.1-stores.txt), [`0.1.1-appstore.txt`](0.1.1-appstore.txt) |
| 0.1.0 | 1 | [`0.1.0-stores.txt`](0.1.0-stores.txt), [`0.1.0-appstore.txt`](0.1.0-appstore.txt), [`0.1.0-github.md`](0.1.0-github.md) |
