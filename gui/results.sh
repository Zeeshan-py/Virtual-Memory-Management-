#!/usr/bin/env bash
# ==============================================================================
# File: gui/results.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Calls the Bash algorithm functions (run_fifo, run_lru, run_optimal),
#   reads their output, and displays step-by-step tables and comparisons in YAD.
# ==============================================================================

# Array holding table cells (Step, Page, Frames, Status, Evicted) for YAD --list
TRACE_CELLS=()

# Shows a simple error dialog if an algorithm run fails.
show_execution_error_dialog() {
    local message="$1"

    yad --error \
        --no-markup \
        --title="Virtual Memory Management Simulator — Simulation Error" \
        --center \
        --width=480 \
        --borders=16 \
        --text="$message" \
        --button="OK:0"

    return 0
}

# Finds a summary line (such as "Total Page Hits : 2") and prints its value ("2").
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

# Reads each step row from the algorithm output and adds 5 cells to TRACE_CELLS.
# Example step line:
#   5    | 4    | [1 | 4 | 3]    | FAULT  | 2
parse_algorithm_trace_cells() {
    local algo_output="$1"
    local line=""
    local left_part=""
    local middle_part=""
    local right_part=""
    local step_num=""
    local page_num=""
    local frames_box=""
    local status_word=""
    local evicted_page=""

    TRACE_CELLS=()

    while IFS= read -r line; do
        # Only step rows contain "[" and "]" around the frame contents
        if [[ "$line" == *"["*"]"* ]]; then
            # Split the line into 3 pieces: before '[', inside '[...]', and after ']'
            left_part="${line%%\[*}"
            middle_part="${line#*\[}"
            middle_part="${middle_part%%\]*}"
            right_part="${line#*\]}"

            # Replace '|' with spaces on the left and right pieces so 'read' splits words
            left_part="${left_part//|/ }"
            right_part="${right_part//|/ }"

            read -r step_num page_num <<< "$left_part"
            read -r status_word evicted_page <<< "$right_part"
            frames_box="[${middle_part}]"

            TRACE_CELLS+=(
                "$step_num"
                "$page_num"
                "$frames_box"
                "$status_word"
                "$evicted_page"
            )
        fi
    done <<< "$algo_output"
}

# Runs one selected algorithm (FIFO, LRU, or Optimal) and shows its table in YAD.
show_single_algorithm_results() {
    local algo_choice="$1"
    local num_frames="$2"
    local ref_string="$3"

    local algo_title=""
    local algo_output=""
    local algo_rc=0

    # Run the chosen Bash algorithm function
    if [[ "$algo_choice" == "FIFO" ]]; then
        algo_title="FIFO (First-In, First-Out)"
        algo_output="$(run_fifo "$num_frames" "$ref_string" 2>&1)"
        algo_rc=$?
    elif [[ "$algo_choice" == "LRU" ]]; then
        algo_title="LRU (Least Recently Used)"
        algo_output="$(run_lru "$num_frames" "$ref_string" 2>&1)"
        algo_rc=$?
    elif [[ "$algo_choice" == "Optimal" ]]; then
        algo_title="Optimal Page Replacement"
        algo_output="$(run_optimal "$num_frames" "$ref_string" 2>&1)"
        algo_rc=$?
    else
        show_execution_error_dialog "Unknown algorithm: '$algo_choice'."
        return 0
    fi

    if (( algo_rc != 0 )); then
        echo "$algo_output" >&2
        show_execution_error_dialog "Algorithm execution failed:

$algo_output"
        return 0
    fi

    # Print the trace to the terminal as well
    echo "$algo_output"

    # Extract summary statistics
    local total_refs=""
    local total_hits=""
    local total_faults=""
    local hit_ratio=""
    local fault_ratio=""

    total_refs="$(extract_summary_value "$algo_output" "Total Page References")"
    total_hits="$(extract_summary_value "$algo_output" "Total Page Hits")"
    total_faults="$(extract_summary_value "$algo_output" "Total Page Faults")"
    hit_ratio="$(extract_summary_value "$algo_output" "Hit Ratio")"
    fault_ratio="$(extract_summary_value "$algo_output" "Fault Ratio")"

    # Extract step-by-step rows for the YAD table
    parse_algorithm_trace_cells "$algo_output"

    # Shorten very long reference strings in the top summary label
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

    local status=0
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
    status=$?

    if (( status == 0 )); then
        return 0
    elif (( status == 2 || status == 252 )); then
        return 2
    elif (( status == 4 )); then
        return 4
    else
        echo "Error: YAD results window failed (code: $status)." >&2
        return 1
    fi
}

# Runs all three algorithms on the same input and compares their results in YAD.
show_comparison_results() {
    local num_frames="$1"
    local ref_string="$2"

    local fifo_out=""
    local lru_out=""
    local opt_out=""

    fifo_out="$(run_fifo "$num_frames" "$ref_string" 2>&1)"
    if (( $? != 0 )); then
        show_execution_error_dialog "FIFO failed: $fifo_out"
        return 0
    fi

    lru_out="$(run_lru "$num_frames" "$ref_string" 2>&1)"
    if (( $? != 0 )); then
        show_execution_error_dialog "LRU failed: $lru_out"
        return 0
    fi

    opt_out="$(run_optimal "$num_frames" "$ref_string" 2>&1)"
    if (( $? != 0 )); then
        show_execution_error_dialog "Optimal failed: $opt_out"
        return 0
    fi

    # Print all three traces to the terminal
    echo "$fifo_out"
    echo ""
    echo "$lru_out"
    echo ""
    echo "$opt_out"

    # Extract summary values for each algorithm
    local total_refs=""
    local fifo_hits="" fifo_faults="" fifo_hit_r="" fifo_fault_r=""
    local lru_hits=""  lru_faults=""  lru_hit_r=""  lru_fault_r=""
    local opt_hits=""  opt_faults=""  opt_hit_r=""  opt_fault_r=""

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

    # Find the lowest fault count among the three algorithms
    local min_faults="$fifo_faults"
    if (( lru_faults < min_faults )); then
        min_faults="$lru_faults"
    fi
    if (( opt_faults < min_faults )); then
        min_faults="$opt_faults"
    fi

    # Collect the name(s) of the algorithm(s) tied for lowest faults
    local best_display=""
    if (( fifo_faults == min_faults )); then
        best_display="FIFO"
    fi
    if (( lru_faults == min_faults )); then
        if [[ -n "$best_display" ]]; then
            best_display="${best_display}, LRU"
        else
            best_display="LRU"
        fi
    fi
    if (( opt_faults == min_faults )); then
        if [[ -n "$best_display" ]]; then
            best_display="${best_display}, Optimal"
        else
            best_display="Optimal"
        fi
    fi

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

    local status=0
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
    status=$?

    if (( status == 0 )); then
        return 0
    elif (( status == 2 || status == 252 )); then
        return 2
    elif (( status == 4 )); then
        return 4
    else
        echo "Error: YAD comparison window failed (code: $status)." >&2
        return 1
    fi
}

# Chooses between the single-algorithm table and the 3-algorithm comparison table.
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
