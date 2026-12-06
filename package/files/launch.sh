#!/usr/bin/env bash
# used by the double-click launchers: run the installer, keep the window open
cd "$(dirname "$0")" && ./install.sh "$@"
echo
read -r -p "  Press Enter to close..." _
