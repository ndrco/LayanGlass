#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build=$(realpath "$1")
dest=$(mktemp -d)
trap 'rm -rf -- "$dest"' EXIT
base=$dest/usr/share/plasma
qml=$dest/usr/lib/x86_64-linux-gnu/qt6/qml/org/ndrco/layandock
pkg=$(awk '/^Package:/{print $2}' packaging/control)
ver=$(awk '/^Version:/{print $2}' packaging/control)
doc=$dest/usr/share/doc/$pkg
mkdir -p "$dest/DEBIAN" "$qml" "$doc" "$base/plasmoids" "$base/layout-templates"
cp packaging/control "$dest/DEBIAN/control"
cp -r package "$base/plasmoids/org.ndrco.layandock"
cp -r layout-templates "$base/layout-templates/org.ndrco.layandock.panel"
install -Dm644 icon.svg "$dest/usr/share/icons/hicolor/scalable/apps/$pkg.svg"
mkdir -p "$dest/usr/share/$pkg"
ln -s ../plasma/layout-templates/org.ndrco.layandock.panel/contents/layout.js "$dest/usr/share/$pkg/add-dock.js"
cp packaging/qmldir "$build/layandock.qmltypes" "$build/liblayandockplugin.so" "$qml/"
cp README.md packaging/copyright "$doc/"
find "$dest" -type d -exec chmod 755 {} +
find "$dest" -type f -exec chmod 644 {} +
echo "Installed-Size: $(du -sk "$dest/usr" | cut -f1)" >> "$dest/DEBIAN/control"
(cd "$dest"; find usr -type f -print0 | LC_ALL=C sort -z | xargs -0 md5sum > DEBIAN/md5sums)
dpkg-deb --root-owner-group -Zxz --build "$dest" "${OUTPUT_DIR:-$PWD}/${pkg}_${ver}_amd64.deb"
