#!/usr/bin/env bash
# ==============================================================================
# File: gui/results.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Executes the Phase 2 Bash page-replacement algorithm functions (run_fifo,
#   run_lru, run_optimal) and displays step-by-step memory frame tables,
#   summary statistics, and three-algorithm comparisons using YAD list dialogs.
# ==============================================================================

# Global array populated by parse_algorithm_trace_cells
TRACE_CELLS=()

# Displays an error dialog if an algorithm function returns a failure code.
show_execution_error_dialog() {
    local message="$1"
    local err_status=0

    yad --error \
        --no-markup \
        --title="Virtual Memory Management Simulator — Simulation Error" \
        --center \
        --width=480 \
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

# Extracts a summary value (such as "Total Page Hits" or "Hit Ratio") from the
# formatted text output produced by run_fifo, run_lru, or run_optimal.
extract_summary_value() {
    local algo_output="$1"
    local label="$2"
    local line=""

    while IFS= read -r line; do
        if [[ "$line" == *"$label"*":"* ]]; then
            printf "%s" "${line#*: }"
            return 0
        fi
    done <<< "$algo_output"

    printf "N/A"
    return 1
}

# Parses step-by-step trace lines from Phase 2 algorithm output into TRACE_CELLS
# as 5 cells per row: Step, Page, Frames, Status, Evicted.
parse_algorithm_trace_cells() {
    local algo_output="$1"
    local line=""
    local step_regex='^([0-9]+)[[:space:]]*\|[[:space:]]*([0-9]+)[[:space:]]*\|[[:space:]]*(\[[^]]+\])[[:space:]]*\|[[:space:]]*(HIT|FAULT)[[:space:]]*\|[[:space:]]*([^[:space:]]+)'

    TRACE_CELLS=()

    while IFS= read -r line; do
        if [[ "$line" =~ $step_regex ]]; then
            TRACE_CELLS+=(
                "${BASH_REMATCH[1]}"
                "${BASH_REMATCH[2]}"
                "${BASH_REMATCH[3]}"
                "${BASH_REMATCH[4]}"
                "${BASH_REMATCH[5]}"
            )
        fi
    done <<< "$algo_output"
}

# Maps a YAD results window exit status to controller navigation codes:
#   0 -> Run Another Simulation (return to Configuration)
#   2 -> Return to Dashboard (button 2 or window closed with X / Esc 252)
#   4 -> Exit application
#   1 -> Unexpected YAD / GTK failure
map_results_dialog_status() {
    local status="$1"

    case "$status" in
        0)
            return 0
            ;;
        2|252)
            return 2
            ;;
        4)
            return 4
            ;;
        *)
            echo "Error: YAD results dialog failed unexpectedly (exit code: $status)." >&2
            return 1
            ;;
    esac
}

# Runs a single selected algorithm (FIFO, LRU, or Optimal) and displays its
# step-by-step frame visualization and summary statistics in YAD.
show_single_algorithm_results() {
    local algo_choice="$1"
    local num_frames="$2"
    local ref_string="$3"

    local algo_fn=""
    local algo_title=""

    case "$algo_choice" in
        "FIFO")
            algo_fn="run_fifo"
            algo_title="FIFO (First-In, First-Out)"
            ;;
        "LRU")
            algo_fn="run_lru"
            algo_title="LRU (Least Recently Used)"
            ;;
        "Optimal")
            algo_fn="run_optimal"
            algo_title="Optimal Page Replacement"
            ;;
        *)
            show_execution_error_dialog "Unknown algorithm selection: '$algo_choice'."
            return 0
            ;;
    esac

    local algo_output=""
    local algo_rc=0
    algo_output="$("$algo_fn" "$num_frames" "$ref_string" 2>&1)" || algo_rc=$?

    if (( algo_rc != 0 )); then
        echo "$algo_output" >&2
        show_execution_error_dialog $'Algorithm execution failed:\n\n'"$algo_output" || return 1
        return 0
    fi

    # Print trace to terminal log as well
    echo "$algo_output"

    local total_refs total_hits total_faults hit_ratio fault_ratio
    total_refs="$(extract_summary_value "$algo_output" "Total Page References")"
    total_hits="$(extract_summary_value "$algo_output" "Total Page Hits")"
    total_faults="$(extract_summary_value "$algo_output" "Total Page Faults")"
    hit_ratio="$(extract_summary_value "$algo_output" "Hit Ratio")"
    fault_ratio="$(extract_summary_value "$algo_output" "Fault Ratio")"

    parse_algorithm_trace_cells "$algo_output"

    if (( ${#TRACE_CELLS[@]} == 0 )); then
        show_execution_error_dialog "Algorithm completed, but no step-by-step trace rows were generated."
        return 0
    fi

    local display_ref="$ref_string"
    if (( ${#display_ref} > 60 )); then
        display_ref="${display_ref:0:57}..."
    fi

    local summary_header=""
    summary_header="<b><big>${algo_title} — Simulation Results</big></b>\n"
    summary_header+="<b>Memory Frames:</b> ${num_frames}    |    <b>Reference String:</b> <tt>${display_ref}</tt>\n\n"
    summary_header+="<b>Total Page References:</b> ${total_refs}    |    "
    summary_header+="<b>Total Page Hits:</b> ${total_hits} (${hit_ratio})    |    "
    summary_header+="<b>Total Page Faults:</b> ${total_faults} (${fault_ratio})\n"

    local dialog_status=0
    yad --list \
        --title="Virtual Memory Management Simulator — ${algo_choice} Results" \
        --center \
        --width=720 \
        --height=470 \
        --borders=14 \
        --text="$summary_header" \
        --grid-lines=both \
        --no-selection \
        --no-click \
        --expand-column=3 \
        --search-column=0 \
        --column="Step" \
        --column="Page" \
        --column="Frames" \
        --column="Status" \
        --column="Evicted" \
        --button="Run Another Simulation:0" \
        --button="Return to Dashboard:2" \
        --button="Exit:4" \
        -- \
        "${TRACE_CELLS[@]}" >/dev/null
    dialog_status=$?

    map_results_dialog_status "$dialog_status"
    return $?
}

# Runs FIFO, LRU, and Optimal on the same inputs and displays a side-by-side
# comparison table of references, hits, faults, hit ratios, and fault ratios.
show_comparison_results() {
    local num_frames="$1"
    local ref_string="$2"

    local fifo_out="" lru_out="" opt_out=""
    local rc=0

    fifo_out="$(run_fifo "$num_frames" "$ref_string" 2>&1)" || rc=$?
    if (( rc != 0 )); then
        echo "$fifo_out" >&2
        show_execution_error_dialog $'FIFO execution failed:\n\n'"$fifo_out" || return 1
        return 0
    fi

    lru_out="$(run_lru "$num_frames" "$ref_string" 2>&1)" || rc=$?
    if (( rc != 0 )); then
        echo "$lru_out" >&2
        show_execution_error_dialog $'LRU execution failed:\n\n'"$lru_out" || return 1
        return 0
    fi

    opt_out="$(run_optimal "$num_frames" "$ref_string" 2>&1)" || rc=$?
    if (( rc != 0 )); then
        echo "$opt_out" >&2
        show_execution_error_dialog $'Optimal execution failed:\n\n'"$opt_out" || return 1
        return 0
    fi

    # Print all three traces to terminal stdout
    echo "$fifo_out"
    echo ""
    echo "$lru_out"
    echo ""
    echo "$opt_out"

    local total_refs
    local fifo_hits fifo_faults fifo_hit_r fifo_fault_r
    local lru_hits lru_faults lru_hit_r lru_fault_r
    local opt_hits opt_faults opt_hit_r opt_fault_r

    total_refs="$(extract_summary_value "$fifo_out" "Total Page References")"

    fifo_hits="$(extract_summary_value "$fifo_out" "Total Page Hits")"
    fifo_faults="$(extract_summary_value "$fifo_out" "Total Page Faults")"
    fifo_hit_r="$(extract_summary_value "$fifo_out" "Hit Ratio")"
    fifo_fault_r="$(extract_summary_value "$fifo_out" "Fault Ratio")"

    lru_hits="$(extract_summary_value "$lru_out" "Total Page Hits")"
    lru_faults="$(extract_summary_value "$lru_out" "Total Page Faults")"
    lru_hit_r="$(extract_summary_value "$lru_out" "Hit Ratio")"
    lru_fault_r="$(extract_summary_value "$lru_out" "Fault Ratio")"

    opt_hits="$(extract_summary_value "$opt_out" "Total Page Hits")"
    opt_faults="$(extract_summary_value "$opt_out" "Total Page Faults")"
    opt_hit_r="$(extract_summary_value "$opt_out" "Hit Ratio")"
    opt_fault_r="$(extract_summary_value "$opt_out" "Fault Ratio")"

    # Determine lowest fault count in pure Bash
    local min_faults="$fifo_faults"
    if (( lru_faults < min_faults )); then
        min_faults="$lru_faults"
    fi
    if (( opt_faults < min_faults )); then
        min_faults="$opt_faults"
    fi

    local best_algos=()
    if (( fifo_faults == min_faults )); then
        best_algos+=( "FIFO" )
    fi
    if (( lru_faults == min_faults )); then
        best_algos+=( "LRU" )
    fi
    if (( opt_faults == min_faults )); then
        best_algos+=( "Optimal" )
    fi

    local best_display=""
    local idx=0
    local name
    for name in "${best_algos[@]}"; do
        if (( idx > 0 )); then
            best_display+=", "
        fi
        best_display+="$name"
        idx=$(( idx + 1 ))
    done

    local display_ref="$ref_string"
    if (( ${#display_ref} > 60 )); then
        display_ref="${display_ref:0:57}..."
    fi

    local comparison_header=""
    comparison_header="<b><big>Algorithm Comparison (FIFO vs. LRU vs. Optimal)</big></b>\n"
    comparison_header+="<b>Memory Frames:</b> ${num_frames}    |    <b>Reference String:</b> <tt>${display_ref}</tt>\n"
    comparison_header+="<b>Total Page References:</b> ${total_refs}    |    <b>Lowest Page Faults:</b> ${best_display} (${min_faults} faults)\n"

    local comparison_cells=(
        "FIFO (First-In, First-Out)" "$total_refs" "$fifo_hits" "$fifo_faults" "$fifo_hit_r" "$fifo_fault_r"
        "LRU (Least Recently Used)"  "$total_refs" "$lru_hits"  "$lru_faults"  "$lru_hit_r"  "$lru_fault_r"
        "Optimal Page Replacement"   "$total_refs" "$opt_hits"  "$opt_faults"  "$opt_hit_r"  "$opt_fault_r"
    )

    local dialog_status=0
    yad --list \
        --title="Virtual Memory Management Simulator — Algorithm Comparison" \
        --center \
        --width=760 \
        --height=340 \
        --borders=14 \
        --text="$comparison_header" \
        --grid-lines=both \
        --no-selection \
        --no-click \
        --expand-column=1 \
        --search-column=0 \
        --column="Algorithm" \
        --column="Total References" \
        --column="Page Hits" \
        --column="Page Faults" \
        --column="Hit Ratio" \
        --column="Fault Ratio" \
        --button="Run Another Simulation:0" \
        --button="Return to Dashboard:2" \
        --button="Exit:4" \
        -- \
        "${comparison_cells[@]}" >/dev/null
    dialog_status=$?

    map_results_dialog_status "$dialog_status"
    return $?
}

# Entry dispatcher for Phase 3 results presentation.
run_and_display_results() {
    local selected_algo="$1"
    local num_frames="$2"
    local ref_string="$3"

    if [[ "$selected_algo" == "Compare All" ]]; then
        show_comparison_results "$num_frames" "$ref_string"
        return $?
    else
        show_single_algorithm_results "$selected_algo" "$num_frames" "$ref_string"
        return $?
    fi
}
