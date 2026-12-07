# VMemSim — Virtual Memory Management Simulator

**VMemSim** is an academic Operating Systems semester project (5th Semester, Computer Engineering) that simulates virtual memory **page replacement algorithms** entirely in **GNU Bash**, paired with a clean **YAD (Yet Another Dialog)** GTK desktop interface running on **Ubuntu (WSL2 / WSLg)**.

All calculations, input validation, memory frame state transitions, eviction rules, and percentage computations are implemented strictly in **Bash**. **YAD** is used solely for graphical user interaction and tabular result presentation.

---

## Features

- **Main Graphical Dashboard:** Clean GTK welcome interface with instant access to simulation setup.
- **Validated Simulation Configuration:** Configure physical memory frame counts and custom whitespace-separated page reference strings with friendly graphical error dialogs for invalid inputs.
- **Three Classical Page Replacement Algorithms (Pure Bash):**
  - **FIFO** (First-In, First-Out)
  - **LRU** (Least Recently Used)
  - **Optimal** Page Replacement (with deterministic lowest-index frame tie-breaking)
- **Compare All Mode:** Execute FIFO, LRU, and Optimal side by side on identical inputs and automatically highlight the algorithm(s) with the lowest page fault count (including ties).
- **Step-by-Step Memory Frame Visualization:** Inspect step number, referenced page, physical frame contents (`[1 | 4 | 3]`, with `-` for empty frames), `HIT` / `FAULT` status, and evicted page.
- **Accurate Performance Statistics:** Computes Total Page References, Total Page Hits, Total Page Faults, Hit Ratio (`%`), and Fault Ratio (`%`) rounded to two decimal places using pure Bash integer math.
- **Standalone CLI + Automated Test Suite:** Run any algorithm directly from the terminal or execute the 72-test automated verification script (`tests/test_algorithms.sh`).

---

## Requirements

- **Operating System:** Ubuntu 26.04.1 LTS (or Ubuntu 22.04+) on **WSL2** with **WSLg** enabled, or a native Ubuntu Linux desktop.
- **Shell:** GNU Bash 5.x (tested on GNU Bash `5.3.9`).
- **GUI Dependency:** `yad` (`7.2`, GTK+ 3).
- **No external language runtimes required** (no Python, Node.js, C++, `bc`, or web frameworks).

---

## Installation & Setup Instructions

1. Open your **Ubuntu (WSL2)** terminal and verify Bash and graphical display variables:

   ```bash
   bash --version
   echo "DISPLAY=$DISPLAY WAYLAND_DISPLAY=$WAYLAND_DISPLAY"
   ```

2. Install **YAD** from Ubuntu's package repository:

   ```bash
   sudo apt-get update
   sudo apt-get install -y yad
   yad --version
   ```

3. Clone the repository (or navigate to the project directory) and ensure scripts are executable:

   ```bash
   git clone https://github.com/Zeeshan-py/Virtual-Memory-Management-.git
   cd Virtual-Memory-Management-
   chmod +x main.sh gui/*.sh algorithms/*.sh tests/*.sh
   ```

   *(If running directly from the Windows `D:` mount in WSL2:)*
   ```bash
   cd "/mnt/d/SEMESTER 5/OS Lab/Project/VMemSim"
   ```

---

## How to Run the Application

Launch the graphical application from your Ubuntu (WSL2) terminal:

```bash
./main.sh
```

You can also run each algorithm independently from the command line without opening the GUI:

```bash
./algorithms/fifo.sh 3 "1 2 3 1 4 2 5"
./algorithms/lru.sh 3 "1 2 3 1 4 2 5"
./algorithms/optimal.sh 3 "1 2 3 1 4 2 5"
```

---

## How to Run Algorithm Tests

Execute the automated 72-case Bash verification suite:

```bash
./tests/test_algorithms.sh
```

Check Bash syntax across all scripts at any time:

```bash
bash -n main.sh gui/*.sh algorithms/*.sh tests/*.sh
```

---

## Sample Input & Verified Results

- **Number of Memory Frames:** `3`
- **Page Reference String:** `1 2 3 1 4 2 5`

| Algorithm | Total References | Page Hits | Page Faults | Hit Ratio | Fault Ratio |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **FIFO** | 7 | 2 | 5 | 28.57% | 71.43% |
| **LRU** | 7 | 1 | 6 | 14.29% | 85.71% |
| **Optimal** | 7 | 2 | 5 | 28.57% | 71.43% |

---

## Project Structure

```text
VMemSim/
├── main.sh                     # Application entry point & dependency checker
├── algorithms/
│   ├── fifo.sh                 # Pure-Bash FIFO page replacement algorithm
│   ├── lru.sh                  # Pure-Bash LRU page replacement algorithm
│   └── optimal.sh              # Pure-Bash Optimal page replacement algorithm
├── gui/
│   ├── dashboard.sh            # Main YAD welcome dashboard & screen state loop
│   ├── configuration.sh        # YAD configuration form & Bash input validator
│   └── results.sh              # YAD step-by-step frame table & Compare All view
├── tests/
│   └── test_algorithms.sh      # 72-case automated Bash test suite
├── docs/
│   ├── project_requirements.md # Software requirements specification
│   ├── project_report.md       # Complete 23-section academic project report
│   ├── presentation.md         # 15-slide project demonstration presentation
│   └── screenshots/
│       └── README.md           # Screenshot filenames & Snipping Tool capture guide
├── output/
│   └── .gitkeep                # Directory reserved for simulation logs/exports
├── .gitignore                  # Git ignore configuration
└── README.md                   # Project overview, setup, and usage documentation
```
