---
marp: true
title: Virtual Memory Management Simulator (VMemSim)
paginate: true
---

# Slide 1: Title

## Virtual Memory Management Simulator (VMemSim)

**5th-Semester Operating Systems Laboratory Project**

- **Student:** Zeeshan Ahmad
- **Department:** Computer Engineering
- **Stack:** GNU Bash 5.3 + YAD (GTK+ 3) on Ubuntu 26.04.1 LTS (WSL2 / WSLg)
- **Repository:** `github.com/Zeeshan-py/Virtual-Memory-Management-`

*Presenter Tip (30s): Introduce VMemSim as a pure-Bash desktop simulator with a native GTK interface for visualizing virtual memory page replacement.*

---

# Slide 2: Introduction

- Operating systems use **Virtual Memory** to run programs larger than physical RAM.
- Programs access memory as a sequence of virtual **pages**, loaded on demand into physical **frames**.
- Understanding how the OS manages limited physical frames is a core Operating Systems skill.
- **VMemSim** brings textbook page replacement tracing into an interactive Linux desktop tool.

*Presenter Tip (45s): Connect classroom theory to why visual step-by-step tracing helps understand OS memory management.*

---

# Slide 3: Problem Statement

- **Manual paper tracing is error-prone:** Small mistakes in arrival order or recency cascade through later steps.
- **Comparing policies takes repetition:** Running the same input across FIFO, LRU, and Optimal by hand is slow.
- **Heavy tools hide shell fundamentals:** Web or Python simulators miss hands-on Linux **Bash** scripting practice.
- **Goal:** Build a transparent, zero-bloat simulator using **Bash for 100% of logic** and **YAD for GUI dialogs**.

*Presenter Tip (45s): Emphasize the architectural constraint — Bash does all math and algorithms; YAD only displays dialogs.*

---

# Slide 4: Project Objectives

1. Implement **FIFO**, **LRU**, and **Optimal** page replacement in pure **GNU Bash**.
2. Display step-by-step physical frame states (`[p0 | p1 | ...]`), `HIT` / `FAULT` status, and evicted pages.
3. Calculate **Total Hits**, **Total Faults**, **Hit Ratio (%)**, and **Fault Ratio (%)** to two decimal places.
4. Provide a clean **YAD (GTK)** interface with input validation and **Compare All** mode.
5. Verify accuracy with an automated Bash test suite (`72` test cases).

*Presenter Tip (45s): Walk through the five deliverables briefly before explaining the theory slides.*

---

# Slide 5: Virtual Memory Basics

```text
Virtual Pages:   [ 1 ] [ 2 ] [ 3 ] [ 1 ] [ 4 ] [ 2 ] [ 5 ]
                         │
                         ▼  Demand Paging
Physical Frames: Frame 0: [ 1 ]   Frame 1: [ 2 ]   Frame 2: [ - ]
```

- **Page:** Fixed-size logical block of a process.
- **Frame:** Fixed-size physical block in main memory (`-` = empty frame).
- **Page Hit (`HIT`):** Requested page is already in a frame — fast access, no replacement.
- **Page Fault (`FAULT`):** Requested page is missing from RAM — OS must load it into a frame.

*Presenter Tip (1m): Point out how VMemSim represents empty frames clearly with `-`.*

---

# Slide 6: Page Replacement

- When a **Page Fault** occurs and an empty frame exists -> load directly (`Evicted = -`).
- When **all physical frames are full** -> the OS must evict one resident page.
- Choosing the wrong victim causes immediate re-faults (**thrashing**).
- Performance metrics over $N$ total references:
  - **Hit Ratio (%)** $= (\text{Hits} / N) \times 100$
  - **Fault Ratio (%)** $= (\text{Faults} / N) \times 100$

*Presenter Tip (45s): Explain why lower Fault Ratio directly translates to better system performance.*

---

# Slide 7: FIFO Algorithm (First-In, First-Out)

- **Rule:** Evict the page that **entered physical memory earliest**.
- **Implementation (`algorithms/fifo.sh`):**
  - Uses a circular queue index `fifo_pointer` (`0 .. num_frames - 1`).
  - **On HIT:** `fifo_pointer` does **not** move (arrival age is unchanged).
  - **On FAULT:** Replace `frames[fifo_pointer]`, then `(fifo_pointer + 1) % num_frames`.
- **Trade-off:** Simple $O(1)$ pointer update, but susceptible to **Belady's Anomaly**.

*Presenter Tip (1m): Highlight that a HIT never resets a page's arrival time in FIFO.*

---

# Slide 8: LRU Algorithm (Least Recently Used)

- **Rule:** Evict the page that has **not been used for the longest time in the past**.
- **Implementation (`algorithms/lru.sh`):**
  - Parallel array `last_used[]` records the step number (`1..N`) of each frame's latest reference.
  - **On HIT or Load:** Update `last_used[frame] = step`.
  - **On Full FAULT:** Evict the frame with the **minimum** `last_used` timestamp.
- **Strength:** Uses temporal locality and never suffers from Belady's Anomaly.

*Presenter Tip (1m): Mention that step timestamps are strictly unique, so victim selection is always deterministic.*

---

# Slide 9: Optimal Page Replacement

- **Rule:** Evict the page whose **next reference is farthest in the future** (or never used again).
- **Implementation (`algorithms/optimal.sh`):**
  - Scans future references `pages[idx + 1 .. N - 1]` for each resident frame `0 .. M - 1`.
  - **Deterministic Tie-Break:** If multiple pages are never used again, evicts the **lowest-index frame**.
- **Role:** Theoretical lower bound on page faults used to benchmark FIFO and LRU.

*Presenter Tip (1m): Explain why Optimal cannot run in a real OS kernel (requires future knowledge) but is essential in simulators.*

---

# Slide 10: System Architecture

```text
+-------------------------------------------------------+
|              User (Ubuntu 26.04 on WSL2 / WSLg)       |
+-------------------------------------------------------+
                           │
                           ▼
+-------------------------------------------------------+
|   YAD GTK GUI Layer: dashboard.sh | configuration.sh  |
|                      results.sh   (UI & Tables Only)  |
+-------------------------------------------------------+
                           │
                           ▼
+-------------------------------------------------------+
|   Bash Controller & Validator (main.sh / Bash 5.3)    |
+-------------------------------------------------------+
          │                │                │
          ▼                ▼                ▼
   [ fifo.sh ]       [ lru.sh ]      [ optimal.sh ]
```

- **Strict separation:** Zero math or replacement logic inside YAD; zero GUI code inside `algorithms/`.

*Presenter Tip (1m): Point out that every algorithm script also runs standalone in the terminal.*

---

# Slide 11: Live GUI Demonstration

**Workflow (`./main.sh`):**

1. **Dashboard** -> Click **Start Simulation** (`screenshots/01_dashboard.png`)
2. **Configuration** -> Enter `Frames: 3`, `Pages: 1 2 3 1 4 2 5` (`screenshots/02_configuration.png`)
3. **Single Algorithm View** -> Step-by-step table (`Step | Page | Frames | Status | Evicted`)
   - `screenshots/03_fifo_results.png` | `04_lru_results.png` | `05_optimal_results.png`
4. **Compare All View** -> Side-by-side summary + lowest fault detection (`screenshots/06_compare_all_results.png`)

*(Switch to Ubuntu WSL2 terminal and run `./main.sh` live, or display captured PNGs from `docs/screenshots/`.)*

---

# Slide 12: Testing and Verified Results

- **Automated Bash Test Suite (`./tests/test_algorithms.sh`):** **`72 / 72 Passed (0 Failed)`**
- Covers:
  - Standard & high-churn reference strings (**Tests A & B**)
  - Single-frame (`Frames = 1`) & spare-frame (`Frames = 4, 5`) edge cases (**Tests C & D**)
  - Repeated post-load all-hit sequences & page `0` support
  - Invalid inputs (`0`, `-3`, `abc`, empty string, wildcards `*`, 20-digit integer overflow)
  - GUI cancel, `Esc`, window **`X`** (`252`), and lowest-fault tie detection

*Presenter Tip (1m): Emphasize that expected values were calculated independently by hand before comparing with script output.*

---

# Slide 13: Algorithm Comparison Summary

| Workload (`Frames` / `Pages`) | FIFO (Hits / Faults) | LRU (Hits / Faults) | Optimal (Hits / Faults) | Best (Lowest Faults) |
| :--- | :---: | :---: | :---: | :--- |
| **Test A:** `3` / `1 2 3 1 4 2 5` | `2 / 5` (`71.43%`) | `1 / 6` (`85.71%`) | `2 / 5` (`71.43%`) | **FIFO, Optimal (Tie: 5)** |
| **Test B:** `3` / `1 2 3 4 1 2 5 1 2 3 4 5` | `3 / 9` (`75.00%`) | `2 / 10` (`83.33%`) | `5 / 7` (`58.33%`) | **Optimal (7)** |
| **Test B (Belady):** `4` / `1 2 3 4 1 2 5 1 2 3 4 5` | `2 / 10` (`83.33%`) | — | — | *Faults rose 9 -> 10!* |
| **Test C:** `1` / `1 2 1 3 1` | `0 / 5` (`100.00%`) | `0 / 5` (`100.00%`) | `0 / 5` (`100.00%`) | **3-Way Tie (5)** |
| **Test D:** `4` / `1 2 3 1 2 3` | `3 / 3` (`50.00%`) | `3 / 3` (`50.00%`) | `3 / 3` (`50.00%`) | **3-Way Tie (3)** |

*Presenter Tip (1.5m): Use Test B (3 vs 4 frames) to highlight Belady's Anomaly and Optimal's clear advantage.*

---

# Slide 14: Limitations and Future Improvements

**Current Limitations**
- Simulates single-process local frame allocation (1–64 frames in GUI, 1–1024 in CLI).
- Uniform fault cost (does not model dirty-page disk write-back latency).

**Future Improvements**
- One-click **CSV Export** from the Results window into `output/`.
- Add **Clock (Second-Chance)** and **LFU** replacement modules.
- Built-in dropdown presets for classic textbook workloads.

*Presenter Tip (45s): Show how modular `algorithms/*.sh` files make adding Clock or LFU straightforward.*

---

# Slide 15: Conclusion

- **VMemSim** successfully models **FIFO**, **LRU**, and **Optimal** page replacement in **100% pure GNU Bash** with a clean **YAD (GTK)** interface on **Ubuntu (WSL2)**.
- Modular separation of `main.sh`, `algorithms/`, `gui/`, and `tests/` keeps the project readable and maintainable.
- Verified with **72 automated tests** and live **WSLg** graphical demonstrations.

### Thank You — Questions & Viva Discussion
