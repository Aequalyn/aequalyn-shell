#!/usr/bin/env bash
# Run a variant shell directly. Usage: dev/run.sh [hyprland|niri|labwc]
set -euo pipefail
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VARIANT=${1:-hyprland}
[[ $VARIANT == hyprland || $VARIANT == niri || $VARIANT == labwc ]] || { echo "unknown variant: $VARIANT" >&2; exit 2; }
export AEQUALYN_COMPOSITOR="$VARIANT"
export AEQUALYN_QS_CONFIG="${AEQUALYN_QS_CONFIG:-$SRC/variants/$VARIANT}"
exec qs -p "$SRC/variants/$VARIANT" "${@:2}"
