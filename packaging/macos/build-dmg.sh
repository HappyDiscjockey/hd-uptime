#!/usr/bin/env bash
# Happy Discjockey's macOS disk image, from a folder tools/package-desktop.sh made (the app, README.md, LICENSE and,
# with the sounds, content/). Run on macOS: it builds the .app bundle, signs it when APPLE_SIGNING_IDENTITY is set,
# and writes a .dmg that installs by dragging to Applications.
#
#   packaging/macos/build-dmg.sh PAYLOAD_DIR VERSION OUTPUT_DIR [VARIANT] [SOURCE_DIR]
#
# VARIANT is `-no-sounds` for the app-only image (empty for the full one).
# The data folder defaults to ~/Documents/Happy Discjockey; to keep songs, presets and samples anywhere else, run:
#   "/Applications/Happy Discjockey.app/Contents/MacOS/happy-discjockey" --set-data-dir "/path/to/Happy Discjockey"
set -euo pipefail

payload=$1
version=$2
out=$3
variant=${4:-}
source=${5:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}

for f in happy-discjockey happy-discjockey-import README.md LICENSE; do
    [ -f "$payload/$f" ] || { echo "error: $payload/$f is missing" >&2; exit 1; }
done

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
app="$stage/Happy Discjockey.app"
macos="$app/Contents/MacOS"
resources="$app/Contents/Resources"
mkdir -p "$macos" "$resources"

cp "$payload/happy-discjockey" "$payload/happy-discjockey-import" "$macos/"
chmod 755 "$macos/happy-discjockey" "$macos/happy-discjockey-import"
if [ -d "$payload/content" ]; then
    # The app finds a bundled sound library at <exe dir>/content.
    cp -a "$payload/content" "$macos/"
fi
cp "$payload/README.md" "$payload/LICENSE" "$resources/"
if [ -f "$source/THIRD_PARTY_NOTICES.md" ]; then
    cp "$source/THIRD_PARTY_NOTICES.md" "$resources/"
fi
if [ -f "$source/PRIVACY.md" ]; then
    cp "$source/PRIVACY.md" "$resources/"
fi

# The icon, from the square app icon source (assets/branding/README.md). `sips` and `iconutil` ship with macOS.
icon_source="$source/assets/branding/happy-discjockey-ios-512.png"
if command -v sips >/dev/null && command -v iconutil >/dev/null && [ -f "$icon_source" ]; then
    iconset="$stage/AppIcon.iconset"
    mkdir -p "$iconset"
    for size in 16 32 128 256 512; do
        sips -z "$size" "$size" "$icon_source" --out "$iconset/icon_${size}x${size}.png" >/dev/null
        double=$((size * 2))
        sips -z "$double" "$double" "$icon_source" --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
    done
    iconutil -c icns "$iconset" -o "$resources/AppIcon.icns"
fi

cat >"$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleDisplayName</key><string>Happy Discjockey</string>
    <key>CFBundleExecutable</key><string>happy-discjockey</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>com.happydiscjockey.app</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleName</key><string>Happy Discjockey</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>$version</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.music</string>
    <key>LSMinimumSystemVersion</key><string>11.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSMicrophoneUsageDescription</key><string>Happy Discjockey records audio from your microphone.</string>
    <key>NSHumanReadableCopyright</key><string>Copyright (C) 2026 Happy Discjockey contributors. GPL-3.0-or-later.</string>
</dict>
</plist>
EOF

if [ -n "${APPLE_SIGNING_IDENTITY:-}" ]; then
    entitlements="$source/assets/macos/happy-discjockey.entitlements"
    for exe in happy-discjockey happy-discjockey-import; do
        codesign --force --timestamp --options runtime --entitlements "$entitlements" \
            --sign "$APPLE_SIGNING_IDENTITY" "$macos/$exe"
        codesign --verify --strict --verbose=2 "$macos/$exe"
    done
    codesign --force --timestamp --options runtime --sign "$APPLE_SIGNING_IDENTITY" "$app"
    codesign --verify --strict --verbose=2 "$app"
fi

ln -s /Applications "$stage/Applications"
cat >"$stage/Read Me.txt" <<EOF
Happy Discjockey $version

Drag Happy Discjockey to the Applications folder, then open it from there.

Songs, presets and samples go to ~/Documents/Happy Discjockey by default.
To keep them anywhere else on disk, run:

  "/Applications/Happy Discjockey.app/Contents/MacOS/happy-discjockey" --set-data-dir "/path/to/Happy Discjockey"

Happy Discjockey is free software under the GNU GPL, version 3 or later.
EOF

mkdir -p "$out"
name="happy-discjockey-v${version}-macos-arm64${variant}.dmg"
hdiutil create -volname "Happy Discjockey" -srcfolder "$stage" -ov -format UDZO "$out/$name"
echo "wrote $out/$name"
