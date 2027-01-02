#!/usr/bin/env bash
set -euo pipefail
umask 077
cd app
trap 'rm -f android/key.properties "$RUNNER_TEMP/upload.jks"' EXIT
printf %s "${ANDROID_KEYSTORE_BASE64:?}" | base64 -d > "$RUNNER_TEMP/upload.jks"
# Keep Java properties escaping intact. The original storeFile is local.
printf '%s\nstoreFile=%s/upload.jks\n' "${ANDROID_KEY_PROPERTIES:?}" "$RUNNER_TEMP" > android/key.properties
unset ANDROID_KEYSTORE_BASE64 ANDROID_KEY_PROPERTIES
flutter build appbundle --release
bundle=build/app/outputs/bundle/release/app-release.aab
jarsigner -verify "$bundle" | grep 'jar verified'
keytool -printcert -jarfile "$bundle" | grep -F "SHA256: ${UPLOAD_SHA256:?}"
