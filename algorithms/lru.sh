#!/usr/bin/env bash
# ==============================================================================
# File: algorithms/lru.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Beginner-friendly Bash implementation of the LRU (Least Recently Used)
#   page replacement algorithm.
#
# How LRU Works:
#   1. Alongside the 'frames' array, we keep a 'last_used' array that stores
#      the step number when each frame was most recently accessed.
#   2. On a PAGE HIT, we update 'last_used' for that frame to the current step.
#   3. On a PAGE FAULT:
#      - If an empty frame ("-") exists, we place the page there.
#      - If all frames are full, we find the frame with the smallest 'last_used'
#        step number (unused for the longest time) and replace its page.
# ==============================================================================

set -u

# Calculates (count * 100 / total) rounded to 2 decimal places using integer math.
calculate_percentage() {
    local count="$1"
    local total="$2"

    if (( total <= 0 )); then
        printf "0.00"
        return 0
    fi

    local hundredths=$(( (count * 10000 + total / 2) / total ))
    local whole_part=$(( hundredths / 100 ))
    local decimal_part=$(( hundredths % 100 ))

    printf "%d.%02d" "$whole_part" "$decimal_part"
}

# Builds a readable string showing all frames, such as "[1 | 4 | 3]".
format_frames_display() {
    local text="["
    local index=0
    local value=""

    for value in "$@"; do
        if (( index > 0 )); then
            text="${text} | "
        fi
        text="${text}${value}"
        index=$(( index + 1 ))
    done

    text="${text}]"
    printf "%s" "$text"
}

# Main LRU simulation function.
# Arguments:
#   $1 -> Number of physical memory frames (example: 3)
#   $2.. -> Space-separated page reference string (example: "1 2 3 1 4 2 5")
run_lru() {
    # Step 1: Check that both frame count and page reference string were given
    if (( $# < 2 )); then
        echo "Error: Missing input arguments." >&2
        echo "Usage: run_lru <num_frames> <page_reference_string>" >&2
        return 1
    fi

    local frame_input="$1"
    shift
    local reference_input="$*"

    # Step 2: Validate the number of frames
    if [[ -z "$frame_input" || ! "$frame_input" =~ ^[0-9]+$ ]]; then
        echo "Error: Invalid frame count '$frame_input'. Frame count must be a positive integer." >&2
        return 1
    fi

    while [[ "$frame_input" == 0* && "$frame_input" != "0" ]]; do
        frame_input="${frame_input#0}"
    done

    if [[ "$frame_input" == "0" ]]; then
        echo "Error: Invalid frame count '0'. Number of frames must be at least 1." >&2
        return 1
    fi

    if (( ${#frame_input} > 4 )); then
        echo "Error: Frame count '$frame_input' exceeds maximum limit (1024)." >&2
        return 1
    fi

    local num_frames=$(( frame_input ))
    if (( num_frames < 1 || num_frames > 1024 )); then
        echo "Error: Frame count '$num_frames' must be between 1 and 1024." >&2
        return 1
    fi

    # Step 3: Split and validate the page reference string
    reference_input="${reference_input//$'\r'/ }"
    reference_input="${reference_input//$'\n'/ }"

    local raw_pages=()
    IFS=$' \t' read -r -a raw_pages <<< "$reference_input"

    if (( ${#raw_pages[@]} == 0 )); then
        echo "Error: Page reference string cannot be empty." >&2
        return 1
    fi

    local pages=()
    local token=""
    for token in "${raw_pages[@]}"; do
        if [[ ! "$token" =~ ^[0-9]+$ ]]; then
            echo "Error: Invalid page number '$token'. Pages must be non-negative integers." >&2
            return 1
        fi

        while [[ "$token" == 0* && "$token" != "0" ]]; do
            token="${token#0}"
        done

        if (( ${#token} > 9 )); then
            echo "Error: Page number '$token' is too large (maximum 9 digits)." >&2
            return 1
        fi

        pages+=( "$token" )
    done

    # Step 4: Initialize all frames to "-" and last_used step numbers to 0
    local frames=()
    local last_used=()
    local i=0
    for (( i = 0; i < num_frames; i++ )); do
        frames+=( "-" )
        last_used+=( 0 )
    done

    local total_refs="${#pages[@]}"
    local total_hits=0
    local total_faults=0

    local frame_col_width=$(( num_frames * 4 + 2 ))
    if (( frame_col_width < 14 )); then
        frame_col_width=14
    fi

    local separator_dashes=""
    for (( i = 0; i < frame_col_width; i++ )); do
        separator_dashes="${separator_dashes}-"
    done

    # Step 5: Print table header
    echo "========================================================================"
    echo "Algorithm: LRU (Least Recently Used)"
    echo "Frames: $num_frames"
    echo "Reference String: ${pages[*]}"
    echo "------------------------------------------------------------------------"
    printf "%-4s | %-4s | %-${frame_col_width}s | %-6s | %s\n" "Step" "Page" "Frames" "Status" "Evicted"
    printf -- "-----+------+-%s-+--------+--------\n" "$separator_dashes"

    # Step 6: Process each page request one by one
    local step=0
    local page=""
    local hit_frame=-1
    local empty_frame=-1
    local lru_frame=0
    local oldest_step=0
    local status=""
    local evicted="-"
    local frame_text=""

    for page in "${pages[@]}"; do
        step=$(( step + 1 ))
        hit_frame=-1
        evicted="-"

        # Check if the page is already in one of the frames
        for (( i = 0; i < num_frames; i++ )); do
            if [[ "${frames[$i]}" == "$page" ]]; then
                hit_frame=$i
                break
            fi
        done

        if (( hit_frame != -1 )); then
            # HIT: Update this frame's last_used time to the current step
            status="HIT"
            total_hits=$(( total_hits + 1 ))
            last_used[$hit_frame]=$step
        else
            # FAULT: Page is not in memory
            status="FAULT"
            total_faults=$(( total_faults + 1 ))

            # First check if there is an empty frame ("-")
            empty_frame=-1
            for (( i = 0; i < num_frames; i++ )); do
                if [[ "${frames[$i]}" == "-" ]]; then
                    empty_frame=$i
                    break
                fi
            done

            if (( empty_frame != -1 )); then
                # Place the new page into the first empty frame
                frames[$empty_frame]="$page"
                last_used[$empty_frame]=$step
            else
                # All frames are full: find the frame with the smallest last_used value
                lru_frame=0
                oldest_step="${last_used[0]}"

                for (( i = 1; i < num_frames; i++ )); do
                    if (( last_used[i] < oldest_step )); then
                        oldest_step="${last_used[$i]}"
                        lru_frame=$i
                    fi
                done

                evicted="${frames[$lru_frame]}"
                frames[$lru_frame]="$page"
                last_used[$lru_frame]=$step
            fi
        fi

        frame_text="$(format_frames_display "${frames[@]}")"
        printf "%-4d | %-4d | %-${frame_col_width}s | %-6s | %s\n" \
            "$step" "$page" "$frame_text" "$status" "$evicted"
    done

    # Step 7: Calculate hit/fault percentages and print summary
    local hit_ratio=""
    local fault_ratio=""
    hit_ratio="$(calculate_percentage "$total_hits" "$total_refs")"
    fault_ratio="$(calculate_percentage "$total_faults" "$total_refs")"

    echo "------------------------------------------------------------------------"
    echo "Summary:"
    echo "  Total Page References : $total_refs"
    echo "  Total Page Hits       : $total_hits"
    echo "  Total Page Faults     : $total_faults"
    echo "  Hit Ratio             : ${hit_ratio}%"
    echo "  Fault Ratio           : ${fault_ratio}%"
    echo "========================================================================"

    return 0
}

# Run directly if executed from the terminal
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    run_lru "$@"
    exit $?
fi
