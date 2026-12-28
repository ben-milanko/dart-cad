#!/usr/bin/env bash
# Build a standalone Flatpak from the exact portable archive on GitHub.
# Run from app/ on Linux with the GNOME 50 runtime and SDK installed for this user.
set -euo pipefail
app=dev.milanko.dartcad
version=$(sed -n 's/^version: \([0-9.]*\)+.*/\1/p' pubspec.yaml)
test "$version" = 0.1.0
archive="DartCAD-$version-linux-x64.tar.gz"
dir=$(mktemp -d)
curl -fLsS --retry 3 "https://github.com/ben-milanko/dart-cad-sdk/releases/download/v$version/$archive" -o "$dir/$archive"
echo "857304cad3de72cedbf767dffcf07791f6fd310c223c2f986476d3e1e5be0c8c  $dir/$archive" | sha256sum -c -
flatpak build-init "$dir/app" "$app" org.gnome.Sdk org.gnome.Platform 50
prefix="$dir/app/files"
mkdir -p "$prefix/dartcad" "$prefix/bin" build
tar -xzf "$dir/$archive" -C "$prefix/dartcad"
test -x "$prefix/dartcad/dartcad"
ln -s ../dartcad/dartcad "$prefix/bin/dartcad"
install -Dm644 "packaging/linux/$app.desktop" "$prefix/share/applications/$app.desktop"
install -Dm644 web/icons/Icon-512.png "$prefix/share/icons/hicolor/512x512/apps/$app.png"
# GTK uses the file chooser portal. The optional local agent needs loopback.
flatpak build-finish --command=dartcad --socket=wayland --socket=fallback-x11 \
  --share=ipc --device=dri --share=network --socket=cups "$dir/app"
flatpak build-export "$dir/repo" "$dir/app" stable
flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo \
  "$dir/repo" "build/DartCAD-$version-linux-x64.flatpak" "$app" stable
