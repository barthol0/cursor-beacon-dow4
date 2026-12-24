#!/usr/bin/env bash
# used by the double-click launchers: run the installer, then close the window by itself after
# a success, or wait for Enter after a problem so the message can be read
cd "$(dirname "$0")" && ./install.sh "$@"
rc=$?
echo
if [ "$rc" = 0 ]; then
  read -r -t 6 -p "  Done. This window closes in a few seconds (or press Enter)." _
else
  read -r -p "  Press Enter to close..." _
fi
exit "$rc"
