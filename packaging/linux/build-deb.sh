#!/usr/bin/env bash
# Happy Discjockey's Debian package, from a folder tools/package-desktop.sh made (the app, README.md, LICENSE and,
# with the sounds, content/), plus the desktop entry and icons it carries on Linux.
#
#   packaging/linux/build-deb.sh PAYLOAD_DIR VERSION ARCH OUTPUT_DIR [VARIANT] [SOURCE_DIR]
#
# ARCH is Debian's: amd64 or arm64. VARIANT is `-no-sounds` for the app-only package (empty for the full one).
# SOURCE_DIR is the repository root, for THIRD_PARTY_NOTICES.md (default: this script's ../..). The package installs
# under /usr, so `happy-discjockey` is on PATH; the data folder defaults to ~/Documents/Happy Discjockey and the
# post-install message says how to choose another one anywhere on disk.
set -euo pipefail

payload=$1
version=$2
arch=$3
out=$4
variant=${5:-}
source=${6:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}

for f in happy-discjockey happy-discjockey-import README.md LICENSE; do
    [ -f "$payload/$f" ] || { echo "error: $payload/$f is missing" >&2; exit 1; }
done
[ -f "$source/THIRD_PARTY_NOTICES.md" ] || { echo "error: $source/THIRD_PARTY_NOTICES.md is missing" >&2; exit 1; }

root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
pkg=$root/happy-discjockey
doc=$pkg/usr/share/doc/happy-discjockey

install -Dm755 "$payload/happy-discjockey" "$pkg/usr/bin/happy-discjockey"
install -Dm755 "$payload/happy-discjockey-import" "$pkg/usr/bin/happy-discjockey-import"
install -Dm644 "$payload/README.md" "$doc/README.md"
install -Dm644 "$payload/LICENSE" "$doc/LICENSE"
install -Dm644 "$source/THIRD_PARTY_NOTICES.md" "$doc/THIRD_PARTY_NOTICES.md"
if [ -f "$source/PRIVACY.md" ]; then
    install -Dm644 "$source/PRIVACY.md" "$doc/PRIVACY.md"
fi

# The sound library, beside the app as the Linux release archive lays it out: /usr/bin/../share/happy-discjockey/content.
if [ -d "$payload/content" ]; then
    mkdir -p "$pkg/usr/share/happy-discjockey"
    cp -a "$payload/content" "$pkg/usr/share/happy-discjockey/"
fi

if [ -d "$payload/linux" ]; then
    install -Dm644 "$payload/linux/happy-discjockey.desktop" "$pkg/usr/share/applications/happy-discjockey.desktop"
    if [ -d "$payload/linux/icons" ]; then
        cp -a "$payload/linux/icons/." "$pkg/usr/share/icons/"
    fi
elif [ -d "$source/assets/linux" ]; then
    install -Dm644 "$source/assets/linux/happy-discjockey.desktop" "$pkg/usr/share/applications/happy-discjockey.desktop"
    cp -a "$source/assets/linux/icons/." "$pkg/usr/share/icons/"
fi

cat >"$doc/copyright" <<EOF
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: Happy Discjockey
Upstream-Contact: https://happydiscjockey.my.id
Source: https://github.com/HappyDiscjockey/happy-discjockey

Files: *
Copyright: 2026 Happy Discjockey contributors
           2026 ItsAlphaNeon (Lemon Studio, https://github.com/ItsAlphaNeon/Lemon-Studio)
License: GPL-3.0-or-later
 Happy Discjockey is free software: you can redistribute it and/or modify it under the
 terms of the GNU General Public License as published by the Free Software Foundation,
 either version 3 of the License, or (at your option) any later version.
 .
 Happy Discjockey includes code from Lemon Studio, Copyright (C) 2026 ItsAlphaNeon,
 licensed under GPL-3.0-or-later. See THIRD_PARTY_NOTICES.md for the full attribution.
 .
 On Debian systems the full text of the GPL is in /usr/share/common-licenses/GPL-3.
EOF

size=$(du -sk "$pkg/usr" | cut -f1)
mkdir -p "$pkg/DEBIAN"
cat >"$pkg/DEBIAN/control" <<EOF
Package: happy-discjockey
Version: $version
Architecture: $arch
Maintainer: Happy Discjockey <hello@happydiscjockey.my.id>
Installed-Size: $size
Section: sound
Priority: optional
Depends: libasound2t64 | libasound2, libc6 (>= 2.35), libgcc-s1, libstdc++6, libgl1, libx11-6, libxcb1, libxcb-render0, libxcb-shape0, libxcb-xfixes0, libxkbcommon0, libwayland-client0
Homepage: https://happydiscjockey.my.id
Description: music studio for your phone, tablet and computer
 Happy Discjockey is an independent digital audio workstation: patterns, a piano roll, a mixer, effects, built-in plugins, and a
 sound library. It is free software under the GNU GPL, version 3 or later.
EOF

cat >"$pkg/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = configure ]; then
    cat <<'MSG'
Happy Discjockey is installed.

Songs, presets and samples go to ~/Documents/Happy Discjockey by default.
To keep them anywhere else on disk, run this as yourself (not as root):
  happy-discjockey --set-data-dir "$HOME/My Happy Discjockey"

MSG
fi
EOF
chmod 755 "$pkg/DEBIAN/postinst"

mkdir -p "$out"
name="happy-discjockey-v${version}-linux-${arch}${variant}.deb"
dpkg-deb --build --root-owner-group "$pkg" "$out/$name"
echo "wrote $out/$name"
