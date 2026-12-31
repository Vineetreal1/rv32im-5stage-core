[rv32im-5-stage-pipelined-core-readme (3).md](https://github.com/user-attachments/files/37047795/rv32im-5-stage-pipelined-core-readme.3.md)
# RV32IM 5-Stage Pipelined RISC-V Processor Core

[![ISA](https://img.shields.io/badge/ISA-RV32IM_\(45_Instructions\)-1D4ED8?style=flat-square)](#5-isa-coverage--control-encodings) [![HDL](https://img.shields.io/badge/HDL-Synthesizable_Verilog--2001-0F766E?style=flat-square)](#4-module-hierarchy) [![Pipeline](https://img.shields.io/badge/Pipeline-5--Stage_Harvard-6D28D9?style=flat-square)](#2-pipeline-microarchitecture) [![Vivado](https://img.shields.io/badge/Vivado-v2025.2_%7C_xc7a12ti--csg325--1L-B45309?style=flat-square)](#8-synthesis-utilization--timing-analysis) [![Yosys](https://img.shields.io/badge/Yosys-synth__xilinx_%7C_0_Latches-047857?style=flat-square)](#8-synthesis-utilization--timing-analysis) [![Fmax](https://img.shields.io/badge/Est._Fmax-66.19_MHz_\(Post--Synth\)-DC2626?style=flat-square)](#timing-summary-vivado-v20252) [![License](https://img.shields.io/badge/License-MIT-334155?style=flat-square)](#9-author--license)

A synthesizable, latch-free **32-bit 5-stage pipelined RISC-V (`RV32IM`) processor core** implemented from scratch in Verilog-2001. The processor supports **45 user-level instructions** (37 `RV32I` + 8 `RV32M`), full hardware data forwarding, load-use stalling with source-register masking, static predict-not-taken branch resolution, same-cycle register file write-through bypass, and a hybrid **single-cycle combinational multiplier / 32-cycle iterative restoring divider**—verified across module-level and top-level testbenches and cross-synthesized using **AMD Vivado v2025.2** and **Yosys (`synth_xilinx`)**.

---

## Table of Contents

1. [Key Specifications](#1-key-specifications)
2. [Pipeline Microarchitecture](#2-pipeline-microarchitecture)
3. [Repository Structure](#3-repository-structure)
4. [Module Hierarchy](#4-module-hierarchy)
5. [ISA Coverage & Control Encodings](#5-isa-coverage--control-encodings)
6. [Hazard Detection, Forwarding & RV32M Unit](#6-hazard-detection-forwarding--rv32m-unit)
7. [Verification & Waveforms](#7-verification--waveforms)
8. [Synthesis, Utilization & Timing Analysis](#8-synthesis-utilization--timing-analysis)
9. [Author & License](#9-author--license)

---

## 1. Key Specifications

| Parameter | Implementation Specification |
| :--- | :--- |
| **Top-Level Module** | `riscv_core` (`rtl/riscv_core.v`) |
| **ISA** | `RV32I` base integer (37 user instructions) + `RV32M` multiply/divide (8 instructions) = **45 instructions** |
| **HDL Standard** | Synthesizable Verilog-2001 (zero inferred latches in both Vivado & Yosys) |
| **Pipeline Depth** | 5 stages: **IF -> ID -> EX -> MEM -> WB** separated by 4 inline synchronous pipeline registers |
| **Reset Architecture** | Synchronous, active-low `rst_n`; reset vector `32'h0000_0000` |
| **Register File** | `32 x 32-bit` GPR (`x0` hardwired to `32'd0`); 1 synchronous write port, 2 asynchronous read ports with internal WB-to-ID bypass |
| **Memory Architecture** | Direct Harvard `imem` & `dmem` (256 x 32-bit words each) with byte/halfword/word alignment in `dmem` |
| **Data Hazards** | Full EX/MEM (`2'b10`) & MEM/WB (`2'b01`) forwarding to EX; 1-cycle load-use stall bubble with opcode-aware `Rs1D`/`Rs2D` masking |
| **Control Hazards** | Static predict-not-taken; branches & jumps resolve in EX; taken redirect flushes `IF/ID` and `ID/EX` (2-cycle penalty) |
| **RV32M Execution** | **Multiply (`MUL*`):** single-cycle combinational 33x33 signed product (`4 x DSP48E1`) <br> **Divide/Rem (`DIV*`/`REM*`):** 32-cycle iterative restoring divider FSM with 1-cycle corner-case bypass |
| **Debug Interface** | Top-level observability ports: `debug_pc`, `debug_instr`, `debug_alu_res`, `debug_wb_data` (32-bit each) |
| **Synthesis Flow** | AMD Vivado v2025.2 (`xc7a12ticsg325-1L`, post-synthesis) & Yosys (`synth_xilinx`) |
| **Timing Closure** | **Met** at `16.000 ns` (`62.500 MHz`): `WNS = +0.893 ns`, `WHS = +0.132 ns`, est. **`Fmax ≈ 66.19 MHz`** |

---

## 2. Pipeline Microarchitecture

![RV32IM 5-Stage Pipeline Architecture](docs/architecture/rv32im_pipeline.png)

### Stage-by-Stage Breakdown

| Stage | Primary Modules | Key Operations |
| :--- | :--- | :--- |
| **1. IF (Fetch)** | `pc_reg`, `imem` | Generates `PCPlus4F = PCF + 4`, selects `PCNextF = PCSrcE ? PCTargetE : PCPlus4F`, updates `PCF` on `!StallF`, and fetches `InstrF`. |
| **2. ID (Decode)** | `control_unit`, `reg_file`, `imm_gen` | Slices `opcode`/`funct3`/`funct7`/`rs1`/`rs2`/`rd`, generates control & decode flags (`IsLuiD`, `IsAuipcD`, `IsJalrD`), reads `RD1D`/`RD2D` (with WB bypass), and sign-extends `ImmExtD`. |
| **3. EX (Execute)** | `alu`, `muldiv_unit`, `branch_unit` | Applies forwarding muxes (`FwdAE`, `FwdBE`), selects `SrcAE`/`SrcBE` (`LUI`/`AUIPC`/`ALUSrcE`), runs ALU or RV32M op (`ALUResultE = IsMulDivE ? MulDivResultE : ALUResultRawE`), evaluates `PCSrcE`, and computes `PCTargetE`. |
| **4. MEM (Memory)** | `dmem` | Performs byte/halfword/word loads and stores using `MemWriteM`, `funct3M`, `ALUResultM`, and `WriteDataM`, outputting `ReadDataM`. |
| **5. WB (Write-Back)** | Inline 3:1 Mux | Selects `ResultW` from `ALUResultW` (`2'b00`), `ReadDataW` (`2'b01`), or `PCPlus4W` (`2'b10`), driving `reg_file` on `posedge clk` when `RegWriteW = 1`. |

### Inline Pipeline Registers (`rtl/riscv_core.v`)

| Register | Clear / Flush Condition | Enable Condition | Reset / Flush Behavior |
| :--- | :--- | :--- | :--- |
| **IF / ID** | `!rst_n \|\| FlushD` | `!StallD` | Injects `NOP` (`InstrD <= 32'h0000_0013`), clears `PCD`, `PCPlus4D` |
| **ID / EX** | `!rst_n \|\| FlushE` | `!StallE` | Zeroes all EX control signals, register indices, operands, `PCE`, `ImmExtE`, `PCPlus4E` |
| **EX / MEM** | `!rst_n \|\| FlushM` | Always enabled | Zeroes MEM control signals, `RdM`, `ALUResultM`, `WriteDataM`, `PCPlus4M` |
| **MEM / WB** | `!rst_n` | Always enabled | Zeroes `RegWriteW_reg`, `ResultSrcW`, `RdW_reg`, `ALUResultW`, `ReadDataW`, `PCPlus4W` |

---

## 3. Repository Structure

```text
rv32im-5stage-core/
├── rtl/                                # Synthesizable Verilog-2001 core & submodules (11 files)
│   ├── riscv_core.v                    # Top-level 5-stage pipeline & inline pipeline registers
│   ├── pc_reg.v                        # 32-bit PC register (sync active-low rst_n, StallF)
│   ├── imem.v                          # Instruction memory (256 x 32-bit)
│   ├── control_unit.v                  # Main opcode decoder + ALU control decoder
│   ├── reg_file.v                      # 32 x 32-bit GPR with x0=0 & WB-to-ID bypass
│   ├── imm_gen.v                       # Sign/zero-extended immediate generator (I/S/B/U/J)
│   ├── alu.v                           # 32-bit RV32I ALU + ZeroE / LessE / LessUE flags
│   ├── muldiv_unit.v                   # RV32M combinational multiplier + 32-cyc restoring divider
│   ├── branch_unit.v                   # Branch/jump resolution (PCSrcE)
│   ├── dmem.v                          # Data memory (256 x 32-bit) with funct3M access width
│   └── hazard_unit.v                   # Forwarding mux control + stall/flush controller
├── tb/                                 # Module-level & top-level Verilog testbenches
│   ├── alu_tb.v                        # ALU operations & branch flag verification
│   ├── control_unittb.v                # Main decoder & ALU control verification
│   ├── dmem_tb.v                       # Data memory read/write & width verification
│   ├── hazard_unit_tb.v                # Forwarding, stall & flush logic verification
│   ├── imem_tb.v                       # Instruction memory fetch verification
│   ├── muldiv_unit_tb.v                # RV32M multiply, divide & edge-case verification
│   └── riscv_core_tb.v                 # Full 5-stage pipeline integration testbench
├── programs/                           # Machine-code hex test programs
│   └── program.hex                     # Main RV32IM test program
├── doc/
│   ├── architecture/                   # Pipeline microarchitecture diagrams
│   │   └── rv32im_pipeline.jpg         # 5-stage RV32IM datapath & control diagram
│   ├── waveform/                       # Simulation waveform screenshots
│   │   ├── alu_tb.png                  # ALU waveform capture
│   │   ├── control_unit_tb.png         # Control unit waveform capture
│   │   ├── dmem_tb.png                 # Data memory waveform capture
│   │   ├── hazard_unit_tb.png          # Hazard unit waveform capture
│   │   ├── imem_tb.png                 # Instruction memory waveform capture
│   │   ├── muldiv_unit_tb.png          # Mul/Div unit waveform capture
│   │   └── riscv_core_tb.png           # Top-level core waveform capture
│   └── reports/
│       └── synthesis_report.md         # Combined Vivado v2025.2 & Yosys synthesis report
├── .gitignore                          # Excludes Vivado build artifacts, logs & local test hex files
├── LICENSE                             # MIT License
└── README.md                           # Project documentation
```

---

## 4. Module Hierarchy

| File | Module Name | Instance in `riscv_core` | Responsibility |
| :--- | :--- | :--- | :--- |
| `rtl/riscv_core.v` | `riscv_core` | Top | Pipeline integration, 4 inter-stage registers, operand/forwarding/WB muxes, `PCTargetE`, `Rs1D_hu`/`Rs2D_hu` masking, debug ports |
| `rtl/pc_reg.v` | `pc_reg` | `pc` | Holds `PCF[31:0]`; resets to `32'h0000_0000` on `!rst_n`, freezes on `StallF` |
| `rtl/imem.v` | `imem` | `u_imem` | Supplies `InstrF[31:0]` indexed by `PCF` (`256 x 32-bit` words) |
| `rtl/control_unit.v` | `control_unit` | `cont_unit` | Decodes `opcode`, `funct3`, `funct7` into `RegWriteD`, `ResultSrcD`, `MemWriteD`, `JumpD`, `BranchD`, `ALUControlD`, `ALUSrcD`, `ImmSrcD`, `IsMulDivD` |
| `rtl/reg_file.v` | `reg_file` | `regfile` | `32 x 32-bit` register bank; sync reset & write, async reads with same-cycle WB forwarding, `x0` hardwired to `0` |
| `rtl/imm_gen.v` | `imm_gen` | `immgen` | Extracts and sign-extends `I`, `S`, `B`, `U`, `J` 32-bit immediates from `InstrD` |
| `rtl/alu.v` | `alu` | `alu_unit` | Executes 10 `RV32I` arithmetic/logic/shift ops; drives `ZeroE`, `LessE`, `LessUE` |
| `rtl/muldiv_unit.v` | `muldiv_unit` | `muldiv` | Executes all 8 `RV32M` ops directly on `FwdAE`/`FwdBE`; exposes `result`, `busy`, `done` |
| `rtl/branch_unit.v` | `branch_unit` | `branchunit` | Evaluates `BEQ`/`BNE`/`BLT`/`BGE`/`BLTU`/`BGEU` & jumps; outputs `PCSrcE = JumpE \| (BranchE & branch_taken)` |
| `rtl/dmem.v` | `dmem` | `u_dmem` | Data memory (`256 x 32-bit` words) handling `MemWriteM`, `funct3M`, `ALUResultM`, `WriteDataM` -> `ReadDataM` |
| `rtl/hazard_unit.v` | `hazard_unit` | `hazardunit` | Generates `ForwardAE`/`ForwardBE`, `StallF`/`StallD`/`StallE`, and `FlushD`/`FlushE`/`FlushM` |

---

## 5. ISA Coverage & Control Encodings

### Supported Instructions (45 Total)

| Category | Opcode (`[6:0]`) | Count | Instructions |
| :--- | :---: | :---: | :--- |
| **Upper Immediate** | `0110111` / `0010111` | 2 | `LUI`, `AUIPC` |
| **Unconditional Jumps** | `1101111` / `1100111` | 2 | `JAL`, `JALR` |
| **Conditional Branches** | `1100011` | 6 | `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU` |
| **Loads** | `0000011` | 5 | `LB`, `LH`, `LW`, `LBU`, `LHU` |
| **Stores** | `0100011` | 3 | `SB`, `SH`, `SW` |
| **I-Type ALU** | `0010011` | 9 | `ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI` |
| **R-Type ALU (`RV32I`)** | `0110011` (`funct7[0]=0`) | 10 | `ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND` |
| **Multiply/Divide (`RV32M`)** | `0110011` (`funct7=7'b0000001`) | 8 | `MUL`, `MULH`, `MULHSU`, `MULHU`, `DIV`, `DIVU`, `REM`, `REMU` |

> System/ordering instructions (`ECALL`, `EBREAK`, `FENCE`, `CSRR*`) are outside the user-level `RV32IM` scope and decode safely to NOP control defaults in `control_unit.v`.

### Exact RTL Control Encodings

| Signal | Encoding Map |
| :--- | :--- |
| **`ALUControlD[3:0]`** (`alu.v`) | `0000`: `ADD` · `0001`: `SUB` · `0010`: `AND` · `0011`: `OR` · `0100`: `XOR` · `0101`: `SLT` · `0110`: `SLTU` · `0111`: `SLL` · `1000`: `SRL` · `1001`: `SRA` |
| **`ImmSrcD[2:0]`** (`imm_gen.v`) | `000`: `I` · `001`: `S` · `010`: `B` · `011`: `U` · `100`: `J` |
| **`ResultSrcD[1:0]`** (`control_unit.v`) | `00`: `ALUResult` / `MulDivResult` · `01`: `ReadData` (Load) · `10`: `PCPlus4` (`JAL`/`JALR`) |
| **`ALUOp[1:0]`** (internal) | `00`: `ADD` (Load/Store/`JALR`/`LUI`/`AUIPC`) · `01`: `SUB` (Branch) · `10`: Decode via `funct3`/`funct7` |
| **`IsMulDivD`** | `(opcode == 7'b0110011) && (funct7 == 7'b0000001)` |
| **`muldiv_unit` `funct3E[2:0]`** | `000`: `MUL` · `001`: `MULH` · `010`: `MULHSU` · `011`: `MULHU` · `100`: `DIV` · `101`: `DIVU` · `110`: `REM` · `111`: `REMU` |

---

## 6. Hazard Detection, Forwarding & RV32M Unit

### Forwarding & Stall/Flush Logic (`rtl/hazard_unit.v`)

* **Forwarding Priority:** EX/MEM (`2'b10`) takes priority over MEM/WB (`2'b01`), falling back to ID/EX (`2'b00`). Writes targeting `x0` (`Rd == 5'd0`) are suppressed so `x0` is never forwarded.
* **Operand & Target Selection:** `LUI` forces `SrcAE` to zero, `AUIPC` selects `PCE`, and other operations use the forwarded `rs1` operand; `SrcBE` selects between the sign-extended immediate and forwarded `rs2`; `JALR` masks bit 0 of the computed target address (`32'hFFFF_FFFE`).
* **Load-Use Hazard Detection:** Asserts a load-use stall when the EX-stage instruction is a load (`ResultSrcE == 2'b01`), `RdE != 5'd0`, and the masked decode source registers (`Rs1D_hu`, `Rs2D_hu`) match `RdE`. `Rs1D_hu` masks out `LUI`, `AUIPC`, and `JAL`, while `Rs2D_hu` is enabled only for `R-type`, `STORE`, and `BRANCH`.
* **Stall & Flush Behavior:** Load-use stalls hold `IF` and `ID` while flushing `EX`. A taken branch/jump (`PCSrcE`) flushes `IF/ID` and `ID/EX`. When `muldiv_busy` is asserted, `IF`, `ID`, and `EX` stall together and `EX/MEM` is flushed (`FlushM`) so in-flight results do not commit early.
* **Register File Bypass:** `reg_file.v` provides combinational same-cycle WB-to-ID write-through forwarding while keeping `x0` hardwired to zero.

### Hybrid RV32M Execution Unit (`rtl/muldiv_unit.v`)

The multiplier/divider taps the forwarded EX operands directly (bypassing the `LUI`/`AUIPC`/`ALUSrcE` operand muxes):

* **Multiplication (`MUL`, `MULH`, `MULHSU`, `MULHU`):** Single-cycle combinational signed 33x33 -> 66-bit product mapped to **4 `DSP48E1` slices** by both Vivado and Yosys. `MUL` returns the lower 32 bits; `MULH*` returns bits `[63:32]`.
* **Division & Remainder (`DIV`, `DIVU`, `REM`, `REMU`):** 32-cycle iterative unsigned restoring divider FSM (`IDLE` -> `RUN` -> `DONE`) with pre-negation to magnitude and post-loop sign restoration (remainder preserves the sign of the dividend).
* **Pipeline Handshake:** `busy` asserts immediately on launch and remains high across all 32 iterations, freezing the pipeline until `DONE` releases `EX/MEM` to latch the quotient or remainder.

| Special Corner Case | Trigger Condition | Cycles | Output (`result`) |
| :--- | :--- | :---: | :--- |
| **Divide by zero** | `DIV`/`DIVU`, divisor is `0` | 1 | `32'hFFFF_FFFF` |
| **Remainder by zero** | `REM`/`REMU`, divisor is `0` | 1 | Dividend (`SrcAE`) |
| **Signed overflow** | `DIV`, `-2^31 / -1` | 1 | `32'h8000_0000` |
| **Signed overflow rem** | `REM`, `-2^31 % -1` | 1 | `32'h0000_0000` |

---

## 7. Verification & Waveforms

Each module was verified individually before full-core integration in **Vivado XSim**, with captured waveform screenshots stored in [`doc/waveform/`](doc/waveform/).

| Testbench | Waveform | Verified Behavior |
| :--- | :--- | :--- |
| `tb/alu_tb.v` | [`doc/waveform/alu_tb.png`](doc/waveform/alu_tb.png) | Arithmetic, bitwise, shift operations, and `ZeroE`/`LessE`/`LessUE` branch flags |
| `tb/control_unittb.v` | [`doc/waveform/control_unit_tb.png`](doc/waveform/control_unit_tb.png) | Opcode decoding, `ALUControlD`, `ImmSrcD`, `ResultSrcD`, and `IsMulDivD` |
| `tb/dmem_tb.v` | [`doc/waveform/dmem_tb.png`](doc/waveform/dmem_tb.png) | Synchronous writes, reads, and `funct3M` width handling |
| `tb/hazard_unit_tb.v` | [`doc/waveform/hazard_unit_tb.png`](doc/waveform/hazard_unit_tb.png) | EX/MEM & MEM/WB forwarding priority, load-use stalls, branch flushes, and `muldiv_busy` gating |
| `tb/imem_tb.v` | [`doc/waveform/imem_tb.png`](doc/waveform/imem_tb.png) | Instruction fetch sequencing from `programs/program.hex` |
| `tb/muldiv_unit_tb.v` | [`doc/waveform/muldiv_unit_tb.png`](doc/waveform/muldiv_unit_tb.png) | Signed/unsigned products, 32-cycle restoring division, divide-by-zero, and overflow |
| `tb/riscv_core_tb.v` | [`doc/waveform/riscv_core_tb.png`](doc/waveform/riscv_core_tb.png) | End-to-end 5-stage execution, hazard recovery, and debug port outputs |

---

## 8. Synthesis, Utilization & Timing Analysis

The design was cross-synthesized using **AMD Vivado v2025.2** (target `xc7a12ticsg325-1L`, speed grade `-1L`, post-synthesis / pre-implementation) and **Yosys (`synth_xilinx`)**. The full consolidated report is available at [`doc/reports/synthesis_report.md`](doc/reports/synthesis_report.md).

### Vivado vs. Yosys Resource Comparison

| Resource / Primitive | Vivado v2025.2 | Yosys (`synth_xilinx`) | Notes |
| :--- | :---: | :---: | :--- |
| **Total Cells / Primitives** | — | **6,491** | Raw Yosys netlist cell count |
| **Slice LUTs (Combined)** | **2,058** (`25.73%` of 8,000) | **2,200+** | Vivado raw LUT sum = `2,171` before LUT combining |
| **Flip-Flops (Registers)** | **1,666** (`10.41%` of 16,000) | **1,659** | Vivado: `1,662 FDRE` + `4 FDSE`; Yosys: `1,659 FDRE` |
| **Inferred Latches** | **0** | **0** | Clean synchronous RTL in both toolchains |
| **DSP48E1 Slices** | **4** (`10.00%` of 40) | **4** | Combinational `33 x 33` multiplier in `muldiv_unit` |
| **CARRY4 Blocks** | **109** | **101** | ALU, `PC+4`, and multiplier partial-product chains |
| **Distributed RAM (`RAM256X1S`)** | **0** | **32** | Vivado mapped arrays to FFs/LUTs (`LUT as Memory` = `0`) |
| **Block RAM (`RAMB36`/`RAMB18`)** | **0** (`0.00%` of 20) | **0** | Standalone `imem`/`dmem` baseline |
| **MUXF7 / MUXF8** | **279** / **128** | — | `3.82%` / `3.51%` utilization (`38` unique control sets) |
| **Clock Buffers (`BUFG`)** | **1** (`3.13%` of 32) | — | Single global clock domain (`clk`) |
| **Bonded IOB (`IBUF` / `OBUF`)** | **294** (`66` / `228`) | — | `196.00%` of `xc7a12ti` IOBs (exposed debug ports on small package) |

**Vivado Pre-Combining LUT Breakdown:** `LUT6`: `1,178` *(Yosys: `912`)* · `LUT5`: `357` *(Yosys: `453`)* · `LUT2`: `317` · `LUT4`: `158` · `LUT1`: `101` · `LUT3`: `60` (**Raw total: `2,171`** -> **`2,058`** combined).

### Timing Summary (Vivado v2025.2)

Constraint: `clk` period **`16.000 ns`** (`62.500 MHz`, waveform `{0.000 8.000}`), multi-corner Slow/Fast analysis — **all user-specified timing constraints MET**.

| Check | Worst Slack (ns) | Total Violation (ns) | Failing / Total Endpoints |
| :--- | :---: | :---: | :---: |
| **Setup (`WNS` / `TNS`)** | **+0.893** | `0.000` | `0 / 3,447` |
| **Hold (`WHS` / `THS`)** | **+0.132** | `0.000` | `0 / 3,447` |
| **Pulse Width (`WPWS` / `TPWS`)** | **+7.500** | `0.000` | `0 / 1,667` |

* **Estimated Minimum Period:** `16.000 - 0.893 = 15.107 ns`
* **Estimated Post-Synthesis `Fmax`:** **`~66.19 MHz`** *(pre-place-and-route)*

### Critical Path Analysis

* **Worst Setup Path (`WNS = +0.893 ns`):** `RegWriteW_reg_reg/C` (`FDRE`) -> `ALUResultM_reg[27]/D` (`FDRE`) — `14.970 ns` delay (`9.171 ns` logic / `5.799 ns` route), **20 logic levels** (`LUT6=4`, `DSP48E1=2`, `LUT2=1`, `CARRY4=11`, `LUT5=2`), `-0.145 ns` skew. Driven by WB forwarding -> EX operand mux (`FwdAE`) -> cascaded `DSP48E1` multiplier -> 11-deep `CARRY4` adder chain.
* **Worst Hold Path (`WHS = +0.132 ns`):** `ALUResultW_reg[0]/C` -> `regfile/rf_reg[10][0]/D` — `0.376 ns` (`1` logic level, `LUT5`).
* **Pulse Width Checks:** `BUFG/I` min period `2.155 ns` (slack `+13.845 ns`); `FDRE/C` min low/high pulse `0.500 ns` vs. `8.000 ns` actual (slack `+7.500 ns`).
* **`check_timing`:** `0` clock, loop, latch-loop, or unconstrained-internal-endpoint violations; `65` `no_input_delay` and `196` `no_output_delay` flags (no I/O delay `.xdc` applied yet).

---

## 9. Author & License

**Vineet Kumar Singh** — B.Tech, Electrical & Electronics Engineering, IIT Patna\
GitHub: [@Vineetreal1](https://github.com/Vineetreal1)

Released under the **MIT License** — see [`LICENSE`](LICENSE) for details.
