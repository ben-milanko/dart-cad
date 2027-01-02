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

1. Set the version in `app/pubspec.yaml` and write `<version>-github.md`.
2. Push a new tag matching that version. `.github/workflows/windows.yml`
   builds the Windows installer, installs it, opens drawings in it, and makes a
   draft release. Pictures of what it saw are with the run, as `pictures`.
   The tag fails without `<version>-github.md`, and an existing tag can't be
   used again.
3. Add the Mac and Linux downloads to that draft, and replace its
   `SHA256SUMS.txt` with one that lists every file.
4. Look at the pictures and the draft, and publish it.
5. Link the downloads on the website, the Windows installer too.

0.1.2 is the first release with the Windows installer. `0.1.0-github.md` was
written for it earlier and never published.

## Releases

| Version | Build (version code) | Files |
|---|---|---|
| 0.2.0 | 6 | [`0.2.0-stores.txt`](0.2.0-stores.txt), [`0.2.0-appstore.txt`](0.2.0-appstore.txt), [`0.2.0-github.md`](0.2.0-github.md) |
| 0.1.2 | 4 | [`0.1.2-stores.txt`](0.1.2-stores.txt), [`0.1.2-appstore.txt`](0.1.2-appstore.txt), [`0.1.2-github.md`](0.1.2-github.md) |
| 0.1.1 | 3 | [`0.1.1-stores.txt`](0.1.1-stores.txt), [`0.1.1-appstore.txt`](0.1.1-appstore.txt) |
| 0.1.0 | 1 | [`0.1.0-stores.txt`](0.1.0-stores.txt), [`0.1.0-appstore.txt`](0.1.0-appstore.txt), [`0.1.0-github.md`](0.1.0-github.md) |
