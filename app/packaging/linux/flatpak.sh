#!/usr/bin/env bash
# Build a standalone Flatpak from the verified portable archive. Before
# publication, pass the directory containing the Desktop packages artifact.
# Run from app/ on Linux with the GNOME 50 runtime and SDK installed for this user.
set -euo pipefail
app=dev.milanko.dartcad
version=$(sed -n 's/^version: \([0-9.]*\)+.*/\1/p' pubspec.yaml)
test -n "$version"
archive="DartCAD-$version-linux-x64.tar.gz"
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
if [[ $# == 2 && $1 == --local ]]; then
  # Same job, immediately after package.sh. Never trust an external run here.
  test "$2" = "build/$archive"
  cp -- "$2" "$dir/$archive"
elif [[ $# == 1 ]]; then
  cp -- "$1/$archive" "$dir/$archive"
elif [[ $# == 0 ]]; then
  curl -fLsS --retry 3 "https://github.com/ben-milanko/dart-cad/releases/download/v$version/$archive" -o "$dir/$archive"
else
  echo "Usage: $0 [portable-archive-directory]" >&2
  exit 2
fi
if [[ $# != 2 ]]; then
  test "$version" = 0.2.0
  echo "2363f93190fd9bcf67b118439f3b95dacc020c5912cc00c965d273ca6684650c  $dir/$archive" | sha256sum -c -
fi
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
