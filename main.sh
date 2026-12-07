#!/usr/bin/env bash
# ==============================================================================
# File: main.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Main entry point of the application.
#   1. Moves into the project folder.
#   2. Checks that YAD and a graphical display (WSLg / Linux desktop) exist.
#   3. Loads the algorithm scripts and GUI scripts.
#   4. Starts the main graphical dashboard.
# ==============================================================================

# Catch typos in variable names.
# Note: We do NOT use 'set -e' because YAD uses non-zero exit codes for
# normal button clicks (such as Exit = 2) and window closing (252).
set -u

# Find the folder where main.sh is located and move into it
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR" || exit 1

# Step 1: Check that YAD is installed
if ! command -v yad >/dev/null 2>&1; then
    echo "==============================================================" >&2
    echo "Error: Required dependency 'yad' is not installed." >&2
    echo "" >&2
    echo "Install YAD on Ubuntu / WSL2 by running:" >&2
    echo "  sudo apt-get update && sudo apt-get install -y yad" >&2
    echo "==============================================================" >&2
    exit 1
fi

# Step 2: Check that a graphical display environment is active
if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
    echo "==============================================================" >&2
    echo "Error: No graphical display detected (DISPLAY / WAYLAND_DISPLAY unset)." >&2
    echo "If using WSL2, make sure WSLg is enabled." >&2
    echo "==============================================================" >&2
    exit 1
fi

# Step 3: Load the three page-replacement algorithm scripts
source "$SCRIPT_DIR/algorithms/fifo.sh"
source "$SCRIPT_DIR/algorithms/lru.sh"
source "$SCRIPT_DIR/algorithms/optimal.sh"

# Step 4: Load the three YAD graphical interface scripts
source "$SCRIPT_DIR/gui/configuration.sh"
source "$SCRIPT_DIR/gui/results.sh"
source "$SCRIPT_DIR/gui/dashboard.sh"

# Step 5: Launch the graphical application
echo "Starting VMemSim (Virtual Memory Management Simulator)..."
launch_dashboard
exit_status=$?

if (( exit_status == 0 )); then
    echo "VMemSim exited normally."
    exit 0
else
    echo "VMemSim exited with error status $exit_status." >&2
    exit "$exit_status"
fi
