#!/usr/bin/env bash
# Happy Discjockey's self-extracting Linux installer, from a folder tools/package-desktop.sh made (the app, README.md,
# LICENSE, linux/ and, with the sounds, content/).
#
#   packaging/linux/build-run.sh PAYLOAD_DIR VERSION ARCH OUTPUT_DIR [SOURCE_DIR]
#
# ARCH is what the file name says: x86_64 or aarch64. The result is one executable: run it as yourself (no root), and
# it asks where to put the app and where songs, presets and samples should go. Written on Linux, because it appends a
# tar.gz to a shell script.
set -euo pipefail

payload=$1
version=$2
arch=$3
out=$4
source=${5:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}

for f in happy-discjockey happy-discjockey-import README.md LICENSE; do
    [ -f "$payload/$f" ] || { echo "error: $payload/$f is missing" >&2; exit 1; }
done
[ -f "$source/THIRD_PARTY_NOTICES.md" ] || { echo "error: $source/THIRD_PARTY_NOTICES.md is missing" >&2; exit 1; }

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/app"
cp -a "$payload/." "$stage/app/"
cp "$source/THIRD_PARTY_NOTICES.md" "$stage/app/"
if [ -f "$source/PRIVACY.md" ]; then cp "$source/PRIVACY.md" "$stage/app/"; fi

cat >"$stage/header.sh" <<'HEADER'
#!/usr/bin/env bash
# Happy Discjockey's installer. Run it as yourself, not as root: the app installs for one user and so does the data
# folder choice. `--prefix DIR` picks where the app goes (default: ~/.local/opt/happy-discjockey), `--data-dir DIR`
# picks where songs, presets and samples go (default: ~/Documents/Happy Discjockey), and `--uninstall` removes the app;
# neither folder's contents are ever deleted by the uninstaller.
set -eu

prefix="$HOME/.local/opt/happy-discjockey"
data_dir="$HOME/Documents/Happy Discjockey"
uninstall=0
while [ "$#" -gt 0 ]; do
    case "$1" in
    --prefix) prefix=${2:?--prefix needs a folder}; shift 2 ;;
    --data-dir) data_dir=${2:?--data-dir needs a folder}; shift 2 ;;
    --uninstall) uninstall=1; shift ;;
    --help | -h) sed -n '2,4p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1 (see --help)" >&2; exit 2 ;;
    esac
done

bin_dir="$HOME/.local/bin"
entry_dir="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
icon_dir="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor"

if [ "$uninstall" = 1 ]; then
    # Find the install a previous run recorded, so `--uninstall` without `--prefix` still finds it.
    if [ ! -d "$prefix" ] && [ -L "$bin_dir/happy-discjockey" ]; then
        target=$(readlink -f "$bin_dir/happy-discjockey" 2>/dev/null || true)
        [ -n "$target" ] && prefix=$(dirname "$target")
    fi
    rm -f "$bin_dir/happy-discjockey" "$bin_dir/happy-discjockey-import" "$entry_dir/happy-discjockey.desktop"
    for f in "$icon_dir"/*/apps/happy-discjockey.*; do [ -e "$f" ] && rm -f "$f" || true; done
    echo "Removed the Happy Discjockey launchers from $bin_dir and its menu entry and icons."
    echo "The app in $prefix and your data in $data_dir are still there; delete those folders yourself if you mean to."
    exit 0
fi

if [ -t 0 ]; then
    printf 'Install Happy Discjockey in [%s]: ' "$prefix"
    read -r answer || answer=
    [ -n "$answer" ] && prefix=$answer
    printf 'Keep songs, presets and samples in [%s]: ' "$data_dir"
    read -r answer || answer=
    [ -n "$answer" ] && data_dir=$answer
fi
case "$prefix" in /*) ;; *) prefix="$PWD/$prefix" ;; esac
case "$data_dir" in /*) ;; *) data_dir="$PWD/$data_dir" ;; esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
skip=$(awk '/^__ARCHIVE_BELOW__/{print NR+1; exit}' "$0")
tail -n +"$skip" "$0" | tar xz -C "$tmp"

if [ -e "$prefix/happy-discjockey" ]; then
    # Replacing an install keeps it: only the app's own files are overwritten.
    :
elif [ -e "$prefix" ] && [ -n "$(ls -A "$prefix" 2>/dev/null)" ]; then
    echo "error: $prefix exists and is not empty; choose another --prefix" >&2
    exit 1
fi
mkdir -p "$prefix"
cp -a "$tmp/app/." "$prefix/"
chmod 755 "$prefix/happy-discjockey" "$prefix/happy-discjockey-import"

mkdir -p "$bin_dir"
ln -sfn "$prefix/happy-discjockey" "$bin_dir/happy-discjockey"
ln -sfn "$prefix/happy-discjockey-import" "$bin_dir/happy-discjockey-import"

mkdir -p "$entry_dir" "$data_dir"
while IFS= read -r line; do
    case "$line" in
    Exec=*) printf 'Exec="%s" %%F\n' "$prefix/happy-discjockey" ;;
    *) printf '%s\n' "$line" ;;
    esac
done <"$prefix/linux/happy-discjockey.desktop" >"$entry_dir/happy-discjockey.desktop"
for f in "$prefix"/linux/icons/hicolor/*/apps/happy-discjockey.*; do
    rel=${f#"$prefix/linux/icons/hicolor/"}
    install -Dm644 "$f" "$icon_dir/$rel"
done
command -v update-desktop-database >/dev/null && update-desktop-database "$entry_dir" || true
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -f -t "$icon_dir" || true

# The pointer file lives in this user's app data folder; a running app takes it at its next start.
"$prefix/happy-discjockey" --set-data-dir "$data_dir" || \
    echo "note: could not record the data folder now; choose it later with: happy-discjockey --set-data-dir \"$data_dir\"" >&2

echo
echo "Happy Discjockey is installed in $prefix."
echo "Run: happy-discjockey   (or the Happy Discjockey icon in your menu)"
echo "Songs, presets and samples: $data_dir"
case ":$PATH:" in *":$bin_dir:"*) ;; *) echo "note: add $bin_dir to PATH to run it by name." ;; esac
echo "Uninstall the launchers: \"$0\" --uninstall"
exit 0
__ARCHIVE_BELOW__
HEADER
chmod 755 "$stage/header.sh"

mkdir -p "$out"
name="happy-discjockey-v${version}-linux-${arch}.run"
tar czf "$stage/payload.tar.gz" -C "$stage" app
cat "$stage/header.sh" "$stage/payload.tar.gz" >"$out/$name"
chmod 755 "$out/$name"
echo "wrote $out/$name"
