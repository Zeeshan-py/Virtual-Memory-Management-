#!/usr/bin/env bash
# ==============================================================================
# File: algorithms/optimal.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Implements the Optimal Page Replacement algorithm entirely in GNU Bash.
#
#   Optimal Policy:
#   - On a page hit, no page is replaced.
#   - On a page fault with empty frames available, loads into the lowest-index
#     empty frame.
#   - On a page fault when all frames are full, scans future references and
#     replaces the resident page whose next use is farthest in the future.
#   - If one or more resident pages are never referenced again, selects the
#     candidate in the lowest-index frame for deterministic behavior.
#
# Usage:
#   Direct CLI: ./algorithms/optimal.sh <num_frames> "<page_reference_string>"
#   Sourced:    source algorithms/optimal.sh && run_optimal <num_frames> "<pages>"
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

# Executes the Optimal page replacement simulation.
run_optimal() {
    if (( $# < 2 )); then
        echo "Error: Missing input arguments." >&2
        echo "Usage: run_optimal <num_frames> <page_reference_string>" >&2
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

    # Initialize physical memory frames to "-" (empty)
    local frames=()
    local f
    for (( f = 0; f < num_frames; f++ )); do
        frames+=( "-" )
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
    echo "Algorithm: Optimal Page Replacement"
    echo "Frames: $num_frames"
    echo "Reference String: ${pages[*]}"
    echo "------------------------------------------------------------------------"
    printf "%-4s | %-4s | %-${frame_col_width}s | %-6s | %s\n" "Step" "Page" "Frames" "Status" "Evicted"
    printf -- "-----+------+-%s-+--------+--------\n" "$separator_dashes"

    local idx
    local future_idx
    local step
    local page
    local is_hit
    local empty_idx
    local victim_idx
    local farthest_next_use
    local next_use
    local status
    local evicted
    local frame_str

    for (( idx = 0; idx < total_refs; idx++ )); do
        step=$(( idx + 1 ))
        page="${pages[$idx]}"
        is_hit=0
        evicted="-"

        # Check whether the requested page is already loaded in memory
        for (( f = 0; f < num_frames; f++ )); do
            if [[ "${frames[$f]}" == "$page" ]]; then
                is_hit=1
                break
            fi
        done

        if (( is_hit == 1 )); then
            # Page HIT: keep all frames unchanged
            status="HIT"
            total_hits=$(( total_hits + 1 ))
        else
            # Page FAULT
            status="FAULT"
            total_faults=$(( total_faults + 1 ))

            # Use the lowest-index empty frame if one is available
            empty_idx=-1
            for (( f = 0; f < num_frames; f++ )); do
                if [[ "${frames[$f]}" == "-" ]]; then
                    empty_idx=$f
                    break
                fi
            done

            if (( empty_idx != -1 )); then
                frames[$empty_idx]="$page"
            else
                # All frames are occupied: look ahead in pages[idx+1 .. total_refs-1]
                victim_idx=0
                farthest_next_use=-1

                for (( f = 0; f < num_frames; f++ )); do
                    next_use=-1
                    for (( future_idx = idx + 1; future_idx < total_refs; future_idx++ )); do
                        if [[ "${pages[$future_idx]}" == "${frames[$f]}" ]]; then
                            next_use=$future_idx
                            break
                        fi
                    done

                    # If this frame's page is never used again, pick it immediately.
                    # Because frames are scanned from index 0 upward, breaking on the
                    # first never-used-again page guarantees the lowest-index frame tie-break.
                    if (( next_use == -1 )); then
                        victim_idx=$f
                        break
                    fi

                    if (( next_use > farthest_next_use )); then
                        farthest_next_use=$next_use
                        victim_idx=$f
                    fi
                done

                evicted="${frames[$victim_idx]}"
                frames[$victim_idx]="$page"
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
    run_optimal "$@"
    exit $?
fi
