# Releasing DartCAD

On **Actions → DartCAD release → Run workflow**, select **main**. Enter the
exact `X.Y.Z+N` from `app/pubspec.yaml`. Update the [notes](../app/release-notes/README.md),
localized changelogs, package versions and website links on main first.
Use `all` or comma-separated targets without spaces. The targets are
`ios,macos,play,microsoft,snap,github,pub,app,site`. Here `macos` is the Mac
App Store and `github` includes the notarized Mac download.

* **rehearsal** (default) checks access without building. Play reads production
  through a temporary edit and deletes it. Read access cannot prove write
  permissions, signing, notarization, or pub.dev trust.
* **build** compiles and signs on disposable runners. No artifacts, notarization
  submissions, store uploads, tags or deployments leave the run. Microsoft
  signs the unsigned MSIX at distribution. The Windows installer is unsigned.
* **release** publishes selected targets independently. Store approval can
  take longer. GitHub publishes five downloads and checksums. The website
  requires a public release with those files. Firebase uses project
  `dartcad-preview`, sites `dartcad-app` and `dartcad-site`.

To **resume**, inspect each destination after any uncertain result. Dispatch
the same version on the same main commit with only unfinished targets, e.g.
`pub,site`. This rebuilds on fresh runners. Published package versions are
skipped. Never move an existing tag, retry a submitted store, or edit an API
draft in the portal. Resolve a pending submission or partial GitHub draft
before retrying. There is no cross-store rollback. Avoid concurrent portal edits.
The `incomplete` job fails the run if a requested job fails or is unexpectedly
skipped. On success `incomplete` itself is skipped.

## One-time setup

Protect main and changes to release code. Use macOS, Python 3 and a GitHub
CLI admin login. Run `tool/release/setup-github.sh --help` for instructions
on obtaining each input, including the two separate Apple P12 exports.

For batch setup, save a private JSON file **outside every Git checkout**.
Map any subset of the names below to absolute paths, paths starting with
`~/`, or unique generic Keychain services. Use raw files even for names ending
in `_BASE64`. The helper encodes them in memory. Keep values out of the JSON.
For example, replace these placeholders with locations.

```json
{
  "ASC_API_KEY_P8": "~/PRIVATE_FOLDER/KEY_FILE",
  "APPLE_CERTIFICATE_PASSWORD": "keychain:SERVICE"
}
```

1. Run `tool/release/setup-github.sh --check --locations FILE` for a
   noninteractive inventory. It checks file and Keychain metadata, reports
   names only and lists missing sources at the end. It exits nonzero until
   both environments are restricted and all secrets are set on GitHub.
2. Run `tool/release/setup-github.sh --locations FILE`. Add `--prompt` to
   type passwords and IDs omitted from the file and missing on GitHub.
   Review the summary and confirm the batch once. Each environment change
   and each replacement needs separate approval. Values go to GitHub one
   at a time through standard input. A blank hidden value skips that item.
3. Repeat the check to verify the inventory. To set or rotate individual
   secrets without a file, run `tool/release/setup-github.sh`, enter `?` for
   help or `type` for a hidden password or ID prompt, and skip others with
   Enter. This mode confirms each upload.

Store secrets only in **storeflight-production**, restricted to the **branch**
`main`. Remove same-named repository or organization secrets. Keep signing
files outside the checkout. Set repository variable `ANDROID_UPLOAD_SHA256`
to the Play upload certificate fingerprint (uppercase, colon-separated).

| Environment secrets | Use and minimum access | Renew |
|---|---|---|
| `STOREFLIGHT_DEPLOY_KEY` | Dedicated read-only SSH deploy key on Storeflight | On rotation or revocation |
| `ASC_API_KEY_ID`, `ASC_API_ISSUER_ID`, `ASC_API_KEY_P8` | App Store Connect team key, App Manager for submission and notarization | Until revoked |
| `APPLE_CERTIFICATE_BASE64`, `APPLE_CERTIFICATE_PASSWORD` | Password-protected P12 containing Apple Distribution and Mac Installer Distribution identities with private keys | Certificate expiry, typically yearly |
| `IOS_PROFILE_BASE64`, `MAC_PROFILE_BASE64` | App Store profiles for dev.milanko.dartcad matching that distribution certificate | Profile expiry, usually yearly, or certificate change |
| `DEVELOPER_ID_P12_BASE64`, `DEVELOPER_ID_PASSWORD` | Developer ID Application identity and private key for direct distribution | Certificate expiry, typically five years |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_PROPERTIES` | Play upload keystore and Java properties with keyAlias, keyPassword and storePassword. CI supplies storeFile | Certificate expiry or upload key reset |
| `PLAY_STORE_SERVICE_ACCOUNT_JSON` | Only this Play app, view app information and release to production including policy declarations and deep links | Key rotation or policy expiry |
| `MSSTORE_TENANT_ID`, `MSSTORE_CLIENT_ID`, `MSSTORE_SELLER_ID`, `MSSTORE_CERTIFICATE_BASE64`, `MSSTORE_CERTIFICATE_PASSWORD` | Partner Center associated Entra application, Manager (Windows), registered PFX | Certificate or registration expiry. IDs until replaced |
| `SNAPCRAFT_STORE_CREDENTIALS` | Export scoped to dartcad, latest/stable, package_access, package_push and package_release | Export expiry |
| `FIREBASE_HOSTING_JSON` | Dedicated deploy identity, Firebase Hosting Admin and API Keys Viewer for the CLI on dartcad-preview only | Key rotation or policy expiry |

Complete first store submissions and app agreements first. Use standard
publishing in Play for automatic publication after approval. Keep Partner
Center product `9P7H4ZJNW8ZP` on a single x64 package. The draft check compares
all returned settings with the published version and verifies the uploaded
bytes and saved English notes. Microsoft [omits promotional sales](https://learn.microsoft.com/windows/uwp/monetize/manage-app-submissions#sale-resource)
from the API. Check those separately. Do not use this path if sales need changing.

For each existing package in [packages.sh](../tool/release/packages.sh), set
pub.dev **Admin → Automated publishing** to `ben-milanko/dart-cad`, tag
`PACKAGE-v{{version}}` (replace PACKAGE), enable **workflow_dispatch** and
disable push. Leave the environment requirement off for the secret-free
worker. Protect these tag patterns against unauthorized creation or changes.
Allow Actions to create tags and releases and dispatch workflows. Only the
publication job writes contents. The controller dispatches and waits for one
OIDC worker per unpublished tag in dependency order. The worker checks its
active main run and SHA. A reusable workflow on main would retain a branch ref.

## Updating Storeflight

Use the CLI commit pinned in `storeflight.yaml` and PyYAML. Keep the raw
workflow outside the repository. It grants additional permissions and uploads
private state. Run `storeflight ci init --output /tmp/upstream.yml` and
`python3 tool/release/generate.py --upstream /tmp/upstream.yml`. Review the
generated jobs. Public PR checks run `generate.py --check` without the CLI.
