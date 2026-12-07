# VMemSim Screenshot Capture Guide

Because **WSLg** renders Linux GTK windows inside an isolated Wayland/RDP composition surface on the interactive Windows desktop (and no external X11/Wayland screenshot dependencies were added to keep the project minimal), screenshots should be captured directly from your Windows desktop using **Windows Snipping Tool** (`Win + Shift + S`).

## Required Screenshots & Exact Filenames

Launch VMemSim from your Ubuntu (WSL2) terminal:

```bash
cd "/mnt/d/SEMESTER 5/OS Lab/Project/VMemSim"
./main.sh
```

Save the six window captures into this `docs/screenshots/` folder (`d:\SEMESTER 5\OS Lab\Project\VMemSim\docs\screenshots\`) using the exact filenames below so that all links in `docs/project_report.md` and `docs/presentation.md` resolve automatically:

| # | Target Filename | Window to Capture | Recommended Sample Input |
| :--- | :--- | :--- | :--- |
| 1 | `01_dashboard.png` | Main **Virtual Memory Management Simulator** Dashboard | — |
| 2 | `02_configuration.png` | **Simulation Configuration** form | Frames: `3`, Pages: `1 2 3 1 4 2 5`, Algorithm: `FIFO` |
| 3 | `03_fifo_results.png` | **FIFO Results** step-by-step table & summary | Frames: `3`, Pages: `1 2 3 1 4 2 5` (`2` Hits, `5` Faults) |
| 4 | `04_lru_results.png` | **LRU Results** step-by-step table & summary | Frames: `3`, Pages: `1 2 3 1 4 2 5` (`1` Hit, `6` Faults) |
| 5 | `05_optimal_results.png` | **Optimal Results** step-by-step table & summary | Frames: `3`, Pages: `1 2 3 1 4 2 5` (`2` Hits, `5` Faults) |
| 6 | `06_compare_all_results.png` | **Algorithm Comparison** (`Compare All`) window | Frames: `3`, Pages: `1 2 3 1 4 2 5` |

## Step-by-Step Windows Snipping Tool Instructions

1. With the target VMemSim window visible on screen, press **`Win + Shift + S`**.
2. Select **Window Snip** (the window icon on the top Snipping Tool bar) and click directly on the VMemSim GTK dialog for a clean border crop.
3. Click the Snipping Tool notification toast that appears in the bottom-right corner, click **Save As** (`Ctrl + S`), and save the PNG into:
   `d:\SEMESTER 5\OS Lab\Project\VMemSim\docs\screenshots\`
   using the matching filename from the table above.
