#!/usr/bin/env bash
# Applies the current bulk floating/tiling mode (as last set by
# toggle-float.sh) to a single window. Called by shell.qml's
# niriEventStream for every newly-opened window, so new windows follow
# whatever mode was last toggled instead of a fixed config-file default.
set -euo pipefail

WINDOW_ID="$1"
STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/niri-float-mode"
MODE=$(cat "$STATE_FILE" 2>/dev/null || echo "floating")

if [ "$MODE" = "floating" ]; then
  niri msg action move-window-to-floating --id "$WINDOW_ID"
else
  niri msg action move-window-to-tiling --id "$WINDOW_ID"
fi
