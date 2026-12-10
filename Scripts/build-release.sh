#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
scratch=$(mktemp -d "${TMPDIR:-/tmp}/isleline-release.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT

xcodebuild -project Isleline.xcodeproj -scheme Isleline -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$scratch/DerivedData" \
  'ARCHS=arm64 x86_64' ONLY_ACTIVE_ARCH=NO DEVELOPMENT_TEAM= \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build

app="$scratch/DerivedData/Build/Products/Release/Isleline.app"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
if [[ -n "${RELEASE_TAG:-}" && "$RELEASE_TAG" != "v$version" ]]; then
  printf 'Tag %s does not match app version %s\n' "$RELEASE_TAG" "$version" >&2
  exit 1
fi

lipo "$app/Contents/MacOS/Isleline" -verify_arch arm64 x86_64
codesign --verify --strict --deep "$app"

name="Isleline-$version"
mkdir "$scratch/image" "$scratch/artifacts"
ditto "$app" "$scratch/image/Isleline.app"
ln -s /Applications "$scratch/image/Applications"
cp Release/INSTALL.txt "$scratch/image/READ ME FIRST.txt"
hdiutil create -volname Isleline -srcfolder "$scratch/image" -format UDZO "$scratch/artifacts/$name.dmg"
ditto -c -k --sequesterRsrc --keepParent "$app" "$scratch/artifacts/$name.zip"

(
  cd "$scratch/artifacts"
  shasum -a 256 "$name.dmg" "$name.zip" > SHA256SUMS.txt
)
mkdir -p Build/dist
mv "$scratch/artifacts/"* Build/dist/
