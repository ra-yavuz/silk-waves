#!/bin/bash
set -eu
cd "$(dirname "$0")"
out="$1"
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
include="${DEVROOT:-/usr}/include"
qt="$include/$(g++ -print-multiarch)/qt6"
/usr/lib/qt6/libexec/moc -I"$qt" -I"$qt/QtCore" -I"$qt/QtQml" Spectrum.cpp -o "$temp/Spectrum.moc"
g++ -std=c++17 -O3 -fPIC -fvisibility=hidden -shared -Wall -Wextra -Wl,-z,defs \
    -I"$include" -I"$qt" -I"$temp" Spectrum.cpp \
    -l:libQt6Quick.so.6 -l:libQt6Gui.so.6 -l:libQt6Qml.so.6 -l:libQt6Core.so.6 -l:libpulse.so.0 -o "$out"
