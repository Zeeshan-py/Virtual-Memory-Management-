#!/usr/bin/env bash
# ==============================================================================
# File: gui/configuration.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Displays the YAD simulation configuration window and validates user inputs
#   entirely in Bash before any page-replacement algorithm is executed.
# ==============================================================================

# Session-preserved configuration values (sensible classroom defaults on startup)
CONFIG_FRAMES="${CONFIG_FRAMES:-3}"
CONFIG_REF_STRING="${CONFIG_REF_STRING:-1 2 3 1 4 2 5}"
CONFIG_ALGORITHM="${CONFIG_ALGORITHM:-FIFO}"
VALIDATION_ERROR=""

# Displays a beginner-friendly error dialog when input validation fails.
# Uses --no-markup so arbitrary invalid characters (<, >, &, *) render safely.
show_input_error_dialog() {
    local message="$1"
    local err_status=0

    yad --error \
        --no-markup \
        --title="Virtual Memory Management Simulator — Invalid Input" \
        --center \
        --width=460 \
        --borders=16 \
        --text="$message" \
        --button="OK:0"

    err_status=$?
    case "$err_status" in
        0|252)
            return 0
            ;;
        *)
            return "$err_status"
            ;;
    esac
}

# Builds the YAD combo-box string ("FIFO!LRU!Optimal!Compare All") with '^'
# marking the currently active selection.
build_algorithm_combo_items() {
    local selected="$1"
    local options=("FIFO" "LRU" "Optimal" "Compare All")
    local result=""
    local opt
    local idx=0

    for opt in "${options[@]}"; do
        if (( idx > 0 )); then
            result+="!"
        fi
        if [[ "$opt" == "$selected" ]]; then
            result+="^$opt"
        else
            result+="$opt"
        fi
        idx=$(( idx + 1 ))
    done

    printf "%s" "$result"
}

# Validates raw form values in pure Bash and populates CONFIG_* on success.
validate_configuration_inputs() {
    local raw_frames="$1"
    local raw_ref="$2"
    local raw_algo="$3"

    VALIDATION_ERROR=""

    # Trim leading and trailing spaces/tabs from raw_frames
    local trimmed_frames="$raw_frames"
    trimmed_frames="${trimmed_frames#"${trimmed_frames%%[![:space:]]*}"}"
    trimmed_frames="${trimmed_frames%"${trimmed_frames##*[![:space:]]}"}"

    if [[ -z "$trimmed_frames" ]]; then
        VALIDATION_ERROR=$'Number of Memory Frames cannot be empty.\n\nPlease enter a positive integer (for example: 3).'
        return 1
    fi

    if [[ ! "$trimmed_frames" =~ ^[0-9]+$ ]]; then
        VALIDATION_ERROR="Invalid Number of Memory Frames: '$trimmed_frames'."$'\n\nPlease enter a positive integer greater than 0 (for example: 3).'
        return 1
    fi

    local stripped_frames="${trimmed_frames#"${trimmed_frames%%[!0]*}"}"
    if [[ -z "$stripped_frames" ]]; then
        VALIDATION_ERROR="Invalid Number of Memory Frames: '$trimmed_frames'."$'\n\nNumber of memory frames must be at least 1.'
        return 1
    fi

    if (( ${#stripped_frames} > 2 )); then
        VALIDATION_ERROR="Frame count '$trimmed_frames' is too large for GUI visualization."$'\n\nPlease enter a frame count between 1 and 64.'
        return 1
    fi

    local parsed_frames=$(( 10#$stripped_frames ))
    if (( parsed_frames < 1 || parsed_frames > 64 )); then
        VALIDATION_ERROR="Invalid Number of Memory Frames: '$trimmed_frames'."$'\n\nPlease enter a frame count between 1 and 64.'
        return 1
    fi

    # Split page reference string on whitespace safely without glob expansion
    local cleaned_ref="${raw_ref//$'\r'/ }"
    cleaned_ref="${cleaned_ref//$'\n'/ }"

    local raw_tokens=()
    IFS=$' \t' read -r -a raw_tokens <<< "$cleaned_ref"

    if (( ${#raw_tokens[@]} == 0 )); then
        VALIDATION_ERROR=$'Page Reference String cannot be empty.\n\nEnter whitespace-separated non-negative integers (for example: 1 2 3 1 4 2 5).'
        return 1
    fi

    local normalized_pages=()
    local tok
    local stripped_tok
    for tok in "${raw_tokens[@]}"; do
        if [[ ! "$tok" =~ ^[0-9]+$ ]]; then
            VALIDATION_ERROR="Invalid page value '$tok' in Page Reference String."$'\n\nEnter whitespace-separated non-negative integers only (0, 1, 2, ...).'
            return 1
        fi
        stripped_tok="${tok#"${tok%%[!0]*}"}"
        [[ -z "$stripped_tok" ]] && stripped_tok="0"
        if (( ${#stripped_tok} > 9 )); then
            VALIDATION_ERROR="Page value '$tok' is too large (maximum 9 digits)."
            return 1
        fi
        normalized_pages+=( "$(( 10#$stripped_tok ))" )
    done

    case "$raw_algo" in
        "FIFO"|"LRU"|"Optimal"|"Compare All")
            ;;
        *)
            VALIDATION_ERROR="Invalid algorithm selection: '$raw_algo'."
            return 1
            ;;
    esac

    CONFIG_FRAMES="$parsed_frames"
    CONFIG_REF_STRING="${normalized_pages[*]}"
    CONFIG_ALGORITHM="$raw_algo"
    return 0
}

# Opens the YAD configuration form loop.
# Return codes:
#   0 -> Valid configuration submitted ("Run Simulation")
#   2 -> User clicked "Cancel / Back" or closed the dialog window (X / Esc)
#   1 -> Unexpected YAD / display error
open_configuration_window() {
    local draft_frames="$CONFIG_FRAMES"
    local draft_ref="$CONFIG_REF_STRING"
    local draft_algo="$CONFIG_ALGORITHM"
    local field_sep=$'\x1f'
    local form_output=""
    local dialog_status=0
    local combo_items=""

    while true; do
        combo_items="$(build_algorithm_combo_items "$draft_algo")"

        form_output="$(
            yad --form \
                --title="Virtual Memory Management Simulator — Configuration" \
                --center \
                --width=540 \
                --height=270 \
                --borders=16 \
                --separator="$field_sep" \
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
        dialog_status=$?

        case "$dialog_status" in
            0)
                # User clicked "Run Simulation": parse the 3 form fields
                IFS="$field_sep" read -r draft_frames draft_ref draft_algo _ <<< "$form_output"

                if validate_configuration_inputs "$draft_frames" "$draft_ref" "$draft_algo"; then
                    return 0
                fi

                # Keep user's typed text in the form and show a clear error dialog
                if ! show_input_error_dialog "$VALIDATION_ERROR"; then
                    return 1
                fi
                ;;
            2|252)
                # User clicked "Cancel / Back" (2) or closed window with X / Esc (252)
                return 2
                ;;
            *)
                echo "Error: YAD could not open the configuration window (exit code: $dialog_status)." >&2
                return 1
                ;;
        esac
    done
}
