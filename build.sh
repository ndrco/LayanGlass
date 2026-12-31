#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-}" in
    --with-dock) OUTPUT_DIR="$PWD" bash dock/build.sh ;;
    "") ;;
    *) echo "Usage: $0 [--with-dock]" >&2; exit 2 ;;
esac
pkg=layan-glass-configurator
ver=$(awk '/^Version:/{print $2}' control)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
base=$tmp/root
share=$base/usr/share
doc=$share/doc/$pkg
mkdir -p "$base/DEBIAN" "$doc" "$share/plasma/desktoptheme" "$share/aurorae/themes" "$share/$pkg"
install -Dm755 "$pkg" "$base/usr/bin/$pkg"
install -Dm644 re-layan-configurator.desktop "$share/applications/re-layan-configurator.desktop"
install -Dm644 icon.svg "$share/icons/hicolor/scalable/apps/$pkg.svg"
install -Dm644 icons/kubuntu-white.svg "$share/$pkg/icons/kubuntu-white.svg"
theme=WhiteSur-Kubuntu-Violet
cp -r "icons/$theme" "$share/icons/"
places="$share/icons/$theme/places/scalable"
for alias in distributor-logo{,-kubuntu} kubuntu-logo start-here{,-kde,-kde-plasma}{,-symbolic} start-here-kubuntu xfce4-whiskermenu; do
    install -m644 "$places/kubuntu-violet.svg" "$places/$alias.svg"
done
install -m644 glass.py "$share/$pkg/"
mkdir -p "$share/plasma/plasmoids"
cp -r org.ndrco.layanglass.top "$share/plasma/plasmoids/"
cp -r LayanGlass17 "$share/plasma/desktoptheme/"
cp -r VioletGlass15 "$share/aurorae/themes/"
install -m644 README.en.md README.ru.md copyright "$doc/"
install -Dm644 packaging/layan-glass-top.js "$share/plasma/shells/org.kde.plasma.desktop/contents/updates/layan-glass-top.js"
install -m644 packaging/remove-top.js "$share/$pkg/"
gzip -n9c changelog > "$doc/changelog.Debian.gz"
find "$base" -type d -exec chmod 755 {} +
find "$share" -type f -exec chmod 644 {} +
install -m755 packaging/panel-sessions "$share/$pkg/"
cp control "$base/DEBIAN/control"
echo "Installed-Size: $(du -sk "$base/usr" | cut -f1)" >> "$base/DEBIAN/control"
(cd "$base"; find usr -type f -print0 | LC_ALL=C sort -z | xargs -0 md5sum > DEBIAN/md5sums)
chmod 644 "$base"/DEBIAN/*
install -m755 packaging/postinst packaging/prerm "$base/DEBIAN/"
dpkg-deb --root-owner-group -Zxz --build "$base" "${pkg}_${ver}_all.deb"
