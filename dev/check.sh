#!/usr/bin/env bash
# Load a variant for a few seconds to catch QML/config errors without leaving a
# shell running. Usage: dev/check.sh [hyprland|niri|labwc] [seconds]
set -euo pipefail
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VARIANT=${1:-hyprland}
[[ $VARIANT == hyprland || $VARIANT == niri || $VARIANT == labwc ]] || { echo "unknown variant: $VARIANT" >&2; exit 2; }
export AEQUALYN_COMPOSITOR="$VARIANT"
export AEQUALYN_QS_CONFIG="${AEQUALYN_QS_CONFIG:-$SRC/variants/$VARIANT}"
timeout "${2:-8}" qs -p "$SRC/variants/$VARIANT"
