#!/usr/bin/env bash
# ==============================================================================
# File: tests/test_algorithms.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Automated Bash test suite for Phase 2 page replacement algorithms:
#     - FIFO (algorithms/fifo.sh)
#     - LRU (algorithms/lru.sh)
#     - Optimal (algorithms/optimal.sh)
#
#   Covers:
#     1. Example reference string (3 frames, "1 2 3 1 4 2 5") & 4-page comparison
#     2. Single memory frame (1 frame)
#     3. More frames than distinct pages (including page 0)
#     4. Repeated identical page references
#     5. Frequent replacements / cyclic thrashing & Belady's anomaly string
#     6. Invalid frame counts (0, negative, text, decimal, empty)
#     7. Empty or invalid reference strings (missing, empty, spaces, negative,
#        alphabetic, comma-separated, wildcard glob characters)
# ==============================================================================

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

FIFO_SCRIPT="$PROJECT_ROOT/algorithms/fifo.sh"
LRU_SCRIPT="$PROJECT_ROOT/algorithms/lru.sh"
OPTIMAL_SCRIPT="$PROJECT_ROOT/algorithms/optimal.sh"

for module in "$FIFO_SCRIPT" "$LRU_SCRIPT" "$OPTIMAL_SCRIPT"; do
    if [[ ! -f "$module" ]]; then
        echo "FATAL: Missing algorithm module '$module'." >&2
        exit 1
    fi
done

# shellcheck source=../algorithms/fifo.sh
source "$FIFO_SCRIPT"
# shellcheck source=../algorithms/lru.sh
source "$LRU_SCRIPT"
# shellcheck source=../algorithms/optimal.sh
source "$OPTIMAL_SCRIPT"

TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Extracts a summary field value from algorithm output (e.g. "Total Page Hits")
extract_metric() {
    local output="$1"
    local label="$2"
    local line

    while IFS= read -r line; do
        if [[ "$line" == *"$label"*":"* ]]; then
            local val="${line#*: }"
            val="${val//%/}"
            printf "%s" "$val"
            return 0
        fi
    done <<< "$output"

    printf "MISSING"
    return 1
}

# Asserts valid execution and verifies references, hits, faults, and ratios.
assert_valid_case() {
    local test_name="$1"
    local algo_fn="$2"
    local frames="$3"
    local ref_str="$4"
    local exp_refs="$5"
    local exp_hits="$6"
    local exp_faults="$7"
    local exp_hit_ratio="$8"
    local exp_fault_ratio="$9"

    TOTAL_TESTS=$(( TOTAL_TESTS + 1 ))

    local output
    local rc=0
    output="$("$algo_fn" "$frames" "$ref_str" 2>&1)" || rc=$?

    if (( rc != 0 )); then
        FAILED_TESTS=$(( FAILED_TESTS + 1 ))
        echo "[FAIL] $test_name — expected exit 0, got $rc"
        echo "       Output: $output"
        return 1
    fi

    local act_refs act_hits act_faults act_hit_ratio act_fault_ratio
    act_refs="$(extract_metric "$output" "Total Page References")"
    act_hits="$(extract_metric "$output" "Total Page Hits")"
    act_faults="$(extract_metric "$output" "Total Page Faults")"
    act_hit_ratio="$(extract_metric "$output" "Hit Ratio")"
    act_fault_ratio="$(extract_metric "$output" "Fault Ratio")"

    if [[ "$act_refs" == "$exp_refs" &&
          "$act_hits" == "$exp_hits" &&
          "$act_faults" == "$exp_faults" &&
          "$act_hit_ratio" == "$exp_hit_ratio" &&
          "$act_fault_ratio" == "$exp_fault_ratio" ]]; then
        PASSED_TESTS=$(( PASSED_TESTS + 1 ))
        echo "[PASS] $test_name (Hits=$act_hits, Faults=$act_faults, Hit%=${act_hit_ratio}%, Fault%=${act_fault_ratio}%)"
        return 0
    else
        FAILED_TESTS=$(( FAILED_TESTS + 1 ))
        echo "[FAIL] $test_name"
        echo "       Expected: Refs=$exp_refs Hits=$exp_hits Faults=$exp_faults Hit%=$exp_hit_ratio Fault%=$exp_fault_ratio"
        echo "       Actual  : Refs=$act_refs Hits=$act_hits Faults=$act_faults Hit%=$act_hit_ratio Fault%=$act_fault_ratio"
        return 1
    fi
}

# Asserts that invalid input returns a non-zero exit code and prints an Error message.
assert_invalid_case() {
    local test_name="$1"
    local algo_fn="$2"
    shift 2

    TOTAL_TESTS=$(( TOTAL_TESTS + 1 ))

    local err_output
    local rc=0
    err_output="$("$algo_fn" "$@" 2>&1)" || rc=$?

    if (( rc != 0 )) && [[ "$err_output" == *"Error:"* ]]; then
        PASSED_TESTS=$(( PASSED_TESTS + 1 ))
        echo "[PASS] $test_name (rejected cleanly with exit $rc)"
        return 0
    else
        FAILED_TESTS=$(( FAILED_TESTS + 1 ))
        echo "[FAIL] $test_name — expected non-zero exit with 'Error:', got rc=$rc"
        echo "       Output: $err_output"
        return 1
    fi
}

echo "========================================================================"
echo "VMemSim Phase 2 — Automated Page Replacement Algorithm Test Suite"
echo "========================================================================"

# ------------------------------------------------------------------------------
# 1. Example reference string ("1 2 3 1 4 2 5", 3 frames) & 4-page differentiation
# Note on "1 2 3 1 4 2 5" (7 refs, 5 distinct pages 1..5):
#   - 5 distinct pages starting from empty frames require >= 5 cold-start faults.
#   - FIFO:    Hits=2 (steps 4,6), Faults=5
#   - LRU:     Hits=1 (step 4 updates page 1, so step 5 evicts LRU page 2,
#              causing step 6 to fault), Faults=6
#   - Optimal: Hits=2 (steps 4,6), Faults=5 (evicts lowest-index frame 0 on ties)
# ------------------------------------------------------------------------------
echo ""
echo "--- 1. Reference String Correctness & Optimal Tie-Breaking ---"
assert_valid_case "1a. FIFO on '1 2 3 1 4 2 5' (3 frames)"    run_fifo    3 "1 2 3 1 4 2 5" 7 2 5 "28.57" "71.43"
assert_valid_case "1b. LRU on '1 2 3 1 4 2 5' (3 frames)"     run_lru     3 "1 2 3 1 4 2 5" 7 1 6 "14.29" "85.71"
assert_valid_case "1c. Optimal on '1 2 3 1 4 2 5' (3 frames)" run_optimal 3 "1 2 3 1 4 2 5" 7 2 5 "28.57" "71.43"

# Verify deterministic lowest-index frame tie-break in Optimal on "1 2 3 1 4 2 5"
TOTAL_TESTS=$(( TOTAL_TESTS + 1 ))
opt_trace="$(run_optimal 3 "1 2 3 1 4 2 5")"
if [[ "$opt_trace" == *"[4 | 2 | 3]"* && "$opt_trace" == *"[5 | 2 | 3]"* ]]; then
    PASSED_TESTS=$(( PASSED_TESTS + 1 ))
    echo "[PASS] 1d. Optimal lowest-index frame tie-breaking verified ([4 | 2 | 3] -> [5 | 2 | 3])"
else
    FAILED_TESTS=$(( FAILED_TESTS + 1 ))
    echo "[FAIL] 1d. Optimal lowest-index frame tie-breaking mismatch"
fi

# 7-reference, 4-distinct-page case where FIFO < LRU < Optimal (1, 2, and 3 hits)
assert_valid_case "1e. FIFO on '1 2 3 1 4 1 2' (3 frames)"    run_fifo    3 "1 2 3 1 4 1 2" 7 1 6 "14.29" "85.71"
assert_valid_case "1f. LRU on '1 2 3 1 4 1 2' (3 frames)"     run_lru     3 "1 2 3 1 4 1 2" 7 2 5 "28.57" "71.43"
assert_valid_case "1g. Optimal on '1 2 3 1 4 1 2' (3 frames)" run_optimal 3 "1 2 3 1 4 1 2" 7 3 4 "42.86" "57.14"

# ------------------------------------------------------------------------------
# 2. Only one memory frame
# ------------------------------------------------------------------------------
echo ""
echo "--- 2. Single Memory Frame (1 Frame) ---"
assert_valid_case "2a. FIFO with 1 frame"    run_fifo    1 "1 2 2 3 3 3 1" 7 3 4 "42.86" "57.14"
assert_valid_case "2b. LRU with 1 frame"     run_lru     1 "1 2 2 3 3 3 1" 7 3 4 "42.86" "57.14"
assert_valid_case "2c. Optimal with 1 frame" run_optimal 1 "1 2 2 3 3 3 1" 7 3 4 "42.86" "57.14"
assert_valid_case "2d. FIFO Test C (1 frame, '1 2 1 3 1')"    run_fifo    1 "1 2 1 3 1" 5 0 5 "0.00" "100.00"
assert_valid_case "2e. LRU Test C (1 frame, '1 2 1 3 1')"     run_lru     1 "1 2 1 3 1" 5 0 5 "0.00" "100.00"
assert_valid_case "2f. Optimal Test C (1 frame, '1 2 1 3 1')" run_optimal 1 "1 2 1 3 1" 5 0 5 "0.00" "100.00"

# ------------------------------------------------------------------------------
# 3. More frames than distinct pages (also verifies page number 0)
# ------------------------------------------------------------------------------
echo ""
echo "--- 3. More Frames Than Distinct Pages (5 Frames, 3 Distinct Pages incl. 0) ---"
assert_valid_case "3a. FIFO with spare frames"    run_fifo    5 "0 2 4 0 2 4 2 0" 8 5 3 "62.50" "37.50"
assert_valid_case "3b. LRU with spare frames"     run_lru     5 "0 2 4 0 2 4 2 0" 8 5 3 "62.50" "37.50"
assert_valid_case "3c. Optimal with spare frames" run_optimal 5 "0 2 4 0 2 4 2 0" 8 5 3 "62.50" "37.50"
assert_valid_case "3d. FIFO Test D (4 frames, '1 2 3 1 2 3')"    run_fifo    4 "1 2 3 1 2 3" 6 3 3 "50.00" "50.00"
assert_valid_case "3e. LRU Test D (4 frames, '1 2 3 1 2 3')"     run_lru     4 "1 2 3 1 2 3" 6 3 3 "50.00" "50.00"
assert_valid_case "3f. Optimal Test D (4 frames, '1 2 3 1 2 3')" run_optimal 4 "1 2 3 1 2 3" 6 3 3 "50.00" "50.00"

# ------------------------------------------------------------------------------
# 4. Repeated identical page references
# ------------------------------------------------------------------------------
echo ""
echo "--- 4. Repeated Page References ---"
assert_valid_case "4a. FIFO repeated single page"    run_fifo    3 "7 7 7 7 7" 5 4 1 "80.00" "20.00"
assert_valid_case "4b. LRU repeated single page"     run_lru     3 "7 7 7 7 7" 5 4 1 "80.00" "20.00"
assert_valid_case "4c. Optimal repeated single page" run_optimal 3 "7 7 7 7 7" 5 4 1 "80.00" "20.00"

# ------------------------------------------------------------------------------
# 5. Frequent replacements (cyclic thrashing + Belady's anomaly reference string)
# ------------------------------------------------------------------------------
echo ""
echo "--- 5. Frequent Replacements & High-Churn Workloads ---"
assert_valid_case "5a. FIFO cyclic thrashing (3 frames)"    run_fifo    3 "1 2 3 4 1 2 3 4 1 2 3 4" 12 0 12 "0.00"  "100.00"
assert_valid_case "5b. LRU cyclic thrashing (3 frames)"     run_lru     3 "1 2 3 4 1 2 3 4 1 2 3 4" 12 0 12 "0.00"  "100.00"
assert_valid_case "5c. Optimal cyclic workload (3 frames)"  run_optimal 3 "1 2 3 4 1 2 3 4 1 2 3 4" 12 6 6  "50.00" "50.00"

assert_valid_case "5d. FIFO Belady string (3 frames)"       run_fifo    3 "1 2 3 4 1 2 5 1 2 3 4 5" 12 3 9  "25.00" "75.00"
assert_valid_case "5e. FIFO Belady string (4 frames)"       run_fifo    4 "1 2 3 4 1 2 5 1 2 3 4 5" 12 2 10 "16.67" "83.33"
assert_valid_case "5f. LRU Belady string (3 frames)"        run_lru     3 "1 2 3 4 1 2 5 1 2 3 4 5" 12 2 10 "16.67" "83.33"
assert_valid_case "5g. Optimal Belady string (3 frames)"    run_optimal 3 "1 2 3 4 1 2 5 1 2 3 4 5" 12 5 7  "41.67" "58.33"

# Also verify direct standalone CLI invocation with unquoted multi-arg tokens
TOTAL_TESTS=$(( TOTAL_TESTS + 1 ))
cli_out="$("$FIFO_SCRIPT" 3 1 2 3 1 4 2 5 2>&1)" && cli_rc=0 || cli_rc=$?
if (( cli_rc == 0 )) && [[ "$(extract_metric "$cli_out" "Total Page Hits")" == "2" ]]; then
    PASSED_TESTS=$(( PASSED_TESTS + 1 ))
    echo "[PASS] 5h. Direct standalone CLI execution (./algorithms/fifo.sh 3 1 2 3 1 4 2 5)"
else
    FAILED_TESTS=$(( FAILED_TESTS + 1 ))
    echo "[FAIL] 5h. Direct standalone CLI execution failed (rc=$cli_rc)"
fi

# ------------------------------------------------------------------------------
# 6. Invalid frame counts (tested across FIFO, LRU, and Optimal)
# ------------------------------------------------------------------------------
echo ""
echo "--- 6. Invalid Frame Counts ---"
for entry in "FIFO:run_fifo" "LRU:run_lru" "Optimal:run_optimal"; do
    algo_label="${entry%%:*}"
    algo_func="${entry##*:}"

    assert_invalid_case "6. $algo_label rejects 0 frames"        "$algo_func" "0"   "1 2 3"
    assert_invalid_case "6. $algo_label rejects negative frames" "$algo_func" "-3"  "1 2 3"
    assert_invalid_case "6. $algo_label rejects text frames"     "$algo_func" "abc" "1 2 3"
    assert_invalid_case "6. $algo_label rejects decimal frames"  "$algo_func" "2.5" "1 2 3"
    assert_invalid_case "6. $algo_label rejects empty frames"    "$algo_func" ""    "1 2 3"
    assert_invalid_case "6. $algo_label rejects 64-bit overflow frames" "$algo_func" "99999999999999999999" "1 2 3"
done

# ------------------------------------------------------------------------------
# 7. Empty or invalid reference strings (tested across FIFO, LRU, and Optimal)
# ------------------------------------------------------------------------------
echo ""
echo "--- 7. Empty or Invalid Reference Strings ---"
for entry in "FIFO:run_fifo" "LRU:run_lru" "Optimal:run_optimal"; do
    algo_label="${entry%%:*}"
    algo_func="${entry##*:}"

    assert_invalid_case "7. $algo_label rejects missing reference string"    "$algo_func" "3"
    assert_invalid_case "7. $algo_label rejects empty reference string"      "$algo_func" "3" ""
    assert_invalid_case "7. $algo_label rejects whitespace-only string"      "$algo_func" "3" "   	  "
    assert_invalid_case "7. $algo_label rejects negative page number"        "$algo_func" "3" "1 -2 3"
    assert_invalid_case "7. $algo_label rejects alphabetic page token"       "$algo_func" "3" "1 two 3"
    assert_invalid_case "7. $algo_label rejects comma-separated pages"       "$algo_func" "3" "1,2,3"
    assert_invalid_case "7. $algo_label rejects wildcard '*' without crash"  "$algo_func" "3" "1 * 3"
    assert_invalid_case "7. $algo_label rejects 64-bit overflow page number" "$algo_func" "3" "1 99999999999999999999 3"
done

echo ""
echo "========================================================================"
echo "Test Summary: $PASSED_TESTS / $TOTAL_TESTS passed ($FAILED_TESTS failed)"
echo "========================================================================"

if (( FAILED_TESTS > 0 )); then
    exit 1
fi
exit 0
