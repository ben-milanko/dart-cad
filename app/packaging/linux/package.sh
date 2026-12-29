#!/bin/bash
# Run from app/ on Ubuntu 24.04, after flutter build linux --release.
set -euo pipefail
bundle=build/linux/x64/release/bundle
desktop=packaging/linux/dev.milanko.dartcad.desktop
test -x "$bundle/dartcad"
desktop-file-validate "$desktop"
version=$(sed -n 's/^version: \([0-9.]*\)+.*/\1/p' pubspec.yaml)
test -n "$version"
tar -czf "build/DartCAD-$version-linux-x64.tar.gz" -C "$bundle" .
mkdir -p build/snap/snap/gui
sed "s/^version:.*/version: '$version'/" packaging/snap/snap/snapcraft.yaml > build/snap/snap/snapcraft.yaml
cp -r "$bundle" build/snap/
cp web/icons/Icon-512.png build/snap/snap/gui/icon.png
sed 's|^Icon=.*|Icon=${SNAP}/meta/gui/icon.png|' "$desktop" > build/snap/snap/gui/dartcad.desktop
