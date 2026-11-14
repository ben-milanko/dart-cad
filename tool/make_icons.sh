#!/usr/bin/env bash
# Regenerates every launcher icon and the brand PNGs from doc/*.svg.
#
#   tool/make_icons.sh
#
# Needs rsvg-convert (brew install librsvg) and ImageMagick 7 (`magick`).
# Sizes match the files Flutter's templates created, so nothing else
# (Contents.json, manifests, CMake) changes:
#
#   doc/icon-1024.png                 full-bleed 1024 (store uploads, icon generators)
#   doc/feature-graphic.png           1024x500  (Google Play)
#   doc/social-preview.png            1280x640  (GitHub)
#   doc/banner.png                    2560x800  (README, 2x)
#   app/ios/.../AppIcon.appiconset    full bleed, opaque (iOS masks it)
#   app/macos/.../AppIcon.appiconset  rounded tile at 824/1024 with a shadow (macOS grid)
#   app/android/.../mipmap-*          rounded tile, 48..192
#   app/web/icons, app/web/favicon    rounded tile; maskable ones full bleed
#   app/windows/.../app_icon.ico      rounded tile, 16/32/48/256
#
# Linux has no icon file in the Flutter template (the window uses the
# desktop file's icon when packaged); package it from doc/icon-1024.png.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
for t in rsvg-convert magick; do
  command -v "$t" >/dev/null || { echo "missing $t" >&2; exit 1; }
done

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

logo=doc/logo.svg
# Full-bleed variant: same artwork with square corners.
sed 's/rx="224"/rx="0"/g' "$logo" >"$tmp/full.svg"

png() { # svg size out
  rsvg-convert -w "$2" -h "$2" "$1" -o "$3"
}
opaque() { # svg size out  (no alpha channel: App Store rejects it)
  rsvg-convert -w "$2" -h "$2" "$1" -o "$tmp/o.png"
  magick "$tmp/o.png" -background '#0B3784' -alpha remove -alpha off "$3"
}

# Brand PNGs.
opaque "$tmp/full.svg" 1024 doc/icon-1024.png
rsvg-convert -w 1024 -h 500 doc/feature-graphic.svg -o "$tmp/fg.png"
# Play rejects alpha in the feature graphic.
magick "$tmp/fg.png" -alpha remove -alpha off doc/feature-graphic.png
rsvg-convert -w 1280 -h 640 doc/social-preview.svg -o doc/social-preview.png
rsvg-convert -w 2560 -h 800 doc/banner.svg -o doc/banner.png

# iOS.
ios=app/ios/Runner/Assets.xcassets/AppIcon.appiconset
for spec in 20x20@1x:20 20x20@2x:40 20x20@3x:60 29x29@1x:29 29x29@2x:58 \
  29x29@3x:87 40x40@1x:40 40x40@2x:80 40x40@3x:120 60x60@2x:120 \
  60x60@3x:180 76x76@1x:76 76x76@2x:152 83.5x83.5@2x:167 1024x1024@1x:1024; do
  opaque "$tmp/full.svg" "${spec#*:}" "$ios/Icon-App-${spec%:*}.png"
done

# macOS: the Big Sur grid puts an 824 px tile with a soft shadow in a
# 1024 canvas.
png "$logo" 824 "$tmp/tile.png"
magick -size 1024x1024 xc:none \
  \( "$tmp/tile.png" -background black -shadow 40x14+0+12 \) -gravity center -geometry +0+12 -composite \
  "$tmp/tile.png" -gravity center -composite "$tmp/mac.png"
mac=app/macos/Runner/Assets.xcassets/AppIcon.appiconset
for s in 16 32 64 128 256 512 1024; do
  magick "$tmp/mac.png" -filter Lanczos -resize "${s}x${s}" "$mac/app_icon_$s.png"
done

# Android (legacy launcher icons).
res=app/android/app/src/main/res
for spec in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  png "$logo" "${spec#*:}" "$res/mipmap-${spec%:*}/ic_launcher.png"
done

# Web.
png "$logo" 192 app/web/icons/Icon-192.png
png "$logo" 512 app/web/icons/Icon-512.png
png "$tmp/full.svg" 192 app/web/icons/Icon-maskable-192.png
png "$tmp/full.svg" 512 app/web/icons/Icon-maskable-512.png
png "$logo" 16 app/web/favicon.png

# Windows.
for s in 16 32 48 256; do png "$logo" "$s" "$tmp/w$s.png"; done
magick "$tmp/w16.png" "$tmp/w32.png" "$tmp/w48.png" "$tmp/w256.png" \
  app/windows/runner/resources/app_icon.ico

echo "icons regenerated from $logo"
