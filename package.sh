#!/bin/sh
set -eu
cd "$(dirname "$0")"
sh build.sh
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
name="RoastBridge-$version-alpha-universal"
app=build/RoastBridge.app
architectures=$(lipo -archs "$app/Contents/MacOS/RoastBridge")
for cpu in arm64 x86_64; do
    echo "$architectures" | grep -qw "$cpu"
done
if [ -n "${NOTARY_PROFILE:-}" ]; then
    : "${DEVELOPER_ID:?A Developer ID Application identity is required for notarization}"
    ditto -c -k --keepParent "$app" build/submission.zip
    xcrun notarytool submit build/submission.zip --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$app"
    xcrun stapler validate "$app"
fi
stage=$(mktemp -d "$PWD/build/stage.XXXXXX")
ditto "$app" "$stage/RoastBridge.app"
sed '/<!-- mac-downloads -->/,/<!-- \/mac-downloads -->/c\
[Download the newest version](https://github.com/Vintage-Player/RoastBridge#roastbridge-for-mac)
' README.md > "$stage/README.md"
mkdir -p "$stage/docs"
cp docs/development.md "$stage/docs/"
ln -s /Applications "$stage/Applications"
ditto -c -k --keepParent --norsrc "$app" "build/$name.zip"
hdiutil create -quiet -ov -format UDZO -volname "RoastBridge $version Alpha" -srcfolder "$stage" "build/$name.dmg"
hdiutil verify "build/$name.dmg" >/dev/null
ditto -x -k "build/$name.zip" "$stage/check"
codesign --verify --strict "$stage/check/RoastBridge.app"
(cd build && shasum -a 256 "$name.zip" "$name.dmg" > "$name.sha256" && shasum -a 256 -c "$name.sha256")
