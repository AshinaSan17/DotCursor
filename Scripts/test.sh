#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
app=.build/DotCursor.app
codesign --verify --strict "$app"
xcrun swiftc -target arm64-apple-macosx27.0 -swift-version 5 -O \
  -module-cache-path "$PWD/.build/cache" -import-objc-header Sources/Core.h \
  -framework Cocoa -framework ApplicationServices \
  Sources/Language.swift Sources/Engine.swift Tests/LibraryTests.swift -o .build/test-library
.build/test-library "$app/Contents/Resources"
