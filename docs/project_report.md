# Academic Project Report: Virtual Memory Management Simulator (VMemSim)

---

## 1. Cover Page

**Project Title:** Virtual Memory Management Simulator (**VMemSim**)  
**Course:** Operating Systems Laboratory (5th Semester — B.E. / B.S. Computer Engineering)  
**Platform & Technology:** GNU Bash 5.3 & YAD (GTK+ 3) on Ubuntu 26.04.1 LTS (WSL2 / WSLg)  
**Repository:** https://github.com/Zeeshan-py/Virtual-Memory-Management-  
**Student Name:** Zeeshan Ahmad  
**Academic Session:** 5th Semester, Computer Engineering  

---

## 2. Abstract

Virtual memory allows an operating system to execute programs larger than physical RAM by loading pages into physical memory frames on demand. When a requested page is absent from physical memory, a **page fault** occurs, requiring the operating system to choose a resident page for eviction if all frames are occupied. Understanding how different page replacement policies behave across workloads is a foundational topic in undergraduate Operating Systems courses.

**VMemSim (Virtual Memory Management Simulator)** is a lightweight educational desktop simulator built completely in **GNU Bash** with a graphical user interface rendered through **YAD (Yet Another Dialog)** on **Ubuntu (WSL2 / WSLg)**. In strict adherence to modular design, Bash performs 100% of input validation, memory frame simulation, page hit/fault classification, eviction tracking, and percentage calculations, while YAD serves purely as the graphical presentation layer. VMemSim implements three classical page replacement algorithms—**First-In, First-Out (FIFO)**, **Least Recently Used (LRU)**, and **Optimal Page Replacement**—alongside a **Compare All** mode and a 72-test automated verification suite.

---

## 3. Introduction

Modern operating systems rely on **paging** to decouple a process's logical address space from physical main memory. Logical memory is divided into fixed-size blocks called **pages**, while physical RAM is divided into blocks of the same size called **frames**. Through **demand paging**, pages are brought into physical frames only when referenced during execution.

Whenever a process references a page already resident in a physical frame, the hardware Memory Management Unit (MMU) translates the address immediately—an event called a **page hit**. Conversely, if the referenced page is not resident in any frame, the MMU triggers a **page fault** trap to the operating system. When free frames exist, the operating system simply loads the missing page into an empty frame. Once all physical frames allocated to the process are full, however, the operating system must invoke a **page replacement algorithm** to select a victim frame to evict.

Because disk or swap I/O is orders of magnitude slower than RAM access, minimizing the **page fault ratio** is critical to system throughput. **VMemSim** provides students with an interactive, visual, and verifiable Linux shell application to study how **FIFO**, **LRU**, and **Optimal** policies manage physical frames step by step.

---

## 4. Problem Statement

In Operating Systems laboratory classes, students frequently trace page replacement algorithms manually on paper tables. Manual tracing presents three practical challenges:

1. **Human Bookkeeping Errors:** Tracking frame states, FIFO arrival queues, LRU recency timestamps, or Optimal future lookahead across 12–20 page references by hand often introduces small clerical errors that cascade through all remaining steps.
2. **Difficulty Comparing Policies Side by Side:** Observing subtle phenomena—such as **Belady's Anomaly** in FIFO or cases where a recent hit in LRU changes eviction order compared to FIFO—requires repeating the entire trace multiple times on identical inputs.
3. **Gap Between Shell Scripting and GUI Tools:** Many student simulators rely on heavy web stacks or high-level scripting languages, missing the opportunity to practice modular **Linux Bash** programming combined with native **GTK** desktop dialogs.

There is a clear educational need for a simple, dependency-light simulator written purely in Bash that offers both command-line execution and an intuitive graphical user interface.

---

## 5. Project Objectives

1. Build a modular, beginner-readable Linux **Bash** application that strictly separates simulation logic from graphical presentation.
2. Implement **FIFO**, **LRU**, and **Optimal** page replacement algorithms independently in Bash using arrays and functions.
3. Provide step-by-step trace visibility showing step number, referenced page, contents of every physical frame, `HIT` or `FAULT` status, and evicted page.
4. Calculate accurate performance metrics: total page references, total page hits, total page faults, hit ratio (`%`), and fault ratio (`%`) rounded to two decimal places.
5. Develop a clean **YAD (GTK)** graphical workflow supporting a main dashboard, validated configuration form, single-algorithm trace table, and three-algorithm comparison table.
6. Verify correctness through independent hand calculations and an automated Bash test suite covering normal workloads, boundary conditions, and invalid inputs.

---

## 6. Scope and Limitations

### Project Scope
- Interactive YAD desktop GUI (`Dashboard`, `Configuration`, `Single-Algorithm Results`, and `Compare All` views).
- User-configurable physical frame count and whitespace-separated non-negative integer page reference strings.
- Pure-Bash implementation of **FIFO**, **LRU**, and **Optimal** page replacement policies.
- Standalone CLI execution (`./algorithms/fifo.sh`, `./algorithms/lru.sh`, `./algorithms/optimal.sh`) as well as integrated GUI execution (`./main.sh`).
- Automated regression and boundary testing via `./tests/test_algorithms.sh`.

### Project Boundaries (Out of Scope)
- Real Linux kernel page-table manipulation, hardware MMU/TLB simulation, or dirty-bit disk write-back latency modeling.
- Multi-process global vs. local frame allocation policies.
- External programming languages (no Python, C++, JavaScript, or web servers) or database storage.

---

## 7. Software and Hardware Requirements

### Hardware Requirements
- **Processor:** 64-bit x86_64 or ARM64 CPU with virtualization support enabled (for WSL2).
- **Memory:** Minimum 4 GB RAM (8 GB recommended for Windows 10/11 + WSL2).
- **Storage:** At least 50 MB free disk space for project scripts and Ubuntu packages.
- **Display:** Standard desktop or laptop monitor supporting graphical windows via WSLg or X11/Wayland.

### Software Requirements
- **Host / Guest OS:** Ubuntu 26.04.1 LTS running on Windows Subsystem for Linux 2 (**WSL2**) with **WSLg** enabled (or any native Ubuntu Linux desktop).
- **Shell Interpreter:** GNU Bash `5.3.9` (compatible with Bash 5.x).
- **Graphical Dialog Engine:** **YAD** (`7.2`, GTK+ `3.24.52`).
- **Standard System Utilities:** Standard POSIX/GNU core utilities (`env`, `dirname`, `pwd`). No external math calculators (`bc`, `awk`, `python`) are required.

---

## 8. System Architecture

VMemSim follows a strict layered architecture in which **YAD** handles user interaction only and **Bash** executes all validation, state transitions, algorithm simulations, and summary calculations.

```mermaid
flowchart TD
    User["User"] --> Dashboard["YAD Dashboard (gui/dashboard.sh)"]
    Dashboard -->|"Start Simulation"| Config["YAD Configuration Form (gui/configuration.sh)"]
    Config -->|"Raw Inputs"| Validator["Bash Input Validator (validate_configuration_inputs)"]
    Validator -->|"Invalid"| ErrDlg["YAD Error Dialog (--error --no-markup)"]
    ErrDlg --> Config
    Validator -->|"Valid Frames & Pages"| Dispatcher["Bash Results Controller (gui/results.sh)"]
    Dispatcher --> FIFO["FIFO Engine (algorithms/fifo.sh: run_fifo)"]
    Dispatcher --> LRU["LRU Engine (algorithms/lru.sh: run_lru)"]
    Dispatcher --> OPT["Optimal Engine (algorithms/optimal.sh: run_optimal)"]
    FIFO --> Parser["Bash Trace & Metric Parser"]
    LRU --> Parser
    OPT --> Parser
    Parser --> ResultsGUI["YAD GTK Table View (--list: Trace or Compare All)"]
    ResultsGUI -->|"Run Another Simulation"| Config
    ResultsGUI -->|"Return to Dashboard"| Dashboard
```

### Architectural Layers
1. **Entry & Dependency Layer (`main.sh`):** Sets the working directory, checks for `yad` and active `DISPLAY` / `WAYLAND_DISPLAY` variables, loads all modules, and starts the UI state loop.
2. **Presentation & Navigation Layer (`gui/`):** Renders GTK dialogs with YAD and maps button exit codes (`0`, `2`, `4`, `252`) to clean state transitions without recursive function calls.
3. **Simulation Engine Layer (`algorithms/`):** Self-contained Bash modules implementing `run_fifo`, `run_lru`, and `run_optimal`. Each module works both when sourced by `main.sh` and when executed directly from a terminal.
4. **Verification Layer (`tests/test_algorithms.sh`):** Sources all three algorithm engines and runs 72 automated assertions.

---

## 9. Project Directory Structure

```text
VMemSim/
├── main.sh                     # Application entry point & dependency checker
├── algorithms/
│   ├── fifo.sh                 # Pure-Bash FIFO page replacement module
│   ├── lru.sh                  # Pure-Bash LRU page replacement module
│   └── optimal.sh              # Pure-Bash Optimal page replacement module
├── gui/
│   ├── dashboard.sh            # Main welcome window & screen navigation loop
│   ├── configuration.sh        # Simulation input form & Bash input validator
│   └── results.sh              # Step-by-step trace & Compare All YAD tables
├── tests/
│   └── test_algorithms.sh      # 72-case automated Bash test suite
├── docs/
│   ├── project_requirements.md # Phase 1 software requirements specification
│   ├── project_report.md       # Complete academic project report (this file)
│   ├── presentation.md         # 15-slide demonstration presentation deck
│   └── screenshots/
│       └── README.md           # Screenshot filenames & Snipping Tool guide
├── output/
│   └── .gitkeep                # Reserved directory for terminal/simulation logs
├── .gitignore                  # Git ignore rules for temporary/output files
└── README.md                   # Setup, usage, testing, and project guide
```

---

## 10. Explanation of Virtual Memory and Page Replacement

In a paged virtual memory system, a process issues references to virtual page numbers (represented as a **page reference string** such as `1 2 3 1 4 2 5`). Physical RAM provides a fixed number $M$ of **frames** (for example, $M = 3$), initially empty (`-`).

At each reference step $t$:
- **Page Hit (`HIT`):** If the referenced page already resides in one of the $M$ physical frames, memory access succeeds immediately. No page is evicted, and `Total Page Hits` increases by 1.
- **Page Fault (`FAULT`):** If the referenced page is absent from all $M$ frames:
  - **Cold / Free-Frame Fault:** If one or more frames are still empty (`-`), the page is placed into the lowest-index empty frame with no eviction (`Evicted = -`).
  - **Replacement Fault:** If all $M$ frames are occupied, the page replacement policy selects one victim frame, records its previous page as `Evicted`, and loads the new page into that frame.

At the end of $N$ total page references, performance is summarized by:

$$\text{Hit Ratio (\%)} = \left(\frac{\text{Total Page Hits}}{N}\right) \times 100, \qquad \text{Fault Ratio (\%)} = \left(\frac{\text{Total Page Faults}}{N}\right) \times 100$$

Note that starting from empty frames, if a reference string contains $D$ distinct page numbers, at least $D$ **compulsory (cold-start) page faults** must occur under *every* algorithm.

---

## 11. FIFO Algorithm Explanation

**First-In, First-Out (FIFO)** is the simplest page replacement policy. It treats physical frames as a circular queue ordered strictly by the time each page **entered** memory:

1. Maintain an integer queue index `fifo_pointer` initialized to `0`.
2. On a **HIT**, make no changes to `frames` or `fifo_pointer` (a hit does *not* refresh arrival age in FIFO).
3. On a **FAULT**, load the requested page into `frames[fifo_pointer]` (evicting the existing occupant if non-empty) and advance circularly:
   `fifo_pointer = (fifo_pointer + 1) % num_frames`.

**Characteristics:** Easy to implement with minimal bookkeeping overhead ($O(1)$ replacement selection), but ignores how frequently a page is actively used and can suffer from **Belady's Anomaly** (where adding more physical frames increases page faults on certain workloads, such as `1 2 3 4 1 2 5 1 2 3 4 5` going from 9 faults at 3 frames to 10 faults at 4 frames).

---

## 12. LRU Algorithm Explanation

**Least Recently Used (LRU)** approximates future behavior using past locality of reference: when a replacement is required, it evicts the resident page that has **not been referenced for the longest time**:

1. Maintain a parallel array `last_used[]` alongside `frames[]`, storing the step number (`1..N`) of the most recent access to each frame.
2. On a **HIT** in frame `f`, update `last_used[f] = step` so the accessed page becomes most recently used.
3. On a **FAULT**:
   - If an empty frame exists, place the page in the lowest-index empty frame and set `last_used[empty_idx] = step`.
   - Otherwise, scan `last_used[0 .. num_frames-1]` for the minimum step value `min_last_used`, evict that frame's page, load the new page, and set `last_used[lru_idx] = step`.

**Characteristics:** Because step numbers `1..N` are strictly increasing, every occupied frame always has a unique `last_used` timestamp. LRU is a **stack algorithm** and never suffers from Belady's Anomaly.

---

## 13. Optimal Algorithm Explanation

**Optimal Page Replacement** (also called Belady's MIN algorithm) achieves the lowest possible page fault rate for any fixed number of frames by looking ahead in the reference string:

1. On a **HIT**, make no changes.
2. On a **FAULT** with empty frames available, load into the lowest-index empty frame.
3. On a **FAULT** when all frames are full, inspect future references `pages[idx + 1 .. N - 1]` for each frame `f` from `0` to `num_frames - 1`:
   - Find the first future index `next_use` where `frames[f]` appears again.
   - If `frames[f]` **never appears again** (`next_use == -1`), select frame `f` immediately and break out of the loop. Because frames are scanned in ascending order (`0, 1, 2, ...`), this guarantees deterministic **lowest-index frame tie-breaking** whenever multiple resident pages are never needed again.
   - Otherwise, select the frame with the largest `next_use` (referenced farthest in the future).

**Characteristics:** Provably optimal benchmark for evaluating real policies, though unrealizable in general-purpose OS kernels because an OS cannot know future memory references in advance.

---

## 14. GUI Design and Workflow

VMemSim provides four simple, consistent GTK dialogs via YAD:

1. **Main Dashboard (`gui/dashboard.sh`):** Welcomes the user with the application title (`Virtual Memory Management Simulator`) and offers **Start Simulation** and **Exit**.
2. **Simulation Configuration (`gui/configuration.sh`):** Collects:
   - **Number of Memory Frames** (`1..64` in GUI; pre-filled with `3`).
   - **Page Reference String** (whitespace-separated non-negative integers; pre-filled with `1 2 3 1 4 2 5`).
   - **Page Replacement Algorithm** combo-box (`FIFO`, `LRU`, `Optimal`, `Compare All`).
   - Invalid entries open a clear **Invalid Input** error dialog and return to the form with the user's draft text preserved.
3. **Single-Algorithm Results (`gui/results.sh`):** Displays total references, page hits, hit ratio, page faults, and fault ratio above a 5-column bordered table (`Step | Page | Frames | Status | Evicted`).
4. **Algorithm Comparison (`gui/results.sh`):** Runs all three algorithms on identical inputs, identifies the algorithm(s) with the **Lowest Page Faults** (including ties), and displays a 3-row summary table.

Every results screen offers three direct actions: **Run Another Simulation**, **Return to Dashboard**, and **Exit**. Pressing `Esc`, clicking **Cancel / Back**, or closing child dialogs with **`X`** returns safely without crashing.

---

## 15. Implementation Details

- **Safe Error Handling (`set -u` without `set -e`):** YAD communicates normal user choices via exit codes (`0` = primary button, `2` / `4` = secondary buttons, `252` = window close `X` or `Esc`). Omitting `set -e` allows Bash `case` blocks to handle every button and window closure intentionally.
- **Glob-Proof Input Tokenization:** Reference strings are normalized for CR/LF and split using `IFS=$' \t' read -r -a`, which prevents shell wildcards such as `*` or `?` from expanding into filenames before regex validation (`^[0-9]+$`).
- **64-Bit Overflow & Freeze Protection:** Leading zeros are stripped and digit lengths are checked before `$(( 10#... ))` arithmetic (`1..1024` frames in CLI, `1..64` frames in GUI, up to 9 digits per page number), preventing 64-bit signed integer wrap-around on multi-digit inputs.
- **Pure-Bash Two-Decimal Percentage Math:** Ratios are rounded to two decimal places using pure Bash integer half-up arithmetic without external tools:
  ```bash
  scaled=$(( (2 * count * 10000 + total) / (2 * total) ))
  printf "%d.%02d" "$(( scaled / 100 ))" "$(( scaled % 100 ))"
  ```
- **Option-Safe YAD Calls:** Positional form defaults and table cells are always passed after `--` so values starting with `-` (such as `-` for empty/evicted cells or `-3` during invalid input recovery) are never parsed by GTK as CLI flags.

---

## 16. Sample Input and Output

**Sample Input:** `Frames = 3`, `Page Reference String = 1 2 3 1 4 2 5`

### Verbatim CLI Output (`./algorithms/fifo.sh 3 "1 2 3 1 4 2 5"`)

```text
========================================================================
Algorithm: FIFO (First-In, First-Out)
Frames: 3
Reference String: 1 2 3 1 4 2 5
------------------------------------------------------------------------
Step | Page | Frames         | Status | Evicted
-----+------+----------------+--------+--------
1    | 1    | [1 | - | -]    | FAULT  | -
2    | 2    | [1 | 2 | -]    | FAULT  | -
3    | 3    | [1 | 2 | 3]    | FAULT  | -
4    | 1    | [1 | 2 | 3]    | HIT    | -
5    | 4    | [4 | 2 | 3]    | FAULT  | 1
6    | 2    | [4 | 2 | 3]    | HIT    | -
7    | 5    | [4 | 5 | 3]    | FAULT  | 2
------------------------------------------------------------------------
Summary:
  Total Page References : 7
  Total Page Hits       : 2
  Total Page Faults     : 5
  Hit Ratio             : 28.57%
  Fault Ratio           : 71.43%
========================================================================
```

### Verbatim CLI Output (`./algorithms/lru.sh 3 "1 2 3 1 4 2 5"`)

```text
========================================================================
Algorithm: LRU (Least Recently Used)
Frames: 3
Reference String: 1 2 3 1 4 2 5
------------------------------------------------------------------------
Step | Page | Frames         | Status | Evicted
-----+------+----------------+--------+--------
1    | 1    | [1 | - | -]    | FAULT  | -
2    | 2    | [1 | 2 | -]    | FAULT  | -
3    | 3    | [1 | 2 | 3]    | FAULT  | -
4    | 1    | [1 | 2 | 3]    | HIT    | -
5    | 4    | [1 | 4 | 3]    | FAULT  | 2
6    | 2    | [1 | 4 | 2]    | FAULT  | 3
7    | 5    | [5 | 4 | 2]    | FAULT  | 1
------------------------------------------------------------------------
Summary:
  Total Page References : 7
  Total Page Hits       : 1
  Total Page Faults     : 6
  Hit Ratio             : 14.29%
  Fault Ratio           : 85.71%
========================================================================
```

### Verbatim CLI Output (`./algorithms/optimal.sh 3 "1 2 3 1 4 2 5"`)

```text
========================================================================
Algorithm: Optimal Page Replacement
Frames: 3
Reference String: 1 2 3 1 4 2 5
------------------------------------------------------------------------
Step | Page | Frames         | Status | Evicted
-----+------+----------------+--------+--------
1    | 1    | [1 | - | -]    | FAULT  | -
2    | 2    | [1 | 2 | -]    | FAULT  | -
3    | 3    | [1 | 2 | 3]    | FAULT  | -
4    | 1    | [1 | 2 | 3]    | HIT    | -
5    | 4    | [4 | 2 | 3]    | FAULT  | 1
6    | 2    | [4 | 2 | 3]    | HIT    | -
7    | 5    | [5 | 2 | 3]    | FAULT  | 4
------------------------------------------------------------------------
Summary:
  Total Page References : 7
  Total Page Hits       : 2
  Total Page Faults     : 5
  Hit Ratio             : 28.57%
  Fault Ratio           : 71.43%
========================================================================
```

---

## 17. Testing Methodology and Test Cases

Testing was conducted at three independent levels:

1. **Static Verification:** Checked Unix `LF` line endings across all project files and validated Bash 5.3 syntax on all 8 scripts using `bash -n`.
2. **Independent Hand Calculation vs. Automated Suite (`./tests/test_algorithms.sh`):** Expected hits, faults, evictions, and percentages were manually derived first, then verified across **72 automated test assertions**:
   - **Test A:** `Frames = 3`, `1 2 3 1 4 2 5` (standard 7-page benchmark).
   - **Test B:** `Frames = 3` (and `4`), `1 2 3 4 1 2 5 1 2 3 4 5` (12-page high-churn / Belady's Anomaly benchmark).
   - **Test C:** `Frames = 1`, `1 2 1 3 1` (single-frame alternating eviction benchmark).
   - **Test D:** `Frames = 4`, `1 2 3 1 2 3` (more frames than distinct pages; zero-eviction benchmark).
   - **Additional Edge & Negative Cases:** Repeated single-page post-load all-hit (`7 7 7 7 7`), page `0` handling (`0 2 4 0 2 4 2 0`), cyclic thrashing (`1 2 3 4` repeated), invalid frame counts (`0`, `-3`, `abc`, `2.5`, `""`, 20-digit overflow), and invalid reference strings (missing, empty, whitespace-only, `-2`, `two`, `1,2,3`, `*`, 20-digit overflow).
3. **Interactive WSLg GUI & Controller Verification:** Verified all 13 GUI workflow items across live WSLg sessions plus a 20-step controller navigation check and lowest-fault tie-detection checks (2-way tie, unique winner, and 3-way tie).

---

## 18. Results and Comparison

All **72 / 72** automated test cases passed (`0` failures), matching independent hand calculations exactly:

| Test Case | Input (`Frames` / `Pages`) | Algorithm | Expected Hits / Faults | Actual Hits / Faults | Hit Ratio | Fault Ratio | Result |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **Test A** | `3` / `1 2 3 1 4 2 5` | FIFO | `2 / 5` | `2 / 5` | `28.57%` | `71.43%` | **PASS** |
| **Test A** | `3` / `1 2 3 1 4 2 5` | LRU | `1 / 6` | `1 / 6` | `14.29%` | `85.71%` | **PASS** |
| **Test A** | `3` / `1 2 3 1 4 2 5` | Optimal | `2 / 5` | `2 / 5` | `28.57%` | `71.43%` | **PASS** |
| **Test B** | `3` / `1 2 3 4 1 2 5 1 2 3 4 5` | FIFO | `3 / 9` | `3 / 9` | `25.00%` | `75.00%` | **PASS** |
| **Test B** | `3` / `1 2 3 4 1 2 5 1 2 3 4 5` | LRU | `2 / 10` | `2 / 10` | `16.67%` | `83.33%` | **PASS** |
| **Test B** | `3` / `1 2 3 4 1 2 5 1 2 3 4 5` | Optimal | `5 / 7` | `5 / 7` | `41.67%` | `58.33%` | **PASS** |
| **Test B (4F)** | `4` / `1 2 3 4 1 2 5 1 2 3 4 5` | FIFO *(Belady)* | `2 / 10` | `2 / 10` | `16.67%` | `83.33%` | **PASS** |
| **Test C** | `1` / `1 2 1 3 1` | FIFO / LRU / Opt | `0 / 5` | `0 / 5` | `0.00%` | `100.00%` | **PASS** |
| **Test D** | `4` / `1 2 3 1 2 3` | FIFO / LRU / Opt | `3 / 3` | `3 / 3` | `50.00%` | `50.00%` | **PASS** |

### Key Observations
- **Optimal Lower Bound:** Across every workload tested, Optimal achieved the minimum page fault count, confirming its theoretical optimality.
- **LRU vs. FIFO Nuance (Test A & Test B):** While LRU performs well on workloads with strong temporal locality (e.g., `1 2 3 1 4 1 2`, where LRU gets `5` faults vs. FIFO's `6`), on `1 2 3 1 4 2 5` Step 4's hit on page `1` refreshes `1` and causes LRU to evict page `2` right before Step 6 requests `2`.
- **Belady's Anomaly Confirmed:** On `1 2 3 4 1 2 5 1 2 3 4 5`, increasing FIFO's physical memory from `3` frames to `4` frames **increased** page faults from `9` (`75.00%`) to `10` (`83.33%`).

---

## 19. Screenshots

Due to WSLg Wayland desktop isolation between non-interactive command shells and the Windows desktop compositor (with no external screenshot packages installed), window captures are saved manually via **Windows Snipping Tool (`Win + Shift + S`)** into `docs/screenshots/` following [docs/screenshots/README.md](screenshots/README.md):

1. **Main Dashboard:** `docs/screenshots/01_dashboard.png`  
   ![VMemSim Main Dashboard](screenshots/01_dashboard.png)
2. **Configuration Window:** `docs/screenshots/02_configuration.png`  
   ![VMemSim Configuration Window](screenshots/02_configuration.png)
3. **FIFO Results Window:** `docs/screenshots/03_fifo_results.png`  
   ![VMemSim FIFO Results](screenshots/03_fifo_results.png)
4. **LRU Results Window:** `docs/screenshots/04_lru_results.png`  
   ![VMemSim LRU Results](screenshots/04_lru_results.png)
5. **Optimal Results Window:** `docs/screenshots/05_optimal_results.png`  
   ![VMemSim Optimal Results](screenshots/05_optimal_results.png)
6. **Compare All Results Window:** `docs/screenshots/06_compare_all_results.png`  
   ![VMemSim Compare All Results](screenshots/06_compare_all_results.png)

*(Note: Save the six PNG files using the exact filenames above before exporting this Markdown report to PDF.)*

---

## 20. Limitations

1. **Single-Process Simulation:** Simulates local frame allocation for a single page reference string at a time rather than concurrent multi-process working sets.
2. **GUI Frame Display Bound:** The graphical configuration window caps physical frames at `64` (and CLI execution at `1024`) so frame strings `[p0 | p1 | ...]` remain legible inside standard desktop windows.
3. **No Hardware Timing / Dirty-Bit Cost:** Treats all page faults with equal unit cost without distinguishing clean evictions from dirty pages requiring disk write-back.
4. **Desktop Session Requirement for GUI:** `./main.sh` requires WSLg or an active X11/Wayland session (`DISPLAY` or `WAYLAND_DISPLAY`), though `./algorithms/*.sh` and `./tests/test_algorithms.sh` run in headless terminals.

---

## 21. Future Improvements

1. **Optional CSV Export Button:** Save step-by-step traces and comparison tables from the GUI directly into timestamped `.csv` files under `output/`.
2. **Additional Replacement Policies:** Add **Clock (Second-Chance)** and **LFU (Least Frequently Used)** modules under `algorithms/` using the same plug-in function signature.
3. **Preset Workload Selector:** Offer quick dropdown presets in the Configuration dialog (e.g., *Standard Demo*, *Belady's Anomaly*, *Cyclic Thrashing*) alongside custom input.
4. **Side-by-Side Frame Trace in Compare All:** Add a button on the Comparison window to inspect individual step-by-step traces for each algorithm without re-entering configuration.

---

## 22. Conclusion

**VMemSim** demonstrates that core Operating Systems concepts—demand paging, page hits and faults, eviction policies, Belady's Anomaly, and algorithm benchmarking—can be modeled accurately, transparently, and interactively using pure **GNU Bash** paired with **YAD** GTK dialogs on **Ubuntu (WSL2)**. Its modular separation between `algorithms/`, `gui/`, `main.sh`, and `tests/` keeps the codebase easy to read, verify, maintain, and explain during academic demonstrations.

---

## 23. References

1. A. Silberschatz, P. B. Galvin, and G. Gagne, *Operating System Concepts*, 10th ed. Hoboken, NJ, USA: Wiley, 2018, ch. 10 ("Virtual Memory").
2. A. S. Tanenbaum and H. Bos, *Modern Operating Systems*, 4th ed. Upper Saddle River, NJ, USA: Pearson, 2015, ch. 3 ("Memory Management").
3. Free Software Foundation, *GNU Bash Reference Manual* (Edition 5.3), 2025. [Online]. Available: https://www.gnu.org/software/bash/manual/
4. V. Ananjevsky, *YAD — Yet Another Dialog Manual Page* (`man 1 yad`, Version 7.2), Ubuntu Universe Repository Documentation.
5. Microsoft Corporation, *Run Linux GUI apps on the Windows Subsystem for Linux (WSLg)*, Microsoft Learn Documentation. [Online]. Available: https://learn.microsoft.com/windows/wsl/tutorials/gui-apps
