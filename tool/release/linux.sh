#!/usr/bin/env bash
set -euo pipefail
cd app
sudo apt-get update
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev libstdc++-14-dev libjsoncpp-dev libcups2-dev desktop-file-utils
flutter build linux --release
bash packaging/linux/package.sh
case "$1" in
  snap)
    (cd build/snap && sudo snapcraft pack --destructive-mode)
    mkdir -p build/store
    mv build/snap/dartcad_*_amd64.snap build/store/dartcad.snap
    ;;
  github)
    sudo apt-get install -y flatpak
    flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    flatpak install --user -y --noninteractive --no-related flathub org.gnome.Platform//50 org.gnome.Sdk//50
    bash packaging/linux/flatpak.sh --local "build/DartCAD-$VERSION-linux-x64.tar.gz"
    ;;
  *) exit 2 ;;
esac
