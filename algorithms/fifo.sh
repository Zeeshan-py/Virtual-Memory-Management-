#!/usr/bin/env bash
# ==============================================================================
# File: algorithms/fifo.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Implements the FIFO (First-In, First-Out) page replacement algorithm
#   entirely in GNU Bash.
#
#   FIFO Policy:
#   - Pages are loaded into empty frames in order from Frame 0 upward.
#   - When a requested page is already in memory (HIT), no replacement occurs
#     and the arrival order of resident pages does NOT change.
#   - When a page fault occurs and all frames are full, the page that entered
#     memory earliest is evicted using a circular queue pointer.
#
# Usage:
#   Direct CLI: ./algorithms/fifo.sh <num_frames> "<page_reference_string>"
#   Sourced:    source algorithms/fifo.sh && run_fifo <num_frames> "<pages>"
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

# Executes the FIFO page replacement simulation.
run_fifo() {
    if (( $# < 2 )); then
        echo "Error: Missing input arguments." >&2
        echo "Usage: run_fifo <num_frames> <page_reference_string>" >&2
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

    # Circular pointer tracking which frame holds the oldest loaded page
    local fifo_pointer=0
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
    echo "Algorithm: FIFO (First-In, First-Out)"
    echo "Frames: $num_frames"
    echo "Reference String: ${pages[*]}"
    echo "------------------------------------------------------------------------"
    printf "%-4s | %-4s | %-${frame_col_width}s | %-6s | %s\n" "Step" "Page" "Frames" "Status" "Evicted"
    printf -- "-----+------+-%s-+--------+--------\n" "$separator_dashes"

    local step=0
    local page
    local is_hit
    local status
    local evicted
    local frame_str

    for page in "${pages[@]}"; do
        step=$(( step + 1 ))
        is_hit=0
        evicted="-"

        # Check whether the requested page is already loaded in any frame
        for (( f = 0; f < num_frames; f++ )); do
            if [[ "${frames[$f]}" == "$page" ]]; then
                is_hit=1
                break
            fi
        done

        if (( is_hit == 1 )); then
            # Page HIT: do not replace any page and do not advance FIFO order
            status="HIT"
            total_hits=$(( total_hits + 1 ))
        else
            # Page FAULT: place page at fifo_pointer (either next empty slot or oldest page)
            status="FAULT"
            total_faults=$(( total_faults + 1 ))

            if [[ "${frames[$fifo_pointer]}" != "-" ]]; then
                evicted="${frames[$fifo_pointer]}"
            fi

            frames[$fifo_pointer]="$page"
            fifo_pointer=$(( (fifo_pointer + 1) % num_frames ))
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
    run_fifo "$@"
    exit $?
fi
