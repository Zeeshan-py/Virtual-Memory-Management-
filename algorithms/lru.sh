#!/usr/bin/env bash
# ==============================================================================
# File: algorithms/lru.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Implements the LRU (Least Recently Used) page replacement algorithm
#   entirely in GNU Bash.
#
#   LRU Policy:
#   - Tracks the step number at which each frame's resident page was last used.
#   - Updates recent-use timestamps on BOTH page hits and page loads.
#   - When a page fault occurs and empty frames exist, loads into the lowest-
#     index empty frame.
#   - When a page fault occurs and all frames are full, evicts the resident page
#     with the smallest last-used timestamp (unused for the longest time).
#
# Usage:
#   Direct CLI: ./algorithms/lru.sh <num_frames> "<page_reference_string>"
#   Sourced:    source algorithms/lru.sh && run_lru <num_frames> "<pages>"
# ==============================================================================

set -u

# Formats (count / total * 100) to two decimal places using pure Bash integer
# half-up rounding so no external calculator (bc/awk/python) is required.
vmemsim_format_percentage() {
    local count="$1"
    local total="$2"

    if (( total <= 0 )); then
        printf "0.00"
        return 0
    fi

    local scaled=$(( (2 * count * 10000 + total) / (2 * total) ))
    local whole=$(( scaled / 100 ))
    local frac=$(( scaled % 100 ))
    printf "%d.%02d" "$whole" "$frac"
}

# Formats the current physical frames array as "[p0 | p1 | ...]".
vmemsim_format_frames() {
    local display="["
    local idx=0
    local val

    for val in "$@"; do
        if (( idx > 0 )); then
            display+=" | "
        fi
        display+="$val"
        idx=$(( idx + 1 ))
    done
    display+="]"
    printf "%s" "$display"
}

# Executes the LRU page replacement simulation.
run_lru() {
    if (( $# < 2 )); then
        echo "Error: Missing input arguments." >&2
        echo "Usage: run_lru <num_frames> <page_reference_string>" >&2
        return 1
    fi

    local raw_frames="$1"
    local raw_ref="${*:2}"

    # Validate number of physical memory frames (positive integer 1..1024)
    if [[ -z "$raw_frames" || ! "$raw_frames" =~ ^[0-9]+$ ]]; then
        echo "Error: Invalid frame count '$raw_frames'. Number of frames must be a positive integer." >&2
        return 1
    fi

    local stripped_frames="${raw_frames#"${raw_frames%%[!0]*}"}"
    if [[ -z "$stripped_frames" ]]; then
        echo "Error: Invalid frame count '$raw_frames'. Number of frames must be at least 1." >&2
        return 1
    fi
    if (( ${#stripped_frames} > 4 )); then
        echo "Error: Frame count '$raw_frames' exceeds maximum supported simulation limit (1024)." >&2
        return 1
    fi

    local num_frames=$(( 10#$stripped_frames ))
    if (( num_frames < 1 || num_frames > 1024 )); then
        echo "Error: Frame count '$num_frames' must be between 1 and 1024." >&2
        return 1
    fi

    # Normalize whitespace/newlines and split page tokens safely without globbing
    local cleaned_ref="${raw_ref//$'\r'/ }"
    cleaned_ref="${cleaned_ref//$'\n'/ }"

    local raw_tokens=()
    IFS=$' \t' read -r -a raw_tokens <<< "$cleaned_ref"

    if (( ${#raw_tokens[@]} == 0 )); then
        echo "Error: Page reference string cannot be empty." >&2
        return 1
    fi

    local pages=()
    local tok
    local stripped_tok
    for tok in "${raw_tokens[@]}"; do
        if [[ ! "$tok" =~ ^[0-9]+$ ]]; then
            echo "Error: Invalid page number '$tok'. Reference string must contain non-negative integers only." >&2
            return 1
        fi
        stripped_tok="${tok#"${tok%%[!0]*}"}"
        [[ -z "$stripped_tok" ]] && stripped_tok="0"
        if (( ${#stripped_tok} > 9 )); then
            echo "Error: Page number '$tok' is too large (maximum 9 digits)." >&2
            return 1
        fi
        pages+=( "$(( 10#$stripped_tok ))" )
    done

    # Initialize physical memory frames to "-" and last-used timestamps to 0
    local frames=()
    local last_used=()
    local f
    for (( f = 0; f < num_frames; f++ )); do
        frames+=( "-" )
        last_used+=( 0 )
    done

    local total_refs="${#pages[@]}"
    local total_hits=0
    local total_faults=0

    # Dynamic column width so frame contents stay aligned for any frame count
    local frame_col_width=$(( num_frames * 4 + 2 ))
    if (( frame_col_width < 14 )); then
        frame_col_width=14
    fi
    local separator_dashes
    printf -v separator_dashes '%*s' "$frame_col_width" ''
    separator_dashes="${separator_dashes// /-}"

    echo "========================================================================"
    echo "Algorithm: LRU (Least Recently Used)"
    echo "Frames: $num_frames"
    echo "Reference String: ${pages[*]}"
    echo "------------------------------------------------------------------------"
    printf "%-4s | %-4s | %-${frame_col_width}s | %-6s | %s\n" "Step" "Page" "Frames" "Status" "Evicted"
    printf -- "-----+------+-%s-+--------+--------\n" "$separator_dashes"

    local step=0
    local page
    local hit_idx
    local empty_idx
    local lru_idx
    local min_last_used
    local status
    local evicted
    local frame_str

    for page in "${pages[@]}"; do
        step=$(( step + 1 ))
        hit_idx=-1
        evicted="-"

        # Check whether the requested page is already loaded in memory
        for (( f = 0; f < num_frames; f++ )); do
            if [[ "${frames[$f]}" == "$page" ]]; then
                hit_idx=$f
                break
            fi
        done

        if (( hit_idx != -1 )); then
            # Page HIT: update recent-use timestamp for this frame
            status="HIT"
            total_hits=$(( total_hits + 1 ))
            last_used[$hit_idx]=$step
        else
            # Page FAULT
            status="FAULT"
            total_faults=$(( total_faults + 1 ))

            # Look for the first empty frame before evicting any resident page
            empty_idx=-1
            for (( f = 0; f < num_frames; f++ )); do
                if [[ "${frames[$f]}" == "-" ]]; then
                    empty_idx=$f
                    break
                fi
            done

            if (( empty_idx != -1 )); then
                frames[$empty_idx]="$page"
                last_used[$empty_idx]=$step
            else
                # All frames are full: find the frame with the oldest last_used step
                lru_idx=0
                min_last_used="${last_used[0]}"

                for (( f = 1; f < num_frames; f++ )); do
                    if (( last_used[f] < min_last_used )); then
                        min_last_used="${last_used[$f]}"
                        lru_idx=$f
                    fi
                done

                evicted="${frames[$lru_idx]}"
                frames[$lru_idx]="$page"
                last_used[$lru_idx]=$step
            fi
        fi

        frame_str="$(vmemsim_format_frames "${frames[@]}")"
        printf "%-4d | %-4d | %-${frame_col_width}s | %-6s | %s\n" \
            "$step" "$page" "$frame_str" "$status" "$evicted"
    done

    local hit_ratio
    local fault_ratio
    hit_ratio="$(vmemsim_format_percentage "$total_hits" "$total_refs")"
    fault_ratio="$(vmemsim_format_percentage "$total_faults" "$total_refs")"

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

# Allow direct execution from the terminal as well as sourcing
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    run_lru "$@"
    exit $?
fi
