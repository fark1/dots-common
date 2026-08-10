#!/usr/bin/env bash
# Bulk-flips every currently open window between floating and tiled.
#
# niri has no native "toggle all windows" action - toggle-window-floating
# is per-window only (see the long research trail in chat history on
# 2026-08-10: checked niri's IPC docs, the open GitHub discussion #3326
# requesting this feature, and its linked PR #3302, which turned out to
# be an unrelated "sticky windows" feature, still unmerged). So this
# tracks our own "which way did we last flip everything" state instead of
# trying to infer it from the current mixed state of individual windows,
# and uses the explicit move-window-to-{floating,tiling} actions (not the
# toggle one) so each window is set deterministically rather than guessed.
set -euo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/niri-float-mode"
CURRENT=$(cat "$STATE_FILE" 2>/dev/null || echo "floating")

if [ "$CURRENT" = "floating" ]; then
  NEW="tiling"
  ACTION="move-window-to-tiling"
else
  NEW="floating"
  ACTION="move-window-to-floating"
fi

niri msg --json windows | jq -r '.[].id' | while read -r id; do
  niri msg action "$ACTION" --id "$id"
done

echo "$NEW" > "$STATE_FILE"

quickshell ipc call bar notify "Windows are now $NEW"
