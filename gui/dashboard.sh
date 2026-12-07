#!/usr/bin/env bash
# ==============================================================================
# File: gui/dashboard.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Shows the main welcome window and controls navigation between:
#     1. Dashboard screen
#     2. Configuration screen
#     3. Results screen
# ==============================================================================

# Opens the main welcome dashboard window.
# YAD return codes:
#   0   -> User clicked "Start Simulation"
#   2   -> User clicked "Exit"
#   252 -> User closed the window (X) or pressed Esc
show_dashboard_window() {
    yad --form \
        --title="Virtual Memory Management Simulator" \
        --center \
        --width=500 \
        --height=230 \
        --borders=16 \
        --text-align=center \
        --text="\n<b><big>Virtual Memory Management Simulator (VMemSim)</big></b>\n\nSimulate and compare <b>FIFO</b>, <b>LRU</b>, and <b>Optimal</b> virtual memory\npage replacement algorithms step by step.\n" \
        --button="Start Simulation:0" \
        --button="Exit:2" >/dev/null

    return $?
}

# Controls which window is currently shown using a simple 'while true' loop.
launch_dashboard() {
    local current_screen="dashboard"
    local status=0

    while true; do
        if [[ "$current_screen" == "dashboard" ]]; then
            show_dashboard_window
            status=$?

            if (( status == 0 )); then
                current_screen="configuration"
            elif (( status == 2 || status == 252 )); then
                return 0
            else
                echo "Error: Could not open YAD dashboard window (code: $status)." >&2
                return "$status"
            fi

        elif [[ "$current_screen" == "configuration" ]]; then
            open_configuration_window
            status=$?

            if (( status == 0 )); then
                current_screen="results"
            elif (( status == 2 )); then
                current_screen="dashboard"
            else
                return "$status"
            fi

        elif [[ "$current_screen" == "results" ]]; then
            run_and_display_results "$CONFIG_ALGORITHM" "$CONFIG_FRAMES" "$CONFIG_REF_STRING"
            status=$?

            if (( status == 0 )); then
                # User clicked "Run Another Simulation"
                current_screen="configuration"
            elif (( status == 2 )); then
                # User clicked "Return to Dashboard" or closed Results with X
                current_screen="dashboard"
            elif (( status == 4 )); then
                # User clicked "Exit"
                return 0
            else
                return "$status"
            fi
        fi
    done
}
