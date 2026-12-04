#!/usr/bin/env bash
# Build an installed shell config from a variant tree. Copy only — no patching,
# no generated overlays, no path rewriting. The variant tree is the source.
#
# Usage: dev/build.sh <hyprland|niri|labwc> [destination]
set -euo pipefail
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VARIANT=${1:?usage: build.sh <hyprland|niri|labwc> [destination]}
[[ $VARIANT == hyprland || $VARIANT == niri || $VARIANT == labwc ]] || { echo "unknown variant: $VARIANT" >&2; exit 2; }
[[ -f "$SRC/variants/$VARIANT/theme-contract.json" ]] || { echo "variant has no theme contract" >&2; exit 2; }

CONF_ROOT="${XDG_CONFIG_HOME:-$HOME/.config}"
CANONICAL_QUICKSHELL="$CONF_ROOT/quickshell"
DEST=${2:-}
if [[ -z $DEST ]]; then
    case $VARIANT in
        hyprland) DEST="$CANONICAL_QUICKSHELL" ;;
        niri)     DEST="$CONF_ROOT/quickshell-niri" ;;
        labwc)    DEST="$CONF_ROOT/quickshell-labwc" ;;
    esac
fi
# Which real destination is this tree being built for? Callers that build into a
# temporary staging dir and rename it (aequalyn's install.sh builds into
# "$dest.new.$$") name the final dir here. Shared-state links are then created
# for that final name, never for the staging path, so nothing dangles after the
# swap. Defaults to $DEST for a direct build.
CANONICAL_DEST="${AEQUALYN_CANONICAL_DEST:-$DEST}"

echo "building $VARIANT shell -> $DEST"
# hyprland's config dir is also where the shared wallpaper file lives: keep it
# across a rebuild instead of wiping the one source of truth.
WALL_BACKUP=""
if [[ "$CANONICAL_DEST" == "$CANONICAL_QUICKSHELL" && -f "$CANONICAL_QUICKSHELL/wallpaper.conf" ]]; then
    WALL_BACKUP=$(mktemp)
    cp -p "$CANONICAL_QUICKSHELL/wallpaper.conf" "$WALL_BACKUP"
fi
# Installs from before the shared theme file kept the theme in each shell's own
# theme.conf. Read that choice before the old tree goes, so the shared file starts
# from the theme the user picked rather than from the default: the Hyprland
# shell's first (it was the one the others were seeded from), then this one's.
THEME_SEED=""
for _old in "$CANONICAL_QUICKSHELL/theme.conf" "$CANONICAL_DEST/theme.conf"; do
    if [[ -f "$_old" && ! -L "$_old" && -s "$_old" ]]; then
        THEME_SEED=$(head -c 4096 "$_old")
        break
    fi
done
rm -rf "$DEST"
mkdir -p "$DEST"

# -L dereferences the assets symlink into a real directory, so the installed
# config is self-contained and does not depend on the source checkout.
cp -aL "$SRC/variants/$VARIANT/." "$DEST/"

# Shared infrastructure is installed into every variant: the watchdog, Wi-Fi
# helpers and the small Python tools are compositor-neutral.
cp -a "$SRC/tools/." "$DEST/tools/"
[[ -d "$SRC/default" ]] && cp -a "$SRC/default/." "$DEST/default/"

# The active theme and the current wallpaper are shared by every session. The
# variant trees ship their own theme.conf/wallpaper.conf, but after install
# those are symlinks to one source of truth: a change made in any session is
# seen by the others immediately, and a rebuild keeps the link.
THEME_STATE="$CONF_ROOT/aequalyn/theme.conf"
WALL_STATE="$CANONICAL_QUICKSHELL/wallpaper.conf"
PALETTE_STATE="$CANONICAL_QUICKSHELL/theme-switcher/wallpaper-theme.json"
mkdir -p "$CONF_ROOT/aequalyn" "$(dirname "$PALETTE_STATE")"
[[ -O "$THEME_STATE" && -r "$THEME_STATE" ]] || { rm -f "$THEME_STATE"; printf '%s\n' "${THEME_SEED:-theme:basalt}" > "$THEME_STATE"; }
[[ -O "$WALL_STATE" && -r "$WALL_STATE" ]] || { rm -f "$WALL_STATE"; : > "$WALL_STATE"; }
if [[ -n "$WALL_BACKUP" ]]; then
    cp -p "$WALL_BACKUP" "$WALL_STATE"
    rm -f "$WALL_BACKUP"
fi
[[ -O "$PALETTE_STATE" && -r "$PALETTE_STATE" ]] || { rm -f "$PALETTE_STATE"; printf '{}\n' > "$PALETTE_STATE"; }

# Relative links: they survive an install that stages files under a mount
# point (e.g. /mnt/home/<user>) and keep working after the reboot, and they
# stay valid for every user whose home this tree is copied into.
ln -sfn "../aequalyn/theme.conf" "$DEST/theme.conf"
# hyprland's config dir is the canonical home of wallpaper.conf; the other
# variants point at it instead of keeping their own stale copy. The canonical
# check uses the final destination, not a staging dir, so no self-link is left.
if [[ "$CANONICAL_DEST" != "$CANONICAL_QUICKSHELL" ]]; then
    ln -sfn "../quickshell/wallpaper.conf" "$DEST/wallpaper.conf"
    mkdir -p "$DEST/theme-switcher"
    ln -sfn "../../quickshell/theme-switcher/wallpaper-theme.json" "$DEST/theme-switcher/wallpaper-theme.json"
fi

echo "built $VARIANT shell at $DEST"
