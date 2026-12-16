#!/usr/bin/env bash
# Runs the same checks on your computer and on GitHub.
# Usage: bash tools/check.sh
# If Godot isn't called "godot" on your computer: GODOT=/path/to/godot bash tools/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
WANTED="4.7.2"
GDUNIT="v6.2.3"

if ! command -v "$GODOT" >/dev/null; then
  echo "Godot not found. Install Godot $WANTED or set GODOT to its path." >&2
  exit 1
fi
FOUND="$("$GODOT" --version | tail -n 1)"
case "$FOUND" in
  "$WANTED".*) ;;
  *) echo "This project uses Godot $WANTED and you have $FOUND." >&2; exit 1 ;;
esac

if [ ! -d addons/gdUnit4 ]; then
  echo "Getting GdUnit4 $GDUNIT"
  TMP="$(mktemp -d)"
  git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$GDUNIT" \
    https://github.com/godot-gdunit-labs/gdUnit4 "$TMP/gdunit"
  mkdir -p addons
  cp -R "$TMP/gdunit/addons/gdUnit4" addons/gdUnit4
fi

LOG="$(mktemp)"
echo "Opening the project"
"$GODOT" --headless --path . --import >"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
"$GODOT" --headless --path . --quit-after 30 >"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
# Godot can exit with 0 after a script error, so look for them.
if grep -E "SCRIPT ERROR|Parse Error|Failed to load" "$LOG"; then
  cat "$LOG"
  exit 1
fi

echo "Running the tests"
"$GODOT" --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  --ignoreHeadlessMode -a res://tests
echo "All checks passed"
