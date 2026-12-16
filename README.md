# CRC-16 Error Detection Core

**A portable bit-serial digital core, from SystemVerilog RTL to FPGA implementation and SKY130 ASIC physical layout.**

![SystemVerilog](https://img.shields.io/badge/RTL-SystemVerilog-2563eb)
![CRC](https://img.shields.io/badge/CRC-16%2FIBM--3740-475569)
![Verification](https://img.shields.io/badge/RTL%20tests-8172%20passed-238636)
![Target](https://img.shields.io/badge/Target%20clock-10%20MHz-2563eb)
![ASIC](https://img.shields.io/badge/ASIC-SKY130A-7c3aed)
![FPGA](https://img.shields.io/badge/FPGA-Cyclone%20V-0891b2)
![Baseline](https://img.shields.io/badge/Baseline-v1.0--fpga-475569)

*Tugas Besar Aplikasi Sistem Digital (Apsisdig) — Theme 02 | S1 Teknik Komputer, Telkom University*

[Specification](docs/specification.md) · [ASIC implementation](docs/asic_implementation.md) · [FPGA implementation](docs/fpga_implementation.md) · [Verification evidence](docs/evidence/) · [FPGA reports](fpga/reports/)

> **Development status:** RTL verification, ASIC physical implementation, FPGA compilation, simulation, timing analysis and preliminary power estimation are complete. Physical FPGA testing, independent verification and final academic deliverables remain pending. The frozen engineering baseline is [`v1.0-fpga`](../../tree/v1.0-fpga).

## Project overview

This project implements a fixed-length CRC-16 packet integrity checker with an internal error-injection mechanism. It generates a checksum for an 8-bit payload, constructs a 24-bit frame, applies a configurable error mask, recalculates the CRC of the received payload, and compares it against the received CRC.

A single bit-serial CRC engine is reused for generation and verification to prioritize hardware simplicity and area efficiency. A six-state controller coordinates the datapath. The original four RTL modules are unchanged between the standalone ASIC and FPGA implementations.

The project demonstrates digital hardware design, functional verification, FPGA prototyping and an open-source RTL-to-GDSII flow. It is an error-detection core, not a complete network interface, error-correction system or cryptographic authentication mechanism.

## Results at a glance

| RTL verification | ASIC implementation | FPGA implementation |
|:---|:---|:---|
| **8,172 / 8,172** comprehensive tests passed | **160 × 160 µm** die boundary | **43 ALMs** standalone core |
| 6/6 FSM states; 9/9 normal transitions | **0** reported DRC and antenna violations; clean LVS | **104 ALMs** complete board demonstration |
| Verilator lint passed | 8,172 functional GLS cases passed | 6/6 demonstration modes passed in simulation |
| 18-cycle transaction latency | 147.65 MHz estimated internal Fmax | 166.31 MHz estimated standalone internal Fmax |

All implementations target **10 MHz**, with a core processing latency of **1.8 µs** and a maximum calculated sustained payload throughput of **4 Mbps**. Frequency and power results are implementation-tool estimates, not measurements of physical hardware.

## System specification

| Parameter | Value |
|---|---|
| CRC variant | CRC-16/IBM-3740 (CCITT-FALSE) |
| Generator polynomial | x¹⁶ + x¹² + x⁵ + 1 (`0x1021`, leading term implicit) |
| Initial remainder | `0xFFFF` |
| RefIn / RefOut | False / False |
| Final XOR | `0x0000` |
| Bit order | MSB first |
| Payload / CRC / frame | 8 / 16 / 24 bits |
| Error mask | 24 bits, XOR-based injection |
| Architecture | One shared bit-serial engine |
| Control | Six-state FSM |
| Core reset | Synchronous, active-high |
| Target clock / period | 10 MHz / 100 ns |
| Transaction latency | 18 cycles (1.8 µs) |
| Initiation interval | 20 cycles (2 µs) |
| Maximum sustained transaction rate | 500,000 transactions/s |
| Maximum sustained payload throughput | 4 Mbps |
| Core interface | 35 input bits, 3 output bits |

## Architecture

```mermaid
flowchart TD
    I[Payload and error mask] --> D[crc_datapath]
    C[crc_controller - six-state FSM] -->|Control| D
    D -->|Selected payload bit| E[crc_engine - 16-bit CRC register]
    E -->|CRC remainder| D
    D --> F[Frame assembly and XOR injection]
    F --> V[Received payload and CRC]
    V --> D
    D --> R[CRC comparison]
    R --> O[Error result]
    C --> S[Busy and done]
```

The diagram is a functional abstraction; the frame and verification operations share the datapath and CRC engine rather than representing separate processing engines.

### RTL hierarchy

```text
crc_core
├── crc_controller     Transaction sequencing and control
└── crc_datapath       Payload, mask, frame operations and comparison
    └── crc_engine     Bit-serial CRC calculation
```

| Module | Responsibility |
|---|---|
| [`crc_core.sv`](src/crc_core.sv) | Portable top-level interface and integration |
| [`crc_controller.sv`](src/crc_controller.sv) | State transitions, bit sequencing and transaction control |
| [`crc_datapath.sv`](src/crc_datapath.sv) | Data storage, frame construction, injection and comparison |
| [`crc_engine.sv`](src/crc_engine.sv) | Shift-register CRC recurrence and polynomial feedback |

### Core interface

| Signal | Direction | Width | Function |
|---|---|---:|---|
| `clk` | Input | 1 | System clock |
| `rst` | Input | 1 | Synchronous reset |
| `start` | Input | 1 | Request a transaction while idle |
| `data_in` | Input | 8 | Original payload |
| `error_mask` | Input | 24 | Frame corruption mask |
| `busy` | Output | 1 | Transaction in progress |
| `done` | Output | 1 | One-cycle completion indication |
| `error` | Output | 1 | CRC mismatch result |

### Transaction flow

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> IDLE: No start
    IDLE --> GENERATE: Accept start
    GENERATE --> GENERATE: More bits
    GENERATE --> INJECT: Last original bit
    INJECT --> VERIFY: Capture and reinitialize
    VERIFY --> VERIFY: More bits
    VERIFY --> COMPARE: Last received bit
    COMPARE --> DONE: Latch result
    DONE --> IDLE
```

Reset returns the core to IDLE from any state. Inputs are captured at transaction acceptance. The engine processes eight generation bits, is reinitialized during injection, and processes eight verification bits before comparison.

| Rising edge | Operation |
|---|---|
| E0 | Accept start and capture inputs |
| E1–E8 | Generate CRC from original payload |
| E9 | Capture corrupted frame information and reinitialize CRC |
| E10–E17 | Recalculate CRC from received payload |
| E18 | Compare and assert done |
| E19 | Return to IDLE |
| E20 | Earliest next accepted transaction |

## CRC and error injection example

```text
Original payload       : A5
Generated CRC          : 04BF
Transmitted frame      : A504BF
Error mask             : 010000
Received frame         : A404BF
Recalculated CRC of A4 : 149E
Received CRC           : 04BF
Error detected         : 1
```

The error mask is applied using a bitwise XOR across all 24 frame bits. A one in the mask flips the corresponding bit. A zero leaves it unchanged.

The core detects corruption by comparing the recalculated CRC against the received CRC. Some nonzero masks transform a valid frame into another valid frame and are intentionally undetectable. The demonstration includes this case to illustrate the limits of CRC rather than implying perfect detection.

## Functional verification

The independent Python golden model uses the CRC-16 polynomial with the specified initialization. Self-checking SystemVerilog testbenches compare actual results against expected results.

| Test category | Cases |
|---|---:|
| Clean frames (all payload values) | 256 |
| Single-bit errors (all 24 positions for every payload) | 6,144 |
| Double-bit errors (reference payload) | 276 |
| Contiguous all-one burst masks, lengths 3–16 | 217 |
| Nonzero undetectable masks | 255 |
| Random masks | 1,024 |
| **Total** | **8,172** |

All 8,172 RTL cases and all 8,172 ASIC functional gate-level cases passed their expected-result checks. The RTL campaign also exercised all six FSM states, nine normal state transitions and reset from all six states. Passing expected undetectable cases does not mean the CRC detects every possible corruption.

### Integrated FPGA simulation

![Integrated FPGA simulation waveform](fpga/reports/top_questa_waveform_full.png)

*Archived Questa simulation of the board wrapper and vendor PLL model, including error-mode transactions and reset behavior. The simulation uses a reduced debounce parameter; it is not a physical board measurement.*

Additional evidence: [Icarus wrapper simulation](fpga/reports/demo_iverilog.log), [Questa wrapper simulation](fpga/reports/demo_questa.log), [integrated simulation log](fpga/reports/top_questa.log), [PLL waveform](fpga/reports/top_questa_waveform_pll.png), [reset waveform](fpga/reports/top_questa_waveform_reset.png).

## ASIC implementation — SKY130A

The portable core was hardened using LibreLane, Yosys, OpenROAD and the SKY130 high-density standard-cell library (`sky130_fd_sc_hd`). The implementation uses the original RTL without FPGA-specific primitives.

```mermaid
flowchart LR
    A[RTL] --> B[Synthesis]
    B --> C[Floorplan and PDN]
    C --> D[Placement]
    D --> E[CTS]
    E --> F[Routing]
    F --> G[Extraction and STA]
    G --> H[GDSII and verification]
```

### Final physical layout

![Final SKY130 ASIC layout](docs/evidence/asic_final/layout_full.png)

*Selected Run 07 (`CRC_160_BUFFEROPT`), 160 µm × 160 µm die boundary.*

[Cell detail](docs/evidence/asic_final/layout_cell_detail.png) · [Routing detail](docs/evidence/asic_final/layout_routing_detail.png) · [GDSII artifact](docs/evidence/asic_final/crc_core.gds) · [Final ASIC evidence](docs/evidence/asic_final/)

### Physical implementation results

| Metric | Final result |
|---|---:|
| Die area | 25,600 µm² |
| Core area | 20,206.9 µm² |
| Standard-cell area | 5,426.45 µm² |
| Reported standard cells | 741 |
| Flip-flops | 74 |
| Reported core utilization | 26.85% |
| Routed wirelength | 10,588 µm |
| Vias | 2,804 |
| Estimated total power | 84.3129 µW |
| DRC / LVS / antenna | 0 violations / clean / 0 violations |
| Setup and hold timing | Met at 10 MHz across nine analyzed corners |
| Remaining electrical violations | 22 slew, 1 clock-root fanout |

### Optimization experiments

Ten implementation configurations were evaluated without modifying the core RTL. Run 07 was selected after die-size and buffer-selection refinements. Subsequent experiments did not further reduce the remaining slew count.

| Metric | Initial baseline | Selected Run 07 | Reduction |
|---|---:|---:|---:|
| Die area | 40,000 µm² | 25,600 µm² | 36.00% |
| Core area | 33,344.5 µm² | 20,206.9 µm² | 39.40% |
| Standard-cell area | 5,642.91 µm² | 5,426.45 µm² | 3.84% |
| Routed wirelength | 11,941 µm | 10,588 µm | 11.33% |
| Estimated power | 85.0308 µW | 84.3129 µW | 0.84% |
| Slew violations | 64 | 22 | 65.63% |

See the [ASIC implementation report](docs/asic_implementation.md), [optimization log](docs/evidence/asic_final/asic_optimization_comparison.log), [STA summary](docs/evidence/asic_final/sta_summary.rpt) and [GLS results](docs/evidence/asic_final/gls_simulation.log).

## FPGA implementation — Cyclone V

Target: **Terasic DE1-SoC**, device `5CSEMA5F31C6`, Quartus Prime Lite `25.1std.0` Build 1129. The actual board model and hardware operation remain to be confirmed during physical validation.

Two independent Quartus projects are maintained:

| Project | Purpose | Top-level entity |
|---|---|---|
| [`crc16_fpga`](fpga/quartus/) | Board demonstration with PLL and human-operated I/O | `crc_fpga_top` |
| [`crc16_benchmark`](fpga/benchmark/) | Unrestricted standalone core for ASIC comparison | `crc_core` |

```mermaid
flowchart TD
    REF[50 MHz reference] --> PLL[PLL - 10 MHz]
    RESET[Reset button] --> PLL
    PLL --> RS[Reset synchronizer]
    PLL --> CORE[Portable CRC core]
    RS --> CORE
    SW[Payload switches] --> SYNC[Two-stage synchronizers]
    KEY[Control buttons] --> BTN[Synchronization and debounce]
    BTN --> MODE[Six error modes and start control]
    SYNC --> CORE
    MODE --> CORE
    CORE --> LED[Busy and retained result LEDs]
    SYNC --> HEX[Hexadecimal displays]
    MODE --> HEX
```

The demonstration adds a 50-to-10 MHz PLL, synchronized reset release, two-stage input synchronizers, 10 ms button debounce, mode selection and retained visual results. The vendor-specific IP remains outside the portable core.

### Board controls

| Interface | Function |
|---|---|
| `SW[7:0]` | Payload input |
| `KEY[0]` | System and PLL reset |
| `KEY[1]` | Start transaction |
| `KEY[2]` / `KEY[3]` | Previous / next error mode |
| `LEDR[0]` | Raw busy indication |
| `LEDR[1]` | Retained done indicator |
| `LEDR[2]` | Retained error result |
| `HEX0` / `HEX1` | Lower / upper payload digit |
| `HEX2` | Selected error mode |

### Demonstration cases

For payload `0xA5`, the expected result is:

| Mode | Mask | Received frame | Expected error |
|---:|---|---|:---:|
| 0 | `000000` | `A504BF` | 0 |
| 1 | `010000` | `A404BF` | 1 |
| 2 | `000001` | `A504BE` | 1 |
| 3 | `010001` | `A404BE` | 1 |
| 4 | `00FFFF` | `A5FB40` | 1 |
| 5 | `011021` | `A4149E` | 0 |

Mode 5 deliberately applies a nonzero multiple of the generator polynomial, producing another valid codeword. All six expected results were verified in simulation. Hardware results must be recorded separately.

### Programming the demonstration

1. Confirm the actual board and FPGA device match the target and pin assignments.
2. Open Quartus Programmer, select the correct USB-Blaster hardware and JTAG chain.
3. Load the [final board-specific SOF](fpga/reports/final/crc_fpga_top.sof), enable Program/Configure and program the intended FPGA device.
4. Reset, set switches to `0xA5`, select each mode and press Start. Compare the retained LEDs against the expected results above.
5. Record actual results, reset behavior, repeated transactions and hardware evidence.

Keep the payload switches stable before starting a transaction. The busy pulse is approximately 1.9 µs and is too brief for reliable visual observation. The done and error LEDs retain the previous transaction result until a new start or reset.

**Do not program the standalone benchmark SOF:** its data pins were automatically allocated for analysis, not mapped to the board peripherals.

## FPGA vs. ASIC comparison

The primary comparison uses the standalone FPGA and ASIC implementations of the same core. The demonstration system is shown separately to distinguish the added board-interface hardware.

| Metric | ASIC core | Standalone FPGA | FPGA demonstration |
|---|---:|---:|---:|
| Technology | SKY130A | Cyclone V | Cyclone V |
| Operating target | 10 MHz | 10 MHz | 10 MHz |
| Internal Fmax estimate | 147.65 MHz | 166.31 MHz | 236.24 MHz |
| Minimum effective internal period | 6.773 ns | 6.013 ns | 4.233 ns |
| Worst internal setup slack | 93.227 ns | 93.987 ns | 95.767 ns |
| Worst reported hold slack | 0.112 ns | 0.172 ns | 0.161 ns |
| Setup / hold TNS | 0 / 0 ns | 0 / 0 ns | 0 / 0 ns |
| Standard cells | 741 | — | — |
| ALMs | — | 43 | 104 |
| Registers | 74 | 84 | 162 |
| RAM / DSP blocks | — | 0 / 0 | 0 / 0 |
| PLLs | — | 0 | 1 |
| Core transaction latency | 18 cycles | 18 cycles | 18 cycles |
| Core payload throughput | 4 Mbps | 4 Mbps | 4 Mbps |
| Estimated total power | 0.0843129 mW | 422.24 mW | 437.63 mW |

The Fmax values are internal timing estimates. The native standalone Quartus report also gives 35.01 MHz under its original timing scope, which is consistent with the overall worst setup slack of 71.440 ns and the benchmark's external delay assumptions. These metrics are not interchangeable and are not measured maximum clock frequencies.

ALMs and standard cells are different resource units. The FPGA total thermal power includes device-level static and I/O power; the ASIC result represents a dedicated circuit. The estimates have different activity and device assumptions, so their ratio is not a direct measure of CRC energy efficiency.

### Power breakdown

| FPGA thermal power component | Standalone | Demonstration |
|---|---:|---:|
| Core dynamic | 0.14 mW | 10.67 mW |
| Core static | 411.24 mW | 415.11 mW |
| I/O thermal | 10.86 mW | 11.85 mW |
| Total | 422.24 mW | 437.63 mW |

Both FPGA estimates use vectorless activity estimation with low confidence. Default input activity was 12.5% for the standalone design and 10 transitions/s for the board demonstration. The PLL hierarchy is attributed 10.58 mW in the demonstration report. HPS power was not established.

Raw FPGA evidence: [standalone timing](fpga/reports/benchmark/internal_timing.log) · [standalone power](fpga/reports/benchmark/crc16_benchmark.pow.rpt) · [board timing](fpga/reports/final/crc_fpga_top.sta.summary) · [board power](fpga/reports/final/crc_fpga_top.pow.rpt).

## Repository structure

```text
crc16-core/
├── src/                         Portable SystemVerilog core
├── tb/                          Testbenches and Python golden model
├── scripts/                     ASIC analysis and verification utilities
├── librelane/                   ASIC configuration and experiment evidence
├── fpga/
│   ├── rtl/                     Board-specific wrappers
│   ├── constraints/             Board timing constraints
│   ├── quartus/                 Board project and generated PLL IP
│   ├── benchmark/               Standalone Quartus project
│   ├── questa/                  Simulation and waveform scripts
│   ├── scripts/                 Timing analysis scripts
│   └── reports/                 Baseline, benchmark and final evidence
└── docs/
    ├── specification.md
    ├── asic_implementation.md
    ├── fpga_implementation.md
    └── evidence/                RTL and ASIC artifacts
```

## Getting started

This repository is private. Authorized collaborators can clone it and create a branch from the frozen development baseline for independent verification:

```bash
git clone https://github.com/CookieAL/crc16-core.git
cd crc16-core
git switch -c verification v1.0-fpga
```

Use a different branch name if `verification` already exists. Keep the original version tags unchanged.

### Run a portable smoke simulation

From the repository root, with Icarus Verilog installed:

```bash
iverilog -g2012 -s tb_crc_core_smoke -o /tmp/crc_core_smoke.vvp \
  src/crc_engine.sv src/crc_datapath.sv \
  src/crc_controller.sv src/crc_core.sv tb/tb_crc_core_smoke.sv
vvp /tmp/crc_core_smoke.vvp
```

### Run the FPGA wrapper simulation without vendor PLL IP

```bash
iverilog -g2012 -s tb_crc_fpga_demo -o /tmp/crc_fpga_demo.vvp \
  src/crc_engine.sv src/crc_datapath.sv \
  src/crc_controller.sv src/crc_core.sv \
  fpga/rtl/crc_fpga_demo.sv tb/tb_crc_fpga_demo.sv
vvp /tmp/crc_fpga_demo.vvp
```

For the complete board simulation, use `fpga/questa/sim_top.do` from the `fpga/questa/` directory in Questa with the appropriate vendor libraries. Adjust machine-specific installation paths if needed. See the FPGA implementation documentation for the two project configurations, and the ASIC implementation documentation and archived configuration for LibreLane reproduction.

Verify the archived board programming artifact from the repository root:

```bash
sha256sum -c fpga/reports/final/SHA256SUMS
```

### Toolchain

| Workflow | Tools |
|---|---|
| RTL and verification | SystemVerilog, Python, Icarus Verilog, GTKWave, Verilator |
| Vendor simulation | Questa Altera FPGA Starter Edition |
| FPGA implementation | Quartus Prime Lite 25.1std.0 |
| ASIC implementation | LibreLane, SKY130A, Yosys, OpenROAD, OpenSTA |
| Layout and physical checks | KLayout, Magic, Netgen |
| Development environment | WSL Ubuntu and native Windows |
| Version control | Git and GitHub |

## Development milestones

| Version | Commit | Milestone |
|---|---|---|
| [`v1.0-rtl`](../../tree/v1.0-rtl) | `a565299` | Verified portable RTL and FSM coverage |
| [`v1.0-asic`](../../tree/v1.0-asic) | `99e04fc` | SKY130 physical implementation and post-route verification |
| [`v1.0-fpga`](../../tree/v1.0-fpga) | `b46678d` | FPGA compilation, simulation, timing and preliminary power estimation |

The original RTL was checked against `v1.0-rtl` after both implementation milestones. This README documents the frozen engineering baseline; documentation updates do not change its tag or its implementation results.

## Status and limitations

- [x] Portable RTL design and comprehensive functional verification
- [x] ASIC layout generation, DRC/LVS, functional GLS and multi-corner STA
- [x] FPGA wrapper, PLL simulation, synthesis, fitting and timing analysis
- [x] Standalone FPGA benchmark and preliminary PPA comparison
- [ ] Independent verification and additional evidence
- [ ] FPGA post-fit functional simulation (netlist archived)
- [ ] Physical FPGA programming and hardware validation
- [ ] Final academic report and presentation

The ASIC has not been fabricated. Its executed DRC/LVS and timing checks passed, but 22 slew and one clock fanout violation remain. The ASIC GLS was functional, without SDF timing annotation. FPGA asynchronous and visual interfaces use documented timing exceptions; reset recovery/removal reports contain no analyzed paths. FPGA power estimates have low confidence and do not represent measured board power or established HPS consumption. No physical Fmax or power measurements have been made.

## Academic context and acknowledgments

Developed for the Aplikasi Sistem Digital final project, demonstrating a portable hardware core across FPGA and ASIC implementation workflows. The engineering baseline and evidence are maintained for academic verification and reproducibility. Individual contributions and AI usage should be documented in the final course report.

External tools, PDKs and generated vendor IP remain subject to their respective license terms. No open-source license for this repository is asserted here. Review the applicable terms before redistributing generated artifacts or making the repository public.
