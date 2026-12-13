#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/.build"
app="$out/DotCursor.app"
codesign --verify --strict "$app"
stage=$(mktemp -d "$out/image.XXXXXXXX")
mkdir "$stage/volume"
ditto --noextattr --noacl --norsrc "$app" "$stage/volume/DotCursor.app"
codesign --verify --strict "$stage/volume/DotCursor.app"
ln -s /Applications "$stage/volume/Applications"
name=DotCursor-macOS-arm64.dmg
hdiutil create -quiet -volname DotCursor -format UDZO -fs HFS+ \
  -srcfolder "$stage/volume" "$stage/$name"
hdiutil verify -quiet "$stage/$name"
mv "$stage/$name" "$out/$name"
rm -rf "$stage"
cd "$out"
shasum -a 256 "$name" > SHA256SUMS
cat SHA256SUMS
