# ES3F1 Labs 1-3 Automation

All scripts target **Zybo Z7-20** with **Vivado/Vitis 2024.1**.

---

## Lab 1 — SW Matrix Multiplication (~15 min)

1. Open **Vivado**, TCL console:
```
cd C:/es3f1-labs/lab1
source lab1_vivado.tcl
```
2. Wait for bitstream (~10 min)
3. Open **Vitis Classic**, create platform from `lab1_wrapper.xsa`
4. Create app from **Hello World** template
5. Replace `helloworld.c` with `lab1_main.c`
6. Build, run, screenshot serial output

---

## Lab 2 — HLS Pragma Sweep (~30 min, no board needed)

1. Open **Vitis HLS**, TCL console:
```
cd C:/es3f1-labs/lab2
source run_lab2_sweep.tcl
```
2. Wait ~30 min
3. Results at `lab2/results/lab2_synthesis_results.csv`
4. IP packaged at `lab2/results/array_mult_ip.zip` (for Lab 3)

---

## Lab 3 — HLS on FPGA (~20 min)

1. Extract `lab2/results/array_mult_ip.zip` into `lab3/ip_repo/array_mult/`
2. Open **Vivado**, TCL console:
```
cd C:/es3f1-labs/lab3
source lab3_vivado.tcl
```
3. Wait for bitstream (~15 min)
4. Open **Vitis Classic**, create platform from `lab3_wrapper.xsa`
5. Create **blank application** (not Hello World)
6. Import `lab3.c`, `platform.c`, `platform.h` into src/
7. Build, run, screenshot serial output showing SW cycles vs HW cycles

---

## What to send your teammate

- Lab 1: screenshot of serial output (matrix result + SW cycles)
- Lab 2: `lab2_synthesis_results.csv` (the table for the report)
- Lab 3: screenshot of serial output (SW cycles, HW cycles, speedup, correct match)
