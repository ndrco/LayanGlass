#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
version=$(awk '/^Version:/{print $2}' "$root/packaging/control")
deb=layan-glass-dock_${version}_amd64.deb
package=${1:-"$root/../$deb"}
if [[ $# == 0 && ! -f $package ]]; then package=$root/$deb; fi
dpkg-deb -R "$package" "$tmp/stage"
cd "$tmp"
(cd stage && md5sum --quiet -c DEBIAN/md5sums)
cmp "$root/icon.svg" stage/usr/share/icons/hicolor/scalable/apps/layan-glass-dock.svg
cp -r "$root/../LayanGlass17" stage/usr/share/plasma/desktoptheme/
python3 "$root/tests/prepare.py"
sys=${SYSROOT:-/usr}
inc=$sys/include
qinc=$inc/x86_64-linux-gnu/qt6
includes=("-I$inc/Plasma" "-I$inc/PlasmaQuick" "-I$inc/KF6" "-I$qinc")
for d in "$inc"/KF6/*/ "$qinc"/Qt*/; do includes+=("-I$d"); done
g++ -std=c++20 -fPIC "$root/tests/measure.cpp" "${includes[@]}" -L"$sys/lib/x86_64-linux-gnu" \
    -lPlasmaQuick -lPlasma -lQt6Quick -lQt6Qml -lQt6Widgets -lQt6Core -lQt6Gui -o measure
export HOME=$tmp/home XDG_DATA_HOME=$tmp/stage/usr/share XDG_CACHE_HOME=$tmp/cache XDG_CONFIG_HOME=$tmp/config
mkdir -p "$HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
printf '[Theme]\nname=LayanGlass17\n' > "$XDG_CONFIG_HOME/plasmarc"
export QML_IMPORT_PATH=$tmp/stage/usr/lib/x86_64-linux-gnu/qt6/qml QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
export DBUS_SESSION_BUS_ADDRESS=unix:path=$tmp/no-bus
QT_SCALE_FACTOR=1.5 timeout 10 ./measure --input >input.log 2>&1 || { cat input.log; exit 1; }
echo 'Panel input region after login and resize OK'
timeout 10 ./measure --sync >sync.log 2>&1 || { tail -50 sync.log; exit 1; }
cp "$XDG_CONFIG_HOME/layan-dock-sync.json" snapshot.json
LAYAN_TEST_RELOAD=1 timeout 10 ./measure --sync >reload.log 2>&1 || { tail -50 reload.log; exit 1; }
python3 - <<'PYSEED'
import json, os
from pathlib import Path
data = json.loads(Path("snapshot.json").read_text())
del data["values"]
(Path(os.environ["XDG_CONFIG_HOME"]) / "layan-dock-sync.json").write_text(json.dumps(data))
PYSEED
LAYAN_TEST_SEED=1 timeout 10 ./measure --sync >seed.log 2>&1 || { tail -50 seed.log; exit 1; }
python3 -c 'import json,os; assert json.load(open(os.environ["XDG_CONFIG_HOME"]+"/layan-dock-sync.json"))["values"]["launchers"]'
rm -- "$XDG_CONFIG_HOME/layan-dock-sync.json"
echo 'Two-way pin, order, appearance, behavior, unlink and restart tests OK'
# width, height, floating, spacing, reflection, trash, reduced motion, tasks, DPR
for tuple in '1024 96 1 1 1 1 0 11 1' '1024 86 0 0 0 1 0 11 1.5' \
             '520 86 0 1 0 1 0 11 1.25' '820 74 1 0 1 0 0 11 2' \
             '988 110 0 3 0 1 1 11 1' '670 80 1 3 1 0 0 0 1'; do
    read -ra args <<<"$tuple"
    QT_SCALE_FACTOR=${args[8]} timeout 10 ./measure "${args[@]:0:8}" >frame.log 2>&1 || { cat frame.log; exit 1; }
    python3 "$root/tests/alignment.py" frame.log "${args[@]:0:8}"
done
dbus-run-session -- /usr/bin/python3 "$root/tests/desktop.py"
/usr/bin/python3 "$root/tests/language.py"
