#!/bin/bash
# Builds a universal (Apple Silicon + Intel) Release of WalkAway and zips it for a GitHub release.
#   scripts/build-release.sh        ->  build/WalkAway.zip
set -euo pipefail
cd "$(dirname "$0")/.."

rm -rf build
xcodebuild -project WalkAway.xcodeproj -scheme WalkAway -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath build build 2>&1 | grep -E '\*\* BUILD|error:'

app="build/Build/Products/Release/WalkAway.app"
codesign --verify --strict "$app"
echo "Architectures: $(lipo -archs "$app/Contents/MacOS/WalkAway")"

ditto -c -k --keepParent "$app" build/WalkAway.zip
echo "Created build/WalkAway.zip"
