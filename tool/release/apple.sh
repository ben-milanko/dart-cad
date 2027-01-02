#!/usr/bin/env bash
set -euo pipefail
platform=$1
kind=$2
sdk=$(xcrun --sdk iphoneos --show-sdk-version)
test "${sdk%%.*}" -ge 26
if [[ $platform == macos ]]; then
  (cd app && FLUTTER_XCODE_DARTCAD_BUILD=install flutter build macos --release --config-only)
else
  (cd app && flutter build ios --release --no-codesign --config-only)
fi
python3 tool/release/apple.py "$kind" "$platform"
archive="$RUNNER_TEMP/Runner.xcarchive"
if [[ $kind == store ]]; then
  xcodebuild -exportArchive -archivePath "$archive" -exportPath "$RUNNER_TEMP/export" \
    -exportOptionsPlist "$RUNNER_TEMP/export.plist"
  mkdir -p app/build/store
  if [[ $platform == macos ]]; then
    mv "$RUNNER_TEMP"/export/*.pkg app/build/store/DartCAD.pkg
    pkgutil --check-signature app/build/store/DartCAD.pkg
  else
    mv "$RUNNER_TEMP"/export/*.ipa app/build/store/DartCAD.ipa
  fi
elif [[ $kind == developer ]]; then
  product="$archive/Products/Applications/DartCAD.app"
  identity=$(security find-identity -v -p codesigning | awk '/"Developer ID Application:/ {print $2}')
  [[ $identity =~ ^[[:xdigit:]]{40}$ ]]
  sign=(codesign --force --timestamp --options runtime --sign "$identity")
  # Sign from leaves to root, preserving the sandbox on the application.
  while IFS= read -r -d '' item; do
    "${sign[@]}" "$item"
  done < <(find "$product/Contents/Frameworks" -depth \( -type d -name '*.framework' -o -type f -name '*.dylib' \) -print0)
  "${sign[@]}" --entitlements app/macos/Runner/Release.entitlements "$product"
  codesign --verify --deep --strict --verbose=2 "$product"
  codesign -dv --verbose=4 "$product" 2>&1 | grep 'flags=.*runtime'
  codesign -dv --verbose=4 "$product" 2>&1 | grep '^Authority=Developer ID Application:'
  test -z "$(find "$product" \( -name '*.provisionprofile' -o -name '*.mobileprovision' -o -name '*.p8' -o -name '*.p12' \) -print)"
  ditto -c -k --keepParent "$product" "$RUNNER_TEMP/submission.zip"
fi
