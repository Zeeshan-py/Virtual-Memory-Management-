#!/usr/bin/env bash
# ==============================================================================
# File: main.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Application entry point for VMemSim.
#   - Sets the working directory to the project root.
#   - Verifies that YAD and a graphical display session are available.
#   - Loads the Bash page-replacement algorithm modules and YAD GUI modules.
#   - Launches the interactive graphical dashboard workflow.
# ==============================================================================

# Treat unset variables as an error for safer scripting.
# Note: 'set -e' is intentionally NOT used because YAD returns non-zero exit
# codes for button selections (e.g., Exit = 2, Cancel = 2) and window closure (252).
set -u

# Resolve the absolute directory where main.sh resides and switch to it
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if ! cd "$SCRIPT_DIR"; then
    echo "Error: Unable to change working directory to '$SCRIPT_DIR'." >&2
    exit 1
fi

# Verify that YAD (Yet Another Dialog) and a graphical display are available
check_dependencies() {
    if ! command -v yad >/dev/null 2>&1; then
        echo "==============================================================" >&2
        echo "Error: Required dependency 'yad' is not installed." >&2
        echo "" >&2
        echo "VMemSim uses YAD (Yet Another Dialog) for its graphical UI." >&2
        echo "Install it on Ubuntu / WSL2 by running:" >&2
        echo "" >&2
        echo "  sudo apt-get update && sudo apt-get install -y yad" >&2
        echo "==============================================================" >&2
        return 1
    fi

    # Verify that a graphical display environment (WSLg / X11 / Wayland) is set
    if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
        echo "==============================================================" >&2
        echo "Error: No graphical display detected (DISPLAY and WAYLAND_DISPLAY are unset)." >&2
        echo "If you are using WSL2, ensure WSLg is enabled (run 'wsl --update' on Windows)." >&2
        echo "==============================================================" >&2
        return 1
    fi

    return 0
}

# Loads all required Bash algorithm and GUI modules.
load_modules() {
    local required_modules=(
        "$SCRIPT_DIR/algorithms/fifo.sh"
        "$SCRIPT_DIR/algorithms/lru.sh"
        "$SCRIPT_DIR/algorithms/optimal.sh"
        "$SCRIPT_DIR/gui/configuration.sh"
        "$SCRIPT_DIR/gui/results.sh"
        "$SCRIPT_DIR/gui/dashboard.sh"
    )
    local mod=""

    for mod in "${required_modules[@]}"; do
        if [[ ! -f "$mod" ]]; then
            echo "Error: Required module not found at '$mod'." >&2
            return 1
        fi
        # shellcheck disable=SC1090
        source "$mod"
    done

    return 0
}

# Entry function
main() {
    local exit_status=0

    if ! check_dependencies; then
        exit 1
    fi

    if ! load_modules; then
        exit 1
    fi

    echo "Starting VMemSim (Virtual Memory Management Simulator)..."
    launch_dashboard
    exit_status=$?

    if [[ "$exit_status" -eq 0 ]]; then
        echo "VMemSim exited normally."
        exit 0
    else
        echo "VMemSim exited with error status $exit_status." >&2
        exit "$exit_status"
    fi
}

main "$@"
