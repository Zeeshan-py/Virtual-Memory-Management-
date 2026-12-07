#!/usr/bin/env bash
# ==============================================================================
# File: algorithms/optimal.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Beginner-friendly Bash implementation of the Optimal Page Replacement
#   algorithm.
#
# How Optimal Works:
#   1. On a PAGE HIT, nothing is replaced.
#   2. On a PAGE FAULT with an empty frame ("-"), load into the first empty frame.
#   3. On a PAGE FAULT when all frames are full, look ahead at future pages:
#      - Replace the page that will NOT be used again, or whose next use is
#        farthest in the future.
#      - If multiple pages are never used again, pick the lowest-index frame.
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

# Builds a readable string showing all frames, such as "[4 | 2 | 3]".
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

# Main Optimal simulation function.
# Arguments:
#   $1 -> Number of physical memory frames (example: 3)
#   $2.. -> Space-separated page reference string (example: "1 2 3 1 4 2 5")
run_optimal() {
    # Step 1: Check that both frame count and page reference string were given
    if (( $# < 2 )); then
        echo "Error: Missing input arguments." >&2
        echo "Usage: run_optimal <num_frames> <page_reference_string>" >&2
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

    # Step 4: Initialize all memory frames to "-" (empty)
    local frames=()
    local i=0
    for (( i = 0; i < num_frames; i++ )); do
        frames+=( "-" )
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
    echo "Algorithm: Optimal Page Replacement"
    echo "Frames: $num_frames"
    echo "Reference String: ${pages[*]}"
    echo "------------------------------------------------------------------------"
    printf "%-4s | %-4s | %-${frame_col_width}s | %-6s | %s\n" "Step" "Page" "Frames" "Status" "Evicted"
    printf -- "-----+------+-%s-+--------+--------\n" "$separator_dashes"

    # Step 6: Process each page request by array index (0 to total_refs - 1)
    local current_index=0
    local future_index=0
    local step=0
    local page=""
    local page_found=0
    local empty_frame=-1
    local victim_frame=0
    local farthest_index=-1
    local next_use_index=-1
    local status=""
    local evicted="-"
    local frame_text=""

    for (( current_index = 0; current_index < total_refs; current_index++ )); do
        step=$(( current_index + 1 ))
        page="${pages[$current_index]}"
        page_found=0
        evicted="-"

        # Check if the page is already in one of the frames
        for (( i = 0; i < num_frames; i++ )); do
            if [[ "${frames[$i]}" == "$page" ]]; then
                page_found=1
                break
            fi
        done

        if (( page_found == 1 )); then
            # HIT: Keep all frames unchanged
            status="HIT"
            total_hits=$(( total_hits + 1 ))
        else
            # FAULT: Page is not in memory
            status="FAULT"
            total_faults=$(( total_faults + 1 ))

            # Check if an empty frame ("-") is available
            empty_frame=-1
            for (( i = 0; i < num_frames; i++ )); do
                if [[ "${frames[$i]}" == "-" ]]; then
                    empty_frame=$i
                    break
                fi
            done

            if (( empty_frame != -1 )); then
                frames[$empty_frame]="$page"
            else
                # All frames are full: look ahead at future pages
                victim_frame=0
                farthest_index=-1

                for (( i = 0; i < num_frames; i++ )); do
                    next_use_index=-1

                    # Find when frames[i] will be referenced next
                    for (( future_index = current_index + 1; future_index < total_refs; future_index++ )); do
                        if [[ "${pages[$future_index]}" == "${frames[$i]}" ]]; then
                            next_use_index=$future_index
                            break
                        fi
                    done

                    # If frames[i] is never used again, select it right away.
                    # Because i goes 0, 1, 2..., this picks the lowest-index frame on ties.
                    if (( next_use_index == -1 )); then
                        victim_frame=$i
                        break
                    fi

                    # Otherwise keep track of the page used farthest in the future
                    if (( next_use_index > farthest_index )); then
                        farthest_index=$next_use_index
                        victim_frame=$i
                    fi
                done

                evicted="${frames[$victim_frame]}"
                frames[$victim_frame]="$page"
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
    run_optimal "$@"
    exit $?
fi
