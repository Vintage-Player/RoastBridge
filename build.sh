#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=build/RoastBridge.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/RoastBridge.iconset
minimum=$(plutil -extract LSMinimumSystemVersion raw Info.plist)
export CLANG_MODULE_CACHE_PATH="$PWD/build/cache"
for arch in arm64 x86_64; do
    swiftc -target "$arch-apple-macosx${minimum}" -O Sources/*.swift -o "build/RoastBridge-$arch"
done
lipo -create build/RoastBridge-arm64 build/RoastBridge-x86_64 -output "$app/Contents/MacOS/RoastBridge"
swift Icon.swift
iconutil -c icns build/RoastBridge.iconset -o "$app/Contents/Resources/RoastBridge.icns"
cp Info.plist "$app/Contents/"
if [ -n "${DEVELOPER_ID:-}" ]; then
    codesign --force --options runtime --timestamp --sign "$DEVELOPER_ID" "$app"
else
    codesign --force --sign - "$app"
fi
codesign --verify --strict "$app"
echo "$app"
