#!/usr/bin/env bash
# Validate a complete batch first. Pass --publish only after reviewing
# the clean snapshot. A failed upload can be resumed with --from NAME.
set -euo pipefail
cd "$(dirname "$0")/../.."
packages=(cad_model cad_dwg cad_dgn cad_dxf cad_graphics cad_edit cad_pdf cad_scan cad_trace cad_solid cad_fit dart_cad_viewer)
publish=false
if [[ ${1:-} == --publish ]]; then publish=true; shift; fi
first=${packages[0]}
if [[ ${1:-} == --from ]]; then first=$2; shift 2; fi
[[ $# == 0 && " ${packages[*]} " == *" $first "* ]] || exit 2
# Only a missing version means it is safe to proceed. Fail closed on
# network errors, rate limits and other unexpected registry responses.
check_version() {
  version=$(awk '/^version:/ {print $2}' "packages/$1/pubspec.yaml")
  local status
  status=$(curl -sS --max-time 30 -o /dev/null -w '%{http_code}' \
    "https://pub.dev/api/packages/$1/versions/$version")
  case "$status" in
    200) echo "Skipping $1 $version (already on pub.dev)"; published=true ;;
    404) published=false ;;
    *) echo "Cannot check $1 $version on pub.dev (HTTP $status)" >&2; exit 1 ;;
  esac
}

for p in "${packages[@]}"; do
  check_version "$p"
  if $published; then continue; fi
  cmp LICENSE "packages/$p/LICENSE"
  (cd "packages/$p" && fvm dart pub publish --dry-run)
done
if ! $publish; then exit 0; fi
[[ -z "$(git status --porcelain -- packages)" ]] || { echo 'Commit package changes before publishing.'; exit 1; }
skip=true
for p in "${packages[@]}"; do
  if [[ $p == "$first" ]]; then skip=false; fi
  if $skip; then continue; fi
  check_version "$p"
  if $published; then continue; fi
  # First publications have a stricter pub.dev quota. Back off only for an
  # explicit rate-limit refusal, never for an ambiguous network failure.
  for delay in 180 360 720 0; do
    if result=$(cd "packages/$p" && fvm dart pub publish --force 2>&1); then
      echo "$result"
      break
    fi
    echo "$result" >&2
    if [[ $delay == 0 || "$result" != *'rate limit has been reached'* ]]; then exit 1; fi
    sleep "$delay"
  done
  # Wait for the new version before publishing a package that needs it.
  for attempt in {1..30}; do
    if curl -fsS --max-time 15 "https://pub.dev/api/packages/$p/versions/$version" >/dev/null; then break; fi
    if [[ $attempt == 30 ]]; then exit 1; fi
    sleep 5
  done
done
