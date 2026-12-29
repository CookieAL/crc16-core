# CRC-16 Error Detection Core

**A portable CRC-16 digital core designed in SystemVerilog, implemented using Quartus and LibreLane, and demonstrated interactively with DESim.**

![SystemVerilog](https://img.shields.io/badge/RTL-SystemVerilog-2563eb)
![CRC](https://img.shields.io/badge/CRC-16%2FIBM--3740-475569)
![Verification](https://img.shields.io/badge/RTL%20tests-8172%20passed-238636)
![Target](https://img.shields.io/badge/Target%20clock-10%20MHz-2563eb)
![ASIC](https://img.shields.io/badge/ASIC-SKY130A-7c3aed)
![FPGA](https://img.shields.io/badge/FPGA-Cyclone%20V-0891b2)
![DESim](https://img.shields.io/badge/DESim-6%2F6%20modes%20passed-238636)
![Baseline](https://img.shields.io/badge/Baseline-v1.0--fpga-475569)


[Specification](docs/specification.md) · [ASIC implementation](docs/asic_implementation.md) · [FPGA implementation](docs/fpga_implementation.md) · [Verification evidence](docs/evidence/) · [FPGA reports](fpga/reports/) · [DESim demonstration](fpga/desim/README.md)

## Project overview

This project uses CRC-16 to detect errors in a data frame. The core calculates a 16-bit CRC from an 8-bit payload and combines them into a 24-bit frame. An error mask is then applied to the frame. The core recalculates the CRC from the received payload and compares it with the received CRC to check for errors.

We use one bit-serial CRC engine for both generation and verification to reduce the amount of hardware needed. A six-state FSM controls each step of the process. The same four RTL modules are used for both FPGA and ASIC implementations.

The main focus is designing and testing the CRC core, implementing it on FPGA, and generating an ASIC layout using LibreLane. The core detects errors but does not correct them or send data over a communication network. DESim provides an interactive virtual DE1-SoC demonstration of the existing FPGA design logic.

## Results at a glance

| RTL verification | ASIC implementation | FPGA implementation |
|:---|:---|:---|
| **8,172 / 8,172** comprehensive tests passed | **160 × 160 µm** die boundary | **43 ALMs** standalone core |
| 6/6 FSM states; 9/9 normal transitions | **0** reported DRC and antenna violations; clean LVS | **104 ALMs** complete board demonstration |
| Verilator lint passed | 8,172 functional GLS cases passed | 6/6 demonstration modes passed in simulation |
| 18-cycle transaction latency | 147.65 MHz estimated internal Fmax | 166.31 MHz estimated standalone internal Fmax |

**DESim:** 6/6 interactive error modes passed with screenshot evidence, and 3/3 additional control checks passed based on operator confirmation. Physical FPGA board testing has not been confirmed.

The target clock is **10 MHz**, with a processing latency of **1.8 µs** and a calculated maximum payload throughput of **4 Mbps**. The Fmax and power values are estimates from the implementation tools.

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
    I[Payload and mask] --> D[crc_datapath]
    C[crc_controller] -->|Control| D
    D -->|Data bit| E[crc_engine]
    E -->|CRC| D
    D --> F[Frame and XOR]
    F --> V[Received frame]
    V --> D
    D --> R[CRC compare]
    R --> O[Error]
    C --> S[Busy and done]
```

This diagram shows how the modules work together. CRC generation and verification use the same engine.

### RTL hierarchy

```text
crc_core
├── crc_controller     FSM and control signals
└── crc_datapath       Payload, mask, frame operations and comparison
    └── crc_engine     Bit-serial CRC calculation
```

| Module | Responsibility |
|---|---|
| [`crc_core.sv`](src/crc_core.sv) | Connects the controller and datapath |
| [`crc_controller.sv`](src/crc_controller.sv) | Controls the FSM and bit counter |
| [`crc_datapath.sv`](src/crc_datapath.sv) | Stores data, builds the frame, injects errors and compares CRC values |
| [`crc_engine.sv`](src/crc_engine.sv) | Calculates the CRC using shift and XOR operations |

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
    IDLE --> IDLE: Wait
    IDLE --> GENERATE: Start
    GENERATE --> GENERATE: More bits
    GENERATE --> INJECT: Last bit
    INJECT --> VERIFY: Init CRC
    VERIFY --> VERIFY: More bits
    VERIFY --> COMPARE: Last bit
    COMPARE --> DONE: Result
    DONE --> IDLE
```

Reset returns the core to IDLE from any state. When start is accepted, the payload and error mask are stored. The engine processes eight payload bits, resets its CRC value during injection, and processes eight received payload bits before comparison.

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
Recalculated CRC of A4  : 149E
Received CRC           : 04BF
Error detected         : 1
```

The error mask is applied using a bitwise XOR across all 24 frame bits. A one in the mask flips the corresponding bit. A zero leaves it unchanged.

An error is detected when the two CRC values are different. Some error masks can change a valid frame into another valid frame, so CRC cannot detect every error. This case is also included in the demonstration.

## Functional verification

The Python golden model calculates the expected CRC using the selected polynomial and initial value. The SystemVerilog testbenches automatically compare the core output with the expected result.

| Test category | Cases |
|---|---:|
| Clean frames (all payload values) | 256 |
| Single-bit errors (all 24 positions for every payload) | 6,144 |
| Double-bit errors (reference payload) | 276 |
| Contiguous all-one burst masks, lengths 3–16 | 217 |
| Nonzero undetectable masks | 255 |
| Random masks | 1,024 |
| **Total** | **8,172** |

All 8,172 RTL tests and 8,172 ASIC functional gate-level simulation tests passed. The RTL tests also covered all six FSM states, nine normal state transitions and reset from all six states. A test passes when the result matches the expected output, including cases where an error is not detected.

### Integrated FPGA simulation

![Integrated FPGA simulation waveform](fpga/reports/top_questa_waveform_full.png)

*Questa simulation of the FPGA wrapper and PLL model, showing the error modes and reset behavior. A smaller debounce value is used to speed up the simulation.*

Additional evidence: [Icarus wrapper simulation](fpga/reports/demo_iverilog.log), [Questa wrapper simulation](fpga/reports/demo_questa.log), [integrated simulation log](fpga/reports/top_questa.log), [PLL waveform](fpga/reports/top_questa_waveform_pll.png), [reset waveform](fpga/reports/top_questa_waveform_reset.png).

## ASIC implementation — SKY130A

The ASIC layout was generated using LibreLane, Yosys, OpenROAD and the SKY130 high-density standard-cell library (`sky130_fd_sc_hd`). The original RTL is used without FPGA-specific components.

```mermaid
flowchart TD
    A[RTL] --> B[Synthesis]
    B --> C[Floorplan]
    C --> P[PDN]
    P --> D[Placement]
    D --> E[CTS]
    E --> F[Routing]
    F --> G[Extraction]
    G --> T[STA]
    T --> H[GDSII]
    H --> V[DRC and LVS]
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

We tested ten ASIC configurations without changing the core RTL. Run 07 was selected after adjusting the die size and buffer settings. The later runs did not reduce the number of slew violations further.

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

Target board: **Terasic DE1-SoC**, device `5CSEMA5F31C6`. The design was compiled using Quartus Prime Lite `25.1std.0` Build 1129.

We use two separate Quartus projects:

| Project | Purpose | Top-level entity |
|---|---|---|
| [`crc16_fpga`](fpga/quartus/) | Board demonstration with PLL, switches, buttons and LEDs | `crc_fpga_top` |
| [`crc16_benchmark`](fpga/benchmark/) | CRC core with the full 24-bit error mask for ASIC comparison | `crc_core` |

```mermaid
flowchart TD
    REF[50 MHz] --> PLL[10 MHz PLL]
    RESET[Reset button] --> PLL
    RESET --> RS[Reset sync]
    PLL -->|Locked| RS
    PLL -->|Clock| CORE[CRC core]
    RS --> CORE
    SW[Switches] --> SYNC[Switch sync]
    KEY[Buttons] --> BS[Button sync]
    BS --> DB[Debounce]
    DB --> MODE[Mode and start]
    SYNC --> CORE
    MODE --> CORE
    CORE --> LED[Status LEDs]
    SYNC --> HEX[HEX displays]
    MODE --> HEX
```

The FPGA wrapper uses a PLL to convert the 50 MHz board clock to 10 MHz. It also includes reset synchronization, two-stage input synchronizers, 10 ms button debounce, error-mode selection and registers to hold the LED results. FPGA-specific IP is kept outside the CRC core.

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

Mode 5 uses an error mask that is equal to the generator polynomial. It changes the frame into another valid codeword, so the error output remains 0. All six modes produced the expected results in simulation.

### Programming the demonstration

1. Confirm the actual board and FPGA device match the target and pin assignments.
2. Open Quartus Programmer, select the correct USB-Blaster hardware and JTAG chain.
3. Load the [final board-specific SOF](fpga/reports/final/crc_fpga_top.sof), enable Program/Configure and program the intended FPGA device.
4. Reset, set switches to `0xA5`, select each mode and press Start. Compare the retained LEDs against the expected results above.
5. Record actual results, reset behavior, repeated transactions and hardware evidence.

Keep the payload switches stable before pressing Start. The busy pulse lasts about 1.9 µs, so it is too short to see clearly. The Done and Error LEDs hold the last result until another transaction starts or reset is pressed.

**Use only the board demonstration SOF for programming.** The benchmark uses automatically assigned data pins that are not mapped to the board switches and displays.

### Quartus design visualization

The Quartus documentation includes RTL schematics, FSM encoding,
technology mapping, register optimization, logic placement,
routing utilization, clock distribution, and pin assignments.

[View Quartus design visualization and netlist documentation](fpga/reports/netlist/README.md)

### Interactive virtual FPGA demonstration — DESim

DESim provides a virtual DE1-SoC board interface with Questa Altera Starter FPGA Edition 2025.2 as its simulation engine. The DESim adapter reuses the existing `crc_fpga_demo.sv` module and all four portable CRC core modules without modifying the Quartus or LibreLane designs.

```mermaid
flowchart TD
    A[DESim GUI] <-->|VPI| B[DESim testbench]
    B --> C[DESim top adapter]
    C --> D[crc_fpga_demo]
    D --> E[crc_core]
```

The adapter divides the virtual 50 MHz reference clock by five to produce a 10 MHz clock with a 40% duty cycle. The debounce parameter is reduced to three clock cycles for virtual button input. The physical FPGA wrapper still uses the vendor PLL and its original 100,000-cycle debounce setting.

![DESim mode 1 — detected payload error](fpga/desim/evidence/DESIM_Mode_1_Payload_Error.png)

*Interactive demonstration using payload `0xA5`, mode 1, with Done and Error asserted.*

#### Interactive verification results

The demonstration was tested on 29 December 2026 using payload `0xA5`. All six modes produced the expected visible results.

| Mode | Scenario | Error mask | Expected error | Observed error | Result |
|---:|---|---|:---:|:---:|:---:|
| 0 | [Clean frame](fpga/desim/evidence/DESIM_Mode_0_Clean_Frame.png) | `000000` | 0 | 0 | PASS |
| 1 | [Single payload bit error](fpga/desim/evidence/DESIM_Mode_1_Payload_Error.png) | `010000` | 1 | 1 | PASS |
| 2 | [Single CRC bit error](fpga/desim/evidence/DESIM_Mode_2_CRC_Error.png) | `000001` | 1 | 1 | PASS |
| 3 | [Double-bit error](fpga/desim/evidence/DESIM_Mode_3_Double_Bit_Error.png) | `010001` | 1 | 1 | PASS |
| 4 | [16-bit burst error](fpga/desim/evidence/DESIM_Mode_4_Burst_Error.png) | `00FFFF` | 1 | 1 | PASS |
| 5 | [Undetectable error pattern](fpga/desim/evidence/DESIM_Mode_5_Undetectable_Error.png) | `011021` | 0 | 0 | PASS |

Mode 5 demonstrates an expected limitation of CRC: an error mask equal to the full generator polynomial changes the transmitted frame into another valid codeword. The error indicator therefore remains off.

Additional operator-confirmed checks passed for next-mode wraparound (5 to 0), previous-mode wraparound (0 to 5), and reset (mode 0 with Done and Error cleared). These three checks do not have separate screenshot evidence.

DESim verifies the interactive behavior and visible outputs. It does not validate physical FPGA pins, PLL behavior, hardware timing, or internal CRC register values directly. Quartus implementation reports and the existing automated testbenches remain separate evidence. Physical board validation is not claimed.

[DESim documentation and controls](fpga/desim/README.md) · [All demonstration screenshots](fpga/desim/evidence/) · [DESim adapter](fpga/desim/top.sv)

## FPGA vs. ASIC comparison

We compare the standalone FPGA core with the ASIC core because both use the same RTL and interface. The FPGA demonstration is listed separately because it includes extra hardware for the board controls and displays.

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

The internal Fmax estimates are based on register-to-register setup timing. Quartus also reports 35.01 MHz for the standalone benchmark, which matches the estimate calculated from the overall setup slack of 71.440 ns. The benchmark uses 20 ns input and output delay assumptions. These values have not been measured on hardware.

ALMs and standard cells are different types of hardware resources, so their counts cannot be compared directly. FPGA power includes static power from the device and I/O power, while ASIC power is estimated for the dedicated circuit. The power estimates also use different assumptions.

### Power breakdown

| FPGA thermal power component | Standalone | Demonstration |
|---|---:|---:|
| Core dynamic | 0.14 mW | 10.67 mW |
| Core static | 411.24 mW | 415.11 mW |
| I/O thermal | 10.86 mW | 11.85 mW |
| Total | 422.24 mW | 437.63 mW |

Both FPGA power estimates use vectorless estimation with low confidence. The input activity settings are 12.5% for the standalone core and 10 transitions/s for the board demonstration. The power report estimates 10.58 mW for the PLL module. HPS power is not included in the comparison.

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
│   ├── desim/                   Virtual FPGA adapter, testbench and evidence
│   ├── scripts/                 Timing analysis scripts
│   └── reports/                 Baseline, benchmark and final evidence
└── docs/
    ├── specification.md
    ├── asic_implementation.md
    ├── fpga_implementation.md
    └── evidence/                RTL and ASIC artifacts
```

## Getting started

Clone the repository and create a separate testing branch from the current `main` branch, which includes DESim:

```bash
git clone https://github.com/CookieAL/crc16-core.git
cd crc16-core
git switch -c verification
```

Use another branch name if `verification` already exists. To reproduce the earlier FPGA baseline without DESim, create a separate branch from `v1.0-fpga` instead.

### Run the core simulation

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

To simulate the complete FPGA design, open Questa in `fpga/questa/` and run `sim_top.do` with the required vendor libraries. Change the installation paths in the script if needed. The FPGA and ASIC implementation documents contain the project settings and results.

Verify the archived board programming artifact from the repository root:

```bash
sha256sum -c fpga/reports/final/SHA256SUMS
```

### Run the interactive DESim demonstration

With DESim already configured to use QuestaSim, open the `fpga/desim` project folder in the DESim GUI, select Compile Testbench, then Start Simulation.

1. Reset the virtual board using KEY0.
2. Enable SW7, SW5, SW2 and SW0 to enter payload `0xA5`.
3. Use KEY3 and KEY2 to select the next and previous error modes.
4. Use KEY1 to start a new transaction after each mode change.
5. Check the mode and payload on HEX2:HEX0, Done on LEDR1, and Error on LEDR2.

The active-low virtual buttons are checkbox controls: uncheck to press, wait briefly, then check again to release. The Done and Error indicators retain the last transaction result until a new transaction or reset. See the [DESim project README](fpga/desim/README.md) for the full controls and results.

### Toolchain

| Workflow | Tools |
|---|---|
| RTL and verification | SystemVerilog, Python, Icarus Verilog, GTKWave, Verilator |
| Vendor simulation | Questa Altera FPGA Starter Edition |
| Virtual FPGA demonstration | DESim with Questa Altera Starter FPGA Edition 2025.2 |
| FPGA implementation | Quartus Prime Lite 25.1std.0 |
| ASIC implementation | LibreLane, SKY130A, Yosys, OpenROAD, OpenSTA |
| Layout and physical checks | KLayout, Magic, Netgen |
| Development environment | WSL Ubuntu and native Windows |
| Version control | Git and GitHub |

## Version history

| Version | Commit | Milestone |
|---|---|---|
| [`v1.0-rtl`](../../tree/v1.0-rtl) | `a565299` | Verified portable RTL and FSM coverage |
| [`v1.0-asic`](../../tree/v1.0-asic) | `99e04fc` | SKY130 physical implementation and post-route verification |
| [`v1.0-fpga`](../../tree/v1.0-fpga) | `b46678d` | FPGA compilation, simulation, timing and preliminary power estimation |
| DESim integration | [`e053b50`](../../commit/e053b50ebdb0013881489f9a0b73d41fde2eb4e2) | Virtual FPGA demonstration, six error modes and three control checks |

The RTL in `src/` was checked against `v1.0-rtl` after the ASIC and FPGA implementations to confirm that the original core was unchanged.
