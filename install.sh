#!/bin/bash
# Installs (or updates) WalkAway from the latest GitHub release.
#   curl -fsSL https://raw.githubusercontent.com/mrinesh/WalkAway/main/install.sh | bash
set -euo pipefail

REPO="mrinesh/WalkAway"
BUNDLE_ID="io.github.mrinesh.WalkAway"
ZIP_URL="https://github.com/$REPO/releases/latest/download/WalkAway.zip"
MIN_MACOS="15.2"

# macOS version check
os_version=$(sw_vers -productVersion)
if [ "$(printf '%s\n%s\n' "$MIN_MACOS" "$os_version" | sort -V | head -n1)" != "$MIN_MACOS" ]; then
    echo "WalkAway needs macOS $MIN_MACOS or later (this Mac has $os_version)." >&2
    exit 1
fi

# /Applications if we can write to it, otherwise ~/Applications
if [ -w /Applications ]; then
    dest_dir="/Applications"
else
    dest_dir="$HOME/Applications"
    mkdir -p "$dest_dir"
fi
app="$dest_dir/WalkAway.app"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading WalkAway..."
curl -fsSL "$ZIP_URL" -o "$tmp/WalkAway.zip"
ditto -x -k "$tmp/WalkAway.zip" "$tmp"
if [ ! -d "$tmp/WalkAway.app" ]; then
    echo "The download didn't contain WalkAway.app. Please try again." >&2
    exit 1
fi

# Quit a running copy so it can be replaced, and wait until it's gone: if it's still running,
# `open` below would just bring the old copy to the front.
# -a matters: when WalkAway runs this script to update itself, the app is our ancestor,
# and pgrep/pkill skip ancestors by default.
walkaway_running() { pgrep -a -x WalkAway >/dev/null 2>&1; }
wait_for_quit() {
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        walkaway_running || return 0
        sleep 0.5
    done
    return 1
}
if walkaway_running; then
    osascript -e "with timeout of 5 seconds" \
        -e "if application id \"$BUNDLE_ID\" is running then tell application id \"$BUNDLE_ID\" to quit" \
        -e "end timeout" >/dev/null 2>&1 || true
    wait_for_quit || { pkill -a -x WalkAway >/dev/null 2>&1 || true; wait_for_quit; } \
        || { pkill -9 -a -x WalkAway >/dev/null 2>&1 || true; sleep 1; }
fi

echo "Installing to $dest_dir..."
rm -rf "$app"
ditto "$tmp/WalkAway.app" "$app"
# The app isn't notarized; clear the quarantine flag so macOS opens it without blocking
xattr -dr com.apple.quarantine "$app" 2>/dev/null || true

open "$app"
echo "Done! WalkAway is running. Look for the walking figure in your menu bar."
