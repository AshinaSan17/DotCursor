#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
  echo "Use a native Apple Silicon terminal on macOS 27 or later." >&2
  exit 1
fi

out="$PWD/.build"
mkdir -p "$out/cache"
tmp=$(mktemp -d "$out/compile.XXXXXXXX")
app="$tmp/DotCursor.app"
mkdir -p "$tmp/Resources" "$tmp/DotCursor.iconset" "$app/Contents/MacOS"
flags=(-target arm64-apple-macosx27.0 -swift-version 5 -O
       -file-prefix-map "$PWD=." -module-cache-path "$out/cache")
echo "Rendering DotCursor artwork"
xcrun swiftc "${flags[@]}" Artwork/Render.swift -o "$tmp/render"
"$tmp/render" "$tmp"
iconutil -c icns "$tmp/DotCursor.iconset" -o "$tmp/Resources/DotCursor.icns"
mv "$tmp/Resources" "$app/Contents/Resources"
cp Localization/en.json "$app/Contents/Resources/"
plutil -lint Sources/Info.plist
cp Sources/Info.plist "$app/Contents/"
echo "Compiling SwiftUI application"
xcrun swiftc "${flags[@]}" -import-objc-header Sources/Core.h \
  -framework Cocoa -framework ApplicationServices \
  Sources/Language.swift Sources/Engine.swift Sources/Commands.swift Sources/LibraryUI.swift Sources/Main.swift \
  -o "$app/Contents/MacOS/DotCursor"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
if [[ -e "$out/DotCursor.app" ]]; then mv "$out/DotCursor.app" "$tmp/previous"; fi
mv "$app" "$out/DotCursor.app"
rm -rf "$tmp"
echo "Built .build/DotCursor.app"
