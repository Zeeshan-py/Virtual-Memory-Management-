# VMemSim — Virtual Memory Management Simulator

**VMemSim** is an educational desktop application developed as a 5th-semester Computer Engineering Operating Systems Lab project. It simulates classical virtual memory **page replacement algorithms** entirely in **GNU Bash**, using **YAD (Yet Another Dialog)** over **GTK** to provide a clean graphical user interface on **Ubuntu (WSL2)**.

---

## Main Features

- **Graphical Dashboard:** Simple GTK window interface powered by YAD.
- **Configurable Memory Parameters:** Set physical memory frame counts and custom page reference strings *(planned for upcoming phases)*.
- **Three Page Replacement Algorithms in Pure Bash:**
  - **FIFO** (First-In, First-Out)
  - **LRU** (Least Recently Used)
  - **Optimal** Page Replacement
- **Step-by-Step Frame Visualization:** Inspect physical frame contents and **Page Hit / Page Fault** status after each page reference.
- **Performance Metrics & Comparison:** Calculate total hits, total faults, hit ratio, fault ratio, and compare all three algorithms side by side.
- **Logs & CSV Output:** View terminal trace logs and export structured CSV summaries to `output/`.

> **Current Status — Phase 1 Complete:** Project setup, modular directory structure, requirements specification, entry-point validation (`main.sh`), and the initial YAD graphical dashboard (`gui/dashboard.sh`) are implemented. Algorithm modules and configuration/results screens are scaffolded for subsequent phases.

---

## Technology Stack

- **Operating System:** Ubuntu on WSL2 (with WSLg enabled for Linux GUI apps)
- **Programming Language:** GNU Bash (100% of application logic, validation, and algorithms)
- **GUI Tool:** YAD — Yet Another Dialog (GTK graphical dialogs)
- **Testing:** Bash test scripts (`tests/test_algorithms.sh`)
- **Outputs:** Terminal logs and CSV files (`output/`)

---

## Installation Instructions

### 1. Prerequisites

Ensure you are running **Ubuntu on WSL2** on Windows 10/11 with **WSLg** support (or a native Ubuntu Linux desktop).

Verify Bash and display variables inside your Ubuntu terminal:

```bash
bash --version
echo "DISPLAY=$DISPLAY WAYLAND_DISPLAY=$WAYLAND_DISPLAY"
```

### 2. Install YAD

Install `yad` from Ubuntu's official package repository:

```bash
sudo apt-get update
sudo apt-get install -y yad
```

Confirm the installation:

```bash
yad --version
```

---

## How to Run the Application

1. Open your **Ubuntu (WSL2)** terminal and navigate to the `VMemSim` project directory:

   ```bash
   cd "/mnt/d/SEMESTER 5/OS Lab/Project/VMemSim"
   ```

2. Ensure the entry script has executable permissions:

   ```bash
   chmod +x main.sh gui/*.sh algorithms/*.sh tests/*.sh
   ```

3. Launch **VMemSim**:

   ```bash
   ./main.sh
   ```
   *(Or run explicitly with Bash: `bash main.sh`)*

---

## Project Directory Structure

```text
VMemSim/
│
├── main.sh                     # Application entry point & dependency checker
├── algorithms/
│   ├── fifo.sh                 # FIFO page replacement logic (stub in Phase 1)
│   ├── lru.sh                  # LRU page replacement logic (stub in Phase 1)
│   └── optimal.sh              # Optimal page replacement logic (stub in Phase 1)
├── gui/
│   ├── dashboard.sh            # Initial YAD main welcome dashboard (Phase 1)
│   ├── configuration.sh        # YAD simulation input dialog (stub in Phase 1)
│   └── results.sh              # YAD visualization & comparison UI (stub in Phase 1)
├── tests/
│   └── test_algorithms.sh      # Automated Bash tests for algorithms (stub in Phase 1)
├── docs/
│   └── project_requirements.md # Formal semester project requirements document
├── output/
│   └── .gitkeep                # Directory for generated CSV files and logs
├── .gitignore                  # Git ignore rules for temporary and output files
└── README.md                   # Project overview, setup, and usage guide
```

---

## Development Roadmap

- [x] **Phase 1 — Project Setup & Requirements:** Environment check, modular directory layout, formal `project_requirements.md`, `main.sh` entry controller, and basic YAD dashboard verification.
- [ ] **Phase 2 — Input Configuration & Validation:** Implement `gui/configuration.sh` and Bash input validation for frame counts, page reference strings, and algorithm selection.
- [ ] **Phase 3 — Core Page Replacement Algorithms:** Implement pure-Bash simulation engines for **FIFO**, **LRU**, and **Optimal** along with unit tests in `tests/test_algorithms.sh`.
- [ ] **Phase 4 — Visualization, Comparison & CSV Export:** Implement step-by-step frame tables, hit/fault ratio summaries, all-algorithm comparison in `gui/results.sh`, and CSV export in `output/`.
- [ ] **Phase 5 — Final Testing & Viva Preparation:** End-to-end integration checks, edge-case testing, and documentation polish.
