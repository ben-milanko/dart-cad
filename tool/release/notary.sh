#!/usr/bin/env bash
set -euo pipefail
umask 077
key="$RUNNER_TEMP/notary.p8"
trap 'rm -f "$key"' EXIT
printf '%s\n' "${ASC_API_KEY_P8:?}" > "$key"
unset ASC_API_KEY_P8
auth=(--key "$key" --key-id "${ASC_API_KEY_ID:?}" --issuer "${ASC_API_ISSUER_ID:?}")
if [[ $MODE == rehearsal ]]; then
  xcrun notarytool history "${auth[@]}" >/dev/null
  exit
fi
test "$MODE" = release
xcrun notarytool submit "$RUNNER_TEMP/submission.zip" "${auth[@]}" --wait --output-format json \
  | python3 -c 'import json,sys; sys.exit(json.load(sys.stdin)["status"] != "Accepted")'
product="$RUNNER_TEMP/Runner.xcarchive/Products/Applications/DartCAD.app"
xcrun stapler staple "$product"
xcrun stapler validate "$product"
spctl --assess --type execute --verbose=2 "$product"
codesign --verify --deep --strict "$product"
mkdir dist
ditto -c -k --keepParent "$product" "dist/DartCAD-$VERSION-macOS.zip"
