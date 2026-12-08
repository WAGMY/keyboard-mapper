#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Vorssaint

set -euo pipefail
cd "$(dirname "$0")"
PROJECT_DIR="$PWD"
# Match the host build's Command Line Tools / SwiftUI compatibility policy.
PINNED_SDK="/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk"
SDK_COMPAT_FLAGS=()
if [[ -z "${DEVELOPER_DIR:-}" && -d "$PINNED_SDK" ]]; then
    SDK="$PINNED_SDK"
    SDK_COMPAT_FLAGS=(-Xfrontend -interface-compiler-version -Xfrontend 6.3.2)
else
    SDK="$(xcrun --sdk macosx --show-sdk-path)"
fi
ARCH="$(uname -m)"
TARGET="$ARCH-apple-macosx14.0"
mkdir -p build

if [[ "${1:-}" == "--test" ]]; then
    swiftc -Onone -parse-as-library -target "$TARGET" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" \
        Sources/Engine/AppKeyboardMappingSupport.swift \
        Sources/MappingDefaults.swift Tests/MapperTests.swift -o build/mapper-tests
    ./build/mapper-tests
    exit 0
fi
if (( $# )); then
    echo "Usage: $0 [--test]" >&2
    exit 2
fi

SOURCES=(Sources/**/*.swift)

STAGE="$(mktemp -d "${TMPDIR:-/tmp}/keyboard-mapper.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
trap 'exit 1' INT TERM HUP
APP="$STAGE/Keyboard Mapper.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
echo "Building Keyboard Mapper (Release, $ARCH)…"
swiftc -O -whole-module-optimization -target "$TARGET" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" \
    "${SOURCES[@]}" -o "$APP/Contents/MacOS/KeyboardMapper"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cp LICENSE NOTICE.md "$APP/Contents/Resources/"
mkdir -p "$STAGE/AppIcon.iconset"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" Resources/AppIcon.png \
        --out "$STAGE/AppIcon.iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size * 2))" "$((size * 2))" Resources/AppIcon.png \
        --out "$STAGE/AppIcon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$STAGE/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"

# Reuse the repository's stable local identity when available. The standalone
# bundle ID still receives its own Accessibility grant.
IDENTITY="${MAPPER_SIGNING_IDENTITY:-}"
if [[ -z "$IDENTITY" ]]; then
    if security find-certificate -c "Vorssaint Utils Signing" >/dev/null 2>&1; then
        security unlock-keychain -p vorssaint-signing \
            "$HOME/Library/Keychains/vorssaint-signing.keychain-db" 2>/dev/null || true
        IDENTITY="Vorssaint Utils Signing"
    else
        IDENTITY="-"
        echo "Ad-hoc signing: set MAPPER_SIGNING_IDENTITY to a stable identity to preserve permission grants across rebuilds."
    fi
fi
codesign --force --strip-disallowed-xattrs --sign "$IDENTITY" "$APP"
codesign --verify --deep --strict "$APP"
"$APP/Contents/MacOS/KeyboardMapper" --selftest

OUTPUT="$PROJECT_DIR/build/Keyboard Mapper.app"
rm -rf "$OUTPUT"
ditto --norsrc --noextattr "$APP" "$OUTPUT"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
ZIP="$PROJECT_DIR/build/KeyboardMapper-$VERSION-$ARCH.zip"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"
unzip -tq "$ZIP"
(cd "$PROJECT_DIR/build" && shasum -a 256 "${ZIP:t}" > SHA256SUMS)
echo "App: $OUTPUT"
echo "Archive: $ZIP"
echo "Checksum: $PROJECT_DIR/build/SHA256SUMS"
