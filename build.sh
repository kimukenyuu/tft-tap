#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
flags=(-Wall -Werror -fobjc-arc)
xcrun clang "${flags[@]}" Tests/ClickPolicyTests.m -framework Foundation -o build/tests
build/tests

app="build/TFT Tap.app"
mkdir -p "$app/Contents/MacOS"
plutil -lint Info.plist
cp Info.plist "$app/Contents/"
xcrun clang "${flags[@]}" Sources/TFTTap.m -framework Cocoa -framework ApplicationServices \
    -o "$app/Contents/MacOS/TFTTap"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
