# Project Requirements Specification

## 1. Project Title

**Virtual Memory Management Simulator (VMemSim)**  
*5th-Semester Computer Engineering — Operating Systems Laboratory Project*

---

## 2. Introduction

Virtual memory is a core operating system mechanism that enables processes to execute even when their logical address space exceeds physical RAM. When a requested virtual page is not currently present in physical memory frames, a **page fault** occurs, and the operating system must decide which resident page to evict if all frames are full.

**VMemSim** is an academic desktop simulation tool built in **Bash** with a **YAD (Yet Another Dialog)** GTK interface on **Ubuntu (WSL2)**. It allows students and instructors to configure physical memory frames, supply custom page reference strings, visualize step-by-step frame changes, and compare classical page replacement policies.

---

## 3. Problem Statement

During Operating Systems coursework, students typically trace page replacement algorithms by hand on paper for small examples. Manual tracing has several drawbacks:

- It is tedious and prone to arithmetic or bookkeeping mistakes on longer reference strings.
- Comparing how different algorithms behave on the exact same input (for example, observing Belady's anomaly in FIFO versus stack algorithms such as LRU and Optimal) takes considerable time.
- Purely command-line scripts can be harder to follow interactively during classroom demonstrations and lab vivas.

A simple, transparent, and modular simulator written completely in Linux Bash with a lightweight native graphical dialog interface bridges the gap between theoretical OS concepts and practical Linux shell scripting.

---

## 4. Project Objectives

1. Design a modular Linux Bash application that cleanly separates graphical user interaction from simulation logic.
2. Implement three standard page replacement algorithms in pure Bash:
   - **FIFO** (First-In, First-Out)
   - **LRU** (Least Recently Used)
   - **Optimal** Page Replacement
3. Provide an intuitive YAD-based GTK graphical interface for entering simulation parameters and viewing results.
4. Trace and display step-by-step physical memory frame contents alongside page hit and page fault indicators.
5. Compute and compare total hits, total faults, hit ratios, and fault ratios across all three algorithms.
6. Export structured execution logs to the terminal and simulation summaries to CSV files when needed.

---

## 5. Scope of the Project

### In Scope

- Graphical main dashboard, input configuration dialog, and results/comparison views using YAD.
- User-configurable physical frame count and custom page reference strings.
- Pure Bash execution of FIFO, LRU, and Optimal page replacement algorithms.
- Step-by-step memory frame state tracking and hit/fault classification.
- Summary metrics (total page hits, total page faults, hit ratio, fault ratio) and three-algorithm comparison.
- Terminal logging, CSV export to the `output/` folder, and Bash-based automated algorithm verification tests.

### Out of Scope

- Kernel-level memory modification or real hardware MMU/TLB emulation.
- Multi-process scheduling, segmentation, or disk swap I/O timing simulation.
- Databases, user authentication, web servers, networking APIs, or non-Bash programming languages.

---

## 6. Functional Requirements

| ID | Requirement | Description |
| :--- | :--- | :--- |
| **FR-01** | Main Dashboard | The application shall launch a graphical main window displaying the project title, welcome message, a button to start simulation, and an exit option. |
| **FR-02** | Dependency Verification | Upon startup, the application entry script (`main.sh`) shall check whether `yad` is installed and display a clear error message if it is missing. |
| **FR-03** | Frame Configuration | The user shall be able to specify the number of physical memory frames (positive integer within a sensible classroom range, e.g., 1 to 10). |
| **FR-04** | Reference String Input | The user shall be able to enter a sequence of non-negative page numbers as the page reference string, and Bash shall validate the input before running any algorithm. |
| **FR-05** | Algorithm Execution | The system shall simulate **FIFO**, **LRU**, and **Optimal** page replacement entirely in Bash scripts under `algorithms/`. |
| **FR-06** | Step-by-Step Frame Tracking | For every page request in the reference string, the simulator shall record the updated contents of each physical frame and whether the request resulted in a **Page Hit** or **Page Fault**. |
| **FR-07** | Performance Metrics | The simulator shall calculate total page requests, total page hits, total page faults, hit ratio (percentage/decimal), and fault ratio. |
| **FR-08** | Multi-Algorithm Comparison | The user shall be able to compare FIFO, LRU, and Optimal side by side on the same frame count and reference string. |
| **FR-09** | Log & CSV Output | The application shall support writing readable terminal execution logs and saving simulation results to CSV files in `output/`. |
| **FR-10** | Automated Algorithm Tests | A Bash test script (`tests/test_algorithms.sh`) shall verify algorithm accuracy using known reference strings and expected fault/hit counts. |

---

## 7. Non-Functional Requirements

1. **Simplicity & Readability:** All scripts must use clear variable names, structured functions, and explanatory comments suitable for an undergraduate viva demonstration.
2. **Modularity:** Entry control (`main.sh`), GUI dialogs (`gui/`), algorithms (`algorithms/`), and tests (`tests/`) must remain in separate files with clear responsibilities.
3. **Strict Language Boundary:** 100% of calculation, validation, and algorithm logic must be implemented in Bash; YAD is restricted to user input and visual output.
4. **Reliability & Input Safety:** Variables must be properly quoted, invalid inputs (empty strings, negative frame counts, non-numeric pages) must be rejected gracefully, and missing dependencies must not cause cryptic crashes.
5. **Maintainability:** Adding or updating a dialog or test case should not require rewriting unrelated modules.

---

## 8. Hardware and Software Requirements

### Hardware Requirements

- Standard personal computer or laptop (x86_64 / ARM64) capable of running Windows 10/11 with WSL2 (minimum 4 GB RAM, 2 GB free disk space).
- Display monitor capable of rendering desktop windows via WSLg.

### Software Requirements

- **Host OS:** Windows 10 (Build 19044+) or Windows 11 with **WSL2** and **WSLg** enabled (or native Ubuntu Linux desktop).
- **Guest Linux Distribution:** Ubuntu LTS on WSL2.
- **Shell:** GNU Bash 4.4 or newer (tested on GNU Bash 5.x).
- **GUI Dialog Tool:** `yad` (Yet Another Dialog) with GTK3 support.
- **Standard POSIX/GNU Utilities:** Standard shell built-ins and coreutils (`dirname`, `basename`, `awk`/`printf` only if needed for decimal formatting).

---

## 9. Technology Stack

| Layer | Technology | Role |
| :--- | :--- | :--- |
| **Operating System** | Ubuntu on WSL2 (with WSLg) | Linux execution and graphical window forwarding environment |
| **Core Language** | GNU Bash | Controller logic, input validation, page replacement algorithms, ratio calculations |
| **Graphical Interface** | YAD (GTK) | Graphical windows, input forms, message dialogs, and result tables |
| **Testing** | Bash Script (`tests/test_algorithms.sh`) | Automated verification of algorithm outputs |
| **Data / Logs** | Terminal stdout/stderr & CSV (`output/`) | Human-readable trace logs and tabular simulation exports |

---

## 10. Expected Project Output

When completed across all project phases, VMemSim will deliver:

1. **Interactive Graphical Application:** A clean YAD-driven desktop workflow starting from `main.sh` -> Dashboard -> Configuration -> Step-by-Step Results & Algorithm Comparison.
2. **Step-by-Step Memory Visualization:** A clear table showing each referenced page, the contents of Frame `1..N` after that step, and `HIT` / `FAULT` status.
3. **Statistical Summary & Comparison:** Accurate totals for Page Hits, Page Faults, Hit Ratio, and Fault Ratio across FIFO, LRU, and Optimal, highlighting which algorithm achieved the lowest fault rate.
4. **Exported Artifacts & Test Verification:** Optional CSV result files inside `output/`, terminal execution summaries, and a passing Bash test suite (`tests/test_algorithms.sh`).
