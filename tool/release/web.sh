#!/usr/bin/env bash
set -euo pipefail
umask 077
case "$1" in
  app) cd app ;;
  site) cd site ;;
  *) exit 2 ;;
esac
export GOOGLE_APPLICATION_CREDENTIALS="$RUNNER_TEMP/hosting.json"
trap 'rm -f "$GOOGLE_APPLICATION_CREDENTIALS"' EXIT
printf '%s' "${FIREBASE_HOSTING_JSON:?}" > "$GOOGLE_APPLICATION_CREDENTIALS"
unset FIREBASE_HOSTING_JSON
if [[ $MODE == rehearsal ]]; then
  firebase hosting:sites:get "dartcad-$1" --project dartcad-preview --non-interactive >/dev/null
else
  test "$MODE" = release
  firebase deploy --project dartcad-preview --only "hosting:dartcad-$1" --non-interactive
fi
