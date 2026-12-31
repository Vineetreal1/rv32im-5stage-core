# Synthesis, Utilization & Timing Report — `riscv_core`

**Design:** Standalone 5-Stage Pipelined RV32IM Processor (`riscv_core`)  
**Target Architecture:** Xilinx Artix-7 (`xc7a12ticsg325-1L`, Speed Grade `-1L`)  
**Design State:** Synthesized (Post-Synthesis, Pre-Implementation)  
**Synthesis Tools:** AMD Vivado v2025.2 (win64, Build 6299465) & Yosys (`synth_xilinx`)  
**Report Date:** December 30, 2026

---

## 1. Tool-to-Tool Resource Comparison (Vivado vs. Yosys)

| Resource / Primitive | Vivado v2025.2 | Yosys (`synth_xilinx`) | Notes |
| :--- | :---: | :---: | :--- |
| **Total Cells / Primitives** | — | **6,491** | Raw netlist cell count |
| **Slice LUTs (Combined)** | **2,058** (25.73% of 8,000) | **2,200+** | Vivado raw LUT sum = 2,171 (adjusted after LUT combining) |
| **Flip-Flops (Total Registers)** | **1,666** (10.41% of 16,000) | **1,659** | Vivado: 1,662 `FDRE` + 4 `FDSE`; Yosys: 1,659 `FDRE` |
| **Latches** | **0** | **0** | Clean synchronous design in both tools |
| **DSP48E1 Slices** | **4** (10.00% of 40) | **4** | Mapped to RV32M `muldiv_unit` multiplier |
| **CARRY4 Blocks** | **109** | **101** | Fast ripple-carry chains (ALU / PC+4 / adder logic) |
| **Distributed RAM (`RAM256X1S`)** | **0** | **32** | Vivado mapped memory to LUTs/registers (`LUT as Memory` = 0) |
| **Block RAM (`RAMB36`/`RAMB18`)** | **0** (0.00% of 20) | **0** | Standalone `imem`/`dmem` baseline |
| **F7 / F8 Muxes** | **279** `MUXF7` / **128** `MUXF8` | — | Register file read multiplexing |
| **Clock Buffers (`BUFG`)** | **1** (3.13% of 32) | — | Single global clock domain (`clk`) |
| **Bonded IOB (`IBUF` + `OBUF`)** | **294** (`66` in + `228` out) | — | 196.00% of `xc7a12ti` IOBs (see Section 5 notes) |

### Vivado LUT Breakdown (Pre-Combining Raw Primitives)

| Primitive | Count |
| :--- | :---: |
| `LUT6` | 1,178 *(Yosys: 912)* |
| `LUT5` | 357 *(Yosys: 453)* |
| `LUT2` | 317 |
| `LUT4` | 158 |
| `LUT1` | 101 |
| `LUT3` | 60 |
| **Raw LUT Total** | **2,171** *(2,058 after LUT combining)* |

---

## 2. Vivado Slice Logic & Register Details

| Site Type | Used | Available (`xc7a12ticsg325-1L`) | Util % |
| :--- | :---: | :---: | :---: |
| Slice LUTs (Logic) | 2,058 | 8,000 | 25.73% |
| Slice LUTs (Memory) | 0 | 5,000 | 0.00% |
| Slice Registers (Flip-Flops) | 1,666 | 16,000 | 10.41% |
| Slice Registers (Latches) | 0 | 16,000 | 0.00% |
| F7 Muxes | 279 | 7,300 | 3.82% |
| F8 Muxes | 128 | 3,650 | 3.51% |
| Unique Control Sets | 38 | 3,650 | 1.04% |

**Register Type Breakdown:**
* `FDRE` (Clock Enable + Sync Reset): **1,662**
* `FDSE` (Clock Enable + Sync Set): **4**
* Asynchronous resets/sets: **0**

---

## 3. Vivado Timing Summary (`clk`)

* **Clock Period:** `16.000 ns` (`62.500 MHz`, waveform `{0.000 8.000}`)
* **Status:** **All user-specified timing constraints are MET** (Slow & Fast multi-corner analysis)

| Metric | Worst Slack (ns) | Total Violation (ns) | Failing Endpoints | Total Endpoints |
| :--- | :---: | :---: | :---: | :---: |
| **Setup (`WNS` / `TNS`)** | **+0.893** | 0.000 | 0 | 3,447 |
| **Hold (`WHS` / `THS`)** | **+0.132** | 0.000 | 0 | 3,447 |
| **Pulse Width (`WPWS` / `TPWS`)** | **+7.500** | 0.000 | 0 | 1,667 |

* **Estimated Minimum Period:** `16.000 - 0.893 = 15.107 ns`
* **Estimated Max Frequency (`Fmax`):** **~66.19 MHz** *(pre-place-and-route estimate)*

---

## 4. Critical Path Analysis (Vivado Slow Corner)

### Worst Setup Path (`WNS = +0.893 ns`)
* **Startpoint:** `RegWriteW_reg_reg/C` (`FDRE`, rising edge)
* **Endpoint:** `ALUResultM_reg[27]/D` (`FDRE`, rising edge)
* **Requirement:** `16.000 ns` (`clk` rise → `clk` rise)
* **Data Path Delay:** `14.970 ns` — Logic: `9.171 ns` (61.26%), Route: `5.799 ns` (38.74%)
* **Logic Levels:** **20** (`LUT6=4`, `DSP48E1=2`, `LUT2=1`, `CARRY4=11`, `LUT5=2`)
* **Clock Path Skew:** `-0.145 ns` (`Clock Uncertainty = 0.035 ns`, `CPR = 0.178 ns`)
* **Path Summary:** Writeback forwarding signal (`RegWriteW_reg`) → EX operand forwarding muxes (`FwdAE`) → cascaded 32×32 combinational multiplier (`DSP48E1` → `PCOUT` → `PCIN`) → partial-product `CARRY4` adder chain → `mul_prod__3[59]` → `ALUResultM_reg[27]`.

### Worst Hold Path (`WHS = +0.132 ns`)
* **Startpoint:** `ALUResultW_reg[0]/C` (`FDRE`)
* **Endpoint:** `regfile/rf_reg[10][0]/D` (`FDRE`)
* **Data Path Delay:** `0.376 ns` — Logic: `0.245 ns` (65.14%), Route: `0.131 ns` (34.86%), `1` logic level (`LUT5`).

### Pulse Width Checks
* **Min Period (`BUFG/I`):** Required `2.155 ns`, Actual `16.000 ns` (Slack `+13.845 ns`)
* **Low / High Pulse Width (`FDRE/C`):** Required `0.500 ns`, Actual `8.000 ns` (Slack `+7.500 ns`)

---

## 5. `check_timing` & Engineering Observations

| Check | Status |
| :--- | :---: |
| `no_clock` / `constant_clock` / `multiple_clock` | **0** (Pass) |
| `pulse_width_clock` / `generated_clocks` | **0** (Pass) |
| `unconstrained_internal_endpoints` | **0** (Pass) |
| `loops` / `latch_loops` | **0** (Pass) |
| `partial_input_delay` / `partial_output_delay` | **0** (Pass) |
| `no_input_delay` | **65** ports (High — no I/O delay constraint set) |
| `no_output_delay` | **196** ports (High — no I/O delay constraint set) |

### Key Takeaways
1. **Strong Tool Agreement:** Both Vivado (`1,666` FFs, `4` DSPs, `109` `CARRY4`, `0` latches) and Yosys (`1,659` FFs, `4` DSPs, `101` `CARRY4`, `0` latches) converge closely on flip-flops, DSP usage, and carry logic.
2. **IO Over-Utilization (`294 / 150` IOBs = 196%):** Exposed debug output ports (`debug_pc`, `debug_instr`, `debug_alu_res`, `debug_wb_data`) push the raw pin count above `xc7a12ticsg325-1L`'s 150 IOBs. Before full place-and-route on hardware, either wrap the core with a top-level board module / UART / ILA or target a larger package.
3. **Frequency Bottleneck:** The critical path runs straight through the WB-to-EX forwarding mux into the combinational `DSP48E1` cascade and 11-deep `CARRY4` chain inside `muldiv_unit`. Pipelining the multiplier (1–2 stages) would significantly raise `Fmax` above `66.19 MHz`.
4. **Add I/O Timing Constraints (Optional):** Define `set_input_delay` / `set_output_delay` in your `.xdc` file to clear the 65 input / 196 output `check_timing` warnings.
