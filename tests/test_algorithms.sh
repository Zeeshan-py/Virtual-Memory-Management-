#!/usr/bin/env bash
# ==============================================================================
# File: tests/test_algorithms.sh
# Project: Virtual Memory Management Simulator (VMemSim)
# Description:
#   Beginner-friendly automated Bash test script for FIFO, LRU, and Optimal
#   page replacement algorithms.
# ==============================================================================

set -u

# Find project root folder and load the three algorithm scripts
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

FIFO_SCRIPT="$PROJECT_ROOT/algorithms/fifo.sh"
LRU_SCRIPT="$PROJECT_ROOT/algorithms/lru.sh"
OPTIMAL_SCRIPT="$PROJECT_ROOT/algorithms/optimal.sh"

source "$FIFO_SCRIPT"
source "$LRU_SCRIPT"
source "$OPTIMAL_SCRIPT"

TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Reads a summary number (such as "Total Page Hits") from algorithm output.
extract_metric() {
    local output="$1"
    local label="$2"
    local line=""
    local value=""

    while IFS= read -r line; do
        if [[ "$line" == *"$label"*":"* ]]; then
            value="${line#*: }"
            value="${value//%/}"
            printf "%s" "$value"
            return 0
        fi
    done <<< "$output"

    printf "MISSING"
    return 1
}

# Runs an algorithm on valid input and checks references, hits, faults, and ratios.
assert_valid_case() {
    local test_name="$1"
    local algo_func="$2"
    local frames="$3"
    local ref_str="$4"
    local exp_refs="$5"
    local exp_hits="$6"
    local exp_faults="$7"
    local exp_hit_ratio="$8"
    local exp_fault_ratio="$9"

    TOTAL_TESTS=$(( TOTAL_TESTS + 1 ))

    local output=""
    local rc=0
    output="$("$algo_func" "$frames" "$ref_str" 2>&1)"
    rc=$?

    if (( rc != 0 )); then
        FAILED_TESTS=$(( FAILED_TESTS + 1 ))
        echo "[FAIL] $test_name — expected exit code 0, got $rc"
        return 1
    fi

    local act_refs="" act_hits="" act_faults="" act_hit_ratio="" act_fault_ratio=""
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

# Runs an algorithm on invalid input and checks that it prints "Error:" and returns non-zero.
assert_invalid_case() {
    local test_name="$1"
    local algo_func="$2"
    shift 2

    TOTAL_TESTS=$(( TOTAL_TESTS + 1 ))

    local err_output=""
    local rc=0
    err_output="$("$algo_func" "$@" 2>&1)"
    rc=$?

    if (( rc != 0 )) && [[ "$err_output" == *"Error:"* ]]; then
        PASSED_TESTS=$(( PASSED_TESTS + 1 ))
        echo "[PASS] $test_name (rejected cleanly with exit $rc)"
        return 0
    else
        FAILED_TESTS=$(( FAILED_TESTS + 1 ))
        echo "[FAIL] $test_name — expected error exit, got rc=$rc"
        return 1
    fi
}

echo "========================================================================"
echo "VMemSim — Automated Page Replacement Algorithm Test Suite"
echo "========================================================================"

echo ""
echo "--- 1. Standard Reference Strings & Tie-Breaking ---"
assert_valid_case "1a. FIFO on '1 2 3 1 4 2 5' (3 frames)"    run_fifo    3 "1 2 3 1 4 2 5" 7 2 5 "28.57" "71.43"
assert_valid_case "1b. LRU on '1 2 3 1 4 2 5' (3 frames)"     run_lru     3 "1 2 3 1 4 2 5" 7 1 6 "14.29" "85.71"
assert_valid_case "1c. Optimal on '1 2 3 1 4 2 5' (3 frames)" run_optimal 3 "1 2 3 1 4 2 5" 7 2 5 "28.57" "71.43"

TOTAL_TESTS=$(( TOTAL_TESTS + 1 ))
opt_trace="$(run_optimal 3 "1 2 3 1 4 2 5")"
if [[ "$opt_trace" == *"[4 | 2 | 3]"* && "$opt_trace" == *"[5 | 2 | 3]"* ]]; then
    PASSED_TESTS=$(( PASSED_TESTS + 1 ))
    echo "[PASS] 1d. Optimal lowest-index frame tie-breaking verified"
else
    FAILED_TESTS=$(( FAILED_TESTS + 1 ))
    echo "[FAIL] 1d. Optimal lowest-index frame tie-breaking mismatch"
fi

assert_valid_case "1e. FIFO on '1 2 3 1 4 1 2' (3 frames)"    run_fifo    3 "1 2 3 1 4 1 2" 7 1 6 "14.29" "85.71"
assert_valid_case "1f. LRU on '1 2 3 1 4 1 2' (3 frames)"     run_lru     3 "1 2 3 1 4 1 2" 7 2 5 "28.57" "71.43"
assert_valid_case "1g. Optimal on '1 2 3 1 4 1 2' (3 frames)" run_optimal 3 "1 2 3 1 4 1 2" 7 3 4 "42.86" "57.14"

echo ""
echo "--- 2. Single Memory Frame (1 Frame) ---"
assert_valid_case "2a. FIFO with 1 frame"    run_fifo    1 "1 2 2 3 3 3 1" 7 3 4 "42.86" "57.14"
assert_valid_case "2b. LRU with 1 frame"     run_lru     1 "1 2 2 3 3 3 1" 7 3 4 "42.86" "57.14"
assert_valid_case "2c. Optimal with 1 frame" run_optimal 1 "1 2 2 3 3 3 1" 7 3 4 "42.86" "57.14"
assert_valid_case "2d. FIFO Test C (1 frame, '1 2 1 3 1')"    run_fifo    1 "1 2 1 3 1" 5 0 5 "0.00" "100.00"
assert_valid_case "2e. LRU Test C (1 frame, '1 2 1 3 1')"     run_lru     1 "1 2 1 3 1" 5 0 5 "0.00" "100.00"
assert_valid_case "2f. Optimal Test C (1 frame, '1 2 1 3 1')" run_optimal 1 "1 2 1 3 1" 5 0 5 "0.00" "100.00"

echo ""
echo "--- 3. More Frames Than Distinct Pages ---"
assert_valid_case "3a. FIFO with spare frames"    run_fifo    5 "0 2 4 0 2 4 2 0" 8 5 3 "62.50" "37.50"
assert_valid_case "3b. LRU with spare frames"     run_lru     5 "0 2 4 0 2 4 2 0" 8 5 3 "62.50" "37.50"
assert_valid_case "3c. Optimal with spare frames" run_optimal 5 "0 2 4 0 2 4 2 0" 8 5 3 "62.50" "37.50"
assert_valid_case "3d. FIFO Test D (4 frames, '1 2 3 1 2 3')"    run_fifo    4 "1 2 3 1 2 3" 6 3 3 "50.00" "50.00"
assert_valid_case "3e. LRU Test D (4 frames, '1 2 3 1 2 3')"     run_lru     4 "1 2 3 1 2 3" 6 3 3 "50.00" "50.00"
assert_valid_case "3f. Optimal Test D (4 frames, '1 2 3 1 2 3')" run_optimal 4 "1 2 3 1 2 3" 6 3 3 "50.00" "50.00"

echo ""
echo "--- 4. Repeated Page References ---"
assert_valid_case "4a. FIFO repeated single page"    run_fifo    3 "7 7 7 7 7" 5 4 1 "80.00" "20.00"
assert_valid_case "4b. LRU repeated single page"     run_lru     3 "7 7 7 7 7" 5 4 1 "80.00" "20.00"
assert_valid_case "4c. Optimal repeated single page" run_optimal 3 "7 7 7 7 7" 5 4 1 "80.00" "20.00"

echo ""
echo "--- 5. Frequent Replacements & Belady's Anomaly ---"
assert_valid_case "5a. FIFO cyclic thrashing (3 frames)"    run_fifo    3 "1 2 3 4 1 2 3 4 1 2 3 4" 12 0 12 "0.00"  "100.00"
assert_valid_case "5b. LRU cyclic thrashing (3 frames)"     run_lru     3 "1 2 3 4 1 2 3 4 1 2 3 4" 12 0 12 "0.00"  "100.00"
assert_valid_case "5c. Optimal cyclic workload (3 frames)"  run_optimal 3 "1 2 3 4 1 2 3 4 1 2 3 4" 12 6 6  "50.00" "50.00"
assert_valid_case "5d. FIFO Belady string (3 frames)"       run_fifo    3 "1 2 3 4 1 2 5 1 2 3 4 5" 12 3 9  "25.00" "75.00"
assert_valid_case "5e. FIFO Belady string (4 frames)"       run_fifo    4 "1 2 3 4 1 2 5 1 2 3 4 5" 12 2 10 "16.67" "83.33"
assert_valid_case "5f. LRU Belady string (3 frames)"        run_lru     3 "1 2 3 4 1 2 5 1 2 3 4 5" 12 2 10 "16.67" "83.33"
assert_valid_case "5g. Optimal Belady string (3 frames)"    run_optimal 3 "1 2 3 4 1 2 5 1 2 3 4 5" 12 5 7  "41.67" "58.33"

TOTAL_TESTS=$(( TOTAL_TESTS + 1 ))
cli_out="$("$FIFO_SCRIPT" 3 1 2 3 1 4 2 5 2>&1)"
cli_rc=$?
if (( cli_rc == 0 )) && [[ "$(extract_metric "$cli_out" "Total Page Hits")" == "2" ]]; then
    PASSED_TESTS=$(( PASSED_TESTS + 1 ))
    echo "[PASS] 5h. Direct CLI execution (./algorithms/fifo.sh 3 1 2 3 1 4 2 5)"
else
    FAILED_TESTS=$(( FAILED_TESTS + 1 ))
    echo "[FAIL] 5h. Direct CLI execution failed (rc=$cli_rc)"
fi

echo ""
echo "--- 6. Invalid Frame Counts ---"
for algo_func in run_fifo run_lru run_optimal; do
    assert_invalid_case "6. $algo_func rejects 0 frames"        "$algo_func" "0"   "1 2 3"
    assert_invalid_case "6. $algo_func rejects negative frames" "$algo_func" "-3"  "1 2 3"
    assert_invalid_case "6. $algo_func rejects text frames"     "$algo_func" "abc" "1 2 3"
    assert_invalid_case "6. $algo_func rejects decimal frames"  "$algo_func" "2.5" "1 2 3"
    assert_invalid_case "6. $algo_func rejects empty frames"    "$algo_func" ""    "1 2 3"
    assert_invalid_case "6. $algo_func rejects huge overflow"   "$algo_func" "99999999999999999999" "1 2 3"
done

echo ""
echo "--- 7. Empty or Invalid Reference Strings ---"
for algo_func in run_fifo run_lru run_optimal; do
    assert_invalid_case "7. $algo_func rejects missing reference string"   "$algo_func" "3"
    assert_invalid_case "7. $algo_func rejects empty reference string"     "$algo_func" "3" ""
    assert_invalid_case "7. $algo_func rejects whitespace-only string"     "$algo_func" "3" "   	  "
    assert_invalid_case "7. $algo_func rejects negative page number"       "$algo_func" "3" "1 -2 3"
    assert_invalid_case "7. $algo_func rejects alphabetic page token"      "$algo_func" "3" "1 two 3"
    assert_invalid_case "7. $algo_func rejects comma-separated pages"      "$algo_func" "3" "1,2,3"
    assert_invalid_case "7. $algo_func rejects wildcard '*' without crash" "$algo_func" "3" "1 * 3"
    assert_invalid_case "7. $algo_func rejects huge overflow page number"  "$algo_func" "3" "1 99999999999999999999 3"
done

echo ""
echo "========================================================================"
echo "Test Summary: $PASSED_TESTS / $TOTAL_TESTS passed ($FAILED_TESTS failed)"
echo "========================================================================"

if (( FAILED_TESTS > 0 )); then
    exit 1
fi
exit 0
