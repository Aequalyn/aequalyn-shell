#!/usr/bin/env bash
# Build an installed shell config from a variant tree. Copy only — no patching,
# no generated overlays, no path rewriting. The variant tree is the source.
#
# Usage: dev/build.sh <hyprland|niri> [destination]
set -euo pipefail
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VARIANT=${1:?usage: build.sh <hyprland|niri> [destination]}
[[ $VARIANT == hyprland || $VARIANT == niri || $VARIANT == labwc ]] || { echo "unknown variant: $VARIANT" >&2; exit 2; }
[[ -f "$SRC/variants/$VARIANT/theme-contract.json" ]] || { echo "variant has no theme contract" >&2; exit 2; }

DEST=${2:-}
if [[ -z $DEST ]]; then
    case $VARIANT in
        hyprland) DEST="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell" ;;
        niri)     DEST="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell-niri" ;;
        labwc)    DEST="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell-labwc" ;;
    esac
fi

echo "building $VARIANT shell -> $DEST"
rm -rf "$DEST"
mkdir -p "$DEST"

# -L dereferences the assets symlink into a real directory, so the installed
# config is self-contained and does not depend on the source checkout.
cp -aL "$SRC/variants/$VARIANT/." "$DEST/"

# Shared infrastructure is installed into every variant: the watchdog, Wi-Fi
# helpers and the small Python tools are compositor-neutral.
cp -a "$SRC/tools/." "$DEST/tools/"
[[ -d "$SRC/default" ]] && cp -a "$SRC/default/." "$DEST/default/"

echo "built $VARIANT shell at $DEST"
