#!/usr/bin/env bash
# ==============================================================================
# File: gui/configuration.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Shows the YAD simulation input form and checks user inputs in plain Bash
#   before running any algorithm.
# ==============================================================================

# Default input values remembered during the session
CONFIG_FRAMES="${CONFIG_FRAMES:-3}"
CONFIG_REF_STRING="${CONFIG_REF_STRING:-1 2 3 1 4 2 5}"
CONFIG_ALGORITHM="${CONFIG_ALGORITHM:-FIFO}"
VALIDATION_ERROR=""

# Shows a simple popup error box when the user enters invalid input.
show_input_error_dialog() {
    local message="$1"

    yad --error \
        --no-markup \
        --title="Virtual Memory Management Simulator — Invalid Input" \
        --center \
        --width=460 \
        --borders=16 \
        --text="$message" \
        --button="OK:0"

    return 0
}

# Checks the form inputs in Bash and saves clean values into CONFIG_* variables.
validate_configuration_inputs() {
    local raw_frames="$1"
    local raw_ref="$2"
    local raw_algo="$3"

    VALIDATION_ERROR=""

    # Step 1: Trim spaces from the beginning and end of raw_frames
    local trimmed_frames="$raw_frames"
    while [[ "$trimmed_frames" == " "* || "$trimmed_frames" == $'\t'* ]]; do
        trimmed_frames="${trimmed_frames:1}"
    done
    while [[ "$trimmed_frames" == *" " || "$trimmed_frames" == *$'\t' ]]; do
        trimmed_frames="${trimmed_frames%?}"
    done

    if [[ -z "$trimmed_frames" ]]; then
        VALIDATION_ERROR="Number of Memory Frames cannot be empty.

Please enter a positive integer (for example: 3)."
        return 1
    fi

    if [[ ! "$trimmed_frames" =~ ^[0-9]+$ ]]; then
        VALIDATION_ERROR="Invalid Number of Memory Frames: '$trimmed_frames'.

Please enter a positive integer greater than 0 (for example: 3)."
        return 1
    fi

    # Remove leading zeros (e.g., "03" -> "3")
    while [[ "$trimmed_frames" == 0* && "$trimmed_frames" != "0" ]]; do
        trimmed_frames="${trimmed_frames#0}"
    done

    if [[ "$trimmed_frames" == "0" ]]; then
        VALIDATION_ERROR="Number of memory frames must be at least 1."
        return 1
    fi

    if (( ${#trimmed_frames} > 2 || trimmed_frames > 64 )); then
        VALIDATION_ERROR="Frame count '$trimmed_frames' is too large for GUI display.

Please enter a number of frames between 1 and 64."
        return 1
    fi

    # Step 2: Split and validate the page reference string
    local cleaned_ref="${raw_ref//$'\r'/ }"
    cleaned_ref="${cleaned_ref//$'\n'/ }"

    local raw_pages=()
    IFS=$' \t' read -r -a raw_pages <<< "$cleaned_ref"

    if (( ${#raw_pages[@]} == 0 )); then
        VALIDATION_ERROR="Page Reference String cannot be empty.

Enter space-separated non-negative integers (for example: 1 2 3 1 4 2 5)."
        return 1
    fi

    local clean_pages=()
    local token=""
    for token in "${raw_pages[@]}"; do
        if [[ ! "$token" =~ ^[0-9]+$ ]]; then
            VALIDATION_ERROR="Invalid page value '$token' in Page Reference String.

Enter non-negative integers separated by spaces (0, 1, 2, ...)."
            return 1
        fi

        while [[ "$token" == 0* && "$token" != "0" ]]; do
            token="${token#0}"
        done

        if (( ${#token} > 9 )); then
            VALIDATION_ERROR="Page value '$token' is too large (maximum 9 digits)."
            return 1
        fi

        clean_pages+=( "$token" )
    done

    # Step 3: Check algorithm choice
    if [[ "$raw_algo" != "FIFO" &&
          "$raw_algo" != "LRU" &&
          "$raw_algo" != "Optimal" &&
          "$raw_algo" != "Compare All" ]]; then
        VALIDATION_ERROR="Invalid algorithm selection: '$raw_algo'."
        return 1
    fi

    # Save valid values for the results screen
    CONFIG_FRAMES="$trimmed_frames"
    CONFIG_REF_STRING="${clean_pages[*]}"
    CONFIG_ALGORITHM="$raw_algo"
    return 0
}

# Opens the YAD Configuration form.
# Return codes:
#   0 -> Valid inputs entered ("Run Simulation")
#   2 -> User clicked "Cancel / Back" or closed the window (X / Esc)
#   1 -> Unexpected YAD error
open_configuration_window() {
    local draft_frames="$CONFIG_FRAMES"
    local draft_ref="$CONFIG_REF_STRING"
    local draft_algo="$CONFIG_ALGORITHM"
    local combo_items=""
    local form_output=""
    local status=0
    local unused_rest=""

    while true; do
        # Mark the currently selected dropdown option with '^' for YAD
        if [[ "$draft_algo" == "LRU" ]]; then
            combo_items="FIFO!^LRU!Optimal!Compare All"
        elif [[ "$draft_algo" == "Optimal" ]]; then
            combo_items="FIFO!LRU!^Optimal!Compare All"
        elif [[ "$draft_algo" == "Compare All" ]]; then
            combo_items="FIFO!LRU!Optimal!^Compare All"
        else
            combo_items="^FIFO!LRU!Optimal!Compare All"
        fi

        form_output="$(
            yad --form \
                --title="Virtual Memory Management Simulator — Configuration" \
                --center \
                --width=540 \
                --height=270 \
                --borders=16 \
                --separator="~" \
                --text="\n<b><big>Simulation Configuration</big></b>\nEnter physical memory frames, space-separated page numbers (e.g., <tt>1 2 3 1 4 2 5</tt>), and select an algorithm.\n" \
                --field="Number of Memory Frames" \
                --field="Page Reference String" \
                --field="Page Replacement Algorithm:CB" \
                --button="Run Simulation:0" \
                --button="Cancel / Back:2" \
                -- \
                "$draft_frames" \
                "$draft_ref" \
                "$combo_items"
        )"
        status=$?

        if (( status == 0 )); then
            # Split the 3 fields returned by YAD (separated by '~')
            IFS="~" read -r draft_frames draft_ref draft_algo unused_rest <<< "$form_output"

            if validate_configuration_inputs "$draft_frames" "$draft_ref" "$draft_algo"; then
                return 0
            fi

            show_input_error_dialog "$VALIDATION_ERROR"

        elif (( status == 2 || status == 252 )); then
            # User clicked "Cancel / Back" or closed window with X
            return 2

        else
            echo "Error: Could not open YAD configuration window (code: $status)." >&2
            return 1
        fi
    done
}
