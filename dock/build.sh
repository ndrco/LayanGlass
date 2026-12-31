#!/bin/bash
set -eu
sys="${SYSROOT:-/usr}"; lib="$sys/lib/x86_64-linux-gnu"; qt="$sys/lib/qt6/libexec"; inc="$sys/include"; qinc="$inc/x86_64-linux-gnu/qt6"
export LD_LIBRARY_PATH="$lib"
cd "$(dirname "$0")"
root=$PWD
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp plugin/*.{cpp,h,kcfg,kcfgc} "$work/"
cd "$work"
uri=org.ndrco.layandock
plugin=layandock
echo -e '#include <QLoggingCategory>\nQ_DECLARE_LOGGING_CATEGORY(WAVETASK_DEBUG)' > log_settings.h
echo -e "#include \"log_settings.h\"\nQ_LOGGING_CATEGORY(WAVETASK_DEBUG, \"$uri\", QtWarningMsg)" > log_settings.cpp
"$sys/lib/libexec/kf6/kconfig_compiler_kf6" kactivitymanagerd_plugins_settings.kcfg kactivitymanagerd_plugins_settings.kcfgc
includes=(-DQT_DBUS_LIB -I. "-I$inc/Plasma" "-I$inc/PlasmaQuick" "-I$inc/PlasmaActivities" "-I$inc/PlasmaActivitiesStats" "-I$lib/qt6/mkspecs/linux-g++" "-I$inc" "-I$inc/KF6" "-I$inc/ksysguard" "-I$inc/notificationmanager" "-I$qinc")
for d in "$inc"/KF6/*/ "$qinc"/Qt*/; do includes+=("-I$d"); done
for h in backend docktools docksync smartlauncherbackend smartlauncheritem; do "$qt/moc" "${includes[@]}" --output-json "$h.h" -o moc_$h.cpp; done
"$qt/moc" "${includes[@]}" plugin.cpp -o plugin.moc
"$qt/qmltyperegistrar" --generate-qmltypes="$plugin.qmltypes" --import-name="$uri" --major-version=1 --minor-version=0 --foreign-types="$(echo "$lib"/qt6/metatypes/qt6{core,qml,quick,gui}_metatypes.json|tr ' ' ,)" -o register.cpp moc_*.cpp.json
for file in backend docktools docksync smartlauncherbackend smartlauncheritem kactivitymanagerd_plugins_settings log_settings plugin register; do
 echo "$file"
 g++ -std=c++23 -O1 -fPIC -ffunction-sections -fdata-sections "${includes[@]}" -c "$file.cpp" -o "$file.o"
done
g++ -shared -o "lib${plugin}plugin.so" *.o -Wl,--gc-sections,--as-needed,-z,defs,-z,relro,-z,now -L"$lib" -lKF6JobWidgets -lKF6KIOFileWidgets -lKF6KIOGui -lKF6KIOCore -lKF6ConfigWidgets -lKF6CoreAddons -lKF6Service -lKF6WindowSystem -lKF6ConfigCore -lKF6ConfigGui -lKF6I18n -lKF6Notifications -lKF6GlobalAccel -lKF6XmlGui -lKF6Bookmarks -lPlasmaQuick -lPlasma -lPlasmaActivities -lPlasmaActivitiesStats -lprocesscore -lnotificationmanager -lQt6Quick -lQt6Qml -lQt6Widgets -lQt6Gui -lQt6DBus -lQt6Core
cd "$root"
bash packaging/package.sh "$work"
