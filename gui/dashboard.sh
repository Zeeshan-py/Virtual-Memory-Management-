#!/usr/bin/env bash
# ==============================================================================
# File: gui/dashboard.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Displays the main YAD graphical dashboard and coordinates screen navigation
#   between the Dashboard, Simulation Configuration, and Simulation Results views.
# ==============================================================================

# Displays the main VMemSim welcome window.
# Button exit codes:
#   0   -> Start Simulation clicked
#   2   -> Exit button clicked
#   252 -> Window closed (X) or Escape key pressed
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

# Main GUI navigation loop connecting Dashboard -> Configuration -> Results.
# Avoids recursive function calls so repeated simulations never grow the call stack.
launch_dashboard() {
    local current_screen="dashboard"
    local step_status=0

    while true; do
        case "$current_screen" in
            "dashboard")
                show_dashboard_window
                step_status=$?

                case "$step_status" in
                    0)
                        # "Start Simulation" -> open Configuration form
                        current_screen="configuration"
                        ;;
                    2|252)
                        # "Exit" button (2) or closed window X / Esc (252) -> exit cleanly
                        return 0
                        ;;
                    *)
                        echo "Error: YAD could not open the graphical dashboard (exit code: $step_status)." >&2
                        echo "Please check that WSLg or an X11/Wayland display server is active." >&2
                        return "$step_status"
                        ;;
                esac
                ;;

            "configuration")
                open_configuration_window
                step_status=$?

                case "$step_status" in
                    0)
                        # Valid inputs submitted -> run algorithm(s) and show Results
                        current_screen="results"
                        ;;
                    2)
                        # User clicked "Cancel / Back" or closed Configuration with X
                        current_screen="dashboard"
                        ;;
                    *)
                        return "$step_status"
                        ;;
                esac
                ;;

            "results")
                run_and_display_results "$CONFIG_ALGORITHM" "$CONFIG_FRAMES" "$CONFIG_REF_STRING"
                step_status=$?

                case "$step_status" in
                    0)
                        # "Run Another Simulation" -> return to Configuration
                        current_screen="configuration"
                        ;;
                    2)
                        # "Return to Dashboard" or closed Results window with X
                        current_screen="dashboard"
                        ;;
                    4)
                        # "Exit" clicked in Results window -> exit cleanly
                        return 0
                        ;;
                    *)
                        return "$step_status"
                        ;;
                esac
                ;;
        esac
    done
}
